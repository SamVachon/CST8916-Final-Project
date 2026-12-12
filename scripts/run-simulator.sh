#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../rideau-canal-sensor-simulation"
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
python -u sensor_simulator.py --minutes 30
