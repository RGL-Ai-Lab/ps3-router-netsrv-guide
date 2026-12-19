#!/bin/sh
# Download the original upstream package, verify exact bytes, extract only binary.
set -eu
cd "$(dirname "$0")/.."
umask 077
mkdir -p downloads
tmp=$(mktemp -d downloads/.fetch.XXXXXX)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
check() {
    expected=$1
    target=$2
    if command -v sha256sum >/dev/null 2>&1; then
        actual=$(sha256sum "$target" | awk '{print $1}')
    else
        actual=$(shasum -a 256 "$target" | awk '{print $1}')
    fi
    [ "$actual" = "$expected" ] || { echo "SHA-256 mismatch: $target" >&2; exit 1; }
}
url=https://github.com/jhonathanc/ps3netsrv/releases/download/20250803/ps3netsrv_aarch64_generic.zip
zipsha=3870f825052287f6df81c9f4ceed5d7298534efdf93b9053f88494f68f303d8e
ipksha=ac047ad2024ae1caa4a4e72ea3d552e3720100a63cd1918a4e7b251e70926af4
binsha=c4ccf1ec57b40bea1e919590e613f87f396dc7c031cb48ad7226e05230f2f935
curl --fail --location --silent --show-error --max-time 120 "$url" -o "$tmp/ps3.zip"
check "$zipsha" "$tmp/ps3.zip"
(
    cd "$tmp"
    unzip -q ps3.zip ps3netsrv_20250803-1_aarch64_generic.ipk
    check "$ipksha" ps3netsrv_20250803-1_aarch64_generic.ipk
    # macOS bsdtar understands this archive; GNU tar may need ar.
    if ! tar -xf ps3netsrv_20250803-1_aarch64_generic.ipk 2>/dev/null; then
        ar x ps3netsrv_20250803-1_aarch64_generic.ipk
    fi
    tar -xzf data.tar.gz ./usr/bin/ps3netsrv
    check "$binsha" usr/bin/ps3netsrv
)
if [ -e downloads/ps3netsrv ]; then
    check "$binsha" downloads/ps3netsrv
else
    cp "$tmp/usr/bin/ps3netsrv" downloads/ps3netsrv
fi
chmod 700 downloads/ps3netsrv
printf '%s\n' "Verified ARM64 executable: downloads/ps3netsrv" "SHA-256: $binsha"
