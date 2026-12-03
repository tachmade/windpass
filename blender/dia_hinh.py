# =============================================================================
#  GIAI ĐOẠN 3 – SƯỜN NÚI NGHIÊNG 45°, BÃI CỎ THOẢI, RỪNG NHIỀU LOẠI CÂY
#  (chạy SAU duong_deo.py – dùng các điểm tim đường trong scene["duong"])
# -----------------------------------------------------------------------------
#  - Sườn núi: mặt nghiêng đi qua con đường (mỗi điểm tim đường "đề xuất" một
#    mặt phẳng nghiêng qua nó; trộn theo khoảng cách -> mặt núi liền mạch).
#  - Gò, khe lớn và vài vùng mấp mô nhỏ.
#  - Sát đường: nền phẳng 4,3 m; ở một số đoạn có BÃI CỎ THOẢI rộng thêm tới
#    8 m (ra đó chỉ bị chậm lại), sau đó ta-luy cỏ hòa vào sườn núi.
#  - Rừng từng mảng gồm: thông (có cành kim), phong lá xanh, bạch dương lá
#    vàng; tán lá làm bằng nhiều "mảng lá" có hình lá thật (ảnh PNG vẽ bằng code).
#  - Xuất bản đồ độ cao (do_cao.bin) để Godot biết mặt đất ở đâu (bay, rơi, chạm đất).
# =============================================================================

import bpy
import bmesh
import math
import os
import random
import json
import struct
import zlib
import numpy as np
from mathutils import Vector, Matrix, noise

HAT_GIONG = 7
Z_DAY = 0.0                 # đáy thung lũng (tính lại trong main)
NEN = 4.3                   # nửa bề rộng nền đường (nhựa 3 m + lề cỏ 1,3 m)
RONG_DONG = 8.0             # bãi cỏ thoải rộng thêm tối đa
BUOC_LUOI = 2.5
ASSETS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "godot", "assets")

MAU = {
    "Dat_Nui":        (0.30, 0.42, 0.16),
    "Than_Cay":       (0.24, 0.16, 0.10),
    "Than_Bach_Duong": (0.86, 0.85, 0.80),
    "Vet_Bach_Duong": (0.10, 0.09, 0.08),
    "La_Thong":       (0.07, 0.22, 0.10),
    "Loi_Thong":      (0.018, 0.05, 0.025),
    "La_Phong_Trong": (0.10, 0.25, 0.06),
    "La_Vang_Trong":  (0.62, 0.45, 0.06),
    "La_Bui":         (0.16, 0.32, 0.08),
    "Da_Tang":        (0.42, 0.40, 0.37),
    "Nui_Xa":         (0.25, 0.33, 0.30),
}

# ------------------------------- TIỆN ÍCH ------------------------------------
def vat_lieu(ten, nham=0.9):
    mau = MAU[ten]
    mat = bpy.data.materials.get(ten) or bpy.data.materials.new(ten)
    if mat.node_tree is None:
        mat.use_nodes = True
    b = mat.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*mau, 1.0)
    b.inputs["Roughness"].default_value = nham
    mat.diffuse_color = (*mau, 1.0)
    return mat


def bo_suu_tap(ten):
    col = bpy.data.collections.get(ten)
    if col is None:
        col = bpy.data.collections.new(ten)
        bpy.context.scene.collection.children.link(col)
    return col


def xoa_doi_tuong(ten):
    obj = bpy.data.objects.get(ten)
    if obj:
        data = obj.data
        bpy.data.objects.remove(obj, do_unlink=True)
        if isinstance(data, bpy.types.Mesh) and data.users == 0:
            bpy.data.meshes.remove(data)


def tao_mesh(ten, bm, col, mats):
    me = bpy.data.meshes.new(ten)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    obj = bpy.data.objects.new(ten, me)
    col.objects.link(obj)
    return obj


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def fbm(x, y, ty_le, tang=4, lech=0.0):
    tong = np.zeros_like(x)
    bd, chuan = 1.0, 0.0
    for k in range(tang):
        f = (2 ** k) / ty_le
        tong += bd * np.array([noise.noise(Vector((a * f + lech, b * f - lech, 0.37 + k))) for a, b in zip(x, y)])
        chuan += bd
        bd *= 0.5
    return tong / chuan


# ------------------------------- SƯỜN NÚI ------------------------------------
class SuonNui:
    def __init__(self, d):
        p = np.array(d["pts"])
        self.P = p
        self.tan = d["tan"]
        self.them = d["them"]
        self.dai = d["dai"]
        self.z_dinh = p[:, 2].max() + 95.0
        global Z_DAY
        Z_DAY = p[:, 2].min() - 150.0
        self.z_day = Z_DAY
        self.y_day = p[:, 1].mean() + (Z_DAY - p[:, 2].mean()) / self.tan
        self.y_doi = self.y_day - 550.0
        tx = np.gradient(p[:, 0]); ty = np.gradient(p[:, 1])
        n = np.hypot(tx, ty)
        self.T = np.stack([tx / n, ty / n], 1)
        self.R = np.stack([self.T[:, 1], -self.T[:, 0]], 1)    # bên phải hướng đi
        # Bãi cỏ thoải: chỗ nào, bên nào (nhiễu dọc theo đường), tránh 2 đầu đường
        s = np.arange(len(p)) * 2.0
        self.dong = np.zeros((len(p), 2))
        for j, lech in enumerate((1.7, 8.3)):
            nn = np.array([noise.noise(Vector((v / 95.0, lech, 0.4))) for v in s])
            self.dong[:, j] = ss(0.12, 0.42, nn)

    def tu_nhien(self, x, y):
        """Mặt núi tự nhiên (chưa cắt nền). Trả về z, khoảng cách tới tim, chỉ số điểm gần nhất."""
        P = self.P
        M = len(x)
        z = np.empty(M); dmin = np.empty(M); idx = np.empty(M, dtype=int)
        for a in range(0, M, 3000):
            b = min(M, a + 3000)
            dx = x[a:b, None] - P[None, :, 0]
            dy = y[a:b, None] - P[None, :, 1]
            d2 = dx * dx + dy * dy
            w = 1.0 / (d2 + 400.0) ** 2
            zp = P[None, :, 2] + self.tan * dy
            z[a:b] = (w * zp).sum(1) / w.sum(1)
            k = d2.argmin(1)
            idx[a:b] = k
            dmin[a:b] = np.sqrt(d2[np.arange(b - a), k])
        dinh = self.z_dinh + 60.0 * fbm(x, y, 420.0, 3, 4.0)
        z = smin(z, dinh, 35.0)
        doi = self.z_day + np.clip(0.42 * (self.y_doi - y), 0, 420) + 25.0 * fbm(x, y, 260.0, 3, 6.0)
        z = smax(z, doi, 40.0)
        go = 16.0 * fbm(x, y, 330.0, 3, 1.0)
        vung = ss(0.0, 0.35, fbm(x, y, 520.0, 2, 8.0) + 0.15)
        mo = vung * (6.0 * fbm(x, y, 95.0, 3, 2.0)) + 1.8 * fbm(x, y, 24.0, 2, 3.0)
        z = z + ss(12.0, 80.0, dmin) * go + ss(7.0, 30.0, dmin) * mo
        return z, dmin, idx

    def nen_tai(self, x, y, k):
        """Bề rộng nền (kể cả bãi cỏ thoải) ở phía của điểm (x, y)."""
        ben = ((x - self.P[k, 0]) * self.R[k, 0] + (y - self.P[k, 1]) * self.R[k, 1]) > 0
        m = np.where(ben, self.dong[k, 0], self.dong[k, 1])
        return NEN + RONG_DONG * m

    def do_cao(self, x, y):
        z, d, k = self.tu_nhien(x, y)
        zr = self.P[k, 2] - 0.12
        nen = self.nen_tai(x, y, k)
        g = np.where(d < nen, 0.10 * ss(NEN, nen + 0.01, d), 0.10 + 0.90 * ss(nen, nen + 14.0, d))
        return zr + (z - zr) * g, d, nen

    def ben_doc(self):
        P, R = self.P, self.R
        zp, _, _ = self.tu_nhien(P[:, 0] + R[:, 0] * 12, P[:, 1] + R[:, 1] * 12)
        zt, _, _ = self.tu_nhien(P[:, 0] - R[:, 0] * 12, P[:, 1] - R[:, 1] * 12)
        kq = np.where(zp < zt - 5.0, 1, np.where(zt < zp - 5.0, -1, 0))
        return [int(v) for v in kq]


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def luoi_truc(lo, hi, buoc, xa_lo, xa_hi):
    giua = np.arange(lo, hi + buoc, buoc)
    trai = lo - np.geomspace(buoc * 2, lo - xa_lo, 22)[::-1]
    phai = giua[-1] + np.geomspace(buoc * 2, xa_hi - giua[-1], 22)
    return np.concatenate([trai, giua, phai]), 22, 22 + len(giua)


def tao_nui(sn, col, mat):
    P = sn.P
    X, xa, xb = luoi_truc(P[:, 0].min() - 130, P[:, 0].max() + 130, BUOC_LUOI, -3200, 3600)
    Y, ya, yb = luoi_truc(P[:, 1].min() - 110, P[:, 1].max() + 120, BUOC_LUOI, -3400, 2600)
    GX, GY = np.meshgrid(X, Y)
    Z, _, _ = sn.do_cao(GX.ravel(), GY.ravel())
    ny, nx = GX.shape
    Z2 = Z.reshape(ny, nx)
    print(f"[DiaHinh] Lưới sườn núi {nx} x {ny} = {nx * ny} đỉnh")

    # Bản đồ độ cao cho Godot: vùng lưới mịn, toạ độ Godot (x, -y), hàng theo z tăng dần
    vung = Z2[ya:yb, xa:xb][::-1, :].astype(np.float32)
    os.makedirs(ASSETS, exist_ok=True)
    with open(os.path.join(ASSETS, "do_cao.bin"), "wb") as f:
        f.write(vung.tobytes())
    bpy.context.scene["luoi_cao"] = json.dumps({
        "x0": float(X[xa]), "z0": float(-Y[yb - 1]), "buoc": BUOC_LUOI,
        "nx": int(xb - xa), "nz": int(yb - ya)})
    print(f"[DiaHinh] Bản đồ độ cao {xb - xa} x {yb - ya} ô ({BUOC_LUOI} m/ô)")

    bm = bmesh.new()
    vs = [bm.verts.new((a, b, c)) for a, b, c in zip(GX.ravel(), GY.ravel(), Z)]
    for j in range(ny - 1):
        for i in range(nx - 1):
            a = j * nx + i
            f = bm.faces.new((vs[a], vs[a + 1], vs[a + 1 + nx], vs[a + nx]))
            f.smooth = True
    bm.normal_update()
    return tao_mesh("DiaHinh", bm, col, [mat])


# --------------------------- ẢNH LÁ (PNG VẼ BẰNG CODE) ------------------------
def ghi_png(duong, rgba):
    h, w, _ = rgba.shape
    raw = b"".join(b"\x00" + rgba[y].tobytes() for y in range(h))
    def khoi(loai, data):
        c = loai + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xffffffff)
    png = (b"\x89PNG\r\n\x1a\n" + khoi(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
           + khoi(b"IDAT", zlib.compress(raw, 9)) + khoi(b"IEND", b""))
    with open(duong, "wb") as f:
        f.write(png)


def ve_la(ten, kieu, mau_goc, so=70, N=256, hat=1):
    """Vẽ một chùm lá lên ảnh N x N có kênh trong suốt."""
    rng = np.random.default_rng(hat)
    img = np.zeros((N, N, 4), np.float32)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    if kieu == "kim":
        # Cành vân sam nhìn từ trên: cuống chính (gốc ở dưới ảnh, ngọn ở trên), các cành con
        # xiên về phía ngọn, mỗi cành phủ kim ngắn dày; ngọn cành non sáng hơn.
        def net(x0, y0, x1, y1, day, mau, sang_ngon=0.0):
            # vẽ đoạn thẳng có bề dày (toạ độ 0..1) chỉ trong khung bao quanh -> nhanh
            pad = day + 2.0 / N
            i0, i1 = max(int((min(y0, y1) - pad) * N), 0), min(int((max(y0, y1) + pad) * N) + 1, N)
            j0, j1 = max(int((min(x0, x1) - pad) * N), 0), min(int((max(x0, x1) + pad) * N) + 1, N)
            if i0 >= i1 or j0 >= j1:
                return
            X, Y = xx[i0:i1, j0:j1], yy[i0:i1, j0:j1]
            dx, dy = x1 - x0, y1 - y0
            L2 = dx * dx + dy * dy + 1e-9
            t = np.clip(((X - x0) * dx + (Y - y0) * dy) / L2, 0, 1)
            d = np.hypot(X - (x0 + t * dx), Y - (y0 + t * dy))
            m = d < day * (1.0 - 0.6 * t)
            c = np.array(mau)[None, :] * (1.0 + sang_ngon * t[m])[:, None]
            img[i0:i1, j0:j1][m, :3] = c
            img[i0:i1, j0:j1][m, 3] = 1.0

        toi = np.array(mau_goc) * 0.75
        non_ = np.array(mau_goc) * 1.9 + np.array([0.04, 0.06, 0.0])

        def phu_kim(x0, y0, x1, y1, dai):
            # kim ngắn hai bên một cuống
            n = int(math.hypot(x1 - x0, y1 - y0) / 0.0075)
            for k in range(n):
                t = k / max(n - 1, 1)
                px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                hx, hy = (x1 - x0), (y1 - y0)
                l = math.hypot(hx, hy) + 1e-9
                hx, hy = hx / l, hy / l
                for ben in (-1, 1):
                    a = math.radians(rng.uniform(40, 70)) * ben
                    nx_ = hx * math.cos(a) - hy * math.sin(a)
                    ny_ = hx * math.sin(a) + hy * math.cos(a)
                    L = dai * rng.uniform(0.75, 1.1) * (1.0 - 0.35 * t)
                    mau = toi * (1 - t) + non_ * t if t > 0.55 else toi * rng.uniform(0.85, 1.2)
                    mau = mau * rng.uniform(0.85, 1.15)
                    net(px, py, px + nx_ * L, py + ny_ * L, 0.0045, np.clip(mau, 0, 1))

        so_canh = 11
        for i in range(so_canh):
            t = 0.10 + 0.80 * i / (so_canh - 1)
            vo = math.sin(math.pi * min(t * 1.15, 1.0)) ** 0.7       # rộng giữa, nhọn ở ngọn
            for ben in (-1, 1):
                L = 0.40 * vo * rng.uniform(0.85, 1.05)
                if L < 0.05:
                    continue
                a = math.radians(rng.uniform(38, 52))
                x1 = 0.5 + ben * math.sin(a) * L
                y1 = t + math.cos(a) * L
                net(0.5, t, x1, y1, 0.005, (0.07, 0.12, 0.05))
                phu_kim(0.5, t, x1, min(y1, 0.995), 0.05)
        net(0.5, 0.02, 0.5, 0.9, 0.006, (0.08, 0.12, 0.05))   # cuống chính xanh sẫm, nhỏ, không lộ
        phu_kim(0.5, 0.04, 0.5, 0.985, 0.06)
    else:
        dai, rong = (0.16, 0.10) if kieu == "tron" else (0.20, 0.09)
        # cuống / cành nhỏ
        for _ in range(5):
            a = rng.uniform(0, 2 * math.pi)
            u = (xx - 0.5) * math.cos(a) + (yy - 0.5) * math.sin(a)
            v = -(xx - 0.5) * math.sin(a) + (yy - 0.5) * math.cos(a)
            m = (u > 0) & (u < 0.42) & (np.abs(v) < 0.006)
            img[m, :3] = np.array([0.25, 0.17, 0.09]); img[m, 3] = 1.0
        for k in range(so):
            r = 0.40 * math.sqrt(rng.uniform(0.05, 1.0))
            a = rng.uniform(0, 2 * math.pi)
            cx, cy = 0.5 + r * math.cos(a), 0.5 + r * math.sin(a)
            goc = a + rng.uniform(-0.8, 0.8)
            s = rng.uniform(0.7, 1.15)
            L, W = dai * s, rong * s
            u = (xx - cx) * math.cos(goc) + (yy - cy) * math.sin(goc)
            v = -(xx - cx) * math.sin(goc) + (yy - cy) * math.cos(goc)
            t = np.clip(u / L, 0, 1)
            hinh = np.sin(np.pi * t) ** (0.8 if kieu == "tron" else 0.6)
            m = (u > 0) & (u < L) & (np.abs(v) < 0.5 * W * hinh)
            sang = rng.uniform(0.7, 1.2)
            gan = 1.0 - 0.35 * np.exp(-(v[m] / (0.08 * W)) ** 2)          # gân lá giữa sẫm hơn
            toa = 0.85 + 0.3 * t[m]
            c = np.array(mau_goc) * rng.uniform(0.85, 1.15, 3) * sang
            img[m, :3] = np.clip(c[None, :] * (gan * toa)[:, None], 0, 1)
            img[m, 3] = 1.0
    out = (np.clip(img, 0, 1) * 255).astype(np.uint8)
    os.makedirs(ASSETS, exist_ok=True)
    duong = os.path.join(ASSETS, ten)
    ghi_png(duong, out[::-1])
    return duong


# ------------------------------ MẪU CÂY, ĐÁ ----------------------------------
def gan_vl(res, idx):
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = idx


def non(bm, z0, z1, r0, r1, seg, idx, xoay=0.0, lech=(0, 0), rng=None, nghieng=(0.0, 0.0)):
    m = (Matrix.Translation((lech[0], lech[1], z0)) @ Matrix.Rotation(nghieng[0], 4, 'X')
         @ Matrix.Rotation(nghieng[1], 4, 'Y') @ Matrix.Translation((0, 0, (z1 - z0) / 2))
         @ Matrix.Rotation(xoay, 4, 'Z'))
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0, radius2=r1, depth=z1 - z0, matrix=m)
    if rng:
        for v in res["verts"]:
            if v.co.z < (z0 + z1) / 2:
                k = rng.uniform(0.85, 1.15)
                v.co.x = lech[0] + (v.co.x - lech[0]) * k
                v.co.y = lech[1] + (v.co.y - lech[1]) * k
                v.co.z -= rng.uniform(0.0, 0.35) * (z1 - z0) * 0.25
    gan_vl(res, idx)


def cau(bm, tam, r, idx, s=(1, 1, 1), rng=None, sub=1, gai=0.15):
    m = Matrix.Translation(tam) @ Matrix.Diagonal((*s, 1.0))
    res = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r, matrix=m)
    if rng:
        for v in res["verts"]:
            k = 1.0 + rng.uniform(-gai, gai)
            v.co = Vector(tam) + (v.co - Vector(tam)) * k
    gan_vl(res, idx)


def manh(bm, tam, phap_tuyen, len_, rong, idx, xoay=0.0):
    """Một mảng lá hình vuông có UV, tâm 'tam', hướng mặt 'phap_tuyen'."""
    n = Vector(phap_tuyen).normalized()
    a = n.orthogonal().normalized()
    a.rotate(Matrix.Rotation(xoay, 3, n))
    b = n.cross(a)
    c = Vector(tam)
    vs = [bm.verts.new(c + a * (sx * rong / 2) + b * (sy * len_ / 2)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    f = bm.faces.new(vs)
    f.material_index = idx
    f.smooth = True
    return f


def manh_canh(bm, goc, ngon, rong, idx):
    """Mảng lá dài từ 'goc' tới 'ngon' (cành kim), UV dọc theo cành."""
    goc, ngon = Vector(goc), Vector(ngon)
    d = (ngon - goc)
    ngang = d.cross(Vector((0, 0, 1))).normalized() * (rong / 2)
    vs = [bm.verts.new(p) for p in (goc - ngang, goc + ngang, ngon + ngang, ngon - ngang)]
    f = bm.faces.new(vs)
    f.material_index = idx
    f.smooth = True
    return f


def manh_canh_xoay(bm, goc, ngon, rong, idx, lan, ngang=None):
    """Như manh_canh nhưng mảng được xoay 'lan' radian quanh trục cành (để 2 mảng bắt chéo)."""
    goc, ngon = Vector(goc), Vector(ngon)
    d = (ngon - goc).normalized()
    if ngang is None:
        ngang = d.cross(Vector((0, 0, 1))).normalized()
        ngang.rotate(Matrix.Rotation(lan, 3, d))
        ngang *= rong / 2
    vs = [bm.verts.new(p) for p in (goc - ngang, goc + ngang, ngon + ngang, ngon - ngang)]
    f = bm.faces.new(vs)
    f.material_index = idx
    f.smooth = True
    return f


def dat_uv(bm):
    """UV vuông 0..1 cho mọi mặt 4 đỉnh (mảng lá dùng UV này)."""
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        if len(f.loops) == 4:
            for lp, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
                lp[uv].uv = c


def vl_anh(ten, duong_anh):
    """Vật liệu mảng lá dùng ảnh PNG có trong suốt (để xem trong Blender; Godot dùng shader riêng)."""
    mat = bpy.data.materials.get(ten) or bpy.data.materials.new(ten)
    if mat.node_tree is None:
        mat.use_nodes = True
    nt = mat.node_tree
    b = nt.nodes.get("Principled BSDF")
    img = bpy.data.images.load(duong_anh, check_existing=True)
    tex = next((n for n in nt.nodes if n.type == 'TEX_IMAGE'), None) or nt.nodes.new('ShaderNodeTexImage')
    tex.image = img
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], b.inputs["Alpha"])
    mat.diffuse_color = (0.2, 0.4, 0.1, 1)
    return mat


def tan_la(bm, tam, ban_kinh, so, co, idx, rng, idx_trong=None, trong=0.6):
    """Tán lá: khối lõi + 'so' mảng lá rải trên mặt elip quanh tâm, mặt hướng ra ngoài."""
    tam = Vector(tam)
    if idx_trong is not None:
        cau(bm, tam, 1.0, idx_trong, tuple(r * trong for r in ban_kinh), rng, sub=2, gai=0.12)
    for _ in range(so):
        while True:
            p = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
            if 0.05 < p.length <= 1.0:
                break
        p = p.normalized() * rng.uniform(0.55, 1.0)
        vi_tri = tam + Vector((p.x * ban_kinh[0], p.y * ban_kinh[1], p.z * ban_kinh[2]))
        huong = (p + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), rng.uniform(-0.3, 0.6)))).normalized()
        k = rng.uniform(0.8, 1.2)
        manh(bm, vi_tri, huong, co * k, co * k, idx, rng.uniform(0, 6.28))


def tao_mau(col, mats):
    rng = random.Random(3)
    objs = {}
    a_xanh = ve_la("la_xanh.png", "dai", (0.20, 0.42, 0.10), so=75, hat=1)
    a_vang = ve_la("la_vang.png", "tron", (0.95, 0.70, 0.12), so=80, hat=2)
    a_kim = ve_la("la_kim.png", "kim", (0.08, 0.24, 0.10), N=512, hat=3)
    mats["La_The_Xanh"] = vl_anh("La_The_Xanh", a_xanh)
    mats["La_The_Vang"] = vl_anh("La_The_Vang", a_vang)
    mats["La_Kim"] = vl_anh("La_Kim", a_kim)

    # --- Thông (vân sam): KHÔNG còn các lớp nón đặc. Thân cao + ~17 vòng cành, mỗi cành là
    #     2 mảng cành kim bắt chéo (nhìn ngang vẫn dày), cành rủ xuống ở ngọn; lõi mảnh sẫm màu
    #     ở trong cùng chỉ để không nhìn xuyên qua tán. ---
    bm = bmesh.new()
    non(bm, 0, 12.5, 0.36, 0.04, 8, 0)                     # thân dừng trong phần tán dày -> không lộ khi ngược sáng
    # Hình dáng tán: bán kính R theo độ cao z (vòng cành từ 1,7 m tới 15,1 m), trên nữa là chóp ngọn.
    Z_DAU, Z_CUOI = 1.7, 16.0
    def r_tan(z):
        t = max(0.0, min(1.0, (z - Z_DAU) / (Z_CUOI - Z_DAU))) ** (1 / 0.85)
        return 3.4 * (1 - t) ** 0.95 + 0.3
    # lõi: ≈50% bán kính tán, MỘT khối trơn (không chia tầng), màu như lá kim -> nhìn xa vẫn kín, lấp trục nhưng luôn nằm khuất trong cành
    non(bm, 2.0, 16.0, 0.5 * r_tan(2.0), 0.02, 10, 1)      # một nón liền (không có vết nối)
    vong = 26
    xoay_vong = 0.0
    for k in range(vong):
        t = k / (vong - 1)
        z0 = Z_DAU + (Z_CUOI - Z_DAU) * t ** 0.85 + rng.uniform(-0.08, 0.08)   # vòng cành dày dần về ngọn
        R = 3.4 * (1 - t) ** 0.95 + 0.3
        so_canh = max(5, int(round(9 - 4 * t)))
        xoay_vong += 2.4                                   # góc vàng: vòng sau lệch vòng trước
        for c in range(so_canh):
            a = xoay_vong + 2 * math.pi * c / so_canh + rng.uniform(-0.25, 0.25)
            L = R * rng.uniform(0.85, 1.1)
            huong_c = Vector((math.cos(a), math.sin(a), 0))
            goc = huong_c * 0.08 + Vector((0, 0, z0 + 0.1))          # cành mọc sát trục
            # cành dưới rủ xuống; cành gần ngọn chĩa lên ôm sát trục (không xoè ngang thành "tai")
            ngon = huong_c * L + Vector((0, 0, z0 + (-0.30 + 0.95 * t ** 3) * L - 0.1 * (1 - t)))
            rong = 0.62 * L + 0.12 + 0.3 * (1 - t)                  # mảng ngọn hẹp -> không thành cục
            # 2 mảng nghiêng ~60° quanh cành (gần dựng đứng) -> nhìn ngang vẫn thấy kín, không lộ lõi
            for lan in (-1.05, 1.05):
                manh_canh_xoay(bm, goc, ngon, rong, 2, lan + rng.uniform(-0.3, 0.3))
    # (không dùng mảng chóp dựng đứng: ngược sáng trông như lông vũ)
    dat_uv(bm)
    objs["Thong"] = tao_mesh("Thong", bm, col, [mats["Than_Cay"], mats["Loi_Thong"], mats["La_Kim"]])

    # --- Phong lá xanh: thân to, 5 cành, tán tròn bằng 110 mảng lá ---
    bm = bmesh.new()
    non(bm, 0, 5.0, 0.34, 0.2, 8, 0)
    for c in range(5):
        a = 2 * math.pi * c / 5 + rng.uniform(-0.3, 0.3)
        non(bm, 3.6 + rng.uniform(0, 0.8), 6.8, 0.12, 0.05, 6, 0, xoay=a,
            nghieng=(math.cos(a) * 0.7, math.sin(a) * 0.7))
    tan_la(bm, (0, 0, 7.4), (3.5, 3.5, 3.0), 110, 2.0, 1, rng, idx_trong=2, trong=0.7)
    dat_uv(bm)
    objs["CayPhong"] = tao_mesh("CayPhong", bm, col, [mats["Than_Cay"], mats["La_The_Xanh"], mats["La_Phong_Trong"]])

    # --- Bạch dương lá vàng: thân trắng có vết đen, tán cao dạng cột ---
    bm = bmesh.new()
    non(bm, 0, 9.5, 0.18, 0.07, 8, 0)
    for k in range(9):
        z = rng.uniform(0.6, 8.5)
        non(bm, z, z + rng.uniform(0.08, 0.18), 0.19 - z * 0.012, 0.19 - z * 0.012, 8, 1, xoay=rng.uniform(0, 3))
    for c in range(4):
        a = 2 * math.pi * c / 4 + rng.uniform(-0.4, 0.4)
        non(bm, 5.0 + c * 0.8, 8.5, 0.06, 0.02, 5, 0, xoay=a, nghieng=(math.cos(a) * 0.5, math.sin(a) * 0.5))
    tan_la(bm, (0, 0, 8.4), (2.1, 2.1, 3.8), 85, 1.6, 2, rng, idx_trong=3, trong=0.65)
    dat_uv(bm)
    objs["BachDuong"] = tao_mesh("BachDuong", bm, col, [mats["Than_Bach_Duong"], mats["Vet_Bach_Duong"],
                                                        mats["La_The_Vang"], mats["La_Vang_Trong"]])

    # --- Bụi cây lá ---
    bm = bmesh.new()
    tan_la(bm, (0, 0, 0.6), (0.9, 0.9, 0.6), 22, 0.9, 0, rng, idx_trong=1, trong=0.75)
    dat_uv(bm)
    objs["BuiCay"] = tao_mesh("BuiCay", bm, col, [mats["La_The_Xanh"], mats["La_Bui"]])

    # --- Đá tảng ---
    bm = bmesh.new()
    cau(bm, (0, 0, 0.35), 1.0, 0, (1.2, 0.9, 0.75), rng, sub=1, gai=0.28)
    objs["Da"] = tao_mesh("Da", bm, col, [mats["Da_Tang"]])

    # --- Bản đơn giản cho cây ở xa (đỡ nặng máy) ---
    bm = bmesh.new()
    non(bm, 0, 3.0, 0.36, 0.2, 5, 0)
    for k, (z0, z1, r) in enumerate([(2.0, 8.5, 3.6), (6.5, 12.5, 2.6), (10.5, 17.0, 1.5)]):
        non(bm, z0, z1, r, 0.05, 7, 1)
    objs["Thong_Xa"] = tao_mesh("Thong_Xa", bm, col, [mats["Than_Cay"], mats["La_Thong"]])
    bm = bmesh.new()
    non(bm, 0, 5.0, 0.34, 0.2, 5, 0)
    cau(bm, (0, 0, 7.4), 1.0, 1, (3.6, 3.6, 3.1), rng, sub=1, gai=0.12)
    objs["CayPhong_Xa"] = tao_mesh("CayPhong_Xa", bm, col, [mats["Than_Cay"], mats["La_Phong_Trong"]])
    bm = bmesh.new()
    non(bm, 0, 6.0, 0.18, 0.1, 5, 0)
    cau(bm, (0, 0, 8.4), 1.0, 1, (2.2, 2.2, 3.9), rng, sub=1, gai=0.12)
    objs["BachDuong_Xa"] = tao_mesh("BachDuong_Xa", bm, col, [mats["Than_Bach_Duong"], mats["La_Vang_Trong"]])

    for o in objs.values():
        for p in o.data.polygons:
            if o.data.materials[p.material_index].name.startswith(("Than", "Da_", "Vet")):
                p.use_smooth = False
    for k, o in enumerate(objs.values()):
        o.location = (2500 + k * 25, 0, 0)
    return objs


LOAI_CAY = ("Thong", "CayPhong", "BachDuong", "BuiCay", "Da")


def rai(sn):
    rng = random.Random(HAT_GIONG)
    P = sn.P
    ds = {k: [] for k in LOAI_CAY}
    o_luoi = {}

    def them(loai, x, y, z, co, khoang):
        k = (loai == "Da", int(x // khoang), int(y // khoang))
        if k in o_luoi:
            return
        o_luoi[k] = 1
        ds[loai].append((float(x), float(y), float(z), rng.uniform(0, 6.283), co))

    def chon_cay(rung_phong, vang):
        r = rng.random()
        if vang > 0.25 and r < 0.55:
            return "BachDuong"
        if rung_phong > 0.1 and r < 0.6:
            return "CayPhong"
        return "Thong" if r < 0.85 else ("CayPhong" if r < 0.93 else "BachDuong")

    xs, ys, loai_ds, co_ds = [], [], [], []
    # 1) Hai bên đường: đoạn rừng rậm (sát đường) xen đồng cỏ thoáng
    for i in range(0, len(P), 2):
        s = i * 2.0
        for ben in (1, -1):
            rung = noise.noise(Vector((s / 140.0, ben * 3.1, 0.5)))
            vang = noise.noise(Vector((s / 110.0, 9.7, ben * 1.3)))
            phong = noise.noise(Vector((s / 170.0, 4.4, ben * 2.2)))
            p_moc = 0.06 + 0.9 * max(0.0, rung + 0.2)
            for _ in range(2):
                if rng.random() > p_moc:
                    continue
                d = 6.8 + rng.expovariate(1 / 9.0)
                if d > 45:
                    continue
                q = P[i, :2] + sn.R[i] * ben * d + sn.T[i] * rng.uniform(-2, 2)
                xs.append(q[0]); ys.append(q[1]); loai_ds.append(chon_cay(phong, vang)); co_ds.append(rng.uniform(0.75, 1.25))
            if rng.random() < 0.2:
                q = P[i, :2] + sn.R[i] * ben * rng.uniform(5.0, 8.0)
                xs.append(q[0]); ys.append(q[1]); loai_ds.append("BuiCay"); co_ds.append(rng.uniform(0.6, 1.2))
            if rng.random() < 0.04:
                q = P[i, :2] + sn.R[i] * ben * rng.uniform(6.0, 12.0)
                xs.append(q[0]); ys.append(q[1]); loai_ds.append("Da"); co_ds.append(rng.uniform(0.5, 1.4))
    # 2) Rừng từng mảng khắp sườn núi và thung lũng
    x0, x1 = P[:, 0].min() - 900, P[:, 0].max() + 900
    y0, y1 = P[:, 1].min() - 1300, P[:, 1].max() + 500
    for _ in range(26000):
        x, y = rng.uniform(x0, x1), rng.uniform(y0, y1)
        r = rng.random()
        if r < 0.82 and noise.noise(Vector((x / 230, y / 230, 4.2))) > 0.08:
            phong = noise.noise(Vector((x / 300, y / 300, 7.7)))
            vang = noise.noise(Vector((x / 260, y / 260, 1.9)))
            xs.append(x); ys.append(y); loai_ds.append(chon_cay(phong, vang)); co_ds.append(rng.uniform(0.75, 1.3))
        elif r >= 0.97:
            xs.append(x); ys.append(y); loai_ds.append("Da"); co_ds.append(rng.uniform(0.8, 3.0))
        elif r >= 0.90:
            xs.append(x); ys.append(y); loai_ds.append("BuiCay"); co_ds.append(rng.uniform(0.7, 1.4))

    xs = np.array(xs); ys = np.array(ys)
    z, d, nen = sn.do_cao(xs, ys)
    for x, y, zz, dd, nn, loai, co in zip(xs, ys, z, d, nen, loai_ds, co_ds):
        if loai == "BuiCay":
            if dd < 4.9:
                continue
            them(loai, x, y, zz - 0.1, co, 2.5)
        elif loai == "Da":
            if dd < 5.5:
                continue
            them(loai, x, y, zz - 0.3 * co, co, 7.0)
        else:
            if dd < max(6.5, nn + 1.0):      # chừa bãi cỏ thoải trống
                continue
            them(loai, x, y, zz - 0.4, co, 3.4)
    for k, v in ds.items():
        print(f"[DiaHinh] {k}: {len(v)}")
    return ds


def diem_vi_tri(ten, ds, mau_obj, col):
    xoa_doi_tuong(ten)
    me = bpy.data.meshes.new(ten)
    me.vertices.add(len(ds))
    me.vertices.foreach_set("co", [c for x, y, z, r, s in ds for c in (x, y, z)])
    a_xoay = me.attributes.new("xoay", 'FLOAT', 'POINT')
    a_co = me.attributes.new("co", 'FLOAT', 'POINT')
    a_xoay.data.foreach_set("value", [r for *_, r, s in ds])
    a_co.data.foreach_set("value", [s for *_, r, s in ds])
    obj = bpy.data.objects.new(ten, me)
    col.objects.link(obj)
    ten_gn = "GN_" + ten
    ng = bpy.data.node_groups.get(ten_gn)
    if ng:
        bpy.data.node_groups.remove(ng)
    ng = bpy.data.node_groups.new(ten_gn, 'GeometryNodeTree')
    ng.interface.new_socket("Geometry", in_out='INPUT', socket_type='NodeSocketGeometry')
    ng.interface.new_socket("Geometry", in_out='OUTPUT', socket_type='NodeSocketGeometry')
    N, L = ng.nodes, ng.links
    gi, go = N.new('NodeGroupInput'), N.new('NodeGroupOutput')
    m2p = N.new('GeometryNodeMeshToPoints')
    info = N.new('GeometryNodeObjectInfo')
    info.transform_space = 'ORIGINAL'
    info.inputs["Object"].default_value = mau_obj
    na_x = N.new('GeometryNodeInputNamedAttribute'); na_x.data_type = 'FLOAT'
    na_x.inputs["Name"].default_value = "xoay"
    na_c = N.new('GeometryNodeInputNamedAttribute'); na_c.data_type = 'FLOAT'
    na_c.inputs["Name"].default_value = "co"
    comb = N.new('ShaderNodeCombineXYZ')
    e2r = N.new('FunctionNodeEulerToRotation')
    inst = N.new('GeometryNodeInstanceOnPoints')
    L.new(na_x.outputs["Attribute"], comb.inputs["Z"])
    L.new(comb.outputs["Vector"], e2r.inputs["Euler"])
    L.new(gi.outputs["Geometry"], m2p.inputs["Mesh"])
    L.new(m2p.outputs["Points"], inst.inputs["Points"])
    L.new(info.outputs["Geometry"], inst.inputs["Instance"])
    L.new(e2r.outputs["Rotation"], inst.inputs["Rotation"])
    L.new(na_c.outputs["Attribute"], inst.inputs["Scale"])
    L.new(inst.outputs["Instances"], go.inputs["Geometry"])
    obj.modifiers.new("TrongCay", 'NODES').node_group = ng


# ------------------------- NÚI XA + NỀN THUNG LŨNG ---------------------------
def tao_nui_xa(col, mat):
    rng = random.Random(HAT_GIONG + 1)
    bm = bmesh.new()
    so_nui = 30
    for k in range(so_nui):
        goc = 2 * math.pi * k / so_nui + rng.uniform(-0.08, 0.08)
        r = rng.uniform(4200, 6500)
        tx, ty = r * math.cos(goc), r * math.sin(goc)
        cao = Z_DAY + rng.uniform(650, 1400)
        day = rng.uniform(1300, 2200)
        seg = 9
        dinh = bm.verts.new((tx + rng.uniform(-80, 80), ty + rng.uniform(-80, 80), cao))
        giua, chan = [], []
        for s in range(seg):
            a = 2 * math.pi * s / seg
            rr = day * rng.uniform(0.75, 1.15)
            chan.append(bm.verts.new((tx + rr * math.cos(a), ty + rr * math.sin(a), Z_DAY - 80)))
            rm = rr * rng.uniform(0.38, 0.55)
            giua.append(bm.verts.new((tx + rm * math.cos(a + 0.2), ty + rm * math.sin(a + 0.2),
                                      cao * rng.uniform(0.45, 0.65))))
        for s in range(seg):
            t = (s + 1) % seg
            bm.faces.new((chan[s], chan[t], giua[t], giua[s]))
            bm.faces.new((giua[s], giua[t], dinh))
    R = 9000
    v = [bm.verts.new((R * math.cos(2 * math.pi * s / 16), R * math.sin(2 * math.pi * s / 16), Z_DAY - 0.6))
         for s in range(16)]
    bm.faces.new(v)
    bm.normal_update()
    return tao_mesh("NuiXa", bm, col, [mat])


def anh_sang_blender():
    sc = bpy.context.scene
    sun = bpy.data.objects.get("MatTroi")
    if sun is None:
        sun = bpy.data.objects.new("MatTroi", bpy.data.lights.new("MatTroi", 'SUN'))
        sc.collection.objects.link(sun)
    sun.data.energy = 4.0
    sun.data.color = (1.0, 0.86, 0.66)
    sun.rotation_euler = (math.radians(76), 0, math.radians(165))
    if sc.world is None:
        sc.world = bpy.data.worlds.new("Troi")
    sc.world.color = (0.55, 0.68, 0.85)


def main():
    sn = SuonNui(json.loads(bpy.context.scene["duong"]))
    cu = ("DiaHinh", "RaoChan", "NuiXa", "ThungLung", "Thong", "CayVang", "NhaGo", "BuiCay", "Da",
          "CayPhong", "BachDuong", "Thong_Xa", "CayPhong_Xa", "BachDuong_Xa")
    for ten in cu:
        xoa_doi_tuong(ten)
        xoa_doi_tuong("ViTri_" + ten)
    mats = {k: vat_lieu(k) for k in MAU}
    c_dh = bo_suu_tap("DiaHinh")
    c_mau = bo_suu_tap("MauCay")
    c_cay = bo_suu_tap("Cay")
    tao_nui(sn, c_dh, mats["Dat_Nui"])
    bpy.context.scene["ben_doc"] = sn.ben_doc()
    mau = tao_mau(c_mau, mats)
    ds = rai(sn)
    for loai, d in ds.items():
        diem_vi_tri("ViTri_" + loai, d, mau[loai], c_cay)
    tao_nui_xa(c_dh, mats["Nui_Xa"])
    anh_sang_blender()
    print("[DiaHinh] Xong sườn núi.")


main()
