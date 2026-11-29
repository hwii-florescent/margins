#!/usr/bin/env bash
# Renders the prototype's screenshot tour with a real (software) renderer and saves PNGs to
# design/renders/prototype/. Needs xvfb-run and Mesa's software OpenGL (libgl1-mesa-dri).
# Set GODOT to the Godot 4.7.2 binary if it isn't on PATH as `godot`.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
OUT="$ROOT/design/renders/prototype"
mkdir -p "$OUT"
rm -f "$OUT"/*.png
timeout 600 xvfb-run -a -s "-screen 0 1600x900x24" \
  "$GODOT" --path "$ROOT/game" --rendering-driver opengl3 --resolution 1600x900 \
  -- --screenshot-tour "$OUT"
count=$(find "$OUT" -name '*.png' -size +10k | wc -l)
echo "screenshots written: $count"
[[ "$count" -ge 7 ]]
