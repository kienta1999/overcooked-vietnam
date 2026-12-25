#!/bin/bash
# Regenerate every world model and reimport. Needs: pip install bpy numpy
set -e
cd "$(dirname "$0")"
python3 gen_characters.py
python3 gen_stations.py
python3 gen_env.py
echo
godot --headless --path ../.. --import
