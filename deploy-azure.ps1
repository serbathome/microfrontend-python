#!/usr/bin/env pwsh
# deploy-azure.ps1
# Builds all MFE images via ACR Tasks and deploys them to Azure Container Apps.
# Assumes an existing ACR, ACA environment, and user-assigned managed identity.
# Uses user-assigned managed identity for ACR pull (no credentials stored).
# Prerequisite: the managed identity must have AcrPull role on the ACR.
#
# Usage:
#   ./deploy-azure.ps1 `
#     -AcaResourceGroup  <rg>   `   # RG of the Container Apps environment
#     -AcrResourceGroup  <rg>   `   # RG of the Container Registry
#     -IdentityResourceGroup <rg> ` # RG of the user-assigned managed identity
#     -AcrName           <acr>  `
#     -AcaEnv            <env>  `
#     -IdentityName      <name>

param(
    [Parameter(Mandatory)][string]$AcaResourceGroup,
    [Parameter(Mandatory)][string]$AcrResourceGroup,
    [Parameter(Mandatory)][string]$IdentityResourceGroup,
    [Parameter(Mandatory)][string]$AcrName,
    [Parameter(Mandatory)][string]$AcaEnv,
    [Parameter(Mandatory)][string]$IdentityName
)

$ErrorActionPreference = "Stop"
$ScriptDir = $PSScriptRoot

$AcrServer = "$AcrName.azurecr.io"
$Tag      = Get-Date -Format 'yyyyMMddHHmmss'

Write-Host "`n=== BMW MFE — Azure Deployment ===" -ForegroundColor Cyan
Write-Host "ACA Resource Group      : $AcaResourceGroup"
Write-Host "ACR Resource Group      : $AcrResourceGroup"
Write-Host "Identity Resource Group : $IdentityResourceGroup"
Write-Host "ACR                     : $AcrServer"
Write-Host "ACA Environment         : $AcaEnv"
Write-Host "Managed Identity        : $IdentityName"
Write-Host "Image tag               : $Tag`n"

# Resolve the full resource ID of the user-assigned managed identity
$IdentityId = az identity show `
    --name $IdentityName `
    --resource-group $IdentityResourceGroup `
    --query id --output tsv

# ── 1. Build images via ACR Tasks (no local Docker daemon required) ──────────
Write-Host "[1/2] Building images with ACR Tasks..." -ForegroundColor Yellow

$images = @(
    @{ name = "shell";  context = "shell"  },
    @{ name = "app1";   context = "app1"   },
    @{ name = "app2";   context = "app2"   },
    @{ name = "nginx";  context = "nginx"  }
)

foreach ($img in $images) {
    Write-Host "  Building $($img.name)..."
    az acr build `
        --registry $AcrName `
        --resource-group $AcrResourceGroup `
        --image "$($img.name):$Tag" `
        "$ScriptDir/$($img.context)" `
        --output none
}

# ── 2. Deploy container apps ─────────────────────────────────────────────────
Write-Host "[2/2] Deploying container apps..." -ForegroundColor Yellow

# Helper: create on first run, update image on subsequent runs
function Invoke-ContainerAppDeploy {
    param(
        [string]$Name,
        [string]$Image,
        [int]$Port,
        [string]$Ingress,
        [string]$Transport = "http",
        [string[]]$EnvVars = @()
    )
    $exists = az containerapp show --name $Name --resource-group $AcaResourceGroup --query "name" --output tsv 2>$null
    if ($exists) {
        Write-Host "  Updating $Name..."
        $updateArgs = @(
            "--name", $Name,
            "--resource-group", $AcaResourceGroup,
            "--image", $Image,
            "--output", "none"
        )
        if ($EnvVars.Count -gt 0) { $updateArgs += "--set-env-vars"; $updateArgs += ($EnvVars -join " ") }
        az containerapp update @updateArgs
    } else {
        Write-Host "  Creating $Name..."
        $createArgs = @(
            "--name", $Name,
            "--resource-group", $AcaResourceGroup,
            "--environment", $AcaEnv,
            "--image", $Image,
            "--registry-server", $AcrServer,
            "--registry-identity", $IdentityId,
            "--user-assigned", $IdentityId,
            "--target-port", $Port,
            "--ingress", $Ingress,
            "--transport", $Transport,
            "--cpu", "0.25",
            "--memory", "0.5Gi",
            "--min-replicas", "1",
            "--output", "none"
        )
        if ($EnvVars.Count -gt 0) { $createArgs += "--env-vars"; $createArgs += ($EnvVars -join " ") }
        az containerapp create @createArgs
    }
}

# Deploy internal apps first so we can look up their FQDNs
$internalApps = @(
    @{ name = "shell"; port = 5000 },
    @{ name = "app1";  port = 5000 },
    @{ name = "app2";  port = 5000 }
)
foreach ($app in $internalApps) {
    Invoke-ContainerAppDeploy -Name $app.name -Image "$AcrServer/$($app.name):$Tag" -Port $app.port -Ingress "internal"
}

# Allow HTTP on internal apps (ACA defaults to HTTPS-only, returning 426 for HTTP)
Write-Host "  Configuring ingress on internal apps (transport=http, allow-insecure)..." -ForegroundColor Gray
foreach ($app in $internalApps) {
    az containerapp ingress update --name $app.name --resource-group $AcaResourceGroup --transport http --allow-insecure --output none
}

# Deploy nginx (no env vars needed — config uses short app names over HTTP)
Invoke-ContainerAppDeploy -Name "nginx" -Image "$AcrServer/nginx:$Tag" -Port 80 -Ingress "external"

# Configure nginx ingress: transport=http (nginx config has http2 on to accept both)
Write-Host "  Configuring ingress on nginx (transport=http)..." -ForegroundColor Gray
az containerapp ingress update --name nginx --resource-group $AcaResourceGroup --transport http --output none

# ── Done ─────────────────────────────────────────────────────────────────────
$AppUrl = az containerapp show `
    --name nginx `
    --resource-group $AcaResourceGroup `
    --query "properties.configuration.ingress.fqdn" `
    --output tsv

Write-Host "`n=== Deployment complete ===" -ForegroundColor Green
Write-Host "App URL: https://$AppUrl" -ForegroundColor Cyan
