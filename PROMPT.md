# Prompt: Làm game trượt longboard xuống đèo núi (Blender + Godot)

> Dán toàn bộ nội dung file này vào phiên Claude mới, và mở phiên đó trong thư mục `game trượt ván`.

---

## 1. Bối cảnh

Mình là người mới, đang thử dùng **Blender** để làm một game **trượt longboard xuống dốc (downhill) trên đèo núi**. Mình có một video TikTok làm mẫu (cảnh quay thật, không phải game). Video và ảnh cắt từ video nằm trong thư mục `tham-khao/`:

| File | Nội dung |
|---|---|
| `tham-khao/video-mau.mp4` | Video gốc, 18 giây, 720x1280, 30 khung/giây |
| `tham-khao/01-tong-quan-18-giay.jpg` | Lưới 18 khung, mỗi giây 1 khung: toàn bộ video |
| `tham-khao/02-rung-camera-giay-7.5-10.5.jpg` | Lưới 30 khung, 0,1 giây/khung: đoạn rung camera mạnh nhất |
| `tham-khao/03-khung-nghieng-vao-cua.jpg` | Người trượt nghiêng người ôm cua |
| `tham-khao/04-khung-nhoe-toc-do.jpg` | Nhòe chuyển động ở rìa khung khi lao nhanh |
| `tham-khao/05-khung-chong-tay-drift.jpg` | Chống tay xuống đường để drift, nắng chiều ngược sáng |
| `tham-khao/06-khung-drift-nang-chieu.jpg` | Drift sát mép đường, rào chắn, núi xa |

**Hãy xem các ảnh này trước khi bắt đầu.**

## 2. Video mẫu: những gì đã phân tích

**Cảnh:**
- Con đèo nhựa hẹp, uốn lượn liên tục, có vài khúc cua gắt (kiểu đèo vùng Alps).
- Hai bên là cỏ xanh, rừng thông xanh đậm xen cây lá vàng mùa thu, vài nhà gỗ nhỏ, núi xa mờ sương.
- Mép vực có rào chắn kim loại (guardrail).
- Cuối video là nắng chiều ngược sáng, bóng người đổ dài trên mặt đường.

**Nhân vật và động tác:**
- Áo phông trắng, quần tối, mũ bảo hiểm, găng tay trượt, ván longboard bánh vàng.
- **Tuck:** cúi thấp người để tăng tốc.
- **Nghiêng người ôm cua** (carve).
- **Slide / drift:** chống một tay xuống đường, xoay ngang ván để trượt qua cua gắt.
- Đứng thẳng người để giảm tốc.

**Camera (điểm quan trọng nhất tạo cảm giác tốc độ và gió mạnh):**
- Góc nhìn thứ ba, bám sau lưng, đặt **thấp**, ống kính **góc rộng**.
- **Rung kiểu bị gió đánh:** chủ yếu là **xoay nghiêng (roll)** lắc trái phải nhanh và không đều, cộng với xê dịch vị trí nhỏ. Nhân vật vẫn gần giữa khung.
- **Nhòe chuyển động mạnh ở rìa khung** (cây hai bên thành vệt), còn giữa khung vẫn nét.
- Rung mạnh lên khi lao nhanh qua hàng cây, dịu đi ở đoạn thoáng.
- Camera nghiêng theo hướng cua.

## 3. Mục tiêu

Làm một **bản chơi thử (prototype) nhỏ, chạy được**, giữ đúng **cảm giác** của video: tốc độ, gió, ôm cua, drift. Không cần đồ họa đẹp ngay từ đầu.

**Công cụ:**
- **Blender** (bản mới nhất mình đang có) để làm mô hình: đường đèo, địa hình, cây, rào chắn, nhân vật, ván.
- **Godot 4** để làm game (Blender không còn game engine). Xuất từ Blender sang Godot bằng **glTF (.glb)**.
- Phong cách đồ họa gợi ý: **low-poly / stylized**, màu giống video (xanh cỏ, xanh thông, vàng thu, trời xanh nhạt), để người mới làm được.

## 4. Lối chơi mong muốn

- Trượt từ đỉnh xuống chân đèo trên một đường cố định.
- Điều khiển:
  - **Trái/Phải:** nghiêng ôm cua.
  - **Giữ phím tuck:** tăng tốc nhưng khó rẽ hơn.
  - **Giữ phím slide:** drift qua cua, giảm tốc, có tia lửa hoặc vệt bụi từ găng tay.
  - **Phanh / đứng thẳng:** giảm tốc.
- Lao ra cỏ thì chậm lại; đâm rào chắn khi quá nhanh thì té và hồi sinh ở điểm kiểm tra gần nhất.
- Đồng hồ bấm giờ, đồng hồ tốc độ, kỷ lục thời gian.

## 5. Hiệu ứng tốc độ cần có (bắt chước video)

1. Rung camera bằng **nhiễu mượt (noise / FastNoiseLite)**, không dùng số ngẫu nhiên thuần. Rung **roll khoảng 1 đến 3 độ** và vị trí, độ mạnh **tăng theo tốc độ**, thêm cú rung khi drift.
2. **Radial blur chỉ ở rìa màn hình** (shader hậu kỳ), giữa màn hình nét.
3. **FOV mở rộng dần** khi tăng tốc.
4. Camera **nghiêng theo hướng cua**.
5. Vệt gió (speed lines) mờ, tiếng gió rít to dần theo tốc độ, tiếng bánh xe lăn trên nhựa đường.
6. Ánh sáng nắng chiều ấm, có bóng đổ dài.

## 6. Cách làm việc với mình

- Mình là **người mới**: giải thích từng bước bằng **tiếng Việt**, rõ ràng, nói rõ bấm ở đâu trong Blender và Godot.
- Chia việc thành **từng giai đoạn nhỏ**, xong giai đoạn nào thì cho mình chạy thử, rồi mới sang giai đoạn tiếp.
- **Hỏi mình trước khi tạo, sửa hoặc xóa file.**
- Chỗ nào làm được bằng **script Python trong Blender** (ví dụ tạo đường đèo theo đường cong, rải cây bằng Geometry Nodes) thì có thể viết script để mình chạy, nhưng giải thích script làm gì.
- Đừng tái tạo một game có sẵn nào; đây là game của riêng mình.

## 7. Thứ tự đề xuất

1. **Lên kế hoạch:** xem ảnh tham khảo, xác nhận lại lối chơi và công cụ với mình, kiểm tra máy đã có Blender và Godot chưa.
2. **Blender, đường đèo:** vẽ đường cong (Bezier) uốn lượn đi xuống, cho mặt đường chạy theo đường cong, thêm lề cỏ và rào chắn.
3. **Blender, địa hình và cây:** đồi núi quanh đường, rải thông và cây vàng, núi xa ở hậu cảnh.
4. **Godot, chơi được:** nhập đường đèo, làm nhân vật tạm (khối hộp + ván), vật lý trượt, điều khiển, camera bám theo.
5. **Cảm giác tốc độ:** rung camera, blur, FOV, âm thanh (mục 5).
6. **Nhân vật thật:** làm nhân vật low-poly trong Blender, rig và làm animation tuck / carve / slide / đứng, đưa vào Godot.
7. **Hoàn thiện:** giờ, điểm kiểm tra, ánh sáng nắng chiều, menu.

**Bắt đầu bằng bước 1.**
