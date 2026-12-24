#!/usr/bin/env bash
# Assemble the firmware with the official ImageBuilder.
# Usage: build-image.sh <qmodem-apk-dir> <output-dir>
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
source "$root/config/versions.env"
qmodem=$(cd "$1" && pwd)
mkdir -p "$2"; out=$(cd "$2" && pwd)
work=${WORK_DIR:-$root/work}; mkdir -p "$work"; cd "$work"

base=https://downloads.immortalwrt.org/releases/$IMMORTALWRT_VERSION/targets/$TARGET
pw=https://github.com/Openwrt-Passwall/openwrt-passwall2/releases/download/$PASSWALL2_TAG
bash "$root/scripts/fetch.sh" "$base/$IB_FILE" "$IB_SHA256" ib.tar.zst &
p1=$!
bash "$root/scripts/fetch.sh" "$pw/packages_apk_$ARCH.zip" "$PASSWALL2_BUNDLE_SHA256" passwall2.zip &
p2=$!
bash "$root/scripts/fetch.sh" "$pw/$PASSWALL2_LUCI_FILE" "$PASSWALL2_LUCI_SHA256" "$PASSWALL2_LUCI_FILE" &
p3=$!
wait $p1; wait $p2; wait $p3

mkdir -p ib && tar --zstd -xf ib.tar.zst -C ib --strip-components=1
unzip -qo passwall2.zip -d ib/packages
cp "$PASSWALL2_LUCI_FILE" "$qmodem"/*.apk ib/packages/

cd ib
packages=$(sed 's/#.*//' "$root/config/packages.txt" | xargs)
make image PROFILE="$PROFILE" PACKAGES="$packages" FILES="$root/files" BIN_DIR="$out"
ls -l "$out"
