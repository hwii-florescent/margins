#!/usr/bin/env bash
# Exports the prototype for the Web (and macOS) using Godot 4.7.2 export templates that are
# verified against the official SHA-512 before they are unpacked or reused.
#   tools/export-builds.sh          web + macOS
#   tools/export-builds.sh web      web only
# Set GODOT to the Godot 4.7.2 binary if it isn't on PATH as `godot`.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
VERSION="4.7.2.stable"
TPZ_NAME="Godot_v4.7.2-stable_export_templates.tpz"
# Official SHA-512 from the 4.7.2-stable release's SHA512-SUMS.txt.
TPZ_SHA512="ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079"
TPZ_URL="https://downloads.godotengine.org/?version=4.7.2&flavor=stable&slug=export_templates.tpz"
if [[ "$(uname -s)" == "Darwin" ]]; then
  CACHE="$HOME/Library/Caches/the-margins"
  TEMPLATES="$HOME/Library/Application Support/Godot/export_templates/$VERSION"
else
  CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/the-margins"
  TEMPLATES="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$VERSION"
fi
TARGETS="${1:-all}"

version="$("$GODOT" --headless --version 2>/dev/null || true)"
[[ "$version" == "$VERSION"* ]] || { echo "Need Godot $VERSION; got '${version:-nothing}'" >&2; exit 2; }

sha512_of() { if command -v sha512sum >/dev/null; then sha512sum "$1"; else shasum -a 512 "$1"; fi | cut -d' ' -f1; }
verify() { [[ "$(sha512_of "$1")" == "$TPZ_SHA512" ]]; }

tmp=""
cleanup() {
  if [[ -n "$tmp" ]]; then rm -rf "$tmp"; fi
  rm -f "$ROOT/game/data/build_id.txt"
}
trap cleanup EXIT

mkdir -p "$CACHE"
TPZ="$CACHE/$TPZ_NAME"
if [[ -f "$TPZ" ]] && ! verify "$TPZ"; then
  echo "Cached templates fail the checksum; deleting and downloading again." >&2
  rm -f "$TPZ"
fi
if [[ ! -f "$TPZ" ]]; then
  tmp="$(mktemp -d)"
  echo "Downloading export templates (about 1 GB)..."
  curl -fsSL --proto '=https' -o "$tmp/$TPZ_NAME" "$TPZ_URL"
  verify "$tmp/$TPZ_NAME" || { echo "Downloaded templates FAIL the official SHA-512. Aborting." >&2; exit 1; }
  mv "$tmp/$TPZ_NAME" "$TPZ"
fi
echo "Templates verified: $TPZ_NAME"

# Unpack only the templates we need, refusing any entry outside templates/ or containing "..".
mkdir -p "$TEMPLATES"
python3 - "$TPZ" "$TEMPLATES" <<'PY'
import sys, zipfile, pathlib
tpz, dest = sys.argv[1], pathlib.Path(sys.argv[2])
wanted = {"version.txt", "web_nothreads_release.zip", "web_nothreads_debug.zip", "macos.zip"}
with zipfile.ZipFile(tpz) as z:
    for name in z.namelist():
        if not name.startswith("templates/") or ".." in name or name.startswith("/"):
            sys.exit(f"unsafe or unexpected archive entry: {name}")
        base = name[len("templates/"):]
        if base in wanted:
            (dest / base).write_bytes(z.read(name))
PY
[[ "$(cat "$TEMPLATES/version.txt")" == "$VERSION" ]] || { echo "Template version mismatch" >&2; exit 1; }

# Stamp the build so the browser test can tell a fresh build from a stale one.
BUILD_ID="$(git -C "$ROOT" rev-parse --short HEAD)-$(date -u +%Y%m%dT%H%M%SZ)"
echo "$BUILD_ID" > "$ROOT/game/data/build_id.txt"

"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1

rm -rf "$ROOT/exports/web"
mkdir -p "$ROOT/exports/web"
"$GODOT" --headless --path "$ROOT/game" --export-release "Web" "$ROOT/exports/web/index.html"
echo "$BUILD_ID" > "$ROOT/exports/web/build_id.txt"
echo "Web build: exports/web ($BUILD_ID)"

if [[ "$TARGETS" == "all" ]]; then
  rm -rf "$ROOT/exports/macos"
  mkdir -p "$ROOT/exports/macos"
  "$GODOT" --headless --path "$ROOT/game" --export-release "macOS" "$ROOT/exports/macos/the-margins-prototype.zip"
  (cd "$ROOT/exports/macos" && if command -v sha256sum >/dev/null; then sha256sum the-margins-prototype.zip; else shasum -a 256 the-margins-prototype.zip; fi > SHA256.txt)
  echo "macOS build: exports/macos/the-margins-prototype.zip (untested here; see docs/08-prototype.md)"
fi
