# ImmortalWrt cho Hiveton / AirPi H5000M

Firmware ImmortalWrt 25.12.2 chính thức (kernel và driver giữ nguyên), thêm:

- **NAT phần cứng:** bật sẵn flow offload của kernel xuống bộ PPE của MediaTek.
- **Fibocom FM350-GL qua USB:** driver RNDIS, cổng serial AT và [QModem](https://github.com/FUjr/QModem) để quay số.
- **Driver QMI và MBIM** cho các modem khác.
- **[PassWall 2](https://github.com/Openwrt-Passwall/openwrt-passwall2)** kèm Xray và sing-box (VLESS).
- **Web quản lý FM350-GL** (Anh/Việt) ở `http://<IP router>:8001`, menu LuCI **Modem → FM350 Web**.

## Tải và cài

1. Tải file `*-sysupgrade.bin` trong mục **Releases** và so với `SHA256SUMS`.
2. Sao lưu cấu hình và các phân vùng, đặc biệt là `factory` (dữ liệu hiệu chỉnh WiFi).
3. Router đang chạy OpenWrt/ImmortalWrt 25.12 cho H5000M: vào **System → Backup / Flash Firmware**, nạp file.

Nếu router đang chạy firmware gốc hoặc bản dùng driver đóng của MTK, bố cục phân vùng có thể khác. Hãy làm theo hướng dẫn cài lần đầu của ImmortalWrt cho H5000M và không giữ lại cấu hình cũ.

## Lưu ý

- FM350-GL dùng chip MediaTek, ở chế độ USB chạy RNDIS, không chạy QMI.
- PPE không tăng tốc phần cứng cho modem USB. Khi FM350-GL nằm trong vùng firewall WAN, router chuyển toàn bộ sang flow offload bằng phần mềm, kể cả WAN dây.
- Bản này không có `mtk_hnat` của MTK SDK.
- Lưu lượng đi qua PassWall 2 do CPU xử lý, không đi qua PPE.
- Cổng 8001 và 8765 (lệnh AT) không có mật khẩu. Đừng mở hai cổng này ra WAN.
- Web FM350 và QModem dùng chung cổng AT. Tránh gửi lệnh từ cả hai cùng lúc.

## Tự build

Sửa `config/packages.txt` (gói) hoặc `config/versions.env` (phiên bản và checksum) rồi push, hoặc chạy workflow **Build H5000M firmware** trong tab **Actions**.

QModem được biên dịch bằng SDK chính thức, sau đó ImageBuilder chính thức ráp firmware. `scripts/verify-image.sh` mở firmware ra kiểm tra trước khi phát hành.

## Nguồn và giấy phép

Mỗi thành phần giữ giấy phép riêng. QModem cấm dùng cho mục đích thương mại. Web FM350 dựa trên [luci-app-modemwebui](https://github.com/lonelysix-editor/luci-app-modemwebui) (GPL-3.0); `webuiserver` là file nhị phân có sẵn, không có mã nguồn.
