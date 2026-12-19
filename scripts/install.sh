#!/bin/sh
# Run on a computer, not on the router.
set -eu
cd "$(dirname "$0")/.."
fail() { printf '%s\n' "$*" >&2; exit 1; }
[ "$#" -eq 1 ] || fail "Usage: sh scripts/install.sh username@router-lan-ip"
host=$1
case "$host" in -*|*[!A-Za-z0-9_.@-]*|*@*@*) fail "Invalid SSH target";; *@*) ;; *) fail "Use username@router-lan-ip";; esac
[ -f downloads/ps3netsrv ] || fail "Run fetch-ps3netsrv.sh first"
[ -f router/settings.conf ] && [ -f router/start.sh ] || fail "Missing router files"
# Local file is trusted, reviewed shell configuration.
. ./router/settings.conf
case "${DATA_ROOT:-}" in /tmp/mnt/*) ;; *) fail "Invalid DATA_ROOT";; esac
case "$DATA_ROOT" in *[!A-Za-z0-9_./-]*|*..*) fail "Invalid mount path";; esac
[ "${PORT:-}" = 38008 ] || fail "Invalid PORT"
printf '%s\n' "${PS3_IP:-}" | awk -F. 'NF!=4 {exit 1} {for(i=1;i<=4;i++) if($i !~ /^[0-9]+$/ || $i>255 || length($i)>3) exit 1}' || fail "Invalid PS3_IP"
expected=c4ccf1ec57b40bea1e919590e613f87f396dc7c031cb48ad7226e05230f2f935
if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum downloads/ps3netsrv | awk '{print $1}')
else
    actual=$(shasum -a 256 downloads/ps3netsrv | awk '{print $1}')
fi
[ "$actual" = "$expected" ] || fail "Binary checksum mismatch"
remote() { ssh -o StrictHostKeyChecking=yes -o ConnectTimeout=8 "$host" "$@"; }
# Verify the host key independently and log in with plain ssh before using this script.
remote 'test "$(uname -m)" = aarch64 && grep -q " /jffs " /proc/mounts && test -w /jffs' || fail "Router architecture/JFFS preflight failed"
remote "grep -F ' $DATA_ROOT ' /proc/mounts >/dev/null && test -d '$DATA_ROOT/PS3ISO'" || fail "USB volume or PS3ISO not present"
remote 'mkdir -p /jffs/rgl-ps3netsrv && chmod 700 /jffs/rgl-ps3netsrv'
# Only create missing files or accept exact existing files; no destructive overwrite.
put() {
    src=$1
    dst=$2
    remote "set -e; umask 077; p=/jffs/rgl-ps3netsrv/$dst; if [ -e \"\$p\" ]; then cmp -s \"\$p\" - || { echo \"Existing file differs: \$p\" >&2; exit 1; }; else t=\$(mktemp /jffs/rgl-ps3netsrv/.upload.XXXXXX); trap 'rm -f \"\$t\"' EXIT; cat >\"\$t\"; chmod 700 \"\$t\"; mv \"\$t\" \"\$p\"; fi" < "$src"
}
put downloads/ps3netsrv ps3netsrv
put router/settings.conf settings.conf
put router/start.sh start.sh
remote '/bin/sh /jffs/rgl-ps3netsrv/start.sh start'
printf '%s\n' "Install complete. Configure webMAN NET0 using the guide."
