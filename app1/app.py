from flask import Flask, render_template

app = Flask(__name__)

ENGINES = [
    {
        "id": "b48",
        "family": "B48",
        "type": "Inline-4 Petrol",
        "displacement": "2.0L",
        "power_hp": "184–306",
        "torque_nm": "290–450",
        "used_in": "320i, 520i, X3 20i, Z4 sDrive20i",
        "tech": "TwinPower Turbo, VALVETRONIC, Double VANOS",
    },
    {
        "id": "b58",
        "family": "B58",
        "type": "Inline-6 Petrol",
        "displacement": "3.0L",
        "power_hp": "258–510",
        "torque_nm": "400–650",
        "used_in": "340i, 540i, M340i, Supra GR (Toyota)",
        "tech": "TwinPower Turbo, VALVETRONIC, Double VANOS",
    },
    {
        "id": "s58",
        "family": "S58",
        "type": "Inline-6 Petrol (M)",
        "displacement": "3.0L",
        "power_hp": "480–530",
        "torque_nm": "600–650",
        "used_in": "M3, M4, M3 Competition xDrive",
        "tech": "Twin-Scroll TwinPower Turbo, Oil Spray Cooling",
    },
    {
        "id": "b57",
        "family": "B57",
        "type": "Inline-6 Diesel",
        "displacement": "3.0L",
        "power_hp": "190–400",
        "torque_nm": "400–760",
        "used_in": "520d, 730d, X5 30d, X7 40d",
        "tech": "Triple-Turbo option, 48V MHEV",
    },
    {
        "id": "b47",
        "family": "B47",
        "type": "Inline-4 Diesel",
        "displacement": "2.0L",
        "power_hp": "116–231",
        "torque_nm": "280–450",
        "used_in": "318d, 520d, X3 20d",
        "tech": "TwinPower Turbo Diesel, AdBlue SCR",
    },
]

ENGINES_BY_ID = {e["id"]: e for e in ENGINES}


@app.route("/")
def index():
    return render_template("index.html", engines=ENGINES)


@app.route("/engine/<engine_id>")
def engine_detail(engine_id):
    engine = ENGINES_BY_ID.get(engine_id)
    if engine is None:
        return render_template("index.html", engines=ENGINES, error=f"Engine '{engine_id}' not found.")
    return render_template("detail.html", engine=engine)
