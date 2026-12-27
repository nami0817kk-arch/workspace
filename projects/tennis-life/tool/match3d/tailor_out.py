"""tailor.py が落とした布から、近くで映る場面で着る服（fine.glb）を作る。縁の折り返し・前立て・ボタン・襟もここで付ける。
  python tool/match3d/tailor_out.py <tailor.py の出力フォルダ> tool/match3d/fine.glb

頂点ごとに _PAT（しわになる前の、型紙の上の場所）と _FOLD（しわの谷の深さ）を持つ。模様と縫い目は _PAT から wear.js が描くので、布のしわに沿って曲がる。
"""
import json, struct, sys
from pathlib import Path
import numpy as np

D, OUT = Path(sys.argv[1]), Path(sys.argv[2]); I = np.load(D / 'in.npz'); NAMES = list(I['names']); POS, PAR = I['pos'], I['par']; B = {n: i for i, n in enumerate(NAMES)}
src = (Path(__file__).parent / 'tailor.py').read_text(encoding='utf-8'); exec(src[src.index('def rot('):src.index('def obj(')])     # 姿勢の計算は tailor.py と同じ物を使う
smooth = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

def normals(p, t):
    f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]); n = np.zeros_like(p)
    for k in range(3): np.add.at(n, t[:, k], f)
    return unit(n)
def edges(t):
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); return e
def mean(t, v, n):
    e = edges(t); e = np.r_[e, e[:, ::-1]]; a, c = np.zeros((n, v.shape[1])), np.zeros(n); np.add.at(a, e[:, 0], v[e[:, 1]]); np.add.at(c, e[:, 0], 1); return a / np.maximum(c, 1)[:, None]
def four(W):
    """骨を4本に絞り、書き出すのと同じ細かさに丸める"""
    j = np.argsort(-W, axis=1)[:, :4]; w = np.take_along_axis(W, j, 1); w = np.round(w / w.sum(1, keepdims=True) * 255); w[:, 0] += 255 - w.sum(1); Z = np.zeros_like(W); np.put_along_axis(Z, j, w / 255, 1); return Z

def cloth(name):
    d = np.load(D / f'{name}.npz'); x, pat, W, t = d['x'], d['pat'], d['W'], d['faces']; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0])]; n = len(x)
    for _ in range(1): x = x * .5 + mean(t, x, n) * .5 if not len(rims(t)) else blendrim(x, mean(t, x, n), t)     # 計算の細かいざらつきだけ落とす
    if name == 'shirt':     # わきの下で細かくつぶれた所をほどく
        g = np.exp(-(((np.abs(pat[:, 0]) - .165) / .045) ** 2 + ((pat[:, 1] - 1.315) / .055) ** 2))[:, None] * .9
        band = np.exp(-((pat[:, 1] - 1.325) / .045) ** 2)[:, None] * .7; band = np.maximum(band, (np.exp(-((pat[:, 1] - .885) / .022) ** 2) * smooth(np.abs(pat[:, 0]), .09, .13))[:, None] * .8)     # すその脇のよれも
        for _ in range(14): x = x * (1 - band) + blendrim(x, mean(t, x, n), t) * band     # 袖を下ろして胸に寄った細かい横じわをならす
        e = rims(t); e = e[pat[e[:, 0], 1] < .95]; v = np.unique(e)     # すその線そのものの折れも伸ばす
        for _ in range(30): s = np.zeros((n, 3)); np.add.at(s, e[:, 0], x[e[:, 1]]); np.add.at(s, e[:, 1], x[e[:, 0]]); x = x.copy(); x[v] = x[v] * .5 + s[v] * .25; x = x * (1 - band * .6) + blendrim(x, mean(t, x, n), t) * band * .6
        for _ in range(26): x = x * (1 - g) + blendrim(x, mean(t, x, n), t) * g
    N = normals(x, t); c = pat.mean(0)
    if (np.sum(N * (pat - [0, 0, 0]) * [1, 0, 1], 1)).mean() < 0: t = t[:, ::-1]; N = -N
    m = N.copy()
    for _ in range(40): m = m * .3 + mean(t, m, n) * .7
    tilt = np.sum((unit(m) - N) * [.35, 1, 0], 1)     # なだらかな面より下を向いた所は陰、上を向いた所は日なた
    s = x.copy(); f = np.zeros(n)
    for k in range(14):     # まわりをならした面より沈んでいれば谷
        s = mean(t, s, n) * .7 + s * .3
        if k in (3, 13): f += np.sum((s - x) * N, 1) / (.0022 if k == 3 else .007) * .5
    return dict(x=x, n=N, pat=pat, W=W, t=t, fold=np.clip(.5 + .22 * f + .75 * tilt, 0, 1))
def rims(t):
    e = edges(t); k = np.sort(e, 1); _, i, c = np.unique(k, axis=0, return_index=True, return_counts=True); return e[i[c == 1]]
def blendrim(x, m, t):
    e = np.unique(rims(t)); y = x * .5 + m * .5; y[e] = x[e]; return y

def hemmed(o, thick=.0026, deep=.013):
    """縁を内側へ折り返して、布の厚みを見せる"""
    e = rims(o['t']); v = np.unique(e); at = np.full(len(o['x']), -1); at[v] = np.arange(len(v)); inward = np.zeros((len(v), 3))
    run = np.zeros((len(o['x']), 3)); d = o['x'][e[:, 1]] - o['x'][e[:, 0]]; np.add.at(run, e[:, 0], d); np.add.at(run, e[:, 1], d); inward = unit(np.cross(o['n'][v], run[v]))
    rows = [(o['x'][v] - o['n'][v] * thick * .5 - inward * thick * .5, -inward), (o['x'][v] - o['n'][v] * thick, -o['n'][v]), (o['x'][v] - o['n'][v] * (thick + .001) + inward * deep, -o['n'][v])]
    base = len(o['x']); k = len(v); a, b = at[e[:, 0]], at[e[:, 1]]; T = [o['t']]; prev = (e[:, 0], e[:, 1])
    for r in range(3): q = (a + base + r * k, b + base + r * k); T += [np.c_[prev[1], prev[0], q[0]], np.c_[prev[1], q[0], q[1]]]; prev = q
    return dict(x=np.r_[o['x'], *[r[0] for r in rows]], n=np.r_[o['n'], *[r[1] for r in rows]], pat=np.r_[o['pat'], *[o['pat'][v]] * 3], W=np.r_[o['W'], *[o['W'][v]] * 3], fold=np.r_[o['fold'], o['fold'][v], np.full(2 * k, .8)], t=np.concatenate(T))

def on(o, q):
    """型紙の前身頃の (x, y) に当たる、布の上の場所・向き・重み"""
    P, t = o['pat'], o['t']; tri = P[t][:, :, :2]; front = P[t][:, :, 2].mean(1) > .02; ix = np.nonzero(front)[0]; T = tri[ix]; a, v0, v1 = T[:, 0], T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; den = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]; den = np.where(np.abs(den) < 1e-12, 1e-12, den); out = []
    for p in q:
        r = p - a; u = (r[:, 0] * v1[:, 1] - v1[:, 0] * r[:, 1]) / den; v = (v0[:, 0] * r[:, 1] - r[:, 0] * v0[:, 1]) / den; k = np.argmin(np.maximum.reduce([-u, -v, u + v - 1])); w = np.clip([1 - u[k] - v[k], u[k], v[k]], 0, 1); w /= w.sum(); i = t[ix[k]]
        out.append([w @ o[c][i] for c in ('x', 'n', 'W', 'pat')])
    return [np.array(c) for c in zip(*out)]
def grid(a, b): i, k = np.mgrid[0:a - 1, 0:b - 1]; i = (i * b + k).ravel(); return np.concatenate([np.c_[i, i + b, i + 1], np.c_[i + 1, i + b, i + b + 1]])
def facing(o):
    f = normals(o['x'], o['t']);
    if np.sum(f * o['n']) < 0: o['t'] = o['t'][:, ::-1]; f = -f
    o['n'] = f; return o

def placket(o):
    ys, us = np.linspace(1.4265, 1.322, 26), np.array([-1, -.96, -.6, -.2, .2, .6, .96, 1]) * .0145; q = np.array([(u, y) for y in ys for u in us]); x, n, W, pat = on(o, q); g = x.reshape(26, 8, 3)
    for _ in range(14): g[1:-1] = g[1:-1] * .4 + (g[:-2] + g[2:]) * .3     # 前立ては芯が入っていて波打たない
    x = g.reshape(-1, 3); up = np.tile([0, 1, 1, 1, 1, 1, 1, 0], 26) * np.repeat(np.r_[np.ones(25), 0], 8); x = x + n * (-.0012 + .0044 * up)[:, None]
    global strip; strip = dict(x=x, n=n, y=q[:, 1])
    return facing(dict(x=x, n=n, pat=np.c_[q, np.full(len(q), .1)], W=W, fold=np.where(up > 0, .5, .9), t=grid(26, 8)))
def buttons(o):
    r = []
    for y in (1.408, 1.374, 1.340):
        (x,), (n,), (W,), _ = on(o, np.array([[0, y]])); k = np.argmin(np.abs(np.linspace(1.4265, 1.322, 26) - y)); x = strip['x'][[k * 8 + 3, k * 8 + 4]].mean(0) - n * .0019; a = np.linspace(0, 2 * np.pi, 19)[:-1]; e1 = unit(np.cross([0, 1, 0], n)); e2 = np.cross(n, e1); ring = lambda R, h: x + n * h + R * (np.cos(a)[:, None] * e1 + np.sin(a)[:, None] * e2)
        X = np.r_[ring(.0056, .0024), ring(.0056, .0042), ring(.0046, .0047), ring(.0036, .0041), [x + n * .0040]]; m = 18; i = np.arange(m); k = (i + 1) % m; T = [np.r_[np.c_[s * m + i, s * m + k, s * m + m + i], np.c_[s * m + k, s * m + m + k, s * m + m + i]] for s in range(3)] + [np.c_[3 * m + i, 3 * m + k, np.full(m, 4 * m)]]
        r.append(facing(dict(x=X, n=np.tile(n, (len(X), 1)), pat=np.tile([0, y, .1], (len(X), 1)), W=np.tile(W, (len(X), 1)), fold=np.r_[np.full(36, .5), np.full(18, .55), np.full(19, .75)], t=np.concatenate(T))))
    return join(r)
def join(os):
    k, T = 0, []
    for o in os: T.append(o['t'] + k); k += len(o['x'])
    return {**{c: np.concatenate([o[c] for o in os]) for c in ('x', 'n', 'pat', 'W', 'fold')}, 't': np.concatenate(T)}

def collar():
    """台襟から折り返して、肩に沿って寝る襟。素の姿勢の寸法で作る"""
    d = np.load(D / 'shirt.npz'); p = np.r_[d['pat'], I['body_p'][(I['body_p'][:, 1] < 1.52) & (I['body_p'][:, 1] > 1.3)]]; near = p[(np.abs(p[:, 0]) < .2) & (p[:, 1] > 1.33)]
    def floor(x, z): w = np.exp(-((near[:, 0] - x) ** 2 + (near[:, 2] - z) ** 2) / (2 * .009 ** 2)); m = w > .2; return np.max(near[m, 1] - 0 * w[m]) if m.any() else 0
    e = np.unique(rims(d['faces'])); e = d['pat'][e]; e = e[(np.abs(e[:, 0]) < .15) & (e[:, 1] > 1.38)]; ang = np.arctan2(e[:, 0], e[:, 2] + .010); k = np.argsort(ang); e, ang = e[k], ang[k]     # 首ぐり。襟はここから立ち上がる
    def neck(a): a = (a + np.pi) % (2 * np.pi) - np.pi; return np.array([np.interp(a, ang, e[:, c], period=2 * np.pi) for c in range(3)])
    A, V = 57, 19; X = np.zeros((V, A, 3))
    for j, v in enumerate(np.linspace(0, 1, V)):
        for i, u in enumerate(np.linspace(0, 1, A)):
            near_ = np.exp(-(min(u, 1 - u) / .13) ** 2); a = 2 * np.pi * u + (.10 + .34 * smooth(v, .30, 1.0)) * near_ * (1 if u < .5 else -1)     # 前は下へ行くほど開き、襟先がとがる
            back_ = (1 - np.cos(a)) / 2; s, c = np.sin(a), np.cos(a); z0, r0 = -.010, .0605 + .004 * (1 - back_); rise, long_ = .025 + .010 * back_, .044 + .030 * near_
            foot = neck(a); foot = foot - np.array([s, 0, c]) * .003; top = np.array([s * r0, foot[1] + rise, z0 + c * r0 * 1.02])
            if v < .32: q = v / .32; pt = foot + (top - foot) * q
            else:
                q = (v - .32) / .68; out = .003 + .0075 * smooth(q, 0, .14) + long_ * .60 * q; y = foot[1] + rise + .0035 * np.sin(min(1, q / .14) * np.pi) - long_ * 1.04 * smooth(q, .02, 1.1)
                pt = np.array([s * (r0 + out), y, z0 + c * (r0 + out) * 1.02])
                pt[1] += max(0, floor(pt[0], pt[2]) + .0045 - pt[1]) * smooth(q, .10, .45)
            X[j, i] = pt
    for _ in range(3): X[7:, 1:-1] = X[7:, 1:-1] * .5 + (X[7:, :-2] + X[7:, 2:]) * .25; X[7:, 0], X[7:, -1] = 2 * X[7:, 1] - X[7:, 2], 2 * X[7:, -2] - X[7:, -3]     # 肩のでこぼこを拾わない
    for _ in range(10): X[7:-1] = X[7:-1] * .4 + (X[6:-2] + X[8:]) * .3     # 前の端の段をならす
    for _ in range(4): X[8:-1, 1:-1] = X[8:-1, 1:-1] * .5 + (X[7:-2, 1:-1] + X[9:, 1:-1] + X[8:-1, :-2] + X[8:-1, 2:]) * .125
    x = X.reshape(-1, 3); t = grid(V, A); n = normals(x, t); lead = x - [0, 1.44, -.01]
    if np.sum(n[A * 10:] * lead[A * 10:]) < 0: t = t[:, ::-1]; n = -n
    e = rims(t); k = len(x); x2 = np.r_[x, x - n * .0024]; T = np.r_[t, t[:, ::-1] + k, np.c_[e[:, 1], e[:, 0], e[:, 0] + k], np.c_[e[:, 1], e[:, 0] + k, e[:, 1] + k]]
    u, v = np.meshgrid(np.linspace(0, 1, A), np.linspace(0, 1, V)); pat = np.c_[u.ravel(), v.ravel(), np.zeros(k)]; W = np.zeros((2 * k, len(NAMES))); up = np.tile(smooth(x[:, 1], 1.455, 1.51) * .35, 2); W[:, B['J_Bip_C_UpperChest']] = 1 - up; W[:, B['J_Bip_C_Neck']] = up
    return dict(p=x2, n=normals(x2, T), pat=np.r_[pat, pat], W=W, fold=np.r_[np.where(v.ravel() < .32, .8, .5), np.full(k, .75)], t=T)

shorts, raw = cloth('shorts'), cloth('shirt'); parts = {'shirtFine': join([hemmed(raw), placket(raw)]), 'buttonFine': buttons(raw), 'shortsFine': hemmed(shorts), 'collarFine': collar()}

buf, views, accs, meshes, nodes = bytearray(), [], [], [], []
def acc(a, kind, comp, dtype, stride=0, norm=False, target=34962, box=False):
    a = np.ascontiguousarray(a.astype(dtype))
    while len(buf) % 4: buf.append(0)
    views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes, 'target': target, **({'byteStride': stride} if stride else {})}); buf.extend(a.tobytes())
    accs.append({'bufferView': len(views) - 1, 'componentType': comp, 'count': len(a), 'type': kind, **({'normalized': True} if norm else {}), **({'min': a.min(0).tolist(), 'max': a.max(0).tolist()} if box else {})}); return len(accs) - 1
for name, o in parts.items():
    W = four(o['W'] / o['W'].sum(1, keepdims=True)); n = o['n']
    if 'p' in o: p = o['p']
    else: M, t = blend(W, 1); inv = np.linalg.inv(M); p = np.einsum('vij,vj->vi', inv, o['x'] - t); n = unit(np.einsum('vij,vj->vi', inv, n)); print(name, 'inv max', np.abs(inv).max().round(2))
    j = np.argsort(-W, axis=1)[:, :4]; w = np.round(np.take_along_axis(W, j, 1) * 255); j = np.where(w > 0, j, 0); z = np.zeros((len(p), 1)); assert len(p) < 65536
    at = {'POSITION': acc(p, 'VEC3', 5126, np.float32, box=True), 'NORMAL': acc(np.c_[np.round(n * 32767), z], 'VEC3', 5122, np.int16, 8, True), 'JOINTS_0': acc(j, 'VEC4', 5121, np.uint8), 'WEIGHTS_0': acc(w, 'VEC4', 5121, np.uint8, 0, True),
          '_PAT': acc(np.c_[np.round(np.clip(o['pat'] / 2, -1, 1) * 32767), z], 'VEC3', 5122, np.int16, 8, True), '_FOLD': acc(np.c_[np.round(o['fold'] * 255), z, z, z], 'SCALAR', 5121, np.uint8, 4, True)}
    meshes.append({'name': name, 'primitives': [{'attributes': at, 'indices': acc(o['t'].ravel(), 'SCALAR', 5123, np.uint16, target=34963)}]}); nodes.append({'name': name, 'mesh': len(meshes) - 1}); print(name, len(p), 'verts', len(o['t']), 'tris', p.min(0).round(3), p.max(0).round(3))
while len(buf) % 4: buf.append(0)
js = json.dumps({'asset': {'version': '2.0', 'copyright': 'body: VRoid Project (pixiv) CC0 / clothes by tool/match3d/tailor.py'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'accessors': accs, 'bufferViews': views, 'buffers': [{'byteLength': len(buf)}]}, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
OUT.write_bytes(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + buf); print(OUT, len(OUT.read_bytes()) // 1024, 'KB')
