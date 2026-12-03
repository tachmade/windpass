# =============================================================================
#  GIAI ĐOẠN 2 – ĐƯỜNG ĐÈO NGOẰN NGOÈO TRÊN MỘT SƯỜN NÚI NGHIÊNG (Blender 5.x)
# -----------------------------------------------------------------------------
#  Sườn núi là một mặt nghiêng khoảng 45° (dốc lên phía +Y, đổ xuống phía -Y).
#  Con đường chạy ngang sườn, tới cuối thì gặp CUA TAY ÁO quay đầu (lần lượt
#  phải – trái – phải), giữa các khúc có cua chữ S -> rẽ trái, rẽ phải xen kẽ.
#  Đường được "vẽ" bằng danh sách đoạn: thẳng / cung tròn / cua chữ S.
#  Sửa danh sách DOAN bên dưới là đổi hình con đường.
#
#  Tạo: "DuongTam" (tim đường), "MatDuong" (mặt đường để xem trong Blender).
#  Lưu điểm tim đường vào scene["duong"] để dia_hinh.py dựng sườn núi theo.
# =============================================================================

import bpy
import math
import json

TAN_DOC = 1.0         # độ dốc sườn núi (1.0 = 45°)
DO_DOC = 0.085        # đường dốc 8,5 %
Z0 = 420.0            # độ cao điểm bắt đầu
THEM = 40.0           # đoạn nhựa trước vạch xuất phát
SAU_DICH = 15.0 + 150.0 + 40.0   # sau vạch đích: 15 m dốc nhẹ + 150 m BẰNG PHẲNG + 40 m hơi dốc lên -> phanh dừng hẳn trên đường
BUOC = 2.0
NUA_RONG = 3.0

# Các đoạn đường, mỗi đoạn: (loại, dài, tham số, độ dốc)
#   ("thang", dài, 0, dốc)        : đoạn thẳng
#   ("cung", dài, ±1/R, dốc)      : cung tròn bán kính R (+ rẽ trái, - rẽ phải)
#   ("s", dài, biên độ, dốc)      : lượn trái-phải (âm: phải-trái) rồi về lại hàng
def cua_tay_ao(R, ben, doc=0.05):
    return ("cung", math.pi * R, ben / R, doc)


DOAN = [
    ("thang", THEM + 45, 0, 0.07),            # xuất phát, dốc vừa
    ("s", 150, 0.0090, 0.085),                # lượn mềm
    ("thang", 70, 0, 0.115),                  # đoạn thẳng dốc gắt – lao nhanh
    ("s", 70, -0.040, 0.08),                  # CHICANE phải-trái
    ("s", 110, 0.016, 0.085),
    ("thang", 30, 0, 0.06),
    cua_tay_ao(19, -1),                       # CUA TAY ÁO 1 – hẹp, quặt phải
    ("thang", 40, 0, 0.09),
    ("s", 160, -0.010, 0.10),                 # cua cong dài
    ("cung", 38, 1 / 60, 0.10),               # hai cua liền nhau trái – phải
    ("cung", 38, -1 / 60, 0.10),
    ("thang", 90, 0, 0.12),                   # đoạn thẳng dốc gắt
    ("s", 90, 0.030, 0.07),                   # chicane trái-phải
    ("thang", 25, 0, 0.05),
    cua_tay_ao(30, 1, 0.045),                 # CUA TAY ÁO 2 – rộng, quặt trái
    ("thang", 35, 0, 0.08),
    ("s", 220, 0.0085, 0.095),                # cua cong rất dài
    ("thang", 60, 0, 0.11),
    ("s", 120, -0.018, 0.085),
    ("thang", 30, 0, 0.06),
    cua_tay_ao(23, -1),                       # CUA TAY ÁO 3 – quặt phải
    ("s", 60, 0.050, 0.07),                   # chicane gắt ngay sau cua
    ("thang", 80, 0, 0.115),
    ("s", 150, -0.012, 0.09),
    ("cung", 30, -1 / 45, 0.09),
    ("cung", 30, 1 / 45, 0.09),
    ("thang", 30, 0, 0.05),
    cua_tay_ao(26, 1),                        # CUA TAY ÁO 4 – quặt trái
    ("thang", 70, 0, 0.11),                   # nước rút về đích
    ("s", 140, 0.014, 0.10),
    ("s", 70, -0.035, 0.08),                  # chicane cuối
    ("thang", 60 + 15, 0, 0.07),             # vạch đích ở mét thứ 60 của đoạn này
    ("thang", 150, 0, 0.0),                   # đường thẳng bằng phẳng để phanh dừng
    ("thang", 40, 0, -0.05),                  # hơi dốc lên cho chắc chắn dừng
]

MAU_NHUA = (0.13, 0.13, 0.15)


def ve_duong():
    """Tích phân hướng đi theo từng đoạn -> các điểm (x, y) mỗi 2 m, rồi gán độ cao."""
    x, y, h, z = 0.0, 0.0, 0.0, Z0    # h: góc hướng (0 = đi về +X), z: độ cao
    pts = [(x, y, z)]
    du = 0.0
    buoc_nho = 0.25
    for d in DOAN:
        loai, dai, ts, doc = d
        n = int(round(dai / buoc_nho))
        for k in range(n):
            t = (k + 0.5) / n
            if loai == "thang":
                kc = 0.0
            elif loai == "cung":
                kc = ts
            else:
                kc = ts * math.cos(2 * math.pi * t)   # lượn sang một bên rồi về lại hàng
            h += kc * buoc_nho
            x += math.cos(h) * buoc_nho
            y += math.sin(h) * buoc_nho
            z -= doc * buoc_nho
            du += buoc_nho
            if du >= BUOC - 1e-6:
                pts.append((x, y, z))
                du -= BUOC
    tong = (len(pts) - 1) * BUOC
    return pts, tong


def kiem_tra_khoang_cach(pts):
    """Hai khúc đường không liền nhau phải cách nhau đủ xa."""
    tot = 1e9
    for i in range(0, len(pts), 3):
        for j in range(i + 60, len(pts), 3):
            d = math.hypot(pts[i][0] - pts[j][0], pts[i][1] - pts[j][1])
            if d < tot:
                tot, cap = d, (i, j)
    return tot, cap


def don_dep():
    for ten in ["DuongTam", "MatDuong", "LeCo"]:
        obj = bpy.data.objects.get(ten)
        if obj:
            data = obj.data
            bpy.data.objects.remove(obj, do_unlink=True)
            if data is not None and data.users == 0:
                if isinstance(data, bpy.types.Curve):
                    bpy.data.curves.remove(data)
                elif isinstance(data, bpy.types.Mesh):
                    bpy.data.meshes.remove(data)
    for ng in list(bpy.data.node_groups):
        if ng.name.startswith("GN_") and ng.users == 0:
            bpy.data.node_groups.remove(ng)
    cube = bpy.data.objects.get("Cube")
    if cube and cube.type == 'MESH' and len(cube.data.vertices) == 8:
        bpy.data.objects.remove(cube, do_unlink=True)


def bo_suu_tap(ten):
    col = bpy.data.collections.get(ten)
    if col is None:
        col = bpy.data.collections.new(ten)
        bpy.context.scene.collection.children.link(col)
    return col


def dat_che_do(node, gia_tri_prop, gia_tri_menu):
    if hasattr(node, "mode"):
        try:
            node.mode = gia_tri_prop
            return
        except TypeError:
            pass
    if "Mode" in node.inputs:
        node.inputs["Mode"].default_value = gia_tri_menu


def gn_mat_duong(duong_tam, mat):
    ng = bpy.data.node_groups.new("GN_MatDuong", 'GeometryNodeTree')
    ng.interface.new_socket("Geometry", in_out='INPUT', socket_type='NodeSocketGeometry')
    ng.interface.new_socket("Geometry", in_out='OUTPUT', socket_type='NodeSocketGeometry')
    N, L = ng.nodes, ng.links
    out = N.new('NodeGroupOutput')
    info = N.new('GeometryNodeObjectInfo')
    info.transform_space = 'RELATIVE'
    info.inputs["Object"].default_value = duong_tam
    nor = N.new('GeometryNodeSetCurveNormal')
    dat_che_do(nor, 'Z_UP', 'Z Up')
    line = N.new('GeometryNodeCurvePrimitiveLine')
    line.inputs["Start"].default_value = (-NUA_RONG, 0, 0)
    line.inputs["End"].default_value = (NUA_RONG, 0, 0)
    c2m = N.new('GeometryNodeCurveToMesh')
    sm = N.new('GeometryNodeSetMaterial')
    sm.inputs["Material"].default_value = mat
    L.new(info.outputs["Geometry"], nor.inputs["Curve"])
    L.new(nor.outputs["Curve"], c2m.inputs["Curve"])
    L.new(line.outputs["Curve"], c2m.inputs["Profile Curve"])
    L.new(c2m.outputs["Mesh"], sm.inputs["Geometry"])
    L.new(sm.outputs["Geometry"], out.inputs["Geometry"])
    return ng


def main():
    don_dep()
    col = bo_suu_tap("DuongDeo")
    pts, tong = ve_duong()
    gan, cap = kiem_tra_khoang_cach(pts)
    bpy.context.scene["duong"] = json.dumps({
        "pts": [[round(a, 3) for a in p] for p in pts], "tan": TAN_DOC, "them": THEM,
        "dai": tong - THEM - SAU_DICH, "nua_rong": NUA_RONG})

    cu = bpy.data.curves.new("DuongTam", 'CURVE')
    cu.dimensions = '3D'
    cu.twist_mode = 'Z_UP'
    sp = cu.splines.new('POLY')
    sp.points.add(len(pts) - 1)
    for p, (x, y, z) in zip(sp.points, pts):
        p.co = (x, y, z + 0.03, 1.0)
    tam = bpy.data.objects.new("DuongTam", cu)
    col.objects.link(tam)

    mat = bpy.data.materials.get("Nhua_Duong") or bpy.data.materials.new("Nhua_Duong")
    mat.diffuse_color = (*MAU_NHUA, 1)
    me = bpy.data.meshes.new("MatDuong")
    obj = bpy.data.objects.new("MatDuong", me)
    col.objects.link(obj)
    obj.modifiers.new("DuongDeo", 'NODES').node_group = gn_mat_duong(tam, mat)
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    print(f"[DuongDeo] Đường đua {tong - THEM - SAU_DICH:.0f} m (+{THEM:.0f} m trước, {SAU_DICH:.0f} m sau đích), đổ dốc {pts[0][2] - pts[-1][2]:.0f} m, "
          f"rộng {max(xs) - min(xs):.0f} x {max(ys) - min(ys):.0f} m; hai khúc gần nhau nhất cách {gan:.1f} m")
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                for space in area.spaces:
                    if space.type == 'VIEW_3D':
                        space.clip_end = 20000


if __name__ == "__main__":
    main()
