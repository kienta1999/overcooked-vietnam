# Bếp Vỉa Hè

Game nấu ăn co-op món Việt, 1–4 người chơi trên cùng một máy. Godot 4.8, GDScript.
11 màn (màn cuối là trùm), 14 món với 33 phiên bản từ đơn giản đến đầy đủ, 8 đầu bếp để chọn. Tiếng Việt, Anh, Trung, Nhật, Hàn, Thái.
Hà Nội có tàu chạy giữa bếp, Hội An có thuyền chở đồ qua sông, Sài Gòn có xe máy cắt ngang. Bỏ quên đồ trên bếp thì cháy bếp, phải lấy bình đi dập.
Màn cuối gặp Chằn Tinh: cho nó ăn đủ món trước khi hết giờ là thắng, vừa nấu vừa né nắm đấm và lửa.

*Sidewalk Kitchen: a couch co-op game about cooking Vietnamese street food, for 1–4 players. In Vietnamese, English, Chinese, Japanese, Korean and Thai.*

## Video

[![Bot tự chơi, bấm để xem video có tiếng](docs/video/bot_choi.gif)](docs/video/bot_choi.mp4)

4 bot tự chơi ở Hà Nội, Hội An, Chợ đêm và Sài Gòn. Bấm vào hình để xem [video 80 giây, 1080p, có tiếng](docs/video/bot_choi.mp4).
*Four bots playing. Click for the full video with sound.*

## Hình ảnh

![Màn Sài Gòn: chợ Bến Thành về đêm](docs/screenshots/sai_gon.jpg)

### Khu phố (màn 1–5)

| | |
|---|---|
| ![1. Quán phở sáng](docs/screenshots/pho_sang.jpg)<br>1. Quán phở sáng | ![2. Xe bánh mì](docs/screenshots/xe_banh_mi.jpg)<br>2. Xe bánh mì |
| ![3. Chợ đêm](docs/screenshots/cho_dem.jpg)<br>3. Chợ đêm | ![4. Phố đèn lồng](docs/screenshots/pho_den_long.jpg)<br>4. Phố đèn lồng |
| ![5. Mùa mưa](docs/screenshots/mua_mua.jpg)<br>5. Mùa mưa |  |

### Xuyên Việt (màn 6–10)

| | |
|---|---|
| ![6. Phố cổ Hà Nội](docs/screenshots/ha_noi.jpg)<br>6. Phố cổ Hà Nội | ![7. Cố đô Huế](docs/screenshots/hue.jpg)<br>7. Cố đô Huế |
| ![8. Biển Đà Nẵng](docs/screenshots/da_nang.jpg)<br>8. Biển Đà Nẵng | ![9. Bến sông Hội An](docs/screenshots/hoi_an.jpg)<br>9. Bến sông Hội An |
| ![10. Hẻm Sài Gòn](docs/screenshots/sai_gon.jpg)<br>10. Hẻm Sài Gòn |  |

### Màn trùm: Chằn Tinh đòi ăn (màn 11)

![Chằn Tinh đập tay, ba đầu bếp né không kịp](docs/screenshots/chan_tinh.jpg)

| | |
|---|---|
| ![Vòng đỏ báo chỗ nắm đấm sắp giáng](docs/screenshots/chan_tinh_dam.jpg)<br>Thấy vòng đỏ là chạy | ![Chằn Tinh phun lửa vào bếp](docs/screenshots/chan_tinh_lua.jpg)<br>Phun lửa vào bếp |

### Vật cản

| | |
|---|---|
| ![Bị tàu tông ở Hà Nội](docs/screenshots/tau_ha_noi.jpg)<br>Hà Nội: không né kịp tàu | ![Bị xe máy tông lúc mất điện](docs/screenshots/xe_may_sai_gon.jpg)<br>Sài Gòn: xe máy, lại còn mất điện |

### Cháy bếp

| | |
|---|---|
| ![Bánh mì bỏ quên trên lò, lửa lan sang bên](docs/screenshots/chay_bep.jpg)<br>Bỏ quên trên lò: bếp cháy, lửa lan sang bên | ![Cầm bình xịt dập lửa](docs/screenshots/dap_lua.jpg)<br>Lấy bình xịt, giữ nút để dập |

### Màn hình khác

| | |
|---|---|
| ![Màn hình chính](docs/screenshots/man_hinh_chinh.jpg)<br>Màn hình chính | ![Sảnh chờ](docs/screenshots/sanh_cho.jpg)<br>Sảnh chờ |
| ![Chọn quán](docs/screenshots/chon_quan.jpg)<br>Chọn quán | ![Phiếu gọi món](docs/screenshots/phieu_goi_mon.jpg)<br>Phiếu gọi món |

33 phiên bản món, từ đơn giản đến đầy đủ:

![Bảng 33 phiên bản món](docs/screenshots/33_mon.jpg)

Sáu ngôn ngữ (*six languages*):

![Màn hình chính bằng sáu thứ tiếng](docs/screenshots/sau_ngon_ngu.jpg)

Bản tiếng Anh:

![The dish guide in English](docs/screenshots/english_dishes.jpg)

## Chơi

| | Bàn phím | Tay cầm PS5 / Xbox |
|---|---|---|
| Di chuyển | WASD hoặc phím mũi tên | Cần trái |
| Lấy / đặt | J hoặc Space | X / A |
| Thái, rửa | K hoặc E | Vuông / X |
| Ném nguyên liệu | Giữ K hoặc E để ngắm, thả ra để ném | Giữ Vuông / X, thả ra |
| Xịt lửa (đang cầm bình) | Giữ K hoặc E | Giữ Vuông / X |
| Lướt | L hoặc Shift | Tròn / B |
| Đổi đầu bếp (chơi một mình với 2 đầu bếp) | Q hoặc Tab | L1 / R1 (LB / RB) |
| Tạm dừng | Esc | Options / Menu |

Bàn phím là một người chơi; mỗi tay cầm thêm một người. Vào sảnh thì mỗi người bấm nút Lấy để vào, trái / phải để chọn đầu bếp.
Chơi một mình thì bấm lên / xuống ở sảnh để chọn 1 hay 2 đầu bếp. Đổi người giữa chừng thì người kia vẫn làm nốt việc đang làm, và rảnh tay thì tự bắt đồ bạn ném sang.
Giao đơn lần lượt từ trái sang (đơn có cờ sao) thì tiền tip tăng dần x2, x3, x4. Giao lệch thứ tự hoặc để đơn hết giờ thì tính lại từ đầu.
Chỉ ném được nguyên liệu. Bạn đang rảnh tay thì tự bắt; ném trúng thớt, nồi, quầy thì vào luôn; trượt thì rơi xuống sàn, nhặt lại được. Rơi xuống sông là mất.
Từ màn 2, đồ cháy khét để thêm 5 giây là bếp bốc lửa và lửa lan dần sang bên. Bình chữa cháy để trên giá sọc đỏ trắng, xịt không bao giờ hết. Dập xong cất bình về giá để rảnh tay.
Màn trùm: cho Chằn Tinh ăn đủ món là thắng, càng no sớm càng nhiều sao. Nó đập tay (vòng đỏ báo trước), phun lửa, gọi tàu và xe máy, làm mất điện, làm sàn trơn; để đơn hết giờ là nó nổi giận.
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
