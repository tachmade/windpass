# Ghép video quay từ Godot (chuỗi ảnh PNG + file tiếng WAV do Movie Maker xuất ra)
# thành MP4 H.264 + AAC để đăng LinkedIn. Giữ nguyên màu (view transform "Standard").
# Chạy: blender --background --factory-startup --python nen_video.py -- thu_muc_khung ra.mp4 [fps]
import bpy
import os
import sys

a = sys.argv[sys.argv.index("--") + 1:]
thu_muc, ra = os.path.abspath(a[0]), os.path.abspath(a[1])
fps = int(a[2]) if len(a) > 2 else 30
bo_dau = int(a[3]) if len(a) > 3 else 0      # số khung khởi động cắt bỏ ở đầu

khung = sorted(f for f in os.listdir(thu_muc) if f.lower().endswith(".png"))
tong = len(khung)
khung = khung[bo_dau:]
wav = [f for f in os.listdir(thu_muc) if f.lower().endswith(".wav")]
print("[NEN]", len(khung), "khung,", "tiếng:", wav)

sc = bpy.context.scene
sc.render.fps = fps
sc.render.fps_base = 1.0
sc.view_settings.view_transform = 'Standard'     # không để AgX làm tối màu
sc.view_settings.look = 'None'
sc.sequence_editor_create()
ed = sc.sequence_editor
seqs = ed.strips if hasattr(ed, "strips") else ed.sequences

anh = seqs.new_image("phim", os.path.join(thu_muc, khung[0]), channel=1, frame_start=1)
for f in khung[1:]:
    anh.elements.append(f)
if wav:
    tg = seqs.new_sound("tieng", os.path.join(thu_muc, wav[0]), channel=2, frame_start=1 - bo_dau)

sc.render.resolution_x = 1080
sc.render.resolution_y = 1080
sc.render.resolution_percentage = 100
sc.frame_start = 1
sc.frame_end = len(khung)

r = sc.render
if hasattr(r.image_settings, "media_type"):      # Blender 5: chọn "video" trước
    r.image_settings.media_type = 'VIDEO'
r.image_settings.file_format = 'FFMPEG'
r.ffmpeg.format = 'MPEG4'
r.ffmpeg.codec = 'H264'
r.ffmpeg.constant_rate_factor = 'HIGH'
r.ffmpeg.ffmpeg_preset = 'GOOD'
r.ffmpeg.gopsize = fps
r.ffmpeg.audio_codec = 'AAC'
r.ffmpeg.audio_bitrate = 192
r.ffmpeg.audio_channels = 'STEREO'
r.ffmpeg.audio_mixrate = 48000
r.filepath = ra
bpy.ops.render.render(animation=True)
print("[NEN] xong", ra, len(khung), "khung")
