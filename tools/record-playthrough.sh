#!/usr/bin/env bash
# Records the test bot playing Chapter 1 in the real split-screen game and encodes an MP4:
# exports/playthrough/the-margins-ch1-playthrough.mp4. Needs xvfb-run, Mesa and ffmpeg (Linux).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
OUT="$ROOT/exports/playthrough"
mkdir -p "$OUT"
rm -f "$OUT"/*.avi "$OUT"/*.mp4
timeout 3600 xvfb-run -a -s "-screen 0 1280x720x24" \
  "$GODOT" --path "$ROOT/game" --rendering-driver opengl3 --resolution 1280x720 \
  --fixed-fps 30 --write-movie "$OUT/raw.avi" -s res://tests/support/record_playthrough.gd
ffmpeg -loglevel error -y -i "$OUT/raw.avi" -c:v libx264 -pix_fmt yuv420p -crf 26 -preset medium \
  -movflags +faststart -an "$OUT/the-margins-ch1-playthrough.mp4"
rm -f "$OUT/raw.avi"
ls -la "$OUT"
