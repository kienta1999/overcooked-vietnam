#!/usr/bin/env bash
# tools/movie.sh <out.mp4> <level_id> <from second> <length in seconds> [players] [seed]
# Records bots playing a level at 1080p30 with sound, about ten times slower than real time without a GPU. Needs ffmpeg.
set -euo pipefail
[ $# -ge 4 ] || { echo "usage: $0 <out.mp4> <level_id> <from second> <length> [players] [seed]" >&2; exit 1; }
out="$(realpath -m "$1")"
shift
mkdir -p "$(dirname "$out")"
raw="${out%.mp4}.raw.avi"
log="${out%.mp4}.log"
cd "$(dirname "$0")/.."
source tools/env.sh
gd_render --resolution 1920x1080 --fixed-fps 30 --write-movie "$raw" res://tools/movie.tscn -- "$@" > "$log" 2>&1
first="$(grep -aoP 'first_frame=\K\d+' "$log")"
skip="$(awk "BEGIN { print $first / 30 }")"
ffmpeg -y -loglevel error -i "$raw" -ss "$skip" -c:v libx264 -crf 21 -preset medium -pix_fmt yuv420p \
	-c:a aac -b:a 160k -movflags +faststart "$out"
rm "$raw"
grep -a "^MOVIE" "$log"
