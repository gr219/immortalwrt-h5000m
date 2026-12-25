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
argon=https://github.com/jerrykuku/luci-theme-argon/releases/download/$ARGON_TAG
bash "$root/scripts/fetch.sh" "$argon/$ARGON_THEME_FILE" "$ARGON_THEME_SHA256" "$ARGON_THEME_FILE" &
p4=$!
bash "$root/scripts/fetch.sh" "$argon/$ARGON_VI_FILE" "$ARGON_VI_SHA256" "$ARGON_VI_FILE" &
p5=$!
fan=https://github.com/FAN789/luci-app-h5000m-fancontrol/releases/download/$FANCONTROL_TAG
bash "$root/scripts/fetch.sh" "$fan/$FANCONTROL_FILE" "$FANCONTROL_SHA256" "$FANCONTROL_FILE" &
p6=$!
wait $p1; wait $p2; wait $p3; wait $p4; wait $p5; wait $p6

mkdir -p ib && tar --zstd -xf ib.tar.zst -C ib --strip-components=1
unzip -qo passwall2.zip -d ib/packages
cp "$PASSWALL2_LUCI_FILE" "$ARGON_THEME_FILE" "$ARGON_VI_FILE" "$FANCONTROL_FILE" "$qmodem"/*.apk ib/packages/

cd ib
packages=$(sed 's/#.*//' "$root/config/packages.txt" | xargs)
# The feed has an older Argon translation under a higher version number, so ask for ours by version.
# Use "~", not "=": ImageBuilder would apply a "=" version to every package after this one.
packages=${packages/luci-i18n-argon-config-vi/luci-i18n-argon-config-vi~${ARGON_TAG#v}}
make image PROFILE="$PROFILE" PACKAGES="$packages" FILES="$root/files" BIN_DIR="$out"
ls -l "$out"
