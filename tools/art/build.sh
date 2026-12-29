#!/bin/bash
# Regenerate every world model and reimport. Needs: pip install bpy numpy
set -e
cd "$(dirname "$0")"
python3 gen_characters.py
python3 gen_stations.py
python3 gen_env.py
python3 gen_ogre.py
python3 gen_env_boss.py
echo
godot --headless --path ../.. --import
