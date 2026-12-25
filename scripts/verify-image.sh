#!/usr/bin/env bash
# Unpack the finished firmware and check what is really inside it.
# Needs root, squashfs-tools and qemu-user-static. Usage: verify-image.sh <output-dir>
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
source "$root/config/versions.env"
out=$1
fail=0
check() { local name=$1; shift; if "$@" >/dev/null 2>&1; then echo "ok    $name"; else echo "FAIL  $name"; fail=1; fi; }

image=$(ls "$out"/*"$PROFILE"*-sysupgrade.bin)
manifest=$(ls "$out"/*.manifest)
tmp=$(mktemp -d)
tar -xf "$image" -C "$tmp"
dir=$tmp/sysupgrade-$PROFILE
check "image has a kernel" test -s "$dir/kernel"
unsquashfs -q -n -d "$tmp/r" "$dir/root" >/dev/null
r=$tmp/r

for p in $(sed 's/#.*//' "$root/config/packages.txt") qmodem kmod-nft-offload kmod-mt7996e mt7987-2p5g-phy-firmware; do
  check "package $p" grep -qE "^$p[0-9.]* - " "$manifest"
done

vermagic=$(curl -fsSL "https://downloads.immortalwrt.org/releases/$IMMORTALWRT_VERSION/targets/$TARGET/profiles.json" | jq -r .linux_kernel.vermagic)
check "kernel matches the official release" grep -q "^kernel - .*$vermagic" "$manifest"

mod=$(echo "$r"/lib/modules/*)
for m in rndis_host option qmi_wwan cdc_mbim nft_flow_offload nft_tproxy mt7996e; do
  check "module $m.ko" test -s "$mod/$m.ko"
done
# OpenWrt strips module aliases, so look for the vendor/product pair in the device table.
check "option.ko knows FM350-GL (0e8d:7127)" python3 -c 'import sys; sys.exit(bytes.fromhex("8d0e2771") not in open(sys.argv[1], "rb").read())' "$mod/option.ko"
check "QModem profile: FM350-GL over USB uses RNDIS" jq -e '.modem_support.usb["fm350-gl"].modes | index("rndis")' "$r/usr/share/qmodem/modem_support.json"
check "QModem profile: FM350-GL over USB dials PDP 3" jq -e '.modem_support.usb["fm350-gl"].pdp_index == "3"' "$r/usr/share/qmodem/modem_support.json"
check "QModem overview has no author row" bash -c "test -s '$r/www/luci-static/resources/view/qmodem/overview.js' && ! grep -q 'appendChild(copyrightDiv)' '$r/www/luci-static/resources/view/qmodem/overview.js'"
check "Argon theme is the pinned release" grep -qxF "luci-theme-argon - ${ARGON_THEME_FILE:17:-4}" "$manifest"
check "Argon translation is the pinned release" grep -qxF "luci-i18n-argon-config-vi - ${ARGON_VI_FILE:26:-4}" "$manifest"
check "fan control is the pinned release" grep -qxF "luci-app-h5000m-fancontrol - ${FANCONTROL_FILE:27:-4}" "$manifest"
check "fan control starts at boot" test -L "$r/etc/rc.d/S98h5000m-fancontrol"
check "PassWall 2 service" test -x "$r/etc/init.d/passwall2"

cp "$(command -v qemu-aarch64-static)" "$r/usr/bin/"
run() { chroot "$r" /usr/bin/qemu-aarch64-static "$@"; }
check "xray runs" run /usr/bin/xray version
check "sing-box runs" run /usr/bin/sing-box version
mkdir -p "$r/tmp/.uci" "$r/var" 2>/dev/null || true
run /bin/sh /etc/uci-defaults/zz-h5000m || true
check "hardware flow offload enabled on first boot" bash -c "[ \"\$(chroot '$r' /usr/bin/qemu-aarch64-static /sbin/uci get firewall.@defaults[0].flow_offloading_hw)\" = 1 ]"

# Run both theme scripts in boot order here, with uci and touch redirected into the firmware:
# starting ARM child processes from a script needs binfmt support on the host.
for s in 30_luci-theme-argon 30_luci-theme-bootstrap; do
  ( set +eu; uci() { run /sbin/uci "$@"; }; touch() { command touch "$r$1"; }; . "$r/etc/uci-defaults/$s" ) >/dev/null || true
done
check "Argon is the default theme" bash -c "[ \"\$(chroot '$r' /usr/bin/qemu-aarch64-static /sbin/uci get luci.main.mediaurlbase)\" = /luci-static/argon ]"

check "HNAT panel is on the overview page" test -s "$r/www/luci-static/resources/view/status/include/31_hnat.js"
check "HNAT panel may run its helper" jq -e '."hnat-status".read.file["/usr/libexec/hnat-status"] == ["exec"]' "$r/usr/share/rpcd/acl.d/hnat-status.json"
check "HNAT helper prints valid JSON" bash -c "chroot '$r' /usr/bin/qemu-aarch64-static /bin/sh /usr/libexec/hnat-status | jq -e 'has(\"hardware\") and has(\"accelerated\")'"

# XMM dialling and the page that switches between XMM and QModem.
check "XMM protocol, its LuCI helper and wan-mode are executable" test -x "$r/lib/netifd/proto/xmm.sh" -a -x "$r/usr/libexec/rpcd/luci.proto.xmm" -a -x "$r/usr/sbin/wan-mode"
for f in /lib/netifd/proto/xmm.sh /usr/libexec/rpcd/luci.proto.xmm /usr/sbin/wan-mode; do
  check "$f parses" chroot "$r" /usr/bin/qemu-aarch64-static /bin/sh -n "$f"
done
check "XMM modem scripts" test -s "$r/etc/gcom/xmm-connect.gcom" -a -s "$r/etc/gcom/xmm-config.gcom" -a -s "$r/etc/gcom/xmm-disconnect.gcom" -a -s "$r/etc/gcom/probeport.gcom"
check "XMM is known to LuCI" test -s "$r/www/luci-static/resources/protocol/xmm.js"
check "switch page sits under Modem" jq -e '.["admin/modem/wan-mode"].action.path == "wan-mode"' "$r/usr/share/luci/menu.d/wan-mode.json"
check "switch page exists" test -s "$r/www/luci-static/resources/view/wan-mode.js"
check "switch page may run its helper" jq -e '."wan-mode" | (.read.file | has("/usr/sbin/wan-mode status")) and (.write.file | has("/usr/sbin/wan-mode start xmm") and has("/usr/sbin/wan-mode start qmodem") and has("/usr/sbin/wan-mode start restart"))' "$r/usr/share/rpcd/acl.d/wan-mode.json"

# FM350 web UI: files, autostart, menu entry, then a real request to port 8001.
check "web UI starts at boot" test -L "$r/etc/rc.d/S99modemwebui"
check "web UI menu sits under Modem" jq -e '.["admin/modem/fm350web"]' "$r/usr/share/luci/menu.d/fm350-web.json"
check "QModem provides the Modem menu" jq -e '.["admin/modem"]' "$r/usr/share/luci/menu.d/luci-app-qmodem-next.json"
check "web UI uses our sendat" bash -c "test -x '$r/usr/libexec/fm350-web/sendat' && grep -q '^PATH=/usr/libexec/fm350-web:' '$r/usr/bin/fm350-web'"
check "web UI tools" test -x "$r/usr/bin/sendat" -a -x "$r/usr/bin/tom_modem"
mkdir -p "$r/tmp/sysinfo"; echo hiveton,h5000m > "$r/tmp/sysinfo/board_name"  # webuiserver exits on other boards
mount --bind /dev "$r/dev"; mount -t proc proc "$r/proc"
trap 'umount "$r/dev" "$r/proc" 2>/dev/null || true' EXIT
check "dnsmasq has nftset" bash -c "chroot '$r' /usr/bin/qemu-aarch64-static /usr/sbin/dnsmasq --version | grep -qE '(^| )nftset( |$)'"
chroot "$r" /usr/bin/qemu-aarch64-static /bin/sh -c 'cd /www/webui/webui000 && exec /usr/bin/qemu-aarch64-static /usr/bin/webuiserver' >"$tmp/web.log" 2>&1 &
web=$!
page=
for _ in $(seq 40); do page=$(curl -fs --max-time 2 http://127.0.0.1:8001/ || true); [ -n "$page" ] && break; sleep 1; done
check "web UI answers on port 8001" grep -q 'umi\.' <<<"$page"
kill $web 2>/dev/null || true; wait $web 2>/dev/null || true
echo "--- web UI log"; head -30 "$tmp/web.log"
umount "$r/dev" "$r/proc"

echo "image size: $(du -h "$image" | cut -f1)"
rm -rf "$tmp"
exit $fail
