# Bếp Vỉa Hè

Game nấu ăn co-op món Việt, 1–4 người chơi trên cùng một máy. Godot 4.8, GDScript.
10 màn, 14 món với 33 phiên bản từ đơn giản đến đầy đủ. Tiếng Việt và tiếng Anh.

*Sidewalk Kitchen: a couch co-op game about cooking Vietnamese street food, for 1–4 players. Vietnamese and English.*

## Hình ảnh

![Màn Sài Gòn: chợ Bến Thành về đêm](docs/screenshots/sai_gon.jpg)

| | |
|---|---|
| ![Màn Hà Nội](docs/screenshots/ha_noi.jpg)<br>Phố cổ Hà Nội | ![Màn Huế](docs/screenshots/hue.jpg)<br>Cố đô Huế |
| ![Màn Đà Nẵng](docs/screenshots/da_nang.jpg)<br>Biển Đà Nẵng | ![Màn Hội An](docs/screenshots/hoi_an.jpg)<br>Bến sông Hội An |
| ![Chọn quán](docs/screenshots/chon_quan.jpg)<br>Chọn quán | ![Phiếu gọi món](docs/screenshots/phieu_goi_mon.jpg)<br>Phiếu gọi món |

33 phiên bản món, từ đơn giản đến đầy đủ:

![Bảng 33 phiên bản món](docs/screenshots/33_mon.jpg)

Bản tiếng Anh:

![The dish guide in English](docs/screenshots/english_dishes.jpg)

## Chơi

| | Bàn phím | Tay cầm PS5 / Xbox |
|---|---|---|
| Di chuyển | WASD hoặc phím mũi tên | Cần trái |
| Lấy / đặt | J hoặc Space | X / A |
| Thái, rửa | K hoặc E | Vuông / X |
| Lướt | L hoặc Shift | Tròn / B |
| Tạm dừng | Esc | Options / Menu |

Bàn phím là một người chơi; mỗi tay cầm thêm một người. Vào sảnh thì mỗi người bấm nút Lấy để vào.
Màn sau mở khi màn trước được 1 sao; muốn mở hết thì bật trong Cài đặt.

## Phát triển

```sh
godot --headless --import            # lần đầu sau khi clone
godot --path .                       # chạy game
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
mkdir -p build/windows && godot --headless --export-release "Windows Desktop" build/windows/BepViaHe.exe
tools/shot.sh out.png pho_sang 20 4  # chụp ảnh màn chơi, bot tự chơi
```

Kế hoạch: `docs/PLAN.md`. Hợp đồng API: `docs/CONTRACT.md`. Việc còn lại: `TODO.md`. Nguồn asset: `CREDITS.md`.
