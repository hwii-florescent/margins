#!/usr/bin/env bash
# Online co-op check: two headless Godot processes on localhost (UDP port 24565). The host plays
# Wren, the client plays Ollie, each driving its own player with simulated input
# (game/scripts/net/online_check.gd). Passes (exit 0) only when every registry chapter mirrors on
# the client, the pause menu works from both machines (client pause, restart, resume; host quit
# to chapter select), Chapter 1 completes on the host, the client sees "complete", and the host leaving
# sends the client back to the title. Logs stay in a temp directory, printed at the end.
#
# Usage: tools/run-online-test.sh     (set GODOT to the Godot 4.7.2 binary if it isn't `godot`)
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/game"
GODOT="${GODOT:-godot}"
PORT=24565
TIMEOUT="${NET_TIMEOUT:-480}"

version="$("$GODOT" --headless --version 2>/dev/null || true)"
if [[ "$version" != 4.7.2.stable* ]]; then
  echo "Need Godot 4.7.2.stable; '$GODOT --version' gave '${version:-nothing}'. Set GODOT=/path/to/godot." >&2
  exit 2
fi
# Fail loudly if something already holds the port instead of testing against it.
if command -v lsof >/dev/null && lsof -nP -iUDP:$PORT >/dev/null 2>&1; then
  echo "UDP port $PORT is in use:" >&2
  lsof -nP -iUDP:$PORT >&2
  exit 2
fi
"$GODOT" --headless --path "$PROJECT" --import >/dev/null 2>&1 || { echo "Godot import failed" >&2; exit 2; }

LOGS="$(mktemp -d)"
host_pid=""; client_pid=""; watchdog_pid=""
cleanup() {
  for pid in $host_pid $client_pid $watchdog_pid; do kill "$pid" 2>/dev/null || true; done
}
trap cleanup EXIT

"$GODOT" --headless --path "$PROJECT" -- --net-check host >"$LOGS/host.log" 2>&1 &
host_pid=$!
for _ in $(seq 1 300); do
  grep -q '^MARGINS_NET hosting' "$LOGS/host.log" 2>/dev/null && break
  kill -0 "$host_pid" 2>/dev/null || break
  sleep 0.1
done
"$GODOT" --headless --path "$PROJECT" -- --net-check client >"$LOGS/client.log" 2>&1 &
client_pid=$!
( sleep "$TIMEOUT"; echo "run-online-test: timed out after $TIMEOUT s" >>"$LOGS/host.log"; kill "$host_pid" "$client_pid" 2>/dev/null ) >/dev/null 2>&1 &
watchdog_pid=$!

# Stop both early when either one fails (exits non-zero or logs a script error).
while kill -0 "$host_pid" 2>/dev/null || kill -0 "$client_pid" 2>/dev/null; do
  if grep -qE 'SCRIPT ERROR|Parse Error|^NET_CHECK FAIL' "$LOGS/host.log" "$LOGS/client.log" 2>/dev/null; then
    sleep 2; kill "$host_pid" "$client_pid" 2>/dev/null; break
  fi
  sleep 0.5
done
wait "$host_pid"; host_status=$?
wait "$client_pid"; client_status=$?
pkill -P "$watchdog_pid" 2>/dev/null; kill "$watchdog_pid" 2>/dev/null; wait "$watchdog_pid" 2>/dev/null

failed=0
check() {  # check ROLE STATUS
  local log="$LOGS/$1.log"
  echo "== $1 (exit $2)"
  grep -E '^(NET_CHECK|MARGINS_STATE|MARGINS_NET)|ERROR|Error|run-online-test' "$log" | sed 's/^/    /'
  [[ $2 -eq 0 ]] || { echo "  FAIL: $1 exited $2"; failed=1; }
  grep -qE 'SCRIPT ERROR|Parse Error|^ *ERROR:' "$log" && { echo "  FAIL: $1 logged an engine/script error"; failed=1; }
  grep -q "^NET_CHECK PASS $1" "$log" || { echo "  FAIL: no 'NET_CHECK PASS $1' line"; failed=1; }
}
check host "$host_status"
check client "$client_status"
grep -q '^MARGINS_STATE complete' "$LOGS/client.log" || { echo "  FAIL: the client never showed 'complete'"; failed=1; }
echo "logs: $LOGS"
if [[ $failed -eq 0 ]]; then echo "ONLINE TEST PASS"; else echo "ONLINE TEST FAIL"; fi
exit $failed
