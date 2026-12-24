#!/usr/bin/env bash
# Build the QModem userland packages with the official SDK.
# Usage: build-qmodem.sh <output-dir>
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
source "$root/config/versions.env"
mkdir -p "$1"; out=$(cd "$1" && pwd)
work=${WORK_DIR:-$root/work}; mkdir -p "$work"; cd "$work"

base=https://downloads.immortalwrt.org/releases/$IMMORTALWRT_VERSION/targets/$TARGET
bash "$root/scripts/fetch.sh" "$base/$SDK_FILE" "$SDK_SHA256" sdk.tar.zst
mkdir -p sdk && tar --zstd -xf sdk.tar.zst -C sdk --strip-components=1
git clone -q --branch "$QMODEM_REF" https://github.com/FUjr/QModem.git qmodem

cd sdk
echo "src-link qmodem $work/qmodem" >> feeds.conf.default
./scripts/feeds update base packages luci qmodem
./scripts/feeds install -p qmodem luci-app-qmodem-next

cat > .config <<'C'
# CONFIG_ALL is not set
# CONFIG_ALL_KMODS is not set
# CONFIG_ALL_NONSHARED is not set
# CONFIG_SIGNED_PACKAGES is not set
CONFIG_PACKAGE_luci-app-qmodem-next=m
CONFIG_PACKAGE_qmodem=m
CONFIG_PACKAGE_qmodem_INCLUDE_generic-qmi-wwan=y
CONFIG_PACKAGE_qmodem_USE_TOM_CUSTOMIZED_QUECTEL_CM=y
CONFIG_PACKAGE_tom_modem_ENABLE_UBUS_DAEMON=y
C
make defconfig
grep -Fx 'CONFIG_PACKAGE_qmodem_INCLUDE_generic-qmi-wwan=y' .config
make package/feeds/qmodem/luci-app-qmodem-next/compile -j"$(nproc)" ||
  make package/feeds/qmodem/luci-app-qmodem-next/compile -j1 V=s

# Kernel modules must come from the official repository, never from here.
find bin -path '*/qmodem/*.apk' ! -name 'kmod-*' -exec cp -v {} "$out/" \;
ls "$out"/luci-app-qmodem-next-*.apk "$out"/qmodem-[0-9]*.apk
