# =============================================================================
#  GIAI ĐOẠN 6 – NHÂN VẬT LOW-POLY + VÁN + XƯƠNG + CÁC TƯ THẾ
# -----------------------------------------------------------------------------
#  Tạo: "NguoiTruot" (bộ xương), "ThanNguoi" (thân, gắn vào xương),
#       "VanTruot" (ván longboard bánh vàng).
#  Người đứng ngang trên ván (chân trái trước), mặt hướng +X, ván chạy về +Y.
#  Mỗi tư thế là một Action (xem trong Dope Sheet > Action Editor):
#     BinhThuong, Tuck, DungThang, CarveTrai, CarvePhai, ChongTay, Te
#  Tư thế được tính bằng "IK tự viết": cho vị trí hông, hướng lưng, vị trí tay,
#  chân luôn đặt trên ván -> script tự tính góc gập gối, khuỷu tay.
#  Godot sẽ trộn các tư thế này theo thao tác của người chơi.
#  Chạy: blender --background --factory-startup --python nhan_vat.py
# =============================================================================

import bpy
import bmesh
import math
import os
from mathutils import Vector, Matrix

V = Vector
THU_MUC = os.path.dirname(os.path.abspath(__file__))

DAI = dict(hips=0.12, spine=0.20, chest=0.20, neck=0.09, head=0.20,
           upper_arm=0.29, forearm=0.27, hand=0.16, thigh=0.43, shin=0.43, foot=0.20)
CO_CHAN = 0.185                         # độ cao mắt cá khi đứng trên ván
CHAN = {"L": V((0.0, 0.26, CO_CHAN)), "R": V((0.0, -0.24, CO_CHAN))}
TRUOC = V((1, 0, 0))                     # hướng mặt người


def n(x, y, z):
    return V((x, y, z)).normalized()


# --------------------------- CÁC TƯ THẾ (đơn vị mét) -------------------------
TU_THE = {
    "BinhThuong": dict(
        hong=V((0.0, 0.0, 0.86)), lung=n(0.12, 0.02, 1), nguc=n(0.18, 0.05, 1),
        dau=n(0.05, 0.1, 1), mat=n(0.5, 1, 0),
        tay_L=V((0.15, 0.36, 0.70)), khuyu_L=n(-0.3, 1, 0),
        tay_R=V((0.10, -0.33, 0.66)), khuyu_R=n(-0.3, -1, 0),
        goi_L=n(1, 0.2, 0.3), goi_R=n(1, -0.2, 0.3)),
    "Tuck": dict(
        hong=V((-0.02, -0.06, 0.58)), lung=n(0.45, 0.6, 0.65), nguc=n(0.3, 0.85, 0.35),
        dau=n(0.05, 0.55, 0.85), mat=n(0.1, 1, 0.15),
        tay_L=V((-0.16, 0.10, 0.80)), khuyu_L=n(-0.4, 0.3, 1),
        tay_R=V((-0.18, -0.02, 0.74)), khuyu_R=n(-0.4, -0.6, 1),
        goi_L=n(1, 0.3, 0.6), goi_R=n(0.6, 1, 0.2)),
    "DungThang": dict(
        hong=V((0.0, 0.0, 0.99)), lung=n(-0.03, 0, 1), nguc=n(-0.05, 0, 1),
        dau=n(0, 0.05, 1), mat=n(0.6, 1, 0),
        tay_L=V((0.20, 0.62, 1.05)), khuyu_L=n(-0.2, 0, -1),
        tay_R=V((0.20, -0.62, 1.05)), khuyu_R=n(-0.2, 0, -1),
        goi_L=n(1, 0.1, 0.1), goi_R=n(1, -0.1, 0.1)),
    "CarvePhai": dict(       # ôm cua phía mũi chân (rẽ phải), đổ người về trước
        hong=V((0.10, 0.0, 0.78)), lung=n(0.35, 0.05, 1), nguc=n(0.45, 0.1, 1),
        dau=n(0.2, 0.2, 1), mat=n(0.7, 1, -0.2),
        tay_L=V((0.45, 0.35, 0.55)), khuyu_L=n(-0.3, 1, 0.3),
        tay_R=V((0.35, -0.30, 0.50)), khuyu_R=n(-0.3, -1, 0.3),
        goi_L=n(1, 0.1, 0.1), goi_R=n(1, -0.1, 0.1)),
    "CarveTrai": dict(       # ôm cua phía gót (rẽ trái), chổng mông ra sau
        hong=V((-0.14, 0.0, 0.74)), lung=n(0.35, 0.05, 1), nguc=n(0.4, 0.1, 1),
        dau=n(0.1, 0.15, 1), mat=n(0.4, 1, 0),
        tay_L=V((0.35, 0.30, 0.85)), khuyu_L=n(-0.3, 1, -0.2),
        tay_R=V((0.30, -0.25, 0.80)), khuyu_R=n(-0.3, -1, -0.2),
        goi_L=n(1, 0.15, 0.4), goi_R=n(1, -0.15, 0.4)),
    "ChongTay": dict(        # chống tay trái xuống đường (phanh tay / drift)
        hong=V((0.0, 0.02, 0.40)), lung=n(0.7, 0.35, 0.6), nguc=n(0.75, 0.4, 0.35),
        dau=n(0.45, 0.45, 0.75), mat=n(0.6, 0.8, -0.3),
        tay_L=V((0.50, 0.48, 0.16)), khuyu_L=n(-0.5, 0.6, 0.3), huong_tay_L=n(0.2, 0.1, -1),
        tay_R=V((0.05, -0.40, 0.62)), khuyu_R=n(-0.3, -1, 0.2),
        goi_L=n(1, 0.4, 0.5), goi_R=n(1, -0.2, 0.5)),
    "Te": dict(              # té: co người lại
        hong=V((0.0, 0.0, 0.45)), lung=n(0.7, 0, 0.7), nguc=n(0.8, 0, 0.4),
        dau=n(0.6, 0, 0.6), mat=n(1, 0, -0.5),
        tay_L=V((0.45, 0.15, 0.55)), khuyu_L=n(0, 1, -0.5),
        tay_R=V((0.45, -0.15, 0.55)), khuyu_R=n(0, -1, -0.5),
        goi_L=n(1, 0.2, 1), goi_R=n(1, -0.2, 1),
        chan_L=V((0.15, 0.20, 0.20)), chan_R=V((0.15, -0.20, 0.20))),
}

THU_TU_XUONG = ["hips", "spine", "chest", "neck", "head",
                "upper_arm.L", "forearm.L", "hand.L", "upper_arm.R", "forearm.R", "hand.R",
                "thigh.L", "shin.L", "foot.L", "thigh.R", "shin.R", "foot.R"]
CHA = {"spine": "hips", "chest": "spine", "neck": "chest", "head": "neck",
       "upper_arm.L": "chest", "forearm.L": "upper_arm.L", "hand.L": "forearm.L",
       "upper_arm.R": "chest", "forearm.R": "upper_arm.R", "hand.R": "forearm.R",
       "thigh.L": "hips", "shin.L": "thigh.L", "foot.L": "shin.L",
       "thigh.R": "hips", "shin.R": "thigh.R", "foot.R": "shin.R"}
NOI_LIEN = {"spine", "chest", "neck", "head", "forearm.L", "hand.L", "forearm.R", "hand.R",
            "shin.L", "foot.L", "shin.R", "foot.R"}


# ------------------------------- GIẢI TƯ THẾ ---------------------------------
def ik(a, dich, l1, l2, cuc):
    """IK 2 đoạn: từ gốc a với tới đích, khớp giữa lệch về phía 'cuc'."""
    v = dich - a
    d = min(max(v.length, abs(l1 - l2) + 1e-3), (l1 + l2) * 0.999)
    h = v.normalized()
    x = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    y = math.sqrt(max(l1 * l1 - x * x, 0.0))
    p = (cuc - h * cuc.dot(h)).normalized()
    giua = a + h * x + p * y
    cuoi = giua + (dich - giua).normalized() * l2
    return giua, cuoi


def giai(tt):
    """Trả về {xương: (đầu, đuôi, hướng gợi ý trục Z)}."""
    X = {}
    t, c, hd, mt = tt["lung"], tt["nguc"], tt["dau"], tt["mat"]
    P = tt["hong"]
    X["hips"] = (P, P + t * DAI["hips"], TRUOC)
    a = X["hips"][1]
    X["spine"] = (a, a + t * DAI["spine"], TRUOC)
    a = X["spine"][1]
    X["chest"] = (a, a + c * DAI["chest"], TRUOC)
    a = X["chest"][1]
    nd = (c + hd).normalized()
    X["neck"] = (a, a + nd * DAI["neck"], mt)
    a = X["neck"][1]
    X["head"] = (a, a + hd * DAI["head"], mt)

    truoc_c = (TRUOC - c * TRUOC.dot(c)).normalized()
    trai_c = c.cross(truoc_c).normalized()
    vai = X["chest"][1] - c * 0.05
    for ben, s in (("L", 1), ("R", -1)):
        goc = vai + trai_c * (0.19 * s)
        khuyu, co_tay = ik(goc, tt["tay_" + ben], DAI["upper_arm"], DAI["forearm"], tt["khuyu_" + ben])
        X["upper_arm." + ben] = (goc, khuyu, tt["khuyu_" + ben])
        X["forearm." + ben] = (khuyu, co_tay, tt["khuyu_" + ben])
        huong = tt.get("huong_tay_" + ben, (co_tay - khuyu).normalized())
        X["hand." + ben] = (co_tay, co_tay + huong * DAI["hand"], tt["khuyu_" + ben])

    truoc_h = (TRUOC - t * TRUOC.dot(t)).normalized()
    trai_h = t.cross(truoc_h).normalized()
    for ben, s in (("L", 1), ("R", -1)):
        goc = P + trai_h * (0.10 * s) - t * 0.02
        dich = tt.get("chan_" + ben, CHAN[ben])
        goi, mat_ca = ik(goc, dich, DAI["thigh"], DAI["shin"], tt["goi_" + ben])
        X["thigh." + ben] = (goc, goi, tt["goi_" + ben])
        X["shin." + ben] = (goi, mat_ca, tt["goi_" + ben])
        X["foot." + ben] = (mat_ca, mat_ca + n(1, 0, -0.05) * DAI["foot"], V((0, 0, 1)))
    return X


def khung(dau, duoi, goi_y):
    y = (duoi - dau).normalized()
    z = goi_y - y * goi_y.dot(y)
    if z.length < 1e-4:
        z = V((0, 0, 1)) - y * y.z
    z.normalize()
    x = y.cross(z)
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = dau
    return m


# -------------------------------- VẬT LIỆU -----------------------------------
def vat_lieu(ten, mau, nham=0.7, kim_loai=0.0):
    mat = bpy.data.materials.get(ten) or bpy.data.materials.new(ten)
    if mat.node_tree is None:
        mat.use_nodes = True
    b = mat.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*mau, 1)
    b.inputs["Roughness"].default_value = nham
    b.inputs["Metallic"].default_value = kim_loai
    mat.diffuse_color = (*mau, 1)
    return mat


VL = [("Ao_Trang", (0.88, 0.88, 0.86), 0.85, 0.0), ("Quan_Toi", (0.07, 0.085, 0.13), 0.85, 0.0),
      ("Da", (0.80, 0.57, 0.44), 0.55, 0.0), ("Mu_Bao_Hiem", (0.88, 0.30, 0.06), 0.22, 0.0),
      ("Gang_Tay", (0.06, 0.06, 0.065), 0.7, 0.0), ("Puck", (0.85, 0.85, 0.83), 0.4, 0.0),
      ("Giay", (0.12, 0.12, 0.13), 0.8, 0.0), ("De_Giay", (0.92, 0.91, 0.87), 0.7, 0.0),
      ("Grip", (0.05, 0.05, 0.055), 0.95, 0.0), ("Go_Van", (0.74, 0.55, 0.34), 0.6, 0.0),
      ("Hinh_Van", (0.08, 0.40, 0.48), 0.5, 0.0), ("Banh_Vang", (0.98, 0.72, 0.06), 0.4, 0.0),
      ("Loi_Banh", (0.94, 0.94, 0.92), 0.45, 0.0), ("Truc_Kim_Loai", (0.66, 0.67, 0.70), 0.28, 0.9),
      ("Dem_Cao_Su", (0.95, 0.38, 0.08), 0.6, 0.0), ("Toc", (0.08, 0.06, 0.05), 0.8, 0.0),
      ("Ao_Soc", (0.08, 0.40, 0.48), 0.8, 0.0), ("Kinh_Mu", (0.04, 0.045, 0.06), 0.06, 0.6),
      ("Soc_Mu", (0.95, 0.95, 0.93), 0.25, 0.0), ("Bao_Goi", (0.05, 0.05, 0.055), 0.5, 0.0),
      ("Day_Giay", (0.95, 0.95, 0.93), 0.8, 0.0), ("Gang_Vien", (0.95, 0.42, 0.08), 0.6, 0.0),
      ("Hinh_Van2", (0.95, 0.45, 0.10), 0.5, 0.0), ("Lot_Banh", (0.10, 0.10, 0.11), 0.4, 0.5),
      ("Quan_Gau", (0.16, 0.20, 0.30), 0.85, 0.0)]
MI = {ten: i for i, (ten, *_) in enumerate(VL)}


# ------------------------------- DỰNG HÌNH -----------------------------------
class Dung:
    """Bộ dựng hình: ống (loft) qua các vòng tròn/elip, hộp, cầu – có trọng số xương."""

    def __init__(self, nhom=None):
        self.bm = bmesh.new()
        self.dl = self.bm.verts.layers.deform.verify()
        self.nhom = nhom or {}
        self.bay = self.bm.verts.layers.float.new("bay")   # độ bay của vải: 0 dính người, 1 vạt áo tự do

    def _w(self, v, w):
        if isinstance(w, str):
            w = {w: 1.0}
        for ten, a in (w or {}).items():
            if ten in self.nhom:
                v[self.dl][self.nhom[ten]] = a

    def ong(self, vong, mat, seg=12, nap_dau=False, nap_cuoi=False, muot=True, bay=None):
        """vong: [(M_khung, rx, rz, trong_so)], vòng nằm trên mặt XZ cục bộ của khung.
        bay: độ bay của vải cho từng vòng (áo bay theo gió trong game)."""
        cac = []
        for i_vong, (M, rx, rz, w) in enumerate(vong):
            r = []
            for k in range(seg):
                a = 2 * math.pi * k / seg
                v = self.bm.verts.new(M @ V((rx * math.cos(a), 0.0, rz * math.sin(a))))
                self._w(v, w)
                if bay:
                    v[self.bay] = bay[i_vong]
                r.append(v)
            cac.append(r)
        mats = mat if isinstance(mat, list) else [mat] * (len(cac) - 1)
        for i in range(len(cac) - 1):
            for k in range(seg):
                f = self.bm.faces.new((cac[i][k], cac[i][(k + 1) % seg], cac[i + 1][(k + 1) % seg], cac[i + 1][k]))
                f.material_index = MI[mats[i]]
                f.smooth = muot
        for dung, r, mt in ((nap_dau, cac[0], mats[0]), (nap_cuoi, cac[-1], mats[-1])):
            if dung:
                f = self.bm.faces.new(r)
                f.material_index = MI[mt]
                f.smooth = muot

    def hop(self, M, tam, co, mat, w=None):
        m = M @ Matrix.Translation(tam) @ Matrix.Diagonal((*co, 1))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)
        for v in res["verts"]:
            self._w(v, w)
            for f in v.link_faces:
                f.material_index = MI[mat]

    def cau(self, M, tam, r, mat, w=None, s=(1, 1, 1), sub=2, cat_duoi=None, giu=None, mat_theo=None, uv=None,
            bien_dang=None):
        """Cầu (elip) trong khung M. giu(p_cuc_bo) -> False thì bỏ đỉnh đó.
        mat_theo(tam_mat_cuc_bo) -> tên vật liệu cho từng mặt (vd. sọc trên mũ).
        uv=(kinh_tuyen, vi_tuyen): dùng lưới kinh-vĩ tuyến (cực theo trục Y) -> mép vùng màu thẳng, gọn."""
        m = M @ Matrix.Translation(tam) @ Matrix.Diagonal((*s, 1))
        if uv:
            res = bmesh.ops.create_uvsphere(self.bm, u_segments=uv[0], v_segments=uv[1], radius=r,
                                            matrix=m @ Matrix.Rotation(-math.pi / 2, 4, 'X'))
        else:
            res = bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=r, matrix=m)
        vs = res["verts"]
        Mi = M.inverted()
        if bien_dang:           # uốn hình: hàm nhận/trả toạ độ cục bộ
            for v in vs:
                v.co = M @ bien_dang(Mi @ v.co)
        if cat_duoi is not None or giu is not None:
            xoa = [v for v in vs if (cat_duoi is not None and (Mi @ v.co).y < cat_duoi)
                   or (giu is not None and not giu(Mi @ v.co))]
            bmesh.ops.delete(self.bm, geom=xoa, context='VERTS')
            vs = [v for v in vs if v.is_valid]
        mats = set()
        for v in vs:
            self._w(v, w)
            mats.update(v.link_faces)
        for f in mats:
            ten = mat
            if mat_theo:
                ten = mat_theo(Mi @ f.calc_center_median()) or mat
            f.material_index = MI[ten]
            f.smooth = True

    def tru(self, M, r, dai, mat, w=None, seg=12, r2=None):
        """Trụ tròn dọc trục Y cục bộ của M, từ y=0 tới y=dai."""
        self.ong([(M, r, r, w), (T(M, y=dai), r2 if r2 else r, r2 if r2 else r, w)], mat, seg=seg,
                 nap_dau=True, nap_cuoi=True)

    def xong(self):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        # Độ bay của vải ghi vào UV (u = độ bay) -> shader áo trong Godot đọc UV.x
        uv = self.bm.loops.layers.uv.verify()
        for f in self.bm.faces:
            for lp in f.loops:
                lp[uv].uv = (lp.vert[self.bay], 0.0)
        return self.bm


def T(M, x=0.0, y=0.0, z=0.0):
    return M @ Matrix.Translation((x, y, z))


def dung_than(arm_obj, nhom_idx):
    """Người trượt downhill: mũ liền hàm có kính, áo phông (vạt bay theo gió), quần jean có
    bảo vệ gối, găng trượt có puck, giày skate đế trắng. Mỗi vòng (ring) gắn vào xương."""
    B = {b.name: b.matrix_local.copy() for b in arm_obj.data.bones}
    d = Dung(nhom_idx)
    H, Sp, C = B["hips"], B["spine"], B["chest"]
    HS = {"hips": 0.5, "spine": 0.5}
    SC = {"spine": 0.5, "chest": 0.5}

    # --- Quần: đáy quần -> cạp ---
    d.ong([(T(H, y=-0.095), 0.13, 0.10, "hips"), (T(H, y=-0.05), 0.158, 0.114, "hips"),
           (T(H, y=0.01), 0.168, 0.12, "hips"), (T(H, y=0.07), 0.166, 0.118, "hips"),
           (T(H, y=0.11), 0.16, 0.114, HS)], "Quan_Toi", seg=20, nap_dau=True)

    # --- Áo phông: vạt hơi xoè, eo, ngực nở, vai xuôi; một sọc màu ngang ngực ---
    vong_ao = [(T(H, y=-0.005, z=0.004), 0.188, 0.137, "hips"),       # vạt rộng hơn quần ~2 cm
               (T(H, y=0.07), 0.179, 0.128, "hips"),
               (T(Sp, y=0.04), 0.163, 0.115, "spine"),
               (T(Sp, y=0.14, z=0.004), 0.166, 0.117, "spine"),
               (T(C, y=0.0, z=0.010), 0.176, 0.124, SC),
               (T(C, y=0.06, z=0.016), 0.188, 0.131, "chest"),
               (T(C, y=0.11, z=0.014), 0.198, 0.130, "chest"),
               (T(C, y=0.155, z=0.008), 0.200, 0.122, "chest"),
               (T(C, y=0.19, z=0.0), 0.19, 0.11, "chest"),
               (T(C, y=0.215, z=-0.004), 0.12, 0.08, "chest"),
               (T(C, y=0.232, z=-0.004), 0.072, 0.062, "chest")]
    mat_ao = ["Ao_Trang"] * (len(vong_ao) - 1)
    mat_ao[5] = "Ao_Soc"
    d.ong(vong_ao, mat_ao, seg=22, nap_cuoi=True,
          bay=[1.0, 0.68, 0.38, 0.16, 0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])

    # --- Cổ ---
    N_, Hd = B["neck"], B["head"]
    d.ong([(T(N_, y=-0.03), 0.056, 0.052, "neck"), (T(N_, y=0.05), 0.05, 0.047, "neck"),
           (T(N_, y=0.11), 0.05, 0.048, {"neck": 0.4, "head": 0.6})], "Da", seg=14)

    # --- Mũ bảo hiểm downhill liền hàm (trục Z cục bộ của đầu = hướng mặt) ---
    TAM_MU = (0.0, 0.092, 0.0)
    S_MU = (0.93, 1.04, 1.1)
    R_MU = 0.13

    def chuan(p):           # toạ độ trên mặt cầu đơn vị (bỏ co giãn elip)
        return Vector(((p.x - TAM_MU[0]) / S_MU[0], (p.y - TAM_MU[1]) / S_MU[1],
                       (p.z - TAM_MU[2]) / S_MU[2])) / R_MU

    def vung_mu(p):         # kính chắn gió phía trước, hai sọc trắng dọc đỉnh mũ
        q = chuan(p)
        phuong = math.atan2(q.x, q.z)          # 0 = thẳng phía trước mặt
        if abs(phuong) < 0.95 and -0.36 < q.y < 0.15:
            return "Kinh_Mu"
        if 0.09 < abs(q.x) < 0.22 and q.y > 0.35:
            return "Soc_Mu"
        return None

    def ss_(a, b, x):
        t = max(0.0, min(1.0, (x - a) / (b - a)))
        return t * t * (3 - 2 * t)

    def uon_mu(p):
        # mũ downhill: cằm nhô ra trước, đuôi khí động kéo dài ra sau-xuống, đáy hơi dẹt
        q = chuan(p)
        p = p.copy()
        cam = ss_(0.0, -0.75, q.y) * ss_(-0.1, 0.8, q.z)
        p.z += 0.03 * cam
        p.y += 0.012 * cam
        duoi = ss_(-0.2, -0.95, q.z) * ss_(0.5, -0.2, q.y)
        p.z -= 0.05 * duoi
        p.y -= 0.02 * duoi
        p.x *= 1.0 - 0.25 * duoi
        return p

    # vật liệu chọn theo vị trí TRƯỚC khi uốn (mat_theo nhận toạ độ đã uốn -> tính ngược gần đúng
    # bằng chính chuan(), sai lệch nhỏ vì phần kính không bị uốn nhiều)
    d.cau(Hd, TAM_MU, R_MU, "Mu_Bao_Hiem", "head", s=S_MU, uv=(40, 24), bien_dang=uon_mu,
          giu=lambda p: chuan(p).y > -0.86, mat_theo=vung_mu)

    for s in ("L", "R"):
        sx = 1 if s == "L" else -1
        U, F, Hn = B["upper_arm." + s], B["forearm." + s], B["hand." + s]
        Th, Sh, Ft = B["thigh." + s], B["shin." + s], B["foot." + s]
        u, f_, h_ = "upper_arm." + s, "forearm." + s, "hand." + s
        th, sh, ft = "thigh." + s, "shin." + s, "foot." + s

        # Tay áo: phủ vai, rộng, cổ tay áo bay nhẹ
        d.ong([(T(U, y=-0.045), 0.02, 0.02, {"chest": 0.6, u: 0.4}),          # đỉnh vai khép tròn
               (T(U, y=-0.02), 0.052, 0.05, {"chest": 0.5, u: 0.5}),
               (T(U, y=0.03), 0.07, 0.066, {"chest": 0.2, u: 0.8}),
               (T(U, y=0.10), 0.072, 0.068, u), (T(U, y=0.15), 0.075, 0.071, u),
               (T(U, y=0.165), 0.076, 0.072, u)], "Ao_Trang", seg=16, bay=[0.0, 0.0, 0.0, 0.2, 0.5, 0.6], nap_dau=True)
        # Cánh tay: bắp tay, khuỷu, cẳng tay thon dần
        d.ong([(T(U, y=0.11), 0.046, 0.044, u), (T(U, y=0.17), 0.047, 0.046, u),
               (T(U, y=0.24), 0.041, 0.039, u), (T(U, y=0.29), 0.038, 0.036, {u: 0.5, f_: 0.5}),
               (T(F, y=0.05), 0.042, 0.038, f_), (T(F, y=0.12), 0.04, 0.034, f_),
               (T(F, y=0.20), 0.032, 0.027, f_), (T(F, y=0.25), 0.029, 0.024, f_)], "Da", seg=14)
        # Găng trượt: cổ găng viền cam, lòng bàn tay, ngón gộp, ngón cái
        d.ong([(T(Hn, y=-0.05), 0.037, 0.031, {f_: 0.6, h_: 0.4}), (T(Hn, y=-0.02), 0.039, 0.032, {f_: 0.3, h_: 0.7}),
               (T(Hn, y=0.0), 0.039, 0.03, h_), (T(Hn, y=0.05), 0.046, 0.024, h_),
               (T(Hn, y=0.095), 0.048, 0.022, h_), (T(Hn, y=0.13), 0.045, 0.019, h_),
               (T(Hn, y=0.165), 0.037, 0.016, h_), (T(Hn, y=0.185), 0.022, 0.011, h_)],
              ["Gang_Vien", "Gang_Tay", "Gang_Tay", "Gang_Tay", "Gang_Tay", "Gang_Tay", "Gang_Tay"],
              seg=14, nap_dau=True, nap_cuoi=True)
        M_cai = T(Hn, x=sx * 0.04, y=0.035, z=-0.004) @ Matrix.Rotation(-sx * 0.6, 4, 'Z')
        d.ong([(M_cai, 0.016, 0.014, h_), (T(M_cai, y=0.045), 0.014, 0.012, h_),
               (T(M_cai, y=0.07), 0.009, 0.008, h_)], "Gang_Tay", seg=10, nap_cuoi=True)
        # Puck trượt (miếng nhựa trắng bo tròn ở lòng bàn tay)
        d.cau(Hn, (0.0, 0.085, -0.025), 1.0, "Puck", h_, s=(0.046, 0.068, 0.010), sub=2)
        d.cau(Hn, (0.0, 0.17, -0.016), 1.0, "Puck", h_, s=(0.03, 0.02, 0.007), sub=1)   # puck đầu ngón

        # Chân quần jean: đùi -> gối -> ống côn -> gấu gập
        d.ong([(T(Th, y=-0.05), 0.098, 0.098, {"hips": 0.5, th: 0.5}), (T(Th, y=0.05), 0.09, 0.09, th),
               (T(Th, y=0.18), 0.082, 0.079, th), (T(Th, y=0.32), 0.07, 0.068, th),
               (T(Th, y=0.43), 0.064, 0.064, {th: 0.5, sh: 0.5}),
               (T(Sh, y=0.08), 0.063, 0.061, sh), (T(Sh, y=0.20), 0.058, 0.056, sh),
               (T(Sh, y=0.33), 0.056, 0.054, sh), (T(Sh, y=0.385), 0.062, 0.06, sh),
               (T(Sh, y=0.415), 0.064, 0.062, sh)],
              ["Quan_Toi"] * 8 + ["Quan_Gau"], seg=16)
        # Bảo vệ gối: vỏ cứng phía trước gối + dây đai
        d.cau(Th, (0.0, 0.43, 0.052), 1.0, "Bao_Goi", {th: 0.5, sh: 0.5}, s=(0.062, 0.085, 0.032), sub=2,
              giu=lambda p: p.z > 0.035)
        for yy, M_ in ((0.36, Th), (0.07, Sh)):
            ww = th if M_ is Th else sh
            d.ong([(T(M_, y=yy - 0.012), 0.073 if M_ is Th else 0.066, 0.072 if M_ is Th else 0.064, ww),
                   (T(M_, y=yy + 0.012), 0.073 if M_ is Th else 0.066, 0.072 if M_ is Th else 0.064, ww)],
                  "Bao_Goi", seg=16)

        # Giày skate: thân đen, đế trắng bo tròn, dây giày trắng
        # thân giày: đáy mọi vòng nằm ngay trên đế (z ≈ -0.066) để đế trắng lộ ra quanh giày
        vong_giay = [(T(Ft, y=yy, z=-0.066 + rz), rx, rz, ft) for yy, rx, rz in
                     ((-0.088, 0.04, 0.048), (-0.07, 0.049, 0.058), (-0.02, 0.053, 0.06), (0.04, 0.054, 0.05),
                      (0.10, 0.054, 0.038), (0.15, 0.051, 0.029), (0.185, 0.044, 0.022), (0.205, 0.03, 0.015))]
        d.ong(vong_giay, ["Giay"] * 5 + ["De_Giay"] * 2, seg=16, nap_dau=True, nap_cuoi=True)   # mũi giày cao su trắng
        vong_de = [(T(Ft, y=yy, z=-0.078), rx, 0.014, ft) for yy, rx in
                   ((-0.098, 0.036), (-0.085, 0.052), (-0.03, 0.058), (0.05, 0.059), (0.13, 0.058),
                    (0.18, 0.05), (0.203, 0.036), (0.212, 0.018))]
        d.ong(vong_de, "De_Giay", seg=16, nap_dau=True, nap_cuoi=True)
        for k in range(4):
            yy = 0.0 + k * 0.03
            d.hop(Ft, (0.0, yy, -0.066 + (0.119 - k * 0.0105)), (0.044, 0.009, 0.006), "Day_Giay", ft)
        # cổ giày nối ống quần
        d.ong([(T(Sh, y=0.37), 0.054, 0.052, sh), (T(Ft, y=-0.03, z=0.0), 0.05, 0.05, ft)], "Giay", seg=14)
    return d.xong()


def dung_van():
    """Ván downhill: mặt ván bo cạnh, lõm giữa, hai đầu vểnh; trục bánh (đế, kingpin, đệm cao su,
    càng trục, trục bánh, ốc), bánh xe 70 mm bo môi, lõi trắng."""
    d = Dung()
    I = Matrix.Identity(4)
    bm = d.bm
    a, b, n_mu, so = 0.124, 0.49, 3.6, 72

    def cao_mat(x, y):        # lõm giữa + vểnh hai đầu
        return 0.006 * (abs(x) / a) ** 2 + 0.035 * max(0.0, (abs(y) - 0.37) / 0.12) ** 2

    vien = []
    for k in range(so):
        t = 2 * math.pi * k / so
        c, s_ = math.cos(t), math.sin(t)
        vien.append((a * math.copysign(abs(c) ** (2 / n_mu), c), b * math.copysign(abs(s_) ** (2 / n_mu), s_)))
    z_tren, z_duoi = 0.117, 0.104

    def vong(k_co, dz):
        return [bm.verts.new((x * k_co, y * (1 - (1 - k_co) * 0.4), dz + cao_mat(x, y))) for x, y in vien]

    lop = [vong(0.965, z_tren), vong(1.0, z_tren - 0.004), vong(1.0, z_duoi + 0.003), vong(0.97, z_duoi)]

    def mat_luoi(vien_ngoai, k_ngoai, dz, mat, lat):
        # mặt ván dạng lưới vòng đồng tâm (không dùng 1 đa giác lớn: đuôi vểnh làm đa giác cong,
        # mặt trên và mặt dưới chia tam giác khác nhau -> đáy lòi lên trên)
        vongs = [vien_ngoai]
        for k in (0.85, 0.7, 0.55, 0.4, 0.25, 0.1):
            kk = k * k_ngoai
            vongs.append([bm.verts.new((x * kk, y * kk, dz + cao_mat(x * kk, y * kk))) for x, y in vien])
        for i in range(len(vongs) - 1):
            for k in range(so):
                q = (vongs[i][k], vongs[i][(k + 1) % so], vongs[i + 1][(k + 1) % so], vongs[i + 1][k])
                f = bm.faces.new(q[::-1] if lat else q)
                f.material_index = MI[mat]; f.smooth = True
        f = bm.faces.new(vongs[-1][::-1] if lat else vongs[-1]); f.material_index = MI[mat]; f.smooth = True

    mat_luoi(lop[0], 0.965, z_tren, "Grip", False)
    mat_luoi(lop[3], 0.97, z_duoi, "Hinh_Van", True)
    for i in range(3):
        for k in range(so):
            f = bm.faces.new((lop[i + 1][k], lop[i + 1][(k + 1) % so], lop[i][(k + 1) % so], lop[i][k]))
            f.material_index = MI["Grip" if i == 0 else "Go_Van"]
            f.smooth = True
    # Hình dưới đáy ván: dải cam chéo + hình thoi
    def mieng(diem, mat, dz=-0.0006):
        vs = [bm.verts.new((x, y, z_duoi + dz + cao_mat(x, y))) for x, y in diem]
        f = bm.faces.new(vs[::-1]); f.material_index = MI[mat]
    mieng([(-0.11, -0.05), (0.11, 0.03), (0.11, 0.10), (-0.11, 0.02)], "Hinh_Van2")
    mieng([(0.0, -0.20), (0.06, -0.13), (0.0, -0.06), (-0.06, -0.13)], "Soc_Mu")

    for y0 in (0.34, -0.34):
        sy = 1 if y0 > 0 else -1
        # đế trục bắt ốc vào ván
        d.hop(I, (0, y0, 0.098), (0.062, 0.088, 0.009), "Truc_Kim_Loai")
        for dx in (-0.02, 0.02):
            for dy in (-0.03, 0.03):
                d.tru(Matrix.Translation((dx, y0 + dy, 0.1215)) @ Matrix.Rotation(-math.pi / 2, 4, 'X'),
                      0.004, 0.002, "Truc_Kim_Loai", seg=6)
        # kingpin nghiêng + 2 đệm cao su
        huong_k = Vector((0.0, -sy * 0.56, -0.83)).normalized()     # chĩa xuống, nghiêng vào giữa ván
        M_k = Matrix.Translation((0, y0 + sy * 0.012, 0.094)) @ huong_k.to_track_quat('Y', 'Z').to_matrix().to_4x4()
        d.tru(M_k, 0.0045, 0.05, "Truc_Kim_Loai", seg=8)
        d.tru(T(M_k, y=0.004), 0.013, 0.012, "Dem_Cao_Su", seg=12)
        d.tru(T(M_k, y=0.026), 0.012, 0.011, "Dem_Cao_Su", seg=12)
        # càng trục: thân tam giác thon, nối xuống trục bánh
        M_c = Matrix.Translation((0, y0, 0.045)) @ Matrix.Rotation(math.pi / 2, 4, 'Z')
        d.ong([(T(M_c, y=yy), rx, rz, None) for yy, rx, rz in
               ((-0.105, 0.007, 0.007), (-0.09, 0.011, 0.011), (-0.04, 0.012, 0.016),
                (0.0, 0.015, 0.024), (0.04, 0.012, 0.016), (0.09, 0.011, 0.011), (0.105, 0.007, 0.007))],
              "Truc_Kim_Loai", seg=12, nap_dau=True, nap_cuoi=True)
        # trục bánh
        d.tru(Matrix.Translation((-0.155, y0, 0.036)) @ Matrix.Rotation(-math.pi / 2, 4, 'Z'),
              0.004, 0.31, "Truc_Kim_Loai", seg=8)
        for x in (0.124, -0.124):
            sx = 1 if x > 0 else -1
            R = Matrix.Rotation(-math.pi / 2, 4, 'Z')
            # bánh: môi bo tròn, mặt tiếp đất phẳng
            vb = [(Matrix.Translation((x + sx * dx, y0, 0.036)) @ R, r, r, None) for dx, r in
                  ((-0.026, 0.024), (-0.025, 0.030), (-0.021, 0.0345), (-0.012, 0.036), (0.012, 0.036),
                   (0.021, 0.0345), (0.025, 0.030), (0.026, 0.024))]
            d.ong(vb, "Banh_Vang", seg=24, nap_dau=True, nap_cuoi=True)
            # lõi bánh + vòng bi + ốc
            d.ong([(Matrix.Translation((x + sx * 0.0262, y0, 0.036)) @ R, 0.021, 0.021, None),
                   (Matrix.Translation((x + sx * 0.0275, y0, 0.036)) @ R, 0.017, 0.017, None)],
                  "Loi_Banh", seg=16, nap_cuoi=True)
            d.tru(Matrix.Translation((x + sx * 0.027, y0, 0.036)) @ R @ Matrix.Rotation(0 if sx > 0 else math.pi, 4, 'Z'),
                  0.011, 0.0025, "Lot_Banh", seg=12)
            d.tru(Matrix.Translation((x + sx * 0.029, y0, 0.036)) @ R @ Matrix.Rotation(0 if sx > 0 else math.pi, 4, 'Z'),
                  0.006, 0.005, "Truc_Kim_Loai", seg=6)
    return d.xong()


# ---------------------------------- MAIN -------------------------------------
def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    mats = [vat_lieu(t, m, nham=nh, kim_loai=km) for t, m, nh, km in VL]

    # --- Xương ở tư thế nghỉ = BinhThuong ---
    arm = bpy.data.armatures.new("NguoiTruot")
    arm_obj = bpy.data.objects.new("NguoiTruot", arm)
    sc.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode='EDIT')
    nghi = giai(TU_THE["BinhThuong"])
    for ten in THU_TU_XUONG:
        dau, duoi, goi_y = nghi[ten]
        eb = arm.edit_bones.new(ten)
        eb.head, eb.tail = dau, duoi
        eb.align_roll(goi_y)
        if ten in CHA:
            eb.parent = arm.edit_bones[CHA[ten]]
            eb.use_connect = ten in NOI_LIEN
    bpy.ops.object.mode_set(mode='OBJECT')

    # --- Thân người, gắn cứng từng phần vào xương ---
    than = bpy.data.meshes.new("ThanNguoi")
    than_obj = bpy.data.objects.new("ThanNguoi", than)
    sc.collection.objects.link(than_obj)
    nhom = {ten: than_obj.vertex_groups.new(name=ten).index for ten in THU_TU_XUONG}
    bm = dung_than(arm_obj, nhom)
    bm.to_mesh(than); bm.free()
    for m in mats:
        than.materials.append(m)
    than_obj.parent = arm_obj
    mod = than_obj.modifiers.new("Xuong", 'ARMATURE')
    mod.object = arm_obj

    van = bpy.data.meshes.new("VanTruot")
    bm = dung_van(); bm.to_mesh(van); bm.free()
    for m in mats:
        van.materials.append(m)
    van_obj = bpy.data.objects.new("VanTruot", van)
    sc.collection.objects.link(van_obj)

    # --- Mỗi tư thế -> một Action ---
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode='POSE')
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    arm_obj.animation_data_create()
    for ten_tt, tt in TU_THE.items():
        act = bpy.data.actions.new(ten_tt)
        act.use_fake_user = True
        arm_obj.animation_data.action = act
        X = giai(tt)
        for ten in THU_TU_XUONG:
            dau, duoi, goi_y = X[ten]
            arm_obj.pose.bones[ten].matrix = khung(dau, duoi, goi_y)
            bpy.context.view_layer.update()
        for pb in arm_obj.pose.bones:
            for f in (1, 2):
                pb.keyframe_insert("rotation_quaternion", frame=f)
                pb.keyframe_insert("location", frame=f)
        # Giữ action trong một dải NLA (tắt tiếng) để exporter thấy chắc chắn
        tr = arm_obj.animation_data.nla_tracks.new()
        tr.name = ten_tt
        tr.strips.new(ten_tt, 1, act)
        tr.mute = True
    arm_obj.animation_data.action = bpy.data.actions["BinhThuong"]
    bpy.ops.object.mode_set(mode='OBJECT')
    sc.frame_start, sc.frame_end = 1, 2

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(THU_MUC, "nhan_vat.blend"))

    # --- Xuất sang Godot ---
    assets = os.path.join(os.path.dirname(THU_MUC), "godot", "assets")
    os.makedirs(assets, exist_ok=True)
    bpy.ops.object.select_all(action='DESELECT')
    for o in (arm_obj, than_obj, van_obj):
        o.select_set(True)
    duong = os.path.join(assets, "nhan_vat.glb")
    bpy.ops.export_scene.gltf(filepath=duong, export_format='GLB', use_selection=True,
                              export_animations=True, export_animation_mode='ACTIONS',
                              export_skins=True, export_apply=False, export_yup=True)
    print(f"[NhanVat] Xuất {duong} ({os.path.getsize(duong) // 1024} KB)")


main()
