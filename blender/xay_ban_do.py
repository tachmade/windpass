# =============================================================================
#  CHẠY MỘT LẦN LÀ CÓ CẢ BẢN ĐỒ: đường đèo -> địa hình -> lưu .blend -> xuất Godot
#  Cách chạy không cần mở Blender (trong PowerShell):
#    & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python xay_ban_do.py
# =============================================================================
import bpy
import os

THU_MUC = os.path.dirname(os.path.abspath(__file__))


def chay(ten):
    duong = os.path.join(THU_MUC, ten)
    print(f"\n===== {ten} =====")
    code = open(duong, encoding="utf-8").read()
    exec(compile(code, duong, "exec"), {"__file__": duong, "__name__": "__main__"})


chay("duong_deo.py")
chay("dia_hinh.py")
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(THU_MUC, "duong_deo.blend"))
chay("xuat_godot.py")
print("\n===== XONG BẢN ĐỒ =====")
