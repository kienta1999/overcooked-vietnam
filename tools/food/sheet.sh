#!/usr/bin/env bash
# Usage: tools/food/sheet.sh <out_dir> [modes...]
cd "$(dirname "$0")/../.."
source tools/env.sh
out="$1"; shift
for m in ${@:-items dishes steps dirty}; do
	gd_render --resolution 1920x1080 res://tools/food/sheet.tscn -- "$m" "$out/sheet_$m.png" 2>&1 | grep -E "ERROR|SCRIPT|WARNING: Food|saved|at: " | head -20
done
