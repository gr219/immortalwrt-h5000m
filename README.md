# ImmortalWrt for the Hiveton / AirPi H5000M

The official ImmortalWrt 25.12.2 firmware, with its kernel and drivers unchanged, plus:

- **Hardware NAT:** the kernel's flow offload to the MediaTek PPE is on by default.
- **Fibocom FM350-GL over USB:** RNDIS driver, AT serial ports and [QModem](https://github.com/FUjr/QModem) for dialing.
- **XMM dialing** as an alternative to QModem, with a page to switch between them: **Modem → XMM / QModem**.
- **QMI and MBIM drivers** for other modems.
- **[PassWall 2](https://github.com/Openwrt-Passwall/openwrt-passwall2)** with Xray and sing-box (VLESS).
- **FM350-GL web UI** (English/Vietnamese) at `http://<router IP>:8001`, also in LuCI under **Modem → FM350 Web**.
- **[Fan control](https://github.com/FAN789/luci-app-h5000m-fancontrol)** with automatic curves, in LuCI under **System → Fan Control**.
- **[Argon](https://github.com/jerrykuku/luci-theme-argon)** as the default LuCI theme.

## Download and install

1. Download the `*-sysupgrade.bin` file from **Releases** and check it against `SHA256SUMS`.
2. Back up your settings and the flash partitions, `factory` (WiFi calibration data) in particular.
3. On a router already running OpenWrt or ImmortalWrt for the H5000M, open **System → Backup / Flash Firmware** and flash the file.

Keep your settings only when upgrading from 25.12 with the open-source WiFi driver. Coming from another version, or from firmware that uses MediaTek's proprietary driver, flash without keeping settings.

The stock firmware may use a different partition layout. In that case, follow ImmortalWrt's first-time installation steps for the H5000M.

After a clean install the router is at `192.168.1.1`, its WiFi is open and `root` has no password. Set both passwords first.

## Notes

### Modem

- The FM350-GL has a MediaTek chip. Over USB it runs RNDIS, not QMI.
- The FM350-GL over USB dials PDP context 3 with IPv4 by default. QModem 3.3.0 itself uses context 0 with IPv4v6, which got an IP address but passed no data on a Viettel SIM. QModem's authors consider context 3 less stable; you can change both values in QModem.
- Two programs can dial the modem. Only one is active at a time, and QModem is the default:

  | | QModem | XMM |
  |---|---|---|
  | New IP address | **Restart** in **Modem → XMM / QModem**, or **ReDial** in QModem | **Restart** in **Modem → XMM / QModem** or **Network → Interfaces** |
  | Connection drops | Checked about every 15 seconds and dialed again | Not checked; restart the interface yourself |

  Switch in **Modem → XMM / QModem**, or run `wan-mode xmm` or `wan-mode qmodem` over SSH. XMM takes over QModem's PDP context, APN and AT port. If no address arrives, the router goes back to the previous choice. Do not turn on dialing in QModem while XMM is active.
- The FM350 web UI works with either one.
- The FM350 web UI and QModem share one AT port. Avoid sending commands from both at once.
- Ports 8001 and 8765 (AT commands) have no password. Do not open them to the WAN.

### NAT and routing

- The PPE does not accelerate traffic through a USB modem. That traffic can only use software flow offload.
- **Status → Overview → HNAT / PPE** shows whether hardware offload is on and how many connections the PPE is handling. The setting itself is under **Network → Firewall → Flow offloading type**.
- This build does not include `mtk_hnat` from the MediaTek SDK. `luci-app-turboacc-mtk` and `luci-app-eqos-mtk` need that driver and do not work here.
- Traffic through PassWall 2 is handled by the CPU, not the PPE.

### WiFi and fan

- If the `factory` partition is empty, the WiFi driver logs `eeprom load fail, use default bin` and uses its default calibration. WiFi still works.
- The kernel keeps the fan at 50% or more once the CPU reaches about 40 °C, whichever curve you choose.

## Build it yourself

Edit `config/packages.txt` (packages) or `config/versions.env` (versions and checksums) and push to `main`, or run the **Build H5000M firmware** workflow from the **Actions** tab. Every successful build is published as a release.

The workflow builds QModem with the official SDK, applying the patches in `patches/qmodem`, then assembles the firmware with the official ImageBuilder. Before publishing, `scripts/verify-image.sh` unpacks the firmware and checks its contents.

## Sources and licenses

Each component keeps its own license. QModem forbids commercial use. The XMM protocol (`xmm-modem` 0.1.7, GPL-3.0) and its LuCI page are unmodified copies from [modemfeed](https://github.com/koshev-msk/modemfeed) at commit `87f0cca`. The FM350 web UI is based on [luci-app-modemwebui](https://github.com/lonelysix-editor/luci-app-modemwebui) (GPL-3.0); `webuiserver` is a prebuilt binary without source code.
