# 雲のある空を、光の進み方を計算して描く。  python tool/golf/sky.py build/tex
import numpy as np, sys
from PIL import Image
W, H = 2048, 640; rng = np.random.default_rng(8)
N = 64; G = rng.random((N, N, N)).astype(np.float32)
def noise(p):
    i = np.floor(p).astype(np.int32); f = p - i; f = f * f * (3 - 2 * f); i &= N - 1; j = (i + 1) & (N - 1); r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): r = r + G[(j if a else i)[..., 0], (j if b else i)[..., 1], (j if c else i)[..., 2]] * (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2])
    return r
def fbm(p, o):
    r, a = 0, .5
    for _ in range(o): r = r + noise(p) * a; p = p * 2.03 + 7.1; a *= .5
    return r
B, Tp = 1.0, 1.42   # 雲の底と上（単位は1000ヤードくらい）
def dens(p, o=5):
    h = np.clip((p[..., 1] - B) / (Tp - B), 0, 1); cover = noise(p * np.array([.62, 0, .62], np.float32) + 3.3) * .75 + noise(p * np.array([1.5, 0, 1.5], np.float32) + 9) * .25
    prof = np.clip(h / .08, 0, 1) * (1 - np.clip((h - .25) / .75, 0, 1) ** 1.3); d = (cover - .6) * 3.2 * prof + (fbm(p * 3.4, o) - .5) * 1.05 * np.clip((cover - .5) * 9, 0, 1) - .1 - h * .25
    return np.clip(d, 0, 1) * (h > 0) * (h < 1)
az = ((np.arange(W) + .5) / W - .5) * 2 * np.pi / 3; el = ((H - np.arange(H) - .5) / H) ** 1.5 * (np.pi / 2) * .8
A, E = np.meshgrid(az, el); D = np.stack([np.sin(A) * np.cos(E), np.sin(E), -np.cos(A) * np.cos(E)], -1).astype(np.float32)
sun = np.array([-26, 34, 16], np.float32); sun /= np.linalg.norm(sun); S = np.array([.35, .8, -.2], np.float32)
sy = np.maximum(D[..., 1], .055); t0, t1 = B / sy, Tp / sy; n = 44; T = np.ones((H, W), np.float32); C = np.zeros((H, W, 3), np.float32); st = np.minimum((t1 - t0) / n, .16); jit = rng.random((H, W)).astype(np.float32)
for k in range(n):
    p = D * (t0 + (k + jit) * st)[..., None] * np.array([1.7, 1, 1.7], np.float32) + np.array([11, 0, 7], np.float32); d = dens(p); m = d > .001
    if not m.any(): continue
    q = p[m]; sh = 0
    for j in range(1, 6): sh = sh + dens(q + sun * .055 * j * j * .55, 3) * .055 * j
    a = 1 - np.exp(-d[m] * st[m] * 26); L = np.exp(-sh * 3.2) * .6 + np.exp(-sh * .6) * .4; h = np.clip((q[:, 1] - B) / (Tp - B), 0, 1)
    col = L[:, None] * np.array([1.06, 1.0, .92]) * .78 + (np.array([.66, .76, .92]) * (.62 + .45 * h[:, None])) * .56
    C[m] += (T[m] * a)[:, None] * col; T[m] *= 1 - a
y = np.sin(E)[..., None]; zen, mid, hor = np.array([.20, .47, .86]), np.array([.42, .72, .96]), np.array([.80, .92, .98])
sky = hor + (mid - hor) * np.clip(y / .22, 0, 1) ** .7; sky = sky + (zen - sky) * np.clip((y - .1) / .8, 0, 1) ** .8
fade = np.clip((D[..., 1] - .035) / .12, 0, 1)[..., None]; a = (1 - T)[..., None]; cl = C / np.maximum(a, 1e-3); cl = cl * fade + (sky * .4 + cl * .6) * (1 - fade); a = a * np.clip(D[..., 1] / .05, 0, 1)[..., None]
img = np.clip(sky * (1 - a) + cl * a, 0, 1); Image.fromarray((img * 255).astype(np.uint8)).save(sys.argv[1] + '/sky.png')
