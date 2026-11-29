#!/usr/bin/env bash
# Runs the Godot test suite headless, one Godot process per test file, and fails safe:
# a file fails on a non-zero exit, a timeout, a missing "RESULT PASS" line, or any
# script/engine error in its output.
#
# Usage: tools/run-godot-tests.sh               run game/tests/test_*.gd
#        tools/run-godot-tests.sh --self-check  prove the runner catches planted failures
#        tools/run-godot-tests.sh FILE...       run specific test files (res:// or game/ paths)
# Set GODOT to the Godot 4.7.2 binary if it isn't on PATH as `godot`.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/game"
GODOT="${GODOT:-godot}"
FILE_TIMEOUT="${FILE_TIMEOUT:-180}"

version="$("$GODOT" --headless --version 2>/dev/null || true)"
if [[ "$version" != 4.7.2.stable* ]]; then
  echo "Need Godot 4.7.2.stable; '$GODOT --version' gave '${version:-nothing}'. Set GODOT=/path/to/godot." >&2
  exit 2
fi

# Build Godot's import cache (.godot/) so a fresh checkout works.
import_log="$(mktemp)"
if ! "$GODOT" --headless --path "$PROJECT" --import >"$import_log" 2>&1; then
  echo "Godot import failed; see $import_log" >&2
  exit 2
fi
rm -f "$import_log"

# GNU timeout (Linux) or gtimeout (macOS coreutils); without either, the runner's own watchdog still applies.
TIMEOUT_CMD="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$TIMEOUT_CMD" ]] || echo "warning: no timeout command; relying on the in-game watchdog" >&2

# run_file RES_PATH TIMEOUT -> 0 when the file passed
run_file() {
  local out status
  set +e
  out="$(${TIMEOUT_CMD:+"$TIMEOUT_CMD" "$2"} "$GODOT" --headless --fixed-fps 60 --path "$PROJECT" \
    -s res://tests/run_test_file.gd -- "$1" 2>&1)"
  status=$?
  set -e
  printf '%s\n' "$out" | sed 's/^/    /'
  [[ $status -eq 0 ]] || return 1
  grep -qE 'SCRIPT ERROR|Parse Error|^ *ERROR:' <<<"$out" && return 1
  grep -q '^RESULT PASS' <<<"$out" || return 1
  return 0
}

to_res() {
  local f="$1"
  [[ "$f" == res://* ]] && { echo "$f"; return; }
  echo "res://${f#game/}"
}

if [[ "${1:-}" == "--self-check" ]]; then
  bad=0
  for name in fail_assert fail_runtime fail_no_asserts fail_parse fail_hang; do
    if run_file "res://tests/_selfcheck/$name.gd" 20 >/dev/null; then
      echo "SELF-CHECK BROKEN: $name passed but must fail"; bad=1
    else
      echo "ok: $name fails as it should"
    fi
  done
  if run_file "res://tests/_selfcheck/pass_ok.gd" 20 >/dev/null; then
    echo "ok: pass_ok passes"
  else
    echo "SELF-CHECK BROKEN: pass_ok failed but must pass"; bad=1
  fi
  exit $bad
fi

files=()
if [[ $# -gt 0 ]]; then
  for f in "$@"; do files+=("$(to_res "$f")"); done
else
  while IFS= read -r f; do files+=("res://tests/$(basename "$f")"); done \
    < <(find "$PROJECT/tests" -maxdepth 1 -name 'test_*.gd' | sort)
fi
[[ ${#files[@]} -gt 0 ]] || { echo "No test files found." >&2; exit 1; }

passed=0; failed=0; failed_names=()
for f in "${files[@]}"; do
  echo "== $f"
  if run_file "$f" "$FILE_TIMEOUT"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1)); failed_names+=("$f")
  fi
done

echo
echo "Test files: $passed passed, $failed failed"
if [[ $failed -gt 0 ]]; then
  printf '  failed: %s\n' "${failed_names[@]}"
  exit 1
fi
