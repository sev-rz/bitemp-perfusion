# BiTemp Perfusion

A sequential HOPE–NMP liver perfusion system: one platform that runs hypothermic
oxygenated perfusion (HOPE, 0–4 °C) and then normothermic machine perfusion
(NMP, 35–38 °C), with closed-loop control of temperature, flow and pressure.
The parts list totals USD 4,178, against a design limit of USD 14,000.

University operations in Abu Dhabi were disrupted, so the project became
computational. The result is a design package (models, CAD, electronics, parts
list) for a future build, not a physical prototype.

Senior Design Capstone Project, Group 21, Engineering Division, New York
University Abu Dhabi, academic year 2025–2026.

**Report:** [`docs/final-report.pdf`](docs/final-report.pdf) ·
**Poster:** [`docs/poster.pdf`](docs/poster.pdf)

## Team

Sevinch Rakhmon-Zoda, Zhansaya Makhambetova, Sayda Abusalih, Khaoula Achab,
Bethel Sisay (Class of 2026, NYUAD Engineering).

Faculty advisors: Khalil Ramadi (Assistant Professor of Bioengineering) and
Kenichiro Kamei (Associate Professor of Biology and Bioengineering).
Capstone coordinator: Pradeep George.

## Contents

| Path | Content |
|------|---------|
| `docs/` | Final report, poster, bill of materials (`bill-of-materials.csv`) |
| `simulation/fluidics/` | Windkessel models of pump-pulse damping in the hepatic artery (HA) and portal vein (PV) branches |
| `simulation/oxygenation/` | O₂/CO₂ transfer in the Terumo CAPIOX FX15 oxygenator, HOPE and NMP |
| `simulation/thermal/` | FX15 heat exchanger: room temperature → HOPE cooling, HOPE → NMP rewarming (scripts and MP4 animations) |
| `electronics/` | Arduino Mega controller (`main.ino`), Flask serial gateway (`server.py`), web dashboard |
| [Release v1.0](https://github.com/sev-rz/bitemp-perfusion/releases/tag/v1.0) | Fusion 360 CAD (`.f3z`): frame, tubing system, frame with tubing. Too large for git |

## Run

Simulations: MATLAB R2020a or later, no toolboxes. Run each script from its own
folder. The thermal scripts save their figure (PNG) there and overwrite the MP4
animation.

Firmware: Arduino IDE, board Arduino Mega 2560, libraries Adafruit GFX,
Adafruit ILI9341, OneWire and DallasTemperature.

Dashboard: set `SERIAL_PORT` in `server.py`, then

```bash
pip install flask pyserial
cd electronics
python server.py        # open http://localhost:5000
```

Without an Arduino the server runs in simulation mode.
`website_dummyValuesVersion.html` opens alone in a browser with simulated
values. The command token in `server.py` is a fixed demo value; change it
before connecting hardware.

## Cite

See `CITATION.cff` (GitHub: "Cite this repository"), or:

> Rakhmon-Zoda S, Makhambetova Z, Abusalih S, Achab K, Sisay B. *BiTemp
> Perfusion: A Sequential HOPE-NMP System for Optimized Liver Transplantation
> Outcomes.* Senior Design Capstone Project, Group 21, Engineering Division,
> New York University Abu Dhabi, 2026.

## Copyright

All rights reserved. This work was produced as a Senior Design Capstone
Project at New York University Abu Dhabi, and its ownership follows NYU's
intellectual property policy. It is public for reading and citation. Any other
use needs written permission from the authors.

## Acknowledgments

Group 24, the other BiTemp team, for their collaboration. Zubeir Saib, Vijay
Dhanvi, Aldus D'Souza, Jorge Montalvo and Prim Phowarasoontorn for their help.

## Contact

Open an issue on GitHub.
