# Kế hoạch game Bếp Vỉa Hè

Game nấu ăn co-op 1–4 người, món Việt, chơi bằng tay cầm PS5, chạy 60 fps. Phát hành trên Windows và Steam trước, macOS sau. Tài liệu này là đặc tả để Claude Sonnet code theo từng mốc ở mục 10.

Các con số ở mục 3, 4, 6 và 7 là giá trị khởi điểm. Đặt chúng trong thư mục `data/`, không viết cứng trong code, để chỉnh sau khi chơi thử.

## 1. Mục tiêu và giới hạn

- **Nền tảng:** Windows 10/11 64-bit, rồi Steam, rồi macOS. Console PS5 để sau cùng (mục 13).
- **Engine:** Godot 4.8 stable, khoá đúng phiên bản này cho cả dự án. Ngôn ngữ GDScript, khai báo kiểu cho mọi biến và hàm.
- **Người chơi:** 1–4 người trên cùng một máy. Tay cầm chính là DualSense qua USB hoặc Bluetooth. Tay cầm Xbox cũng phải chạy được. Bàn phím dùng cho 1 người.
- **Góc nhìn:** 3D nhìn từ trên xuống, nghiêng khoảng 55°, camera cố định theo màn.
- **Tốc độ:** 60 fps ổn định ở 1080p với 4 người chơi, theo ngân sách ở mục 8.
- **Đồ hoạ:** stylized, bo tròn, ánh sáng ấm, độ hoàn thiện ngang game co-op nấu ăn thương mại. Mốc M4 quyết định việc này trên một màn trước khi làm các màn còn lại.
- **MVP:** 5 món, 5 màn. Bản này dùng làm demo trên Steam. Bản bán nhắm 20 màn và 8–10 món.
- **Chưa làm trong MVP:** chơi online riêng, ném đồ, đồ rơi xuống sàn, bê nồi đi, xe máy chạy ngang, adaptive trigger.

## 2. Quy tắc bản quyền (bắt buộc)

- Game này là game gốc, cùng thể loại nấu ăn co-op nhưng không sao chép game nào.
- Không dùng tên, nhân vật, logo, hình ảnh, âm thanh, bố cục màn chơi hay giao diện của Overcooked hoặc game thương mại khác. Không tải hay trích xuất asset từ game khác.
- Repo đang tên `overcooked-vietnam` và để public. Đổi tên, ví dụ `bep-via-he`, trước khi giới thiệu game ra ngoài. Tên Overcooked không được có trong code, tên file, trang Steam hay từ khoá quảng bá.
- Chỉ dùng asset tự làm, asset CC0, hoặc asset đã mua có giấy phép thương mại.
- Mỗi asset có một dòng trong `CREDITS.md`: tên file, tác giả, link, giấy phép, ngày tải, có dùng AI tạo hay không. Cột cuối cần cho phần khai báo AI của Steam.

## 3. Vòng chơi chính

1. Đơn hàng hiện ở hàng chờ trên màn hình, mỗi đơn có đồng hồ riêng.
2. Người chơi lấy nguyên liệu, sơ chế (thái, luộc, nướng, pha), ráp món vào tô, đĩa hoặc ly.
3. Mang món ra quầy giao. Đúng món thì cộng tiền và tip, giao càng sớm tip càng cao.
4. Màn kết thúc khi hết giờ. Khoá điều khiển, hiện bảng tổng kết và chấm 0–3 sao.

| Luật | Giá trị |
| --- | --- |
| Đơn vị tiền | k (nghìn đồng), số nguyên |
| Tip | Còn trên 66% thời gian: 30% giá món. Còn trên 33%: 15%. Còn lại: 0. Làm tròn xuống |
| Đơn hết giờ | Trừ 50% giá món, làm tròn xuống. Tổng tiền không xuống dưới 0 |
| Giao món thiếu hoặc không có đơn | Quầy không nhận, món ở lại trên tay, có tiếng báo lỗi. Không trừ tiền |
| Hai đơn cùng món | Trả cho đơn còn ít thời gian nhất |
| Hàng chờ | Tối đa 5 đơn. Đơn đầu ra ở giây thứ 2. Hàng trống thì ra đơn mới sau 1 giây. Hàng đầy thì chờ có chỗ |
| Nhịp ra đơn | Nhịp của màn × hệ số người chơi: 1 người 1,6 · 2 người 1,0 · 3 người 0,8 · 4 người 0,65 |
| Đồng hồ mỗi đơn | Thời gian chờ của món ở mục 6. Chơi 1 người thì nhân 1,3 |
| Chọn món | Ngẫu nhiên theo trọng số của màn, RNG nhận seed. Màn có từ 2 món thì không ra quá 2 đơn giống nhau liên tiếp |

**Mốc sao tính bằng công thức**, nên tự cân theo số người chơi:

- `số_đơn = floor((thời_lượng − 30) / nhịp_ra_đơn)`
- `par = số_đơn × giá trung bình theo trọng số`
- 1 sao = 40% par, 2 sao = 70% par, 3 sao = 110% par, làm tròn tới bội số của 5. Ba sao vượt 100% nên phải kiếm tip.

## 4. Vật phẩm và trạm trong bếp

### Trạng thái vật phẩm

- Nguyên liệu có hai thuộc tính độc lập: `chopped` (đúng/sai) và `heat` (`RAW`, `COOKED`, `BURNT`). Không gộp thành một enum, vì một món có thể vừa thái vừa chín.
- Mỗi nguyên liệu có khoá dạng `id:whole|chopped:raw|cooked|burnt`, ví dụ `thit_bo:chopped:raw`.
- Đồ đựng có ba loại: `bowl` (tô), `plate` (đĩa), `cup` (ly). Mỗi cái giữ danh sách khoá đã bỏ vào và cờ `dirty`.
- Nước dùng, cà phê và gỏi cuốn đã cuốn là thành phần không có trạng thái: `nuoc_pho`, `nuoc_hue`, `ca_phe`, `goi_cuon`.
- **Luật bỏ vào đồ đựng:** chỉ nhận khi danh sách sau khi thêm vẫn là tập con của ít nhất một công thức dùng loại đồ đựng đó. Nhờ vậy không thể ráp ra món vô nghĩa.

### Nút nhặt/đặt

| Đang cầm | Trạm trước mặt | Kết quả |
| --- | --- | --- |
| Tay không | Có vật, hoặc là thùng nguyên liệu, chồng tô | Lấy vật |
| Nguyên liệu | Trống và nhận được | Đặt xuống |
| Nguyên liệu | Có đồ đựng nhận được | Bỏ vào đồ đựng |
| Đồ đựng sạch | Có nguyên liệu hợp lệ, nồi đã chín, nồi nước dùng, bàn cuốn đã cuốn xong | Thêm vào đồ đựng đang cầm |
| Đồ đựng | Trống và nhận được | Đặt xuống |
| Đồ đựng | Quầy giao | Giao món theo luật ở mục 3 |
| Nguyên liệu | Thùng rác | Bỏ đi |
| Đồ đựng sạch | Thùng rác | Đổ hết bên trong, giữ lại đồ đựng |
| Trường hợp khác | Bất kỳ | Không đổi gì, có tiếng báo và rung nhẹ |

### Danh sách trạm

Cột ký hiệu là chữ dùng trong bản đồ màn ở mục 7. Mỗi trạm chiếm một ô 1 × 1 m và giữ tối đa một vật.

| Ký hiệu | Trạm | Nhận | Hoạt động |
| --- | --- | --- | --- |
| T | Mặt bàn | Mọi vật | Đặt tạm |
| C | Thớt | Nguyên liệu thái được, chưa thái | Giữ Vuông 2,5 giây. Buông ra thì giữ tiến độ |
| P | Bếp luộc | Nguyên liệu luộc, còn sống | Tự chạy: chín sau 8 giây, cháy sau 8 giây nữa. Nhấp nháy 4 giây cuối. Nồi gắn cố định |
| G | Lò nướng | Nguyên liệu nướng, còn sống | Tự chạy: chín sau 6 giây, cháy sau 6 giây nữa. Nhấp nháy 3 giây cuối |
| F | Nồi nước phở | Không đặt được | Cầm tô rồi bấm X để thêm `nuoc_pho`. Vô hạn |
| H | Nồi nước bún bò | Không đặt được | Như trên, thêm `nuoc_hue` |
| K | Phin cà phê | Ly sạch chưa có cà phê | Tự nhỏ giọt 10 giây rồi thêm `ca_phe`. Không cháy |
| R | Bàn cuốn | Bốn thành phần của gỏi cuốn | Đủ bốn thì giữ Vuông 3 giây ra `goi_cuon`. Chưa cuốn thì tay không lấy lại món bỏ vào sau cùng |
| B, D, L | Chồng tô, đĩa, ly | Đồ đựng sạch, rỗng, cùng loại | Lấy một cái mỗi lần |
| V | Quầy giao | Món hoàn chỉnh có đơn | Trả tiền |
| U | Chỗ trả bát | Không đặt được | 5 giây sau khi giao thì đồ bẩn hiện ở đây. Lấy từng cái |
| W | Bồn rửa | Đồ đựng bẩn | Giữ Vuông 3 giây. Rửa xong nằm lại ở bồn, lấy dùng luôn được |
| X | Thùng rác | Xem bảng trên | Bỏ đồ |
| Chữ thường | Thùng nguyên liệu | Không đặt được | Lấy vô hạn một loại, ký hiệu ở mục 6 |

- Đồ bẩn chỉ đặt được ở mặt bàn và bồn rửa.
- Mỗi trạm chỉ một người thao tác một lúc. Quay đi hoặc buông Vuông thì dừng.
- Đồ cháy không dùng được, phải lấy ra bỏ thùng rác.
- Màn không bật rửa bát thì chồng tô, đĩa, ly là vô hạn và không có trạm U, W.

## 5. Điều khiển

| Hành động | DualSense | Hằng số Godot | Bàn phím |
| --- | --- | --- | --- |
| Di chuyển | Cần trái hoặc D-pad | `JOY_AXIS_LEFT_X`, `JOY_AXIS_LEFT_Y` | WASD |
| Nhặt, đặt, xác nhận | X | `JOY_BUTTON_A` | J |
| Thao tác (giữ) | Vuông | `JOY_BUTTON_X` | K |
| Lướt nhanh, quay lại | Tròn | `JOY_BUTTON_B` | L |
| Ném (sau MVP) | Tam giác | `JOY_BUTTON_Y` | I |
| Tạm dừng | Options | `JOY_BUTTON_START` | Esc |

### Đọc tay cầm

- Mỗi người chơi có một `PlayerInput` gắn với một `device_id`. Không tạo 4 bộ action trong Input Map.
- Nút bấm bắt trong `_input` theo `event.device`, đưa vào hàng đợi, rồi xử lý ở `_physics_process`. Cách này không mất cú bấm nhanh.
- Cần trái dùng deadzone tròn 0,2, sau đó co giãn lại về 0–1.
- Không nhận dạng tay cầm bằng tên có chữ DualSense. Khi Steam Input bật, [game thấy tay cầm như tay Xbox](https://partner.steamgames.com/doc/features/steam_controller/steam_input_gamepad_emulation_bestpractices). Game phải chạy đúng cả khi Steam Input bật và tắt.
- Hình nút trên màn hình đổi theo tay cầm: PlayStation, Xbox hoặc bàn phím. Không rõ loại thì dùng hình Xbox.
- Có mục cài đặt bật/tắt rung.

### Tham gia và mất kết nối

- Màn hình tham gia: bấm X để vào, Tròn để ra, Options để bắt đầu. Mỗi người một màu áo và một ký hiệu hình khác nhau, để người mù màu vẫn phân biệt được.
- Tay cầm rớt giữa màn thì game tự tạm dừng và hiện “Kết nối lại tay cầm P2”. Tay cầm chưa gán đầu tiên bấm X sẽ nhận chỗ đó.

### Di chuyển

| Thông số | Giá trị |
| --- | --- |
| Thân nhân vật | `CharacterBody3D`, capsule bán kính 0,35 m |
| Tốc độ chạy | 5 m/s |
| Gia tốc và giảm tốc | 40 m/s² |
| Lướt | 12 m/s trong 0,15 giây, hồi 0,6 giây |
| Lướt trúng người khác | Đẩy họ 3 m/s, tắt dần trong 0,2 giây |
| Ô sàn trơn | Gia tốc và giảm tốc còn 20% |
| Chọn trạm | Trạm gần nhất trong 1,2 m và trong góc 60° trước mặt. Trạm được chọn sáng viền |

## 6. Nguyên liệu và công thức (MVP)

Dữ liệu nằm trong `data/items.json` và `data/recipes.json`. Thêm món mới chỉ cần sửa hai file này và thêm model.

| Ký hiệu | id | Tên | Thái | Nhiệt |
| --- | --- | --- | --- | --- |
| a | `banh_pho` | Bánh phở | Không | Luộc |
| b | `thit_bo` | Thịt bò | Có | Không |
| h | `hanh` | Hành | Có | Không |
| n | `bun` | Bún | Không | Luộc |
| g | `gio_heo` | Giò heo | Không | Luộc |
| c | `cha` | Chả | Có | Không |
| m | `banh_mi` | Bánh mì | Không | Nướng |
| p | `pate` | Pate | Không | Không |
| d | `dua_leo` | Dưa leo | Có | Không |
| r | `rau` | Rau thơm | Không | Không |
| t | `banh_trang` | Bánh tráng | Không | Không |
| o | `tom` | Tôm | Không | Luộc |
| s | `sua_dac` | Sữa đặc | Không | Không |
| i | `da` | Đá | Không | Không |

| id món | Đồ đựng | Thành phần | Giá (k) | Chờ (giây) |
| --- | --- | --- | --- | --- |
| `pho_bo` | Tô | Bánh phở luộc, thịt bò thái, hành thái, `nuoc_pho` | 50 | 90 |
| `bun_bo` | Tô | Bún luộc, giò heo luộc, chả thái, `nuoc_hue` | 55 | 100 |
| `banh_mi_thit` | Đĩa | Bánh mì nướng, pate, chả thái, dưa leo thái, rau thơm | 25 | 75 |
| `goi_cuon_tom` | Đĩa | `goi_cuon` | 40 | 90 |
| `ca_phe_sua_da` | Ly | `ca_phe`, sữa đặc, đá | 20 | 60 |

- Bàn cuốn dùng một công thức riêng có `vessel` là `roll`: bánh tráng, tôm luộc, bún luộc, rau thơm. Kết quả là `goi_cuon`. Công thức này không bao giờ thành đơn hàng.
- Thịt bò trong phở là bò tái: cho vào tô khi còn sống. Khi tô có cả thịt và nước dùng thì đổi màu thịt sang chín, chỉ là hình ảnh.
- Khớp công thức theo tập khoá, không phụ thuộc thứ tự bỏ vào.

```json
{
  "pho_bo": {
    "vessel": "bowl", "price": 50, "patience": 90,
    "parts": ["banh_pho:whole:cooked", "thit_bo:chopped:raw", "hanh:chopped:raw", "nuoc_pho"]
  },
  "goi_cuon": {
    "vessel": "roll", "price": 0, "patience": 0,
    "parts": ["banh_trang:whole:raw", "tom:whole:cooked", "bun:whole:cooked", "rau:whole:raw"]
  }
}
```

## 7. Màn chơi (MVP)

| Màn | id | Món (trọng số) | Thời lượng | Nhịp ra đơn | Rửa bát | Mốc sao khi 2 người |
| --- | --- | --- | --- | --- | --- | --- |
| 1. Quán phở sáng | `pho_sang` | Phở | 180 giây | 22 giây | Không | 120 / 210 / 330 |
| 2. Xe bánh mì | `xe_banh_mi` | Bánh mì (3), cà phê (2) | 180 giây | 14 giây | Không | 90 / 160 / 255 |
| 3. Chợ đêm | `cho_dem` | Phở, gỏi cuốn | 210 giây | 22 giây | 3 tô, 3 đĩa | 145 / 250 / 395 |
| 4. Phố đèn lồng | `pho_den_long` | Bún bò, gỏi cuốn | 210 giây | 22 giây | 3 tô, 3 đĩa | 150 / 265 / 420 |
| 5. Mùa mưa | `mua_mua` | Cả 5 món | 240 giây | 20 giây | 4 tô, 4 đĩa, 3 ly | 150 / 265 / 420 |

Cột mốc sao là kết quả của công thức ở mục 3, dùng làm dữ liệu cho unit test.

### Bản đồ

Mỗi ký tự là một ô 1 × 1 m. Lưu nguyên văn trong `data/levels/<id>.json`, trường `layout`. `LevelBuilder` đọc bản đồ và tự đặt trạm; phần trang trí nằm ở scene riêng của từng màn.

- `.` là sàn, `#` là vật cản, `~` là sàn có thể bị trơn, `1`–`4` là chỗ xuất phát.
- Chữ hoa là trạm ở mục 4, chữ thường là thùng nguyên liệu ở mục 6. Ngoài mép bản đồ là tường vô hình.

Màn 1, bếp nhỏ, có hướng dẫn từng bước:

```
#TabhTCCTX#
T.........T
P.1.....2.V
P...TTT...V
F.3.....4.T
T.........T
#TTBBTTTTT#
```

Màn 2, bếp hẹp trên xe đẩy:

```
#mpcdrTCCTX#
G..1....2..V
G..3....4..V
#KKLsiTDDTT#
```

Màn 3, hai quầy cách nhau một lối đi:

```
#abhCCT..TotrnX#
P.....T..T.....R
P.1..........2.R
F.....T..T.....T
T.3..........4.V
W.....T..T.....V
#UBBTTT..TDDTPP#
```

Màn 4, bàn cuốn ở giữa:

```
#ngcTCCTotrTX#
P............T
P.1........2.V
P....TRRT....V
H.3........4.T
W............T
#UTBBTTTDDTTT#
```

Màn 5, đủ món:

```
#abhngcTCCTmpdr#
P..............G
P.1..~~..~~..2.G
P....TTRRTT....V
F....TTTTTT....V
H.3..~~..~~..4.T
W..............T
#UXBBDDLKKtosiT#
```

### Sự cố màn mùa mưa

- **Mưa dột:** từ giây 40, cứ 40 giây một lần, các ô `~` trơn trong 15 giây. Có giọt nước và vũng nước báo trước 2 giây.
- **Mất điện:** từ giây 60, cứ 60 giây một lần, bếp luộc và lò nướng đứng yên trong 8 giây, cả chín lẫn cháy. Đèn chập chờn báo trước 2 giây. Các trạm khác vẫn chạy và màn hình vẫn phải đủ sáng để chơi.

Sự cố thêm sau MVP: xe máy chạy ngang lối đi theo chu kỳ.

## 8. Đồ hoạ, hiệu năng và âm thanh

Độ đẹp phụ thuộc vào model, animation và ánh sáng nhiều hơn vào engine. Code không tự tạo ra được nhân vật và món ăn đẹp, nên phần này cần asset tốt hoặc hoạ sĩ 3D.

### Phong cách

- Hình khối bo tròn, cạnh vát mềm, mặt mịn. Không dùng kiểu low-poly góc cạnh.
- Một bảng màu chung cho cả game: tường và sàn trầm, món ăn và đồ cầm được tươi nhất.
- Nhận ra từng món khi ngồi cách TV 3 m. Đồ ăn to hơn thật khoảng 1,5 lần.
- Nhân vật thân tròn, đầu to, có tay và chân ngắn, tạo hình riêng. Mỗi người khác nhau về màu áo và mũ (nón lá, mũ vải, khăn rằn, mũ cối).
- Đồ đặc trưng Việt làm riêng: tô phở, phin cà phê, xe bánh mì, ghế nhựa đỏ, nón lá, bàn inox, biển hiệu, đèn lồng, dây điện.

### Nguồn asset

- **Bộ gốc:** [KayKit Restaurant Bits](https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0), hơn 140 model bếp và đồ ăn, có sẵn dạng sống, chín, thái, giấy phép CC0.
- **Nhân vật tạm:** gói của [Quaternius](https://quaternius.com/packs/ultimatemodularcharacters.html), CC0. Từ M4 thay bằng nhân vật riêng.
- **Đồ Việt:** dựng trong Blender theo đúng bảng màu và độ bo của bộ gốc, hoặc thuê hoạ sĩ 3D.
- Không trộn nhiều bộ khác phong cách trong cùng một màn. Đọc lại giấy phép trước khi tải.

### Ánh sáng và hiệu ứng

- Renderer Forward+, tonemap AgX hoặc ACES, SSAO nhẹ, glow nhẹ, MSAA 4x.
- Một đèn mặt trời có bóng đổ. Ánh sáng môi trường nướng sẵn bằng `LightmapGI`, làm được vì camera và bếp cố định.
- Màn 5 không nướng đèn trong bếp vào lightmap, vì đèn phải tắt khi mất điện. Dùng tối đa 4 đèn động không bóng.
- Hiệu ứng: hơi nước, khói cháy, tia nước rửa bát, vụn khi thái, bụi khi lướt, tiền bay lên khi giao món.
- Mọi tương tác có phản hồi trong 0,1 giây: vật nảy nhẹ khi đặt, trạm lún khi thao tác, có tiếng.
- Animation nhân vật: đứng, chạy, bê đồ, thái, rửa, cuốn, lướt, ăn mừng.

### Ngân sách để giữ 60 fps

| Chỉ số | Giới hạn |
| --- | --- |
| Máy mục tiêu tối thiểu | Tương đương GTX 1060 ở 1080p, và Steam Deck ở 1280 × 800 |
| Thời gian khung hình | 99% số khung dưới 16,6 ms, đo trong 3 phút với 4 người chơi |
| Khựng hình | Không khung nào trên 33 ms sau màn hình chờ |
| Draw call | Dưới 500 |
| Tam giác trên màn hình | Dưới 300.000 |
| Bóng đổ động | 1 đèn mặt trời |

- Vật lý chạy 60 tick/giây và bật physics interpolation, để mượt cả trên màn 120 hoặc 144 Hz.
- Khựng hình lần đầu thường do biên dịch shader. Forward+ có [cơ chế biên dịch trước](https://docs.godotengine.org/en/4.8/tutorials/performance/pipeline_compilations.html). Màn hình chờ phải hiện sẵn mọi vật liệu và hiệu ứng của màn một lần.
- Hạt, tiếng và chữ bay dùng lại từ pool, không tạo mới giữa màn.
- Có ba mức đồ hoạ Thấp, Vừa, Cao. Mức Thấp tắt SSAO, hạ MSAA và độ phân giải render.

### Âm thanh và giao diện

- Hiệu ứng CC0 cho: thái, sôi, xèo, chuông giao món, báo cháy, báo sắp hết giờ, bước chân, báo lỗi. Mỗi tiếng lặp nhiều có ít nhất 3 biến thể.
- Nhạc nền CC0, đã mua hoặc tự làm. Nhanh hơn trong 30 giây cuối.
- Phiếu đơn hiện hình món, các thành phần, đồng hồ đổi màu từ xanh sang đỏ. Tiền và giờ ở hai góc dưới.
- Font Be Vietnam Pro hoặc Nunito, kiểm tra đủ dấu tiếng Việt. Chữ nhỏ nhất cao 12 px ở 1280 × 800.
- Mọi chuỗi đi qua `tr()` và nằm trong `data/i18n/strings.csv` với hai cột `vi` và `en` ngay từ M0.

## 9. Kiến trúc code

Luật chơi nằm trong lớp thuần `RefCounted`, không đụng tới scene. Node chỉ hiển thị và chuyển input. Nhờ vậy luật chơi test được không cần màn hình, và sau này thêm online không phải viết lại.

### Thư mục

```
project.godot
scenes/            main, game, ui/
scripts/core/      luật chơi thuần, không có Node
scripts/game/      GameSession, Player, trạm, LevelBuilder
scripts/visual/    Visuals, CharacterVisual, hiệu ứng
scripts/ui/        menu, tham gia, HUD, tổng kết, cài đặt
scripts/autoload/  Game, PlayerManager, AudioManager, SaveManager
data/              items.json, recipes.json, balance.json, levels/, i18n/
assets/            models/, audio/, fonts/, ui/
tests/             test GUT
```

### Lớp luật chơi

```gdscript
class_name ItemState extends RefCounted
enum Heat { RAW, COOKED, BURNT }
var id: StringName
var chopped: bool
var heat: Heat
var chop_progress: float            # 0..1
func key() -> String                # "thit_bo:chopped:raw"

class_name DishState extends RefCounted
var vessel: String                  # bowl | plate | cup | roll
var parts: Array[String]
var dirty: bool
var wash_progress: float            # 0..1

class_name RecipeBook extends RefCounted
static func load_default() -> RecipeBook
func can_add(vessel: String, parts: Array[String], part: String) -> bool
func match_recipe(vessel: String, parts: Array[String]) -> String   # "" nếu chưa khớp

class_name CookTimer extends RefCounted
signal cooked
signal burnt
func tick(delta: float) -> void

class_name OrderQueue extends RefCounted
signal order_added(order: Order)
signal order_expired(order: Order)
signal order_served(order: Order, price: int, tip: int)
var orders: Array[Order]            # recipe_id, time_left, time_total
func setup(level: LevelConfig, player_count: int, rng_seed: int) -> void
func tick(delta: float) -> void
func try_serve(recipe_id: String) -> bool

class_name ScoreKeeper extends RefCounted
var money: int
static func star_thresholds(level: LevelConfig, player_count: int) -> Array[int]
func stars() -> int

class_name LevelConfig extends RefCounted
static func load_level(id: String) -> LevelConfig
```

### Lớp trong màn

- `GameSession`: tạo bếp, người chơi, `OrderQueue`, `ScoreKeeper`; phát signal `finished(result)` và `sfx(name, position)`. HUD chỉ nghe signal, không sửa luật chơi.
- `Station` là lớp cha của mọi trạm: `can_accept(held)`, `on_grab(player)`, `on_interact(player, delta)`, `tick(delta)`.
- `PlayerInput` có `move`, `interact_held`, `consume_grab()`, `consume_dash()`. `BotInput` kế thừa nó để test tự chơi hết một món.
- `Visuals` là cửa duy nhất tạo hình: `item(key)`, `dish(vessel, parts, dirty)`, `station(code)`, `character(index)`, `environment(level)`. Đổi model không phải sửa code luật chơi.
- Autoload: `Game` (chuyển màn hình), `PlayerManager` (gán tay cầm), `AudioManager`, `SaveManager` (sao và cài đặt trong `user://`).

### Cài đặt project

| Cài đặt | Giá trị |
| --- | --- |
| `rendering/renderer/rendering_method` | `forward_plus` |
| `physics/common/physics_ticks_per_second` | 60 |
| `physics/common/physics_interpolation` | true |
| `display/window/size/viewport_width` × `height` | 1920 × 1080 |
| `display/window/stretch/mode`, `aspect` | `canvas_items`, `expand` |
| `display/window/vsync/vsync_mode` | 1 (bật) |
| `rendering/anti_aliasing/quality/msaa_3d` | 2 (4x) |
| `input_devices/joypads/ignore_joypad_on_unfocused_application` | true |
| `debug/gdscript/warnings/untyped_declaration` | 1 (cảnh báo) |

## 10. Các mốc làm việc

Mỗi mốc kết thúc khi mọi điều kiện ở cột cuối đạt, test xanh và đã commit. Chưa đạt thì chưa sang mốc sau.

| Mốc | Làm | Xong khi |
| --- | --- | --- |
| M0. Nền móng | Project, cài đặt ở mục 9, GUT, CI, `PlayerInput`, nhân vật chạy trong bếp trống, xuất .exe | .exe mở được trên Windows. 4 DualSense điều khiển 4 nhân vật riêng, thử cả USB và Bluetooth |
| M1. Nấu phở | Các lớp luật chơi, nhặt và đặt, thái, luộc, nước dùng, giao món, `LevelBuilder` | `BotInput` tự nấu và giao một tô phở trong test |
| M2. Đơn hàng | Hàng đơn, đồng hồ, tiền, tip, cháy, chấm sao, HUD | Chơi trọn màn 1 từ đầu tới bảng tổng kết |
| M3. Nhiều người | Màn hình tham gia, 1–4 người, va chạm, lướt đẩy nhau, rớt tay cầm | 4 người chơi trọn màn 1, rút tay cầm giữa chừng không hỏng màn |
| M4. Màn mẫu mỹ thuật | Màn 1 đạt chất lượng cuối: model, nhân vật, ánh sáng, hiệu ứng, tiếng | Đạt ngân sách ở mục 8 trên máy thật, và chủ dự án duyệt hình |
| M5a. Đủ 5 món | Lò nướng, phin, bàn cuốn, rửa bát, 4 món còn lại | `BotInput` nấu và giao được cả 5 món |
| M5b. Đủ 5 màn | Màn 2–5, mưa dột, mất điện | Cả 5 màn qua kiểm tra bản đồ và chơi trọn được |
| M6. Hoàn thiện | Menu, chọn màn, lưu sao, cài đặt, tiếng Việt và Anh, hướng dẫn ở màn 1 | Người chưa biết game tự chơi được màn 1 |
| M7. Steam | Mục 13, phần Steam | Bản demo tải từ Steam chạy được với Steam Input bật và tắt |
| M8. macOS | Mục 13, phần macOS | Bản đã ký và notarize mở được trên máy Mac khác |

M4 là mốc rủi ro nhất. Không dựng hình cho màn 2–5 trước khi M4 được duyệt.

## 11. Kiểm thử

Dùng GUT 9.7.1. Bản này công bố hỗ trợ Godot 4.7 nhưng chạy được trên 4.8 stable.

```bash
godot --headless --path . --import
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

### Test tự động

- **Công thức:** đủ 5 món và gỏi cuốn, mọi thứ tự bỏ vào. Từ chối món cháy, chưa thái, bỏ trùng, sai nước dùng.
- **Nấu:** chín và cháy đúng giờ, dừng khi mất điện, lấy ra kịp trước khi cháy.
- **Đơn hàng:** cùng seed ra cùng chuỗi đơn, tối đa 5 đơn, đơn hết giờ, hai đơn cùng món.
- **Tiền và sao:** tip ở đúng ranh giới 66% và 33%, tiền không âm, mốc sao khớp bảng ở mục 7.
- **Bản đồ:** các hàng dài bằng nhau, đủ 4 chỗ xuất phát, mọi trạm đi tới được, đủ nguyên liệu và trạm cho mọi món của màn.
- **Tự chơi:** `BotInput` nấu và giao từng món.

### Chơi thử bằng tay

- [ ] 4 DualSense cùng lúc, qua USB và qua Bluetooth. [Tài liệu Godot](https://docs.godotengine.org/en/4.8/tutorials/inputs/controllers_gamepads_joysticks.html) ghi Windows chỉ nhận tối đa 4 tay cầm
- [ ] Rút và cắm lại tay cầm giữa màn
- [ ] Không kẹt vật phẩm, không mất món khi hai người cùng bấm một trạm
- [ ] Đo thời gian khung hình 3 phút với 4 người, trên máy có GPU thật
- [ ] Đọc được đơn hàng khi ngồi cách TV 3 m

Máy cloud không có GPU, nên fps và cảm giác tay cầm chỉ kiểm tra được trên máy thật.

## 12. Cách làm việc với model

- Sonnet code và sửa lỗi trong từng mốc. Model mạnh nhất review code cuối mỗi mốc và review hình ở M4.
- Bản chép của kế hoạch này nằm ở `docs/PLAN.md` trong repo. Hai bản khác nhau thì tài liệu này đúng.
- Việc còn dở ghi vào `TODO.md`: đã xong gì, đang lỗi gì, bước kế tiếp.
- Gặp chỗ kế hoạch chưa nói rõ thì chọn cách đơn giản nhất và ghi vào `docs/DECISIONS.md`.
- Không sửa test cho xanh khi code sai. Không báo xong nếu chưa chạy test và chưa chạy game.

Prompt mở đầu mỗi phiên:

```
Đọc docs/PLAN.md, TODO.md và docs/DECISIONS.md.
Làm mốc M<số>, chỉ mốc này. Giữ đúng tên lớp ở mục 9 và số liệu trong data/.
Viết test trước cho phần luật chơi. Chạy toàn bộ test GUT và chạy game trước khi báo xong.
Cuối phiên: cập nhật TODO.md, commit, báo từng điều kiện "Xong khi" đạt hay chưa.
```

## 13. Phát hành

### Steam

- Tạo tài khoản Steamworks và trả [phí 100 USD cho mỗi game](https://partner.steamgames.com/doc/gettingstarted/onboarding). Xác minh thuế có thể mất tới 30 ngày, nên làm sớm.
- Trang Coming Soon phải mở [ít nhất hai tuần trước ngày bán](https://partner.steamgames.com/doc/store/coming_soon). Gửi duyệt trang trước ít nhất 7 ngày làm việc. Mở trang sau khi M4 đã chốt hình.
- Khai báo AI: Steam yêu cầu khai [nội dung do AI tạo mà người chơi thấy](https://partner.steamgames.com/doc/gettingstarted/contentsurvey), như hình, tiếng, lời thoại, bản dịch. Dùng AI để viết code không phải trọng tâm của phần này.
- Bật [Remote Play Together](https://partner.steamgames.com/doc/features/remoteplay): bạn bè ở xa chơi cùng qua stream, chỉ người mở game cần mua. Game local co-op được bật sẵn, nên bản đầu không cần viết online riêng.
- Thành tích và Steam Cloud làm ở M7. Kiểm tra bản GodotSteam hỗ trợ Godot 4.8 trước khi dùng.
- Trước khi mở trang, kiểm tra lại tên Bếp Vỉa Hè trên Steam và đăng ký nhãn hiệu.

### macOS

- Code tránh thứ riêng của Windows ngay từ đầu: dùng `res://`, `user://`, tên file chữ thường, không gọi lệnh hệ thống.
- Steam yêu cầu bản macOS 64-bit và [được Apple notarize](https://partner.steamgames.com/doc/store/application/platforms). Cần tài khoản Apple Developer trả phí và một máy Mac để thử.
- Kiểm tra lại DualSense và hiệu năng với Metal trên Apple Silicon.

### Console PS5

- Cần được Sony duyệt làm nhà phát triển và có máy dev kit. Godot Foundation cho biết công cụ xuất ra console sẽ [miễn phí cho nhà phát triển đã có giấy phép, triển khai trong năm 2027](https://godotengine.org/article/godot-foundation-receives-donation-of-console-porting-technology-from-w4-games).
- Chỉ tính tới sau khi bản Steam đã bán.

## 14. Câu hỏi còn mở

- [ ] Cấu hình máy Windows dùng để chơi thử là gì? Cần để chốt ngân sách ở mục 8.
- [ ] Có ngân sách thuê hoạ sĩ 3D cho nhân vật và đồ Việt không, hay chỉ dùng CC0 và tự dựng?
- [ ] Chơi bằng PS5 là dùng tay cầm PS5 trên máy tính, hay muốn cài game lên máy PS5? Kế hoạch đang theo cách đầu.
- [ ] Có làm online riêng sau khi bán không, nếu Remote Play Together chưa đủ?
- [ ] Món thêm cho bản bán: cơm tấm, bánh xèo, chè, món nào trước?
