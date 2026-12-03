# =============================================================================
#  TẠO ÂM THANH CHO GAME BẰNG TOÁN (không cần tải file âm thanh nào)
# -----------------------------------------------------------------------------
#  Dùng Python có sẵn trong Blender (có numpy):
#    & "C:\Program Files\Blender Foundation\Blender 5.3\5.3\python\bin\python.exe" tao_am_thanh.py
#  Các tiếng lặp (gió, bánh xe, trượt, cỏ) được tạo trong miền tần số nên
#  nối đuôi liền mạch, lặp mãi không nghe thấy chỗ nối.
# =============================================================================
import os
import sys
import wave
import numpy as np

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "godot", "assets", "am_thanh")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(16)


def luu(ten, x, am_luong=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * am_luong
    data = (x * 32767).astype(np.int16).tobytes()
    with wave.open(os.path.join(OUT, ten), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data)
    print("  ", ten, f"{len(x) / SR:.2f}s")


def nhieu_tuan_hoan(giay, hinh_pho):
    """Nhiễu lặp hoàn hảo: tạo phổ ngẫu nhiên theo 'hình_phổ(f)' rồi biến đổi ngược."""
    N = int(SR * giay)
    f = np.fft.rfftfreq(N, 1 / SR)
    pho = hinh_pho(np.maximum(f, 1.0)) * np.exp(2j * np.pi * rng.random(len(f)))
    pho[0] = 0
    return np.fft.irfft(pho, N)


def bang(f, f0, rong):
    return np.exp(-0.5 * ((np.log(f) - np.log(f0)) / rong) ** 2)


def dieu_bien(N, giay, chu_ky_ds, sau):
    """Biên độ lên xuống chậm (cơn gió), số chu kỳ nguyên -> vẫn lặp liền."""
    t = np.arange(N) / SR
    m = np.ones(N)
    for c, a in zip(chu_ky_ds, sau):
        m += a * np.sin(2 * np.pi * c * t / giay + rng.random() * 6.28)
    return np.clip(m, 0.05, None)


# 1. Gió rít: nhiễu hồng dải trung + tiếng hú hẹp, có cơn giật
g = 6.0
gio = nhieu_tuan_hoan(g, lambda f: f ** -0.5 * (bang(f, 500, 1.0) + 0.5 * bang(f, 1800, 0.25)))
gio *= dieu_bien(len(gio), g, [1, 3, 7], [0.35, 0.25, 0.15])
luu("gio.wav", gio, 0.7)

# 2. Bánh xe lăn trên nhựa: ù trầm + sạn hạt nhỏ + "cộc" ở khe nứt mặt đường
g = 3.0
ban = nhieu_tuan_hoan(g, lambda f: f ** -1.0 * bang(f, 140, 0.9) + 0.08 * bang(f, 2500, 0.6))
N = len(ban)
for vi_tri in rng.integers(0, N - 4000, 5):
    t = np.arange(3000) / SR
    ban[vi_tri:vi_tri + 3000] += np.max(np.abs(ban)) * 1.2 * np.exp(-t * 60) * np.sin(2 * np.pi * 90 * t)
luu("banh_xe.wav", ban, 0.75)

# 3. Trượt / phanh tay: tiếng rít bánh polyurethane + sột soạt găng tay
g = 2.0
truot = nhieu_tuan_hoan(g, lambda f: bang(f, 1400, 0.35) + 0.6 * bang(f, 4200, 0.5) + 0.25 * bang(f, 700, 0.3))
truot *= dieu_bien(len(truot), g, [9, 23], [0.25, 0.15])
luu("truot.wav", truot, 0.65)

# 4. Lăn trên cỏ: sột soạt cao, giật cục
g = 2.0
co = nhieu_tuan_hoan(g, lambda f: bang(f, 3500, 0.6) + 0.5 * bang(f, 300, 0.5))
co *= dieu_bien(len(co), g, [5, 13, 31], [0.5, 0.4, 0.3])
luu("co.wav", co, 0.6)

# 5. Va chạm khi té: cú thịch trầm + tiếng sạn
t = np.arange(int(SR * 0.9)) / SR
thich = np.sin(2 * np.pi * (75 - 30 * t) * t) * np.exp(-t * 7)
san = rng.standard_normal(len(t)) * np.exp(-t * 5) * 0.5
kim = np.sin(2 * np.pi * 620 * t) * np.exp(-t * 14) * 0.25
luu("va_cham.wav", thich + san + kim, 0.95)

# 6. Bíp đếm ngược, bíp xuất phát
def bip(f0, giay):
    t = np.arange(int(SR * giay)) / SR
    env = np.minimum(1, t * 200) * np.exp(-t * 4)
    return (np.sin(2 * np.pi * f0 * t) + 0.3 * np.sin(4 * np.pi * f0 * t)) * env
luu("bip.wav", bip(660, 0.25), 0.6)
luu("bip_di.wav", bip(1320, 0.6), 0.7)

# 7. Qua điểm kiểm tra: hai nốt chuông
luu("diem_kiem_tra.wav", np.concatenate([bip(988, 0.12), bip(1319, 0.5)]), 0.6)

# 8. Về đích: rải hợp âm đi lên
not_nhac = [523, 659, 784, 1047, 1319]
dich = np.zeros(int(SR * 1.8))
for k, f0 in enumerate(not_nhac):
    s = bip(f0, 1.2)
    a = int(k * 0.11 * SR)
    dich[a:a + len(s)] += s[: len(dich) - a]
luu("ve_dich.wav", dich, 0.7)
print("Xong âm thanh ->", OUT)
