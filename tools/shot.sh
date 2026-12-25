#!/usr/bin/env bash
# tools/shot.sh <out.png> [level_id] [seconds] [players]
set -euo pipefail
[ $# -ge 1 ] || { echo "usage: $0 <out.png> [level_id] [seconds] [players]" >&2; exit 1; }
out="$(realpath -m "$1")"
shift
mkdir -p "$(dirname "$out")"
cd "$(dirname "$0")/.."
source tools/env.sh
gd_render --resolution 1920x1080 --fixed-fps 60 res://tools/shot.tscn -- "$out" "$@"
