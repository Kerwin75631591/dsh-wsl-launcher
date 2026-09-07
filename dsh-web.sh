#!/usr/bin/env bash
# ============================================================================
# dsh-web.sh — start DeepSeek Harness Web (dsh web) inside WSL and wait until
#              it answers, then exit 0.  Safe to double-run: if the server is
#              already up it returns immediately.
#
# Usage:  dsh-web.sh [URL]
#   URL   default: http://127.0.0.1:3080
#
# Notes:
#   * Desktop-spawned shells often miss ~/.npm-global/bin, ~/.local/bin and
#     ~/go/bin in PATH.  We prepend them *before* starting dsh, so the web
#     process itself inherits a complete PATH (this also keeps plugins such as
#     dsh-mnemon able to find the mnemon CLI).
#   * dsh web never auto-opens a browser (it only prints the URL line), and it
#     accepts no flags besides --host/--port/--trusted-host, so we launch it
#     detached with no extra flags and let the Windows side open the browser.
#   * CRITICAL: a plain `nohup ... &` child is killed when the launching
#     wsl.exe session closes (verified empirically, even with systemd=true).
#     The process must fully detach: `setsid` + stdin </dev/null.
#   * The log lives at ~/.dsh/logs/dsh-web.log (persistent across WSL VM
#     restarts; /tmp would be wiped when the VM shuts down).
# ============================================================================
set -u

URL="${1:-http://127.0.0.1:3080}"

# ---- 1. sane environment ---------------------------------------------------
export HOME="${HOME:-$(getent passwd "$(id -un)" | cut -d: -f6)}"
cd "$HOME" || exit 9

for _d in "$HOME/.npm-global/bin" "$HOME/.local/bin" "$HOME/go/bin"; do
  case ":$PATH:" in
    *":$_d:"*) ;;
    *) PATH="$_d:$PATH" ;;
  esac
done
export PATH

DASH="$(command -v dsh || true)"
[ -n "$DASH" ] || DASH="$HOME/.npm-global/bin/dsh"
if [ ! -x "$DASH" ]; then
  echo "error: dsh executable not found (tried: $DASH)" >&2
  echo "       install it first, or put the correct bin dir on PATH" >&2
  exit 2
fi

probe() {
  if command -v curl >/dev/null 2>&1; then
    curl -fsS --max-time 2 "$URL" >/dev/null 2>&1
  else
    local port
    port="${URL##*:}"
    port="${port%%/*}"
    timeout 2 bash -c "exec 3<>/dev/tcp/127.0.0.1/${port:-3080}" 2>/dev/null
  fi
}

# ---- 2. already running? ---------------------------------------------------
if probe; then
  echo "dsh web is already running at $URL"
  exit 0
fi

# ---- 3. launch (fully detached) --------------------------------------------
LOG="${DSH_WEB_LOG:-$HOME/.dsh/logs/dsh-web.log}"
mkdir -p "$(dirname "$LOG")"
: >"$LOG"
echo "starting: setsid $DASH web   (log: $LOG)"
setsid "$DASH" web >>"$LOG" 2>&1 </dev/null &
LAUNCHER_PID=$!

# ---- 4. wait until it answers (up to ~90 s) --------------------------------
for i in $(seq 1 90); do
  if probe; then
    echo "dsh web is ready at $URL (waited ${i}s)"
    exit 0
  fi
  # Give up early only if OUR process died AND no other 'dsh web' is booting.
  if [ "$i" -ge 4 ] \
     && ! kill -0 "$LAUNCHER_PID" 2>/dev/null \
     && ! pgrep -f 'dsh web' >/dev/null 2>&1; then
    echo "error: dsh web exited during startup; last log lines:" >&2
    tail -n 25 "$LOG" >&2 || true
    exit 3
  fi
  sleep 1
done

echo "error: timed out waiting for $URL; see $LOG" >&2
tail -n 25 "$LOG" >&2 || true
exit 4
