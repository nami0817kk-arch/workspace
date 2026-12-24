"""選手の3D（people.glb）と、話す女性の3D（women.glb）を作る。体・顔・髪は VRoid の公式モデル（CC0）、服はそこから切り出して仕立て直す。

  python -I tool/match3d/people.py <Base_Male.vrm と HairSample_Male.vrm と fumiriya.vrm のあるフォルダ> <出力.glb>
  python -I tool/match3d/people.py <同じフォルダ（Base_Female.vrm と HairSample_Female.vrm も置く）> <women.glb> women

女性の体は、いったん男性の骨の位置へ寄せて同じ寸法で仕立て、書き出すときに女性の骨へ戻す。

向きは「前（ネット側）が +z、選手の左が +x、床が y=0」。骨は素の姿勢で回転なし。
服の絵は R=布の陰、G=差し色の所。色は動かすときに塗る。
"""
import io, json, struct, sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC, OUT, WOMAN = Path(sys.argv[1]), Path(sys.argv[2]), 'women' in sys.argv[3:]
COMP = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
SIZE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


class Vrm:
    def __init__(self, path):
        b = path.read_bytes(); n = struct.unpack('<I', b[12:16])[0]
        self.j, self.bin = json.loads(b[20:20 + n]), b[28 + n:]
        N = self.j['nodes']; self.parent = {c: i for i, x in enumerate(N) for c in x.get('children', [])}
        self.name = [x['name'] for x in N]

    def view(self, i, dtype, count, off=0):
        v = self.j['bufferViews'][i]; return np.frombuffer(self.bin, dtype, count, v.get('byteOffset', 0) + off)

    def acc(self, i):
        a = self.j['accessors'][i]; k = SIZE[a['type']]; t = COMP[a['componentType']]
        x = self.view(a['bufferView'], t, a['count'] * k, a.get('byteOffset', 0)).copy() if 'bufferView' in a else np.zeros(a['count'] * k, t)
        x = x.reshape(-1, k)
        if 'sparse' in a:
            s = a['sparse']; idx = self.view(s['indices']['bufferView'], COMP[s['indices']['componentType']], s['count'], s['indices'].get('byteOffset', 0))
            x[idx] = self.view(s['values']['bufferView'], t, s['count'] * k, s['values'].get('byteOffset', 0)).reshape(-1, k)
        return x

    def world(self, i):
        t = np.array(self.j['nodes'][i].get('translation', [0, 0, 0]), float)
        return t + (self.world(self.parent[i]) if i in self.parent else 0)

    def image(self, key):
        im = next(i for i in self.j['images'] if i['name'] == key); v = self.j['bufferViews'][im['bufferView']]
        return Image.open(io.BytesIO(self.bin[v.get('byteOffset', 0):][:v['byteLength']])).convert('RGBA')

    def part(self, mesh, mat):
        """材質の名前が mat で始まる面を集め、使う頂点だけにして返す"""
        k, m = next((k, m) for k, m in enumerate(self.j['meshes']) if m['name'].startswith(mesh))
        ps = [p for p in m['primitives'] if self.j['materials'][p['material']]['name'].startswith(mat)]
        node = next(x for x in self.j['nodes'] if x.get('mesh') == k); joints = self.j['skins'][node['skin']]['joints']
        at = ps[0]['attributes']; tri = np.concatenate([self.acc(p['indices']).ravel() for p in ps]).astype(np.int64).reshape(-1, 3)
        o = dict(p=self.acc(at['POSITION']).astype(float) * FLIP, n=self.acc(at['NORMAL']).astype(float) * FLIP, uv=self.acc(at['TEXCOORD_0']).astype(float) % 1.0,
                 j=np.array([BONE[self.keep(x)] for x in joints])[self.acc(at['JOINTS_0'])], w=self.acc(at['WEIGHTS_0']).astype(float), tri=tri)
        o['morph'] = [self.acc(t['POSITION']).astype(float) * FLIP for t in ps[0].get('targets', [])]
        o['morphNames'] = [x.split('Fcl_')[-1].replace('Eye_', 'EYE_') for x in ps[0].get('extras', {}).get('targetNames', [])]
        if self is base: shift(o, 1)
        return trim(o)

    def keep(self, i):
        while self.name[i] not in BONE:
            if i not in self.parent: return 'J_Bip_C_Hips'
            i = self.parent[i]
        return self.name[i]


FLIP = np.array([-1, 1, -1.])


def trim(o, keep=None):
    o = dict(o); t = o['tri'] if keep is None else o['tri'][keep(o['p'][o['tri']])]
    u, inv = np.unique(t, return_inverse=True); o['tri'] = inv.reshape(-1, 3)
    for k in ('p', 'n', 'uv', 'j', 'w', 'sway'):
        if k in o: o[k] = o[k][u]
    o['morph'] = [m[u] for m in o['morph']]; return o


def normals(o):
    key = np.round(o['p'] * 2e4).astype(np.int64); _, g = np.unique(key, axis=0, return_inverse=True); g = g.ravel()
    a, b, c = (o['p'][o['tri'][:, k]] for k in range(3)); f = np.cross(b - a, c - a); acc = np.zeros((g.max() + 1, 3))
    for k in range(3): np.add.at(acc, g[o['tri'][:, k]], f)
    n = acc[g]; o['n'] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); return o


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


man = Vrm(SRC / 'Base_Male.vrm'); base, G = (Vrm(SRC / 'Base_Female.vrm'), 'F00') if WOMAN else (man, 'M00')
KEEP = [n for n in base.name if n.startswith('J_Bip') or n.startswith('J_Adj') and 'FaceEye' in n]
BONE = {n: k for k, n in enumerate(KEEP)}
short, spiky = Vrm(SRC / 'HairSample_Male.vrm'), Vrm(SRC / 'fumiriya.vrm')
idx = {n: base.name.index(n) for n in KEEP}
pos = {n: man.world(man.name.index(n)) * FLIP for n in KEEP}; own = {n: base.world(idx[n]) * FLIP for n in KEEP}     # 仕立てる寸法と、書き出す骨
GAP = np.array([pos[n] - own[n] for n in KEEP])
def shift(o, k):
    w = o['w'] / o['w'].sum(1, keepdims=True); o['p'] = o['p'] + k * (GAP[o['j']] * w[:, :, None]).sum(1)
par = {n: (base.keep(base.parent[idx[n]]) if n != 'J_Bip_C_Hips' else None) for n in KEEP}

# ── 顔。使う表情だけを混ぜて作っておく ──
MIX = {
    'focus': {'BRW_Angry': .55, 'EYE_Angry': .35, 'MTH_Down': .25},
    'grit': {'BRW_Angry': 1, 'EYE_Angry': .8, 'MTH_I': .75, 'MTH_Angry': .35},
    'shout': {'BRW_Angry': 1, 'EYE_Angry': .5, 'MTH_A': 1.05, 'MTH_Angry': .2},
    'joy': {'BRW_Joy': .8, 'EYE_Joy': 1, 'MTH_Joy': 1},
    'regret': {'BRW_Sorrow': 1, 'EYE_Close': .55, 'MTH_I': .45, 'MTH_Down': .6},
    'blink': {'EYE_Close': 1},
    'talk': {'MTH_A': .7},
    'warm': {'BRW_Joy': .7, 'EYE_Fun': .35},
    'worry': {'BRW_Sorrow': 1.3, 'EYE_Sorrow': .3, 'MTH_Down': .25},
    'surprise': {'BRW_Surprised': 1, 'EYE_Surprised': .5, 'MTH_O': .3},
    'grin': {'MTH_Fun': .9},
}
def face(mat):
    o = base.part('Face', mat); n = o['morphNames']
    o['morph'] = [sum(w * o['morph'][n.index(k)] for k, w in m.items()) for m in MIX.values()]; return o

parts = {'face': face(G + '_000_00_Face_00_SKIN'), 'mouth': face(G + '_000_00_FaceMouth'), 'white': face(G + '_000_00_EyeWhite'), 'iris': face(G + '_000_00_EyeIris'),
         'shine': face(G + '_000_00_EyeHighlight'), 'line': face(G + '_000_00_FaceEyeline'), 'lash': face(G + '_000_00_FaceEyelash'), 'brow': face(G + '_000_00_FaceBrow')}

# ── 体。服の下は省く ──
body = base.part('Body', G + '_001_01_Body_00_SKIN')
cen = lambda t: t.mean(1)
def bare(t):
    c = cen(t); x, y = np.abs(c[:, 0]), c[:, 1]
    torso = (y > .65) & (y < 1.40) & (x < .2); sleeve = (y > 1.3) & (y < 1.46) & (x > .1) & (x < .235)
    return ~torso & ~sleeve & (y > .16)
parts['skin'] = trim(body, bare)
def shell(o, keep, push):
    o = normals(trim(o, keep)); o['p'] = o['p'] + o['n'] * push(o['p'])[:, None]; return normals(o)
parts['band'] = shell(body, lambda t: (np.abs(cen(t)[:, 0]) > .52) & (np.abs(cen(t)[:, 0]) < .59) & (cen(t)[:, 1] > 1.3), lambda p: np.full(len(p), .006))

# ── ウェアを仕立てる道具 ──
def dense(o):
    W = np.zeros((len(o['p']), len(KEEP))); w = o['w'] / o['w'].sum(1, keepdims=True)
    for k in range(4): np.add.at(W, (np.arange(len(W)), o['j'][:, k]), w[:, k])
    return dict(p=o['p'].copy(), W=W, tri=o['tri'].copy())
def weld(o):
    key = np.round(o['p'] * 2e4).astype(np.int64); _, first, g = np.unique(key, axis=0, return_index=True, return_inverse=True); t = g.ravel()[o['tri']]
    return dict(p=o['p'][first], W=o['W'][first], tri=t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0])])
def clip(o, f):
    """f(p) > 0 の側だけ残す。境目の三角は切って、縁をまっすぐにする"""
    d = f(o['p']); P, W, T, cut = list(o['p']), list(o['W']), [], {}
    def mid(a, b):
        k = (min(a, b), max(a, b))
        if k not in cut: u = d[k[0]] / (d[k[0]] - d[k[1]]); cut[k] = len(P); P.append(P[k[0]] * (1 - u) + P[k[1]] * u); W.append(W[k[0]] * (1 - u) + W[k[1]] * u)
        return cut[k]
    for t in o['tri']:
        poly = []
        for a, b in zip(t, np.roll(t, -1)):
            if d[a] > 0: poly.append(a)
            if (d[a] > 0) != (d[b] > 0): poly.append(mid(a, b))
        T += [[poly[0], poly[k], poly[k + 1]] for k in range(1, len(poly) - 1)]
    t = np.array(T); u, i = np.unique(t, return_inverse=True); return dict(p=np.array(P)[u], W=np.array(W)[u], tri=i.reshape(-1, 3))
def finer(o):
    """三角を4つに割る"""
    t = o['tri']; e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), axis=1); u, i = np.unique(e, axis=0, return_inverse=True); m = i.reshape(3, -1) + len(o['p']); a, b, c = t.T
    return dict(p=np.r_[o['p'], o['p'][u].mean(1)], W=np.r_[o['W'], o['W'][u].mean(1)], tri=np.concatenate([np.c_[a, m[0], m[2]], np.c_[m[0], b, m[1]], np.c_[m[2], m[1], c], np.c_[m[0], m[1], m[2]]]))
def relax(o, times):
    """筋肉のでこぼこをならす。縁は縁どうしでならす"""
    t = o['tri']; e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); u, n = np.unique(np.sort(e, axis=1), axis=0, return_counts=True); rim = np.zeros(len(o['p']), bool); rim[u[n == 1]] = True
    u = np.r_[u, u[:, ::-1]]; u = u[~rim[u[:, 0]]]
    for _ in range(times): acc = np.zeros_like(o['p']); num = np.zeros(len(acc)); np.add.at(acc, u[:, 0], o['p'][u[:, 1]]); np.add.at(num, u[:, 0], 1); k = num > 0; o['p'][k] = o['p'][k] * .4 + acc[k] / num[k, None] * .6
    return o
def finish(o, uv, sway):
    """面ごとに絵の場所を決め、骨を4本に絞る。uv(面の中心, 頂点) → 0〜1"""
    n = normals(dict(o))['n']; t = o['tri']; P = o['p'][t]; q = uv(P); f = np.c_[t.ravel(), np.round(q.reshape(-1, 2) * 65535)].astype(np.int64); u, i = np.unique(f, axis=0, return_inverse=True); v = u[:, 0]
    W = o['W'][v]; j = np.argsort(-W, axis=1)[:, :4]; r = dict(p=o['p'][v], n=n[v], uv=u[:, 1:] / 65535, j=j, w=np.take_along_axis(W, j, 1), tri=i.reshape(-1, 3), morph=[]); r['sway'] = sway(r['p']); return r
def around(x, z):
    """面の3点の角度。後ろの継ぎ目をまたぐ面は1周ぶんずらす"""
    a = np.arctan2(x, z); return np.where((a.max(1) - a.min(1) > np.pi)[:, None] & (a < 0), a + 2 * np.pi, a)
TURN = 1 / (2 * np.pi + .7)     # 1周と、継ぎ目の余り

SY = (.86, 1.48); SX = (.12, .33); PY = (.62, 1.12)
def straight(s, y, torso):
    """女性の服。体の線をなぞらず、胸のいちばん出た所からまっすぐ落とす"""
    p = s['p']; torso = np.maximum(torso, 1 - step(y, 1.10, 1.22)); A = np.linspace(-np.pi, np.pi, 49); Y = np.linspace(1.34, .90, 23); a, d = np.arctan2(p[:, 0], p[:, 2]), np.hypot(p[:, 0], p[:, 2]); r = np.zeros((23, 49)); on = np.abs(p[:, 0]) < .19
    for i in range(23):
        for k in range(49): m = on & (np.abs(y - Y[i]) < .02) & (np.abs((a - A[k] + np.pi) % (2 * np.pi) - np.pi) < .12); r[i, k] = np.median(d[m]) if m.any() else 0
    r = np.maximum.accumulate(np.max([np.roll(r[:, :48], e, 1) for e in (-2, -1, 0, 1, 2)], axis=0), axis=0); r = np.mean([np.roll(r, e, 1) for e in (-2, -1, 0, 1, 2)], axis=0); r = np.c_[r, r[:, :1]]; top = np.maximum(r[:1], r[8:9] * .86); r[:8] = top + (r[8:9] - top) * (np.arange(8) / 8)[:, None]; u, v = np.clip((Y[0] - y) / (Y[0] - Y[-1]) * 22, 0, 21.999), (a + np.pi) / (2 * np.pi) * 47.999; i, k = u.astype(int), v.astype(int); u, v = u - i, v - k
    to = (r[i, k] * (1 - v) + r[i, k + 1] * v) * (1 - u) + (r[i + 1, k] * (1 - v) + r[i + 1, k + 1] * v) * u; g = torso * step(1.33 - y, 0, .06); p[:, [0, 2]] *= (1 + g * (to * .97 / d - 1))[:, None]; q = p.copy(); relax(s, 110); p[:] = q + (p - q) * (torso * step(1.42 - y, 0, .08))[:, None]
    return torso

# 靴下。甲は靴ひもが見えるように空ける
s = clip(clip(weld(dense(trim(body, lambda t: t[:, :, 1].min(1) < .32))), lambda p: .29 - p[:, 1]), lambda p: .045 - p[:, 2] + (p[:, 1] - .10) * .6)
s = clip(s, lambda p: p[:, 1] - .05); s['n'] = 0; normals(s); s['p'] += s['n'] * (.004 + .004 * step(s['p'][:, 1], .25, .29))[:, None]; del s['n']; parts['sock'] = finish(s, lambda P: P[:, :, :2] * 0, lambda p: 0 * p[:, 0]); del parts['sock']['sway']

# ── テニスウェア。体の形から起こし、ならしてから、ゆったり落とす ──
s = weld(dense(trim(body, lambda t: (t[:, :, 1].max(1) > .95) & (np.abs(t[:, :, 0]).min(1) < .34))))
s = clip(clip(clip(s, lambda p: p[:, 1] - .975), lambda p: .305 - np.abs(p[:, 0])), lambda p: 1.462 + .035 * np.maximum(step(np.abs(p[:, 0]), .03, .07), step(-p[:, 2], 0, .03)) - p[:, 1] - .30 * p[:, 2])
s = relax(finer(relax(s, 3)), 5); p = s['p']; torso = 1 - step(np.abs(p[:, 0]), .14, .19); arm = 1 - torso; y = p[:, 1].copy()
if WOMAN: torso = straight(s, y, torso)
kx = np.interp(y, [.97, 1.05, 1.15, 1.25, 1.34], [1.0, 1.06, 1.2, 1.15, 1.0]); kz = np.interp(y, [.97, 1.05, 1.15, 1.25, 1.34], [1.12, 1.12, 1.2, 1.12, 1.0])
if WOMAN: kx = kz = np.interp(y, [.97, 1.08, 1.34], [1.04, 1.04, 1.0])
p[:, 0] *= 1 + (kx - 1) * torso; p[:, 2] = .018 + (p[:, 2] - .018) * (1 + (kz - 1) * torso); p[:, 1] -= np.maximum(0, 1.16 - y) * .5 * torso
s['n'] = 0; normals(s); p += s['n'] * (.011 + .010 * step(1.2 - p[:, 1], 0, .3) * torso + .020 * arm * step(np.abs(p[:, 0]), .16, .30))[:, None]; del s['n']
low = step(1.08 - p[:, 1], 0, .18) * torso; p[:, 2] += .026 * low * step(p[:, 2], .02, .10)
# 裾の前は、上がる太ももに少し付いていく
for S, sx in (('L', 1), ('R', -1)): g = low * .38 * step(p[:, 2], -.02, .08) * step(p[:, 0] * sx, -.05, .05); s['W'] *= (1 - g)[:, None]; s['W'][:, BONE[f'J_Bip_{S}_UpperLeg']] += g
def shirtUV(P):
    a = around(P[:, :, 0], P[:, :, 2] - .018); body_ = np.stack([(a + np.pi) * TURN * .62, (SY[1] - P[:, :, 1]) / (SY[1] - SY[0])], -1)
    a = around(P[:, :, 2], P[:, :, 1] - 1.397); sl = np.stack([.64 + (a + np.pi) * TURN * .36, (np.abs(P[:, :, 0]) - SX[0]) / (SX[1] - SX[0]) * .49 + np.where(P[:, :, 0].mean(1) > 0, 0, .51)[:, None]], -1)
    return np.clip(np.where((np.abs(P[:, :, 0]).mean(1) > .172)[:, None, None], sl, body_), 0, 1)
parts['shirt'] = finish(s, shirtUV, lambda p: step(1.2 - p[:, 1], 0, .3) * .8 + step(np.abs(p[:, 0]), .17, .30) * .4)
# 襟だけは元の服から
c = man.part('Body', 'M00_001_01_Tops'); q = c['uv'][c['tri']].mean(1) * 480; c['tri'] = c['tri'][(q[:, 0] > 150) & (q[:, 0] < 330) & (q[:, 1] < 122) & (np.abs(c['p'][c['tri']][:, :, 0]).max(1) < .105)]; c = normals(trim(c)); c['p'] += c['n'] * .004
parts['collar'] = c

# ── ショートパンツ。ズボンを膝の上で切って広げる ──
HEM = .645
if WOMAN: s = relax(finer(relax(clip(clip(weld(dense(trim(body, lambda t: (t[:, :, 1].min(1) < 1.0) & (np.abs(t[:, :, 0]).max(1) < .3)))), lambda p: p[:, 1] - HEM), lambda p: .985 - p[:, 1]), 2)), 4)     # 元の服がスカートなので、脚から起こす
else: s = clip(weld(dense(man.part('Body', 'M00_001_01_Bottoms'))), lambda p: p[:, 1] - HEM)
p = s['p']; ax = np.sign(p[:, 0]) * .082; k = np.interp(p[:, 1], [.64, .75, .93], [1.42, 1.24, 1.0]) if WOMAN else 1 + .46 * step(.93 - p[:, 1], 0, .3)
r = p[:, 0] - ax; out = np.where(r * ax > 0, k, 1 + (k - 1) * .45); p[:, 0] = ax + r * out; p[:, 2] *= k
s['n'] = 0; normals(s); p += s['n'] * (np.full(len(p), .006) if WOMAN else .004 - .020 * step(p[:, 1], .86, .97))[:, None]; del s['n']
for S in 'LR': W = s['W']; W[:, BONE[f'J_Bip_{S}_UpperLeg']] += W[:, BONE[f'J_Bip_{S}_LowerLeg']]; W[:, BONE[f'J_Bip_{S}_LowerLeg']] = 0     # 裾がひざに引っぱられないように
def shortsUV(P):
    side = np.where(P[:, :, 0].mean(1) > 0, 1, -1)[:, None]; a = around(P[:, :, 0] * side - .05, P[:, :, 2]); return np.clip(np.stack([(a + np.pi) * TURN, (PY[1] - P[:, :, 1]) / (PY[1] - PY[0])], -1), 0, 1)
parts['shorts'] = finish(s, shortsUV, lambda p: step(.9 - p[:, 1], 0, .27) * .7)

# ── 大人の上着と長ズボン。肌は手と首だけ残す ──
parts['hands'] = trim(body, lambda t: (np.abs(cen(t)[:, 0]) > .54) | (cen(t)[:, 1] > (1.45 if WOMAN else 1.36)) & (np.abs(cen(t)[:, 0]) < .10))
s = weld(dense(trim(body, lambda t: (t[:, :, 1].max(1) > .88) & (np.abs(t[:, :, 0]).min(1) < .62))))
s = clip(clip(clip(s, lambda p: p[:, 1] - .905), lambda p: .582 - np.abs(p[:, 0])), lambda p: (1.505 if WOMAN else 1.475) + .035 * np.maximum(step(np.abs(p[:, 0]), .03, .07), step(-p[:, 2], 0, .03)) - p[:, 1] - .30 * p[:, 2])
s = relax(finer(relax(s, 3)), 6); p = s['p']; y = p[:, 1].copy(); torso = 1 - step(np.abs(p[:, 0]), .14, .19)
if WOMAN:
    torso = straight(s, y, torso)
arm = 1 - torso
kx = np.interp(y, [.90, .97, 1.05, 1.15, 1.25, 1.34], [1.02, 1.05, 1.12, 1.24, 1.17, 1.02]); kz = np.interp(y, [.90, .97, 1.05, 1.15, 1.25, 1.34], [1.06, 1.12, 1.2, 1.26, 1.15, 1.02])
if WOMAN: kx = kz = np.interp(y, [.90, .96, 1.08, 1.34], [1.0, 1.08, 1.08, 1.02])
p[:, 0] *= 1 + (kx - 1) * torso; p[:, 2] = .018 + (p[:, 2] - .018) * (1 + (kz - 1) * torso)
s['n'] = 0; normals(s); m = np.abs(p[:, 0]); p += s['n'] * (.016 + arm * (.012 + .008 * step(m, .2, .5) - .016 * step(m, .55, .582)) + .004 * torso + (.016 * step(y, 1.40, 1.50) if WOMAN else 0))[:, None]; del s['n']
for S, sx in (('L', 1), ('R', -1)): g = step(1.02 - p[:, 1], 0, .1) * .2 * torso * step(p[:, 0] * sx, -.05, .05); s['W'] *= (1 - g)[:, None]; s['W'][:, BONE[f'J_Bip_{S}_UpperLeg']] += g
p[:, 1] = np.maximum(p[:, 1], .918); t = step(1.04 - p[:, 1], 0, .08) * torso; s['W'] *= (1 - t)[:, None]; s['W'][:, BONE['J_Bip_C_Hips']] += t
JX = (.12, .60)
def jacketUV(P):
    a = around(P[:, :, 0], P[:, :, 2] - .018); body_ = np.stack([(a + np.pi) * TURN * .62, (1.52 - P[:, :, 1]) / .66], -1)
    a = around(P[:, :, 2], P[:, :, 1] - 1.397); sl = np.stack([.64 + (a + np.pi) * TURN * .36, (np.abs(P[:, :, 0]) - JX[0]) / (JX[1] - JX[0]) * .49 + np.where(P[:, :, 0].mean(1) > 0, 0, .51)[:, None]], -1)
    return np.clip(np.where((np.abs(P[:, :, 0]).mean(1) > .172)[:, None, None], sl, body_), 0, 1)
parts['jacket'] = finish(s, jacketUV, lambda p: step(1.1 - p[:, 1], 0, .2) * .4 + step(np.abs(p[:, 0]), .2, .5) * .3)
if WOMAN:     # 元の服がスカートなので、脚から起こす
    s = relax(finer(relax(clip(clip(weld(dense(trim(body, lambda t: (t[:, :, 1].min(1) < 1.0) & (np.abs(t[:, :, 0]).max(1) < .3)))), lambda p: p[:, 1] - .075), lambda p: .985 - p[:, 1]), 2)), 4); p = s['p']; k = np.interp(p[:, 1], [.075, .14, .3, .45, .58, .75, .93], [2.1, 2.0, 1.62, 1.52, 1.48, 1.22, .96])
else: s = clip(weld(dense(base.part('Body', 'M00_001_01_Bottoms'))), lambda p: p[:, 1] - .075); p = s['p']; k = 1 + .24 * step(.93 - p[:, 1], 0, .2)
ax = np.sign(p[:, 0]) * .082
p[:, 0] = ax + (p[:, 0] - ax) * np.where((p[:, 0] - ax) * ax > 0, k, 1 + (k - 1) * .5); p[:, 2] *= k; s['n'] = 0; normals(s); p += s['n'] * .004; del s['n']
parts['pants'] = finish(s, lambda P: np.clip(np.stack([(around(P[:, :, 0] * np.where(P[:, :, 0].mean(1) > 0, 1, -1)[:, None] - .08, P[:, :, 2]) + np.pi) * TURN, (1.12 - P[:, :, 1]) / 1.06], -1), 0, 1), lambda p: step(.9 - p[:, 1], 0, .8) * .25)

if WOMAN:
    # 腰に巻くエプロン。上着とズボンの外側を測り、すそへ広がる布を前に垂らす
    A = np.linspace(-1.75, 1.75, 33); Y = np.linspace(1.10, .60, 22); Q = [(o['p'][np.abs(o['p'][:, 0]) < .22], o) for o in (parts['jacket'], parts['pants'])]; r = np.zeros((len(Y), len(A)))
    for q, _ in Q:
        a, d = np.arctan2(q[:, 0], q[:, 2] - .01), np.hypot(q[:, 0], q[:, 2] - .01)
        for i, y in enumerate(Y):
            for k, b in enumerate(A): m = (np.abs(q[:, 1] - y) < .03) & (np.abs(a - b) < .14); r[i, k] = max(r[i, k], d[m].max() if m.any() else 0)
    r = np.maximum.accumulate(np.maximum(r, .06), axis=0)
    for _ in range(3): e = np.pad(r, 1, mode='edge'); r = (e[1:-1, 1:-1] * 2 + e[:-2, 1:-1] + e[2:, 1:-1] + e[1:-1, :-2] + e[1:-1, 2:]) / 6
    r += .010 + np.linspace(0, .02, len(Y))[:, None] * (1 + .25 * np.cos(A * 7)); r[0] += .004; r[1] += .006; r[2] -= .003
    n = len(A); P = np.stack([r * np.sin(A), np.repeat(Y[:, None], n, 1) + .012 * np.cos(A), .01 + r * np.cos(A)], -1).reshape(-1, 3); i, k = np.mgrid[0:len(Y) - 1, 0:n - 1]; a = (i * n + k).ravel(); tri = np.concatenate([np.c_[a, a + n, a + 1], np.c_[a + 1, a + n, a + n + 1]])
    up = step(P[:, 1], 1.0, 1.1) * .5; lg = [step(.98 - P[:, 1], 0, .25) * .6 * step(P[:, 0] * k, -.06, .08) for k in (1, -1)]; parts['apron'] = normals(dict(p=P, uv=P[:, :2] * 0, j=np.tile([BONE[f'J_Bip_{k}'] for k in ('C_Hips', 'C_Spine', 'L_UpperLeg', 'R_UpperLeg')], (len(P), 1)), w=np.c_[np.maximum(0, 1 - up - lg[0] - lg[1]), up, lg[0], lg[1]], tri=tri, morph=[], sway=step(1.0 - P[:, 1], 0, .4)))

# ── テニスシューズ。かかとからつま先へ輪切りを並べる ──
ZS = np.array([-.101, -.099, -.092, -.078, -.055, -.025, .01, .04, .066, .09, .112, .134, .154, .17, .182, .19, .193])
CX = np.interp(ZS, [-.09, 0, .06, .13, .19], [.042, .047, .050, .054, .054]); WX = np.interp(ZS, [-.101, -.092, -.078, -.055, -.02, .02, .07, .112, .134, .154, .17, .182, .19, .193], [.001, .024, .033, .039, .042, .043, .048, .0515, .050, .045, .037, .026, .014, .001])
TOP = np.interp(ZS, [-.101, -.085, -.05, .02, .05, .08, .112, .15, .175, .193], [.082, .100, .106, .114, .104, .085, .066, .055, .046, .024]); LOW = np.interp(ZS, [-.101, -.08, .11, .16, .193], [.006, 0, 0, .004, .015]); SOLE = np.interp(ZS, [-.1, 0, .12, .193], [.036, .032, .027, .020])
UPS = np.linspace(0, 1, 8)
def ring(k):
    w, h, y0, y1 = WX[k], TOP[k], LOW[k], SOLE[k]; half = [(0, y0), (w * .94, y0), (w * 1.09, y0 + .007), (w * 1.09, y1 - .003), (w * 1.0, y1)] + [(w * np.cos(a * np.pi / 2) ** .62, y1 + (h - y1) * np.sin(a * np.pi / 2) ** .95) for a in UPS[1:]]
    return [(x, y) for x, y in half] + [(-x, y) for x, y in half[-2:0:-1]] + [(0, y0)]
R0 = len(ring(0)); P = np.array([[(CX[k] + x, y, ZS[k]) for x, y in ring(k)] for k in range(len(ZS))]); tri = []
for i in range(len(ZS) - 1):
    for k in range(R0 - 1): a, b, c, d = i * R0 + k, i * R0 + k + 1, (i + 1) * R0 + k, (i + 1) * R0 + k + 1; tri += [[a, b, c], [b, d, c]]
uv = np.array([[(i / (len(ZS) - 1), k / (R0 - 1)) for k in range(R0)] for i in range(len(ZS))]).reshape(-1, 2); P = P.reshape(-1, 3); tri = np.array(tri)
v = P[tri]; g = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); mid = v.mean(1) - [.05, .045, .05]
if (g * mid).sum() < 0: tri = tri[:, ::-1]
if WOMAN: P = P * [.92, .92, .86]
def foot(S, sx):
    tb = step(P[:, 2], .07, .115); o = dict(p=P * [sx, 1, 1], uv=uv, tri=tri if sx > 0 else tri[:, ::-1], j=np.tile([BONE[f'J_Bip_{S}_Foot'], BONE[f'J_Bip_{S}_ToeBase'], 0, 0], (len(P), 1)), w=np.c_[1 - tb, tb, 0 * tb, 0 * tb], morph=[]); return normals(o)
l, r = foot('L', 1), foot('R', -1); parts['shoe'] = {**{k: np.r_[l[k], r[k]] for k in ('p', 'n', 'uv', 'j', 'w')}, 'tri': np.r_[l['tri'], r['tri'] + len(P)], 'morph': []}

# ── 髪3種。頭に固定し、毛先ほど揺れる ──
head = pos['J_Bip_C_Head']
def hair(v, mesh, mat):
    o = v.part(mesh, mat); o['p'] += 0 if WOMAN and v is base else head - v.world(v.name.index('J_Bip_C_Head')) * FLIP
    o['j'] = np.full_like(o['j'], BONE['J_Bip_C_Head']); o['w'] = np.tile([1., 0, 0, 0], (len(o['p']), 1))
    c = head + [0, .1, 0]; o['sway'] = step(np.linalg.norm((o['p'] - c) * [1, .8, 1], axis=1), .1, .2) * step(.24 - (o['p'][:, 1] - head[1]), 0, .2); return o
parts['hairShort'] = hair(short, 'Hair', 'F00')
if not WOMAN: parts['hairSpiky'] = hair(spiky, 'Hair', 'F00')
parts['hairBack'] = hair(base, 'Body', G + '_000_HairBack')

if WOMAN:
    # 見本の髪は、左右で結んだ毛束と頭の上の飾りの寄せ集め。毛束ごとに分けて、飾りを捨て、結んだ髪を付け替える
    o = hair(Vrm(SRC / 'HairSample_Female.vrm'), 'Hair', 'F00'); g = np.unique(np.round(o['p'] * 2e4).astype(np.int64), axis=0, return_inverse=True)[1].ravel(); lab = np.arange(g.max() + 1)
    while True:
        t = lab[g[o['tri']]]; low = t.min(1); new = lab.copy()
        for k in range(3): np.minimum.at(new, g[o['tri'][:, k]], low)
        if (new == lab).all(): break
        lab = new
    kind = {}
    for u in np.unique(lab[g]): q = o['p'][lab[g] == u] - head; far = np.abs(q[:, 0]).max(); kind[u] = 'ear' if far > .125 and q[:, 1].min() > .09 else 'tail' if far > .135 else 'front'
    lock = np.array([kind[u] for u in lab[g]])[o['tri'][:, 0]]
    def locks(k): return trim({**o, 'tri': o['tri'][lock == k]})
    parts['hairFront'] = locks('front')
    def tail(f):
        o = locks('tail'); q = o['p'] - head; o['p'] = head + f(np.abs(q[:, 0]) - .085, q[:, 1] - .175, q[:, 2] + .02, np.sign(q[:, 0])); return normals(o)
    parts['hairPony'] = tail(lambda x, y, z, s: np.c_[z * s * .9 + s * .008 + .02 + .13 * step(x, 0, .1), .245 + y * 1.2 + .06 * step(x, 0, .05), -.10 - x * 1.5])
    parts['hairLow'] = tail(lambda x, y, z, s: np.c_[.062 + x * .35 + s * .006, -.03 + y * .8, -.04 + z * .8 + .215 * step(-y, 0, .13)])
    o = parts['hairLow']; t = step(head[1] - o['p'][:, 1], .02, .10); o['j'][:, 1] = BONE['J_Bip_C_UpperChest']; o['w'] = np.c_[1 - t, t, 0 * t, 0 * t]     # 毛先は肩に掛かったまま

# ── 絵 ──
# ウェアの絵は形の上の場所から直接描く。R=布の陰（.42 より下が陰）、G=差し色、B=黒いゴム
def sheet(size, f):
    v, u = np.mgrid[0:size * 2, 0:size * 2] / (size * 2 - 1.); return Image.fromarray((np.clip(np.stack(f(u, v), -1), 0, 1) * 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)
def crease(x, y, x0, y0, x1, y1, w):
    """端が細くなる、しわ1本"""
    dx, dy = x1 - x0, y1 - y0; t = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy), 0, 1); d = np.hypot(x - x0 - t * dx, y - y0 - t * dy); return np.clip(1.2 - d / (w * np.sin(np.pi * np.clip(t, .04, .96))), 0, 1)
def drawShirt(u, v):
    a = u / (TURN * .62) - np.pi; a = np.where(a > np.pi, a - 2 * np.pi, a); y = SY[1] - v * (SY[1] - SY[0]); m = np.abs(a); x = a * .14
    panel = np.abs(m - 1.62) < .16 + .42 * step(1.36 - y, 0, .5); pipe = np.abs(np.abs(m - 1.62) - (.20 + .42 * step(1.36 - y, 0, .5))) < .016
    f = sum(crease(np.abs(x), y, *c) for c in [(.20, 1.31, .10, 1.26, .006), (.19, 1.27, .12, 1.20, .005), (.16, 1.07, .06, 1.03, .006), (.19, 1.01, .10, .985, .007), (.12, .94, .03, .97, .006), (.36, 1.30, .30, 1.21, .006), (.34, 1.04, .42, 1.0, .007), (.30, .96, .40, .94, .006)])
    f = f + ((m < .012) & (y > 1.355)) + (np.abs(y - .885) < .0022) * .9 + ((np.hypot(x, y - 1.375) < .0035) | (np.hypot(x, y - 1.41) < .0035)) * 0
    R, G = .62 - .34 * np.clip(f, 0, 1), np.where((panel | pipe) & (y < 1.325), 1., 0.)
    b = (u - .64) / (TURN * .36) - np.pi; z = SX[0] + ((v * 1.0) % .51) / .49 * (SX[1] - SX[0]); sl = u > .632
    R = np.where(sl, .62 - .34 * np.clip(crease(b, z * 8, 2.6, 1.6, 3.6, 1.95, .05) + crease(b, z * 8, -1.4, 1.65, -.5, 1.9, .05) + (np.abs(z - .272) < .0016), 0, 1), R); G = np.where(sl, np.where(z > .283, 1., 0.), G); return R, G, 0 * u
def drawJacket(u, v):
    a = u / (TURN * .62) - np.pi; a = np.where(a > np.pi, a - 2 * np.pi, a); y = 1.52 - v * .66; m = np.abs(a); x = a * .14
    f = sum(crease(np.abs(x), y, *c) for c in [(.20, 1.31, .09, 1.25, .007), (.19, 1.25, .11, 1.17, .006), (.17, 1.10, .05, 1.05, .007), (.19, 1.02, .08, .98, .008), (.12, .95, .03, .98, .007), (.36, 1.30, .29, 1.20, .007), (.34, 1.04, .42, 1.0, .008)])
    f = f + (m < .022) + (np.abs(y - .935) < .003); yoke = (y > 1.30 + .10 * np.clip(m - .3, 0, 1)) & (m < 2.2)
    b = (u - .64) / (TURN * .36) - np.pi; z = JX[0] + (v % .51) / .49 * (JX[1] - JX[0]); sl = u > .632
    g = sum(crease(b, z * 6, *c, .05) for c in [(2.4, 1.3, 3.5, 1.6), (-1.6, 1.4, -.5, 1.65), (1.2, 2.0, 2.6, 2.2), (-2.2, 2.05, -.8, 2.3), (.6, 2.3, 2.0, 2.15), (-1.4, 2.9, -.2, 3.05), (1.8, 2.95, 3.0, 3.1)]) + (np.abs(z - .548) < .002)
    return np.where(sl, .62 - .34 * np.clip(g, 0, 1), .62 - .34 * np.clip(f, 0, 1)), np.where(sl, np.where((np.abs(np.abs(b) - 1.0) < .16) & (b > 0) | (np.abs(b) < 1.75) & (z < .205), 1., 0.), np.where(yoke, 1., 0.)), 0 * u
def drawPants(u, v):
    a = u / TURN - np.pi; a = np.where(a > np.pi, a - 2 * np.pi, a); y = 1.12 - v * 1.06
    f = sum(crease(a, y * 5, *c) for c in [(.5, 4.6, 1.1, 4.3, .05), (-.6, 4.6, .1, 4.4, .05), (.3, 2.6, 1.0, 2.75, .05), (-1.0, 2.45, -.2, 2.6, .05), (2.2, 2.5, 3.0, 2.65, .05), (.2, .7, .9, .85, .05), (-1.1, .6, -.3, .75, .05), (2.0, .75, 2.9, .6, .05)])
    return .62 - .34 * np.clip(f, 0, 1), np.where(np.abs(a - np.pi / 2) < .13, 1., 0.), 0 * u
def drawShorts(u, v):
    a = u / TURN - np.pi; a = np.where(a > np.pi, a - 2 * np.pi, a); y = PY[1] - v * (PY[1] - PY[0]); w = .16 + .26 * step(.86 - y, 0, .22)
    f = sum(crease(a, y * 6, *c) for c in [(.5, 5.6, 1.1, 5.2, .05), (-.6, 5.5, .1, 5.3, .05), (.3, 4.3, .5, 4.9, .05), (2.6, 4.2, 2.4, 4.8, .05), (-2.4, 5.2, -1.7, 5.4, .05)]); f = f + (np.abs(y - .665) < .0022)
    return .62 - .34 * np.clip(f, 0, 1), np.where(np.abs(a - np.pi / 2) < w, 1., 0.), 0 * u
def drawShoe(u, v):
    z = np.interp(u * (len(ZS) - 1), range(len(ZS)), ZS); q = v * (R0 - 1); q = np.minimum(q, R0 - 1 - q)     # q: 0-1 底, 1-3 ゴムの壁, 3-4 段, 4-11 甲
    up = (q - 4) / 7; out = q < 1.35; line = np.abs(q - 2.35) < .16
    lace = (up > .74) & (z > .04) & (z < .108); tongue = (up > .80) & (z > .01) & (z <= .036); slant = z - .075 + up * .085
    heel = (z < -.052 - .02 * up) & (up > 0) ; band = (np.abs(slant) < .013) & (up > 0) & (up < .74) | (np.abs(slant + .036) < .006) & (up > 0) & (up < .74)
    gap = lace & ((z * 1000 % 13.6) < 6)
    dark = (np.abs(q - 3.75) < .22) | (np.abs(up - .72) < .03) & (z > .035) & (z < .112) | (np.abs(z - .118 - .03 * (up - .5) ** 2) < .0022) & (up > .1) | (up > .93) & (z < .02)
    return np.where(dark, .28, .62), np.where((heel | band | tongue | gap | line & (z < .16)) & ~dark, 1., 0.), np.where(out, 1., np.where(dark, .485, 0.))
def bright(im):
    # 髪は明るさだけ残し、色は後から塗る
    L = np.asarray(im.convert('L').resize((512, 512), Image.LANCZOS), float); lo, hi = np.percentile(L, [2, 99]); L = np.clip((L - lo) / (hi - lo), 0, 1)
    return Image.fromarray((150 + 105 * L).astype(np.uint8)).convert('RGB')
tex = {
    'hairFront': bright(Vrm(SRC / 'HairSample_Female.vrm').image('F00_000_Hair_00_01')) if WOMAN else None,
    'face': base.image(G + '_000_00_Face_00').convert('RGB').resize((768, 768), Image.LANCZOS), 'mouth': base.image(G + '_000_00_FaceMouth_00').resize((256, 256), Image.LANCZOS),
    'white': base.image(G + '_000_00_EyeWhite_00').resize((256, 256), Image.LANCZOS), 'iris': base.image(G + '_000_00_EyeIris_00').resize((512, 512), Image.LANCZOS),
    'shine': base.image(G + '_000_00_EyeHighlight_00').resize((256, 256), Image.LANCZOS), 'line': base.image(G + '_000_00_FaceEyeline_00').resize((512, 512), Image.LANCZOS),
    'lash': base.image(G + '_000_00_FaceEyelash_00').resize((512, 512), Image.LANCZOS), 'brow': base.image(G + '_000_00_FaceBrow_00').resize((512, 512), Image.LANCZOS),
    'skin': base.image('F00_001_01_Body_00' if WOMAN else 'M00_001_00_Body_00').convert('RGB').resize((1024, 1024), Image.LANCZOS),
    'shirt': sheet(1024, drawShirt), 'shorts': sheet(512, drawShorts), 'shoe': sheet(512, drawShoe), 'jacket': sheet(1024, drawJacket), 'pants': sheet(512, drawPants),
    'hands': None,
    'hairShort': bright(short.image('F00_000_Hair_00')), 'hairBack': None,
}
if WOMAN:     # 目の色も後から塗る
    # 素体が履いている黒い靴下を、すぐ上の脚の色で消す
    k = np.asarray(tex['skin']).copy(); leg = [slice(0, 245), slice(780, 1024)]
    for x in leg: k[770:, x] = k[735:765, x].mean(0)
    k[np.r_[590:810], 240:785] = np.where((k[590:810, 240:785].max(-1) < 90)[..., None], k[760, 120], k[590:810, 240:785]); tex['skin'] = Image.fromarray(k)
    im = tex['iris']; L = np.asarray(im.convert('L'), float); L = np.clip(L / np.percentile(L[np.asarray(im)[:, :, 3] > 200], 97), 0, 1); tex['iris'] = Image.fromarray((L * 255).astype(np.uint8)).convert('RGB'); tex['iris'].putalpha(im.getchannel('A'))
tex['hands'] = tex['skin']; tex['hairSpiky'] = tex['hairShort']; tex['hairPony'] = tex['hairLow'] = tex['hairFront']; h = base.image(G + '_000_HairBack_00').resize((512, 512), Image.LANCZOS); tex['hairBack'] = bright(h); tex['hairBack'].putalpha(h.getchannel('A'))

if WOMAN:
    for n in ('shirt', 'shorts', 'shoe', 'jacket', 'pants'): del tex[n]     # 服の絵は people.glb のものを使う
    for o in parts.values(): shift(o, -1)
    parts['shoe']['p'][:, 1] -= parts['shoe']['p'][:, 1].min(); pos = own

# ── 書き出し ──
buf, views, accs = bytearray(), [], []
def put(a, target=None):
    while len(buf) % 4: buf.append(0)
    views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes if hasattr(a, 'nbytes') else len(a), **({'target': target} if target else {})}); buf.extend(a.tobytes() if hasattr(a, 'tobytes') else a); return len(views) - 1
def acc(a, kind, comp, norm=False, box=False, target=34962):
    a = np.ascontiguousarray(a.astype(COMP[comp])); accs.append({'bufferView': put(a, target), 'componentType': comp, 'count': len(a), 'type': kind, **({'normalized': True} if norm else {}), **({'min': a.min(0).tolist(), 'max': a.max(0).tolist()} if box else {})}); return len(accs) - 1
nodes = [{'name': n, 'translation': (pos[n] - (pos[par[n]] if par[n] else 0)).round(5).tolist(), 'children': [BONE[c] for c in KEEP if par[c] == n]} for n in KEEP]
for n in nodes:
    if not n['children']: del n['children']
inv = np.zeros((len(KEEP), 16)); inv[:, [0, 5, 10, 15]] = 1; inv[:, 12:15] = -np.array([pos[n] for n in KEEP])
images, textures, materials, meshes, seen = [], [], [], [], {}
for name, o in parts.items():
    m = {'name': name, 'pbrMetallicRoughness': {}}
    if name in tex:
        im = tex[name]
        if id(im) not in seen:
            b = io.BytesIO(); im.save(b, 'WEBP', quality=88, method=6, lossless=name in ('shirt', 'shorts', 'shoe', 'jacket', 'pants')); images.append({'bufferView': put(b.getvalue()), 'mimeType': 'image/webp', 'name': name}); textures.append({'source': len(images) - 1}); seen[id(im)] = len(textures) - 1
        m['pbrMetallicRoughness']['baseColorTexture'] = {'index': seen[id(im)]}
    materials.append(m)
    w = o['w'] / o['w'].sum(1, keepdims=True); wi = np.round(w * 255).astype(int); wi[:, 0] += 255 - wi.sum(1)
    j = np.where(wi > 0, o['j'], 0); ln = np.linalg.norm(o['n'], axis=1, keepdims=True); n4 = np.c_[np.round(o['n'] / np.maximum(ln, 1e-9) * 127), np.zeros(len(j))]
    at = {'POSITION': acc(o['p'], 'VEC3', 5126, box=True), 'TEXCOORD_0': acc(np.round(o['uv'] * 65535), 'VEC2', 5123, True), 'JOINTS_0': acc(j, 'VEC4', 5121), 'WEIGHTS_0': acc(wi, 'VEC4', 5121, True)}
    n3 = np.ascontiguousarray(n4.astype(np.int8)); accs.append({'bufferView': put(n3, 34962), 'componentType': 5120, 'count': len(n3), 'type': 'VEC3', 'normalized': True}); views[-1]['byteStride'] = 4; at['NORMAL'] = len(accs) - 1
    if 'sway' in o:
        sw = np.ascontiguousarray(np.c_[np.round(o['sway'] * 255), np.zeros((len(j), 3))].astype(np.uint8)); accs.append({'bufferView': put(sw, 34962), 'componentType': 5121, 'count': len(sw), 'type': 'SCALAR', 'normalized': True}); views[-1]['byteStride'] = 4; at['_SWAY'] = len(accs) - 1
    pr = {'attributes': at, 'indices': acc(o['tri'].ravel()[:, None], 'SCALAR', 5123, target=34963), 'material': len(materials) - 1}
    assert len(o['p']) < 65536
    mesh = {'name': name, 'primitives': [pr]}
    if o['morph']: pr['targets'] = [{'POSITION': acc(x, 'VEC3', 5126, box=True)} for x in o['morph']]; mesh['extras'] = {'targetNames': list(MIX)}; mesh['weights'] = [0] * len(MIX)
    meshes.append(mesh); nodes.append({'name': name, 'mesh': len(meshes) - 1, 'skin': 0}); print(name, len(o['p']), 'verts', len(o['tri']), 'tris')
ibm = acc(inv, 'MAT4', 5126, target=None)
g = {'asset': {'version': '2.0', 'copyright': 'VRoid Project (pixiv) CC0 / clothes cut by tool/match3d/people.py'}, 'scene': 0, 'scenes': [{'nodes': [0] + list(range(len(KEEP), len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'materials': materials,
     'images': images, 'textures': textures, 'skins': [{'joints': list(range(len(KEEP))), 'inverseBindMatrices': ibm, 'skeleton': 0}], 'accessors': accs, 'bufferViews': views}
while len(buf) % 4: buf.append(0)
g['buffers'] = [{'byteLength': len(buf)}]; js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
OUT.write_bytes(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + buf)
print(OUT, len(OUT.read_bytes()) // 1024, 'KB')
