#!/bin/sh
# CPU/GPU agreement for the given shader ids (all when none). Laptop only: Chrome on GitHub
# runners gets no WebGPU adapter (docs/day1.md checks 4 and 5); headed Chromium on the Iris Xe does.
set -eu
cd "$(dirname "$0")/.."
port=5179
debug=9223
profile="$(cd .. && pwd)/.build/agree-chromium"
mkdir -p "$profile"
ids=$(printf '%s' "$*" | tr ' ' ',')

# A server already on the port may belong to another worktree and would be checked instead.
if curl -s --max-time 2 "localhost:$port" >/dev/null; then
  echo "port $port is in use; stop the other dev server first" >&2
  exit 2
fi
# A leftover Chromium takes the new URL over (same profile) and still shows its old report.
if curl -s --max-time 2 "localhost:$debug/json/version" >/dev/null; then
  echo "port $debug is in use; close the leftover Chromium first" >&2
  exit 2
fi
# Not npx: $! must be vite itself, or killing it can leave vite holding the port.
./node_modules/.bin/vite --port "$port" --strictPort >/dev/null 2>&1 &
vite=$!
chrome=
trap 'kill $vite $chrome 2>/dev/null || true' EXIT
# dash skips the EXIT trap on a fatal signal.
trap 'exit 130' INT TERM HUP
timeout 30 sh -c "until curl -sf localhost:$port/agree.html >/dev/null; do sleep 0.5; done" ||
  { echo "vite did not start (npm ci in site/?)" >&2; exit 2; }

# Recent Chromium refuses the debugging port on the default profile, hence --user-data-dir.
chromium --enable-unsafe-webgpu --enable-features=Vulkan --no-first-run --user-data-dir="$profile" \
  --remote-debugging-port="$debug" --remote-allow-origins='*' "http://localhost:$port/agree.html?ids=$ids&run=$$" >/dev/null 2>&1 &
chrome=$!

socket=
for _ in $(seq 600); do
  socket=$(curl -s --max-time 2 "localhost:$debug/json" |
    jq -r --arg run "&run=$$" \
      '.[] | select(.type == "page" and .title == "agree:done" and (.url | endswith($run))) | .webSocketDebuggerUrl' || true)
  [ -n "$socket" ] && break
  kill -0 "$chrome" 2>/dev/null || { echo "chromium exited before agree.html reported" >&2; exit 2; }
  sleep 1
done
[ -n "$socket" ] || { echo "no result from agree.html within 10 min" >&2; exit 2; }

report=$(timeout 30 node -e '
const ws = new WebSocket(process.argv[1]);
const params = { expression: "JSON.stringify(window.__agree)", returnByValue: true };
ws.onopen = () => ws.send(JSON.stringify({ id: 1, method: "Runtime.evaluate", params }));
ws.onmessage = (e) => { console.log(JSON.parse(e.data).result.result.value); ws.close(); };
ws.onerror = () => process.exit(1);
' "$socket") || { echo "could not read the result from agree.html" >&2; exit 2; }
printf '%s\n' "$report" | jq . || exit 2
printf '%s' "$report" | jq -e '.error == null' >/dev/null || { echo "agree.html failed before it could compare (see error above)" >&2; exit 2; }
printf '%s' "$report" | jq -e '.ok'>/dev/null || exit 1
