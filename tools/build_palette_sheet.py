#!/usr/bin/env python3
"""Build design/palette-sheet.svg from design/palettes.json.

Usage:  python3 tools/build_palette_sheet.py
No dependencies beyond the Python standard library.
"""
import json
from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "design" / "palettes.json"
OUT = ROOT / "design" / "palette-sheet.svg"

W = 1200
PAD = 40
SW_W, SW_H = 150, 84   # swatch size
GAP = 12
FONT = "Helvetica, Arial, sans-serif"


def luminance(hex_color: str) -> float:
    h = hex_color.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))

    def lin(c):
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4

    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)


def contrast(a: str, b: str) -> float:
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def text_on(hex_color: str) -> str:
    """Pick dark or light label text, whichever contrasts more (WCAG ratio)."""
    dark, light = "#2B2A2E", "#F7F1E3"
    return dark if contrast(hex_color, dark) >= contrast(hex_color, light) else light


def swatch_row(parts, y, title, subtitle, swatches):
    parts.append(f'<text x="{PAD}" y="{y}" font-family="{FONT}" font-size="20" font-weight="700" fill="#2B2A2E">{escape(title)}</text>')
    if subtitle:
        parts.append(f'<text x="{PAD}" y="{y + 22}" font-family="{FONT}" font-size="13" fill="#5A5860">{escape(subtitle)}</text>')
    y += 36
    x = PAD
    for s in swatches:
        fg = text_on(s["hex"])
        parts.append(f'<rect x="{x}" y="{y}" width="{SW_W}" height="{SW_H}" rx="10" fill="{s["hex"]}" stroke="#2B2A2E" stroke-opacity="0.15"/>')
        parts.append(f'<text x="{x + 10}" y="{y + SW_H - 30}" font-family="{FONT}" font-size="12" font-weight="700" fill="{fg}">{escape(s["name"])}</text>')
        parts.append(f'<text x="{x + 10}" y="{y + SW_H - 12}" font-family="{FONT}" font-size="12" fill="{fg}">{s["hex"]}</text>')
        x += SW_W + GAP
    return y + SW_H + 34


def main():
    data = json.loads(SRC.read_text())
    parts = []
    y = PAD + 16

    parts.append(f'<text x="{PAD}" y="{y}" font-family="{FONT}" font-size="30" font-weight="800" fill="#2B2A2E">THE MARGINS · Palette Sheet</text>')
    parts.append(f'<text x="{PAD}" y="{y + 26}" font-family="{FONT}" font-size="14" fill="#5A5860">Color is connection. Generated from design/palettes.json (v{escape(data["version"])})</text>')
    y += 66

    # Color script strip
    parts.append(f'<text x="{PAD}" y="{y}" font-family="{FONT}" font-size="20" font-weight="700" fill="#2B2A2E">Color Script</text>')
    parts.append(f'<text x="{PAD}" y="{y + 22}" font-family="{FONT}" font-size="13" fill="#5A5860">Saturation follows the friendship: muted, vivid, dimming, monochrome, then restored</text>')
    y += 36
    chapters = {c["id"]: c for c in data["chapters"]}
    beats = data["colorScript"]["beats"]
    strip_w = (W - 2 * PAD) / len(beats)
    strip_h = 70
    for i, beat in enumerate(beats):
        ch = chapters[beat["id"]]
        sw = ch["swatches"]
        bx = PAD + i * strip_w
        band_h = strip_h / len(sw)
        for j, s in enumerate(sw):
            parts.append(f'<rect x="{bx:.1f}" y="{y + j * band_h:.1f}" width="{strip_w + 0.5:.1f}" height="{band_h + 0.5:.1f}" fill="{s["hex"]}"/>')
        label = ch["title"].split("·")[0].strip()
        parts.append(f'<text x="{bx + strip_w / 2:.1f}" y="{y + strip_h + 18}" text-anchor="middle" font-family="{FONT}" font-size="12" font-weight="700" fill="#2B2A2E">{escape(label)}</text>')
        # saturation curve marker
        my = y + strip_h + 30 + (1 - beat["saturation"]) * 36
        parts.append(f'<circle cx="{bx + strip_w / 2:.1f}" cy="{my:.1f}" r="5" fill="#2B2A2E"/>')
        if i:
            pb = beats[i - 1]
            px = PAD + (i - 1) * strip_w + strip_w / 2
            py = y + strip_h + 30 + (1 - pb["saturation"]) * 36
            parts.append(f'<line x1="{px:.1f}" y1="{py:.1f}" x2="{bx + strip_w / 2:.1f}" y2="{my:.1f}" stroke="#2B2A2E" stroke-width="2" stroke-dasharray="4 4"/>')
    y += strip_h + 100

    y = swatch_row(parts, y, data["core"]["title"], data["core"]["note"], data["core"]["swatches"])

    y = swatch_row(parts, y, data["players"]["title"], data["players"]["note"], data["players"]["swatches"])

    for ch in data["chapters"]:
        sub = f'Age {ch["age"]} · {ch["medium"]} · {ch["mood"]}'
        y = swatch_row(parts, y, ch["title"], sub, ch["swatches"])

    h = y + PAD - 20
    svg = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{h:.0f}" viewBox="0 0 {W} {h:.0f}">',
        f'<rect width="{W}" height="{h:.0f}" fill="#F7F1E3"/>',
        *parts,
        "</svg>",
    ]
    OUT.write_text("\n".join(svg) + "\n")
    print(f"wrote {OUT.relative_to(ROOT)} ({W}x{h:.0f})")


if __name__ == "__main__":
    main()
