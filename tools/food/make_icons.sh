#!/usr/bin/env bash
# Render every icon from the food models and write assets/ui/icons/. Optional arg: preview sheet path.
set -e
cd "$(dirname "$0")/../.."
source tools/env.sh
raw="$(mktemp -d)"
gd_render res://tools/food/icons.tscn -- "$raw" 2>&1 | grep -E "ERROR|SCRIPT|icons" | head -20 || true
python3 tools/food/outline_icons.py "$raw" assets/ui/icons ${1:+"$1"}
rm -rf "$raw"
