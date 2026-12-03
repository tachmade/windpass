# =============================================================================
#  XUẤT SANG GODOT  (chạy SAU duong_deo.py và dia_hinh.py)
#    ban_do.glb     : sườn núi + thung lũng + núi xa (mặt đường do Godot tự dựng)
#    cay.glb        : mẫu Thong, CayPhong, BachDuong, BuiCay, Da (+ bản _Xa cho cây ở xa)
#    do_cao.bin     : bản đồ độ cao (dia_hinh.py ghi), thông số trong duong_tam.json
#    duong_tam.json : tim đường mỗi 2 m (toạ độ Godot) + vạch xuất phát / đích
#    cay.json       : vị trí, góc xoay, cỡ của từng cây / bụi / đá
#  Toạ độ Godot = (x, z, -y) của Blender.
# =============================================================================

import bpy
import os
import json
import numpy as np


def thu_muc_assets():
    goc = os.path.dirname(os.path.abspath(__file__))
    duong = os.path.join(os.path.dirname(goc), "godot", "assets")
    os.makedirs(duong, exist_ok=True)
    return duong


def sang_godot(x, y, z):
    return [round(float(x), 3), round(float(z), 3), round(float(-y), 3)]


def xuat_glb(duong, ten_ds):
    bpy.ops.object.select_all(action='DESELECT')
    for ten in ten_ds:
        o = bpy.data.objects[ten]
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = bpy.data.objects[ten_ds[0]]
    bpy.ops.export_scene.gltf(filepath=duong, export_format='GLB', use_selection=True,
                              export_apply=True, export_animations=False, export_yup=True)
    print(f"[Xuat] {os.path.basename(duong)}: {os.path.getsize(duong) // 1024} KB")


def xuat_json(assets):
    d = json.loads(bpy.context.scene["duong"])
    pts = d["pts"]
    data = {
        "ghi_chu": "Tim duong moi 2 m, toa do Godot. ben_doc: +1 ben phai la doc xuong, -1 ben trai, 0 hai ben ngang nhau.",
        "diem": [sang_godot(*p) for p in pts],
        "ben_doc": list(bpy.context.scene["ben_doc"]),
        "s_xuat_phat": d["them"],
        "s_dich": d["them"] + d["dai"],
        "nua_be_rong_duong": d["nua_rong"],
        "mep_nen": 4.3,
        "luoi_cao": json.loads(bpy.context.scene["luoi_cao"]),
    }
    with open(os.path.join(assets, "duong_tam.json"), "w", encoding="utf-8") as f:
        json.dump(data, f, separators=(",", ":"))

    cay = {}
    for loai in ("Thong", "CayPhong", "BachDuong", "BuiCay", "Da"):
        m = bpy.data.objects["ViTri_" + loai].data
        n = len(m.vertices)
        c = np.empty(n * 3); m.vertices.foreach_get("co", c); c = c.reshape(-1, 3)
        r = np.empty(n); m.attributes["xoay"].data.foreach_get("value", r)
        s = np.empty(n); m.attributes["co"].data.foreach_get("value", s)
        cay[loai] = [sang_godot(*p) + [round(float(a), 3), round(float(b), 3)] for p, a, b in zip(c, r, s)]
    with open(os.path.join(assets, "cay.json"), "w", encoding="utf-8") as f:
        json.dump(cay, f, separators=(",", ":"))
    print(f"[Xuat] duong_tam.json ({len(pts)} điểm), cay.json")


def main():
    assets = thu_muc_assets()
    xuat_glb(os.path.join(assets, "ban_do.glb"), ["DiaHinh", "NuiXa"])
    xuat_glb(os.path.join(assets, "cay.glb"), ["Thong", "CayPhong", "BachDuong", "BuiCay", "Da",
                                               "Thong_Xa", "CayPhong_Xa", "BachDuong_Xa"])
    xuat_json(assets)


main()
