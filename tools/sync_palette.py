#!/usr/bin/env python3
"""Copy design/palettes.json into the Godot project (game/data/palettes.json).

The design file stays the single source of truth; the game test suite fails if the copy drifts.
Usage: python3 tools/sync_palette.py
"""
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "design" / "palettes.json"
DST = ROOT / "game" / "data" / "palettes.json"

DST.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(SRC, DST)
print(f"copied {SRC.relative_to(ROOT)} -> {DST.relative_to(ROOT)}")
