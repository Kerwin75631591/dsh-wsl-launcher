#!/usr/bin/env bash
# ============================================================================
# stop-dsh-web.sh — 彻底停止由 dsh-wsl-launcher（或任何方式）启动的 dsh web，
#                  以及可能自动拉起它的 dsh-doctor 守护进程，然后等待
#                  127.0.0.1:3080 释放。
#
# Usage:  stop-dsh-web.sh [URL]
#   URL   default: http://127.0.0.1:3080
#
# Notes:
#   * [x] 方括号写法防止 pkill -f 匹配到本脚本自身的命令行。
#   * 先杀 dsh web，再杀 doctor supervisor（避免它在竞态中把 web 拉起），
#     最后补一刀确保没有残留，然后轮询确认端口已释放。
# ============================================================================
set -u

URL="${1:-http://127.0.0.1:3080}"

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

if probe; then
  echo "stopping dsh web at $URL ..."
else
  echo "dsh web is not answering at $URL — still cleaning up stray processes."
fi

pkill -f "[n]pm-global/bin/dsh web" 2>/dev/null && echo "killed: dsh web process" || echo "(no dsh web process)"
pkill -f "[d]sh-doctor/lib/cli.mjs supervisor" 2>/dev/null && echo "killed: dsh-doctor supervisor" || echo "(no doctor supervisor)"

sleep 1
# 若 doctor 在竞态中已把 web 拉起，补一刀；随后它自己也被杀了，不会再拉起。
pkill -f "[n]pm-global/bin/dsh web" 2>/dev/null && echo "killed: dsh web (relaunched by doctor during shutdown)" || true

for i in $(seq 1 15); do
  if ! probe; then
    echo "done: $URL is no longer answering (${i}s)"
    exit 0
  fi
  sleep 1
done

echo "warning: $URL still answers after 15s; check manually: pgrep -af 'dsh web'" >&2
exit 1
