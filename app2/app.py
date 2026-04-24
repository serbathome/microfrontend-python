from flask import Flask, render_template

app = Flask(__name__)

BATTERIES = [
    {
        "id": "gen4",
        "name": "Gen 4 HV Battery",
        "platform": "BMW i3 (2013–2022)",
        "chemistry": "NMC (Nickel Manganese Cobalt)",
        "capacity_kwh": "42.2",
        "voltage_v": "360",
        "cells": "96S1P prismatic Samsung SDI",
        "range_km": "Up to 260",
        "cooling": "Liquid (bottom plate)",
        "notes": "First modular high-voltage pack for BMW i series.",
    },
    {
        "id": "gen5",
        "name": "Gen 5 HV Battery",
        "platform": "iX3, i4, iX, i7",
        "chemistry": "NMC 811",
        "capacity_kwh": "66.5 – 111.5",
        "voltage_v": "400",
        "cells": "Pouch cells, Samsung SDI / CATL",
        "range_km": "Up to 630 (WLTP)",
        "cooling": "Liquid (integrated cooling channels)",
        "notes": "5th-generation eDrive; scalable from 66 kWh to 111 kWh.",
    },
    {
        "id": "gen6",
        "name": "Gen 6 Cylindrical Battery (Neue Klasse)",
        "platform": "iX3 (2025+), i3 Neue Klasse",
        "chemistry": "NMC / LFP (cell-to-pack)",
        "capacity_kwh": "TBC (~75 – 120 est.)",
        "voltage_v": "800",
        "cells": "BMW-designed 46xx cylindrical cells (46 mm dia.)",
        "range_km": "30 % more than Gen 5 est.",
        "cooling": "Immersive / structural integration",
        "notes": "800 V architecture; 30 % energy density gain; 30 % faster charging.",
    },
    {
        "id": "phev",
        "name": "PHEV HV Battery (B-series)",
        "platform": "330e, 530e, X5 45e, 745e",
        "chemistry": "NMC",
        "capacity_kwh": "12.0 – 24.5",
        "voltage_v": "350",
        "cells": "Samsung SDI prismatic",
        "range_km": "Up to 100 (EV-only, WLTP)",
        "cooling": "Liquid",
        "notes": "Plug-in hybrid packs; fits under rear seat/luggage floor.",
    },
]

BATTERIES_BY_ID = {b["id"]: b for b in BATTERIES}


@app.route("/")
def index():
    return render_template("index.html", batteries=BATTERIES)


@app.route("/battery/<battery_id>")
def battery_detail(battery_id):
    battery = BATTERIES_BY_ID.get(battery_id)
    if battery is None:
        return render_template("index.html", batteries=BATTERIES, error=f"Battery '{battery_id}' not found.")
    return render_template("detail.html", battery=battery)
