# Đèo Gió – game trượt longboard xuống đèo

## Chơi ngay

Bấm đúp **`CHOI_GAME.bat`**. Ở menu, bấm **Enter**. Sau đếm ngược 3‑2‑1, bạn bắt đầu lao xuống đèo.

| Phím | Tác dụng |
|---|---|
| `A`/`D` hoặc `←`/`→` | Nghiêng người ôm cua |
| `W`, `↑` hoặc `Shift` | **Tuck**: cúi thấp, nhanh hơn nhưng khó rẽ. Khi đang chậm thì nhân vật đẩy chân lấy đà |
| `Space` khi đi thẳng | **Phanh tay**: xoay ngang ván, chống tay trái xuống đường, giảm tốc mạnh, tóe tia lửa |
| `Space` + `←`/`→` | **Drift**: chống tay trượt ngang qua cua gắt, mất tốc ít hơn |
| `S` hoặc `↓` | Đứng thẳng cản gió, giảm tốc nhẹ |
| `R` | Về điểm kiểm tra gần nhất |
| `Esc` | Tạm dừng. Khi tạm dừng: Esc để chơi tiếp, Enter để chơi lại, Q để thoát |

Dùng tay cầm cũng được: cần trái để rẽ, A để chống tay, RT để tuck, LT để phanh.

**Luật chơi:** đường dài khoảng 2,45 km, ngoằn ngoèo trên sườn núi cỏ dốc 45°. Có 4 cua tay áo (hẹp có, rộng có), chicane trái-phải, cua cong dài, đoạn thẳng dốc gắt để lao nhanh và đoạn thoải. Không có rào.
- **Ra khỏi đường không bị ngã ngay.** Lề cỏ và các **bãi cỏ thoải** ven đường chỉ làm bạn **chậm lại** và khó rẽ hơn. Đi chậm thì giữ `W` để đẩy chân quay lại đường.
- Lao qua mép dốc thì **bay** theo quỹ đạo thật. Chỉ khi **đập xuống đất quá mạnh** mới tính là ngã. Bay thấp, đáp nhẹ thì vẫn trượt tiếp được.
- Đứng trên sườn quá dốc (trên khoảng 34°) một lúc thì **mất thăng bằng**. Đâm vào **cây hoặc đá** khi đang nhanh thì ngã. Đi quá xa đường (45 m) thì bị đưa về.
- Ngã thì hồi sinh ở điểm kiểm tra gần nhất. Có 6 điểm kiểm tra. Về đích thì game lưu **kỷ lục** (mỗi phiên bản đường có kỷ lục riêng).
- Gợi ý: trước mỗi cua tay áo, phanh tay bằng `Space` xuống khoảng 35 km/h.

**Cảnh vật:** nắng **hoàng hôn** (mặt trời thấp phía xuôi dốc, trời cam hồng – tím, bóng cây đổ dài ngang đường). Rừng từng mảng gồm **thông vân sam** (dựng hoàn toàn từ cành kim, không còn các lớp nón đặc), **phong lá xanh** và **bạch dương lá vàng thân trắng**. Tán lá làm từ hàng trăm mảng lá có hình lá thật và lay theo gió. Ngoài ra có bụi cây, đá tảng, đồng cỏ thoáng. Lao vào bờ dốc phía trên đường thì bị trôi ngược về đường, không bị hất lên.

## Các thư mục

```
game trượt ván/
├── CHOI_GAME.bat           bấm đúp để chơi
├── MO_GODOT_EDITOR.bat     mở project trong Godot (xem/sửa code, bấm F5 để chơi)
├── LAM_LAI_TAI_NGUYEN.bat  dựng lại mọi thứ từ Blender sau khi sửa script
├── blender/
│   ├── duong_deo.py        đường ngoằn ngoèo: danh sách đoạn thẳng / cua / chicane / cua tay áo, độ dốc từng đoạn
│   ├── dia_hinh.py         sườn núi 45°, bãi cỏ thoải, rừng 3 loại cây (ảnh lá vẽ bằng code), bản đồ độ cao
│   ├── xuat_godot.py       xuất .glb và .json sang godot/assets
│   ├── xay_ban_do.py       chạy lần lượt 3 file trên + lưu duong_deo.blend
│   ├── nhan_vat.py         người trượt + ván + bộ xương + 7 tư thế
│   ├── tao_am_thanh.py     tạo tiếng gió, bánh xe, trượt... bằng toán
│   ├── duong_deo.blend     mở bằng Blender để xem bản đồ
│   └── nhan_vat.blend      mở bằng Blender để xem nhân vật
├── godot/                  project Godot 4
│   ├── assets/             file do Blender xuất ra (đừng sửa tay)
│   ├── scripts/            code game (GDScript, có chú thích tiếng Việt)
│   └── shaders/            nhòe rìa màn hình, bầu trời, nhựa đường (vạch sơn, vết nứt), đá núi, cây, cỏ bụi
└── tham-khao/              video và ảnh mẫu
```

## Muốn chỉnh cảm giác lái?

Mở `godot/scripts/nguoi_choi.gd`. Các thông số nằm ở đầu file:

- `CAN_GIO_TUCK`: nhỏ hơn thì tuck nhanh hơn.
- `BAM_DUONG`: lớn hơn thì ôm cua dễ hơn.
- `GIAM_PHANH_TAY`: lớn hơn thì phanh tay ăn hơn.
- `NGA_CHAM_DAT`: đập đất mạnh hơn mức này (m/s) thì ngã. `CAN_CO`: cỏ cản bao nhiêu. `DOC_MAT_THANG_BANG`: dốc cỡ nào thì mất thăng bằng. Nhân với 3,6 để đổi ra km/h.

Rung camera, FOV và nghiêng cua nằm trong `godot/scripts/camera_bam.gd`.

## Muốn đổi con đường?

Mở `blender/duong_deo.py` và sửa các thông số ở đầu file:

- `TAN_DOC`: độ dốc sườn núi (1.0 = 45°).
- `DO_DOC`: độ dốc của đường.
- Danh sách `DOAN`: hình con đường, mỗi đoạn có dạng `(loại, dài, tham số, độ dốc)`.
  - `("thang", 70, 0, 0.11)`: đoạn thẳng 70 m, dốc 11%.
  - `("cung", dài, ±1/R, dốc)`: cung tròn (+ rẽ trái, − rẽ phải).
  - `("s", dài, biên độ, dốc)`: cua chữ S hoặc chicane.
  - `cua_tay_ao(R, ±1)`: cua tay áo bán kính R.

Sau đó bấm đúp `LAM_LAI_TAI_NGUYEN.bat`. Núi, cây và điểm kiểm tra sẽ tự dựng lại theo đường mới.

## Kiểm tra tự động (cho người làm game)

Lệnh dưới đây cho game tự lái hết đường mà không mở cửa sổ, rồi in ra thời gian về đích. Chạy trong thư mục `godot`:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 -- --tu-dong
```

Thêm `--ep-dam=30` để ép bẻ lái sang phải ở giây thứ 30, `--ep-vach=30` để ép bẻ lái sang trái (`--ep-trong=0.9` để chỉ ép trong 0,9 giây), hoặc `--ep-truot=20` để ép phanh tay.
