#!/bin/sh
# RGL wrapper for stock ASUSWRT. Configuration is trusted local shell text.
set -eu
base=/jffs/rgl-ps3netsrv
pidfile=/tmp/rgl-ps3netsrv.pid
log=/tmp/rgl-ps3netsrv.log
fail() { printf '%s\n' "$*" >&2; exit 1; }
[ -r "$base/settings.conf" ] || fail "Missing settings.conf"
. "$base/settings.conf"
case "${DATA_ROOT:-}" in /tmp/mnt/*) ;; *) fail "Invalid DATA_ROOT";; esac
case "$DATA_ROOT" in *[!A-Za-z0-9_./-]*|*..*) fail "Use a simple mount path without spaces";; esac
[ "${PORT:-}" = 38008 ] || fail "PORT must be 38008"
printf '%s\n' "${PS3_IP:-}" | awk -F. 'NF!=4 {exit 1} {for(i=1;i<=4;i++) if($i !~ /^[0-9]+$/ || $i>255 || length($i)>3) exit 1}' || fail "Invalid PS3_IP"
[ -n "${PS3_IP:-}" ] || fail "PS3_IP missing"
managed_pid() {
    [ -s "$pidfile" ] || return 1
    pid=$(cat "$pidfile")
    case "$pid" in *[!0-9]*|'') return 1;; esac
    [ "$pid" -gt 1 ] || return 1
    [ -r "/proc/$pid/cmdline" ] || return 1
    [ "$(readlink "/proc/$pid/exe" 2>/dev/null)" = "$base/ps3netsrv" ] || return 1
    args=$(tr '\000' ' ' < "/proc/$pid/cmdline")
    [ "$args" = "$base/ps3netsrv $DATA_ROOT $PORT $PS3_IP " ] || return 1
    kill -0 "$pid" 2>/dev/null
}
listener() { netstat -ln | grep ":$PORT "; }
case "${1:-start}" in
  status)
    managed_pid || fail "Managed PS3NETSRV process not running"
    listener || fail "Managed PID exists but listener is missing"
    ;;
  stop)
    managed_pid || fail "No matching managed process; nothing stopped"
    kill "$pid"
    n=0
    while kill -0 "$pid" 2>/dev/null && [ "$n" -lt 5 ]; do
      sleep 1
      n=$((n+1))
    done
    kill -0 "$pid" 2>/dev/null && fail "Process still present; inspect manually"
    rm -f "$pidfile"
    printf '%s\n' "PS3NETSRV stopped"
    ;;
  start)
    grep -F " $DATA_ROOT " /proc/mounts >/dev/null || fail "USB volume not mounted: $DATA_ROOT"
    [ -d "$DATA_ROOT/PS3ISO" ] || fail "Missing PS3ISO folder"
    [ -x "$base/ps3netsrv" ] || fail "Missing executable"
    if managed_pid; then
      listener || fail "Managed process exists without listener"
      printf '%s\n' "PS3NETSRV already running"
      exit 0
    fi
    if listener >/dev/null; then fail "Port $PORT already occupied; no process killed"; fi
    "$base/ps3netsrv" "$DATA_ROOT" "$PORT" "$PS3_IP" </dev/null >"$log" 2>&1 &
    pid=$!
    printf '%s\n' "$pid" > "$pidfile"
    sleep 1
    managed_pid || fail "Server did not start; inspect $log"
    listener || fail "Listener not detected; inspect $log"
    ;;
  *) fail "Usage: $0 start|status|stop";;
esac
