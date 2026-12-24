"""選手の3D（rider.glb）を作る。体・顔・髪は VRoid 公式の CC0 モデルから。ジャージは体の形そのままに、少しだけふくらませて塗り分ける（塗り分けは rider.js）。

  素材の条件：Base_Male・HairSample_Male は CC0。fumiriya は VRoid Hub の条件で、改変・再配布・商用が可、表記は不要（.vrm の中の meta に書いてある）
  python -I tool/race3d/rider.py <Base_Male.vrm と HairSample_Male.vrm と fumiriya.vrm のあるフォルダ> <出力.glb>

使用条件（CC0）: https://vroid.pixiv.help/hc/en-us/articles/4402614652569 。AvatarSample_A〜C と VRoidPreset は CC0 ではないので混ぜない。
向きは「前が +z、選手の左が +x、床が y=0」。骨は素の姿勢で回転なし。
"""
import io, json, struct, sys
from pathlib import Path

import numpy as np
from PIL import Image

SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])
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
        o['morphNames'] = [x.split('Fcl_')[1] for x in ps[0].get('extras', {}).get('targetNames', [])]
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
    for k in ('p', 'n', 'uv', 'j', 'w', 'sway', 'rest'):
        if k in o: o[k] = o[k][u]
    o['morph'] = [m[u] for m in o['morph']]; return o


def normals(o):
    key = np.round(o['p'] * 2e4).astype(np.int64); _, g = np.unique(key, axis=0, return_inverse=True); g = g.ravel()
    a, b, c = (o['p'][o['tri'][:, k]] for k in range(3)); f = np.cross(b - a, c - a); acc = np.zeros((g.max() + 1, 3))
    for k in range(3): np.add.at(acc, g[o['tri'][:, k]], f)
    n = acc[g]; o['n'] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); return o


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


base = Vrm(SRC / 'Base_Male.vrm')
KEEP = [n for n in base.name if n.startswith('J_Bip') and not n.endswith('_end')]
BONE = {n: k for k, n in enumerate(KEEP)}
short, spiky = Vrm(SRC / 'HairSample_Male.vrm'), Vrm(SRC / 'fumiriya.vrm')
idx = {n: base.name.index(n) for n in KEEP}
pos = {n: base.world(idx[n]) * FLIP for n in KEEP}
par = {n: (base.keep(base.parent[idx[n]]) if n != 'J_Bip_C_Hips' else None) for n in KEEP}
head = pos['J_Bip_C_Head']

# ── 顔。使う表情だけを混ぜて作っておく ──
MIX = {
    'calm': {'BRW_Angry': .3, 'EYE_Angry': .15},
    'focus': {'BRW_Angry': .75, 'EYE_Angry': .55, 'MTH_Down': .35},
    'grit': {'BRW_Angry': 1.1, 'EYE_Angry': .8, 'MTH_I': 1, 'MTH_Angry': .5},
    'gasp': {'BRW_Sorrow': .35, 'BRW_Angry': .5, 'EYE_Close': .16, 'MTH_A': .62},
    'shout': {'BRW_Angry': 1.1, 'EYE_Angry': .5, 'MTH_A': 1.15, 'MTH_Angry': .2},
    'smirk': {'BRW_Angry': .5, 'EYE_Angry': .3, 'MTH_Fun': .8},
    'joy': {'BRW_Joy': .8, 'EYE_Joy': 1, 'MTH_Joy': 1},
    'sad': {'BRW_Sorrow': 1, 'EYE_Close': .35, 'MTH_Down': .6},
    'blink': {'EYE_Close': 1},
}
def face(mat):
    o = base.part('Face', mat); n = o['morphNames']
    o['morph'] = [sum(w * o['morph'][n.index(k)] for k, w in m.items()) for m in MIX.values()]; return o
parts = {'face': face('M00_000_00_Face_00_SKIN'), 'mouth': face('M00_000_00_FaceMouth'), 'white': face('M00_000_00_EyeWhite'), 'iris': face('M00_000_00_EyeIris'),
         'shine': face('M00_000_00_EyeHighlight'), 'line': face('M00_000_00_FaceEyeline'), 'lash': face('M00_000_00_FaceEyelash'), 'brow': face('M00_000_00_FaceBrow')}

# ── 体。自転車選手らしく、ももとふくらはぎと肩を太らせてから、布の所をふくらませる ──
s = normals(base.part('Body', 'M00_001_01_Body_00_SKIN')); p = s['p']; s['rest'] = p.copy()
x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]; leg = x < .2
bump = lambda c, w: np.exp(-((y - c) / w) ** 2) * leg
grow = .017 * bump(.77, .12) * (.55 + .45 * np.sign(z)) + .013 * bump(.70, .08) + .019 * bump(.43, .075) * (z < -.01) + .006 * bump(.43, .09)
arm = x >= .2; grow = grow + arm * (.007 * np.exp(-((x - .27) / .07) ** 2) + .006 * np.exp(-((x - .43) / .06) ** 2))
trunk = (x < .24) & (y > .93) & (y < 1.47); grow = grow + trunk * .006
SLEEVE, HEM, SOCK, CUFF, FINGER = .285, .665, .272, .585, .70
cloth = ((x < SLEEVE) & (y > HEM) & (y < 1.475)) | ((x < .2) & (y < SOCK) & (y > .125))
glove = (x > CUFF) & (x < FINGER)
p += s['n'] * (grow + cloth * .0045 + glove * .003)[:, None]; s = normals(s); parts['suit'] = trim(s, lambda t: t[:, :, 1].max(1) > .105)     # 靴の中は要らない
s = base.part('Body', 'M00_001_01_Shoes'); s['rest'] = s['p'].copy(); parts['shoe'] = s

# ── 襟。首の根もとを一周する輪。胸の骨に付ける（肌の側は首の動きで伸びるので、境目を隠す） ──
def collar(n=40, rows=5):
    q, nk = s0['rest'], pos['J_Bip_C_Neck']; ang = np.arctan2(q[:, 0], q[:, 2] - nk[2]); P_, T_ = [], []
    for i in range(rows):
        for k in range(n):
            a = k / n * 2 * np.pi - np.pi; front = np.cos(a); y = 1.440 - .010 * front + (.036 - .006 * front) * i / (rows - 1)
            m = (np.abs(q[:, 1] - y) < .022) & (np.abs(q[:, 0]) < .11) & (np.cos(ang - a) > .93); r = np.percentile(np.hypot(q[m, 0], q[m, 2] - nk[2]), 60) if m.any() else .055
            P_.append([np.sin(a) * r, y, nk[2] + np.cos(a) * r])
    R_ = np.array(P_); rad = np.hypot(R_[:, 0], R_[:, 2] - nk[2]).reshape(rows, n); rad = np.minimum(rad, .061 - .004 * np.cos(np.arange(n) / n * 2 * np.pi - np.pi))
    for _ in range(6): rad = (rad + np.roll(rad, 1, 1) + np.roll(rad, -1, 1)) / 3
    rad = np.minimum.accumulate(rad, 0) + np.linspace(.013, .010, rows)[:, None]; a = np.arange(n) / n * 2 * np.pi - np.pi
    R_[:, 0] = (np.sin(a) * rad).ravel(); R_[:, 2] = nk[2] + (np.cos(a) * rad).ravel(); print('collar r', rad.min().round(3), rad.max().round(3))
    for i in range(rows - 1):
        for k in range(n): A, B_, C_, D_ = i * n + k, i * n + (k + 1) % n, (i + 1) * n + k, (i + 1) * n + (k + 1) % n; T_ += [[A, B_, C_], [B_, D_, C_]]
    N_ = len(R_); return normals(dict(p=R_, uv=np.zeros((N_, 2)), rest=R_.copy(), j=np.tile([BONE['J_Bip_C_UpperChest'], BONE['J_Bip_C_Neck'], 0, 0], (N_, 1)), w=np.tile([.72, .28, 0, 0], (N_, 1)), tri=np.array(T_), morph=[], n=R_ * 0))
s0 = parts['suit']; parts['collar'] = collar()

# ── 髪。頭に固定し、ヘルメットに入る分は内側へ押し込む ──
C, RAD = head + [0, .118, -.012], np.array([.098, .108, .122])      # ヘルメットの内側
RIM = lambda p: head[1] + .135 + (p[:, 2] - head[2]) * .22          # ふちの高さ。前が高い
def hair(v, mesh, mat, tuck=True):
    o = v.part(mesh, mat); o['p'] += head - v.world(v.name.index('J_Bip_C_Head')) * FLIP
    o['j'] = np.full_like(o['j'], BONE['J_Bip_C_Head']); o['w'] = np.tile([1., 0, 0, 0], (len(o['p']), 1))
    if tuck:
        d = (o['p'] - C) / RAD; r = np.linalg.norm(d, axis=1); up = step(o['p'][:, 1] - RIM(o['p']), -.03, .012); k = np.where(r > 1, 1 / np.maximum(r, 1e-6), 1)
        o['p'] = C + (o['p'] - C) * (1 + (k - 1) * up)[:, None]
    normals(o); o['sway'] = step(RIM(o['p']) - o['p'][:, 1], .0, .12); return o
parts['hairShort'] = hair(short, 'Hair', 'F00'); parts['hairSpiky'] = hair(spiky, 'Hair', 'F00'); parts['hairBack'] = hair(base, 'Body', 'M00_000_HairBack')

# ── 軽い版。近い頂点をまとめる（gap は m）。後ろの集団と、細かすぎる髪に使う ──
def lighter(o, gap):
    g = gap(o['p']) if callable(gap) else gap; key = np.round(o['p'] / np.reshape(g, (-1, 1))).astype(np.int64)
    if callable(gap): key = np.c_[key, np.round(g * 1e4).astype(np.int64)]
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); t = first[inv.ravel()][o['tri']]
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; _, u = np.unique(np.sort(t, 1), axis=0, return_index=True)
    o = {k: v for k, v in o.items()}; o['tri'] = t[np.sort(u)]; o['morph'] = []; return normals(trim(o))
parts['hairSpiky'] = lighter(parts['hairSpiky'], .0065)
parts['suitFar'] = lighter(parts['suit'], lambda p: np.where(np.abs(p[:, 0]) > .6, .018, .036)); parts['hairFar'] = lighter(parts['hairShort'], .027)

# ── 絵 ──
def bright(im):
    # 髪は明るさだけ残し、色は後から塗る
    L = np.asarray(im.convert('L').resize((512, 512), Image.LANCZOS), float); lo, hi = np.percentile(L, [2, 99]); L = np.clip((L - lo) / (hi - lo), 0, 1)
    return Image.fromarray((150 + 105 * L).astype(np.uint8)).convert('RGB')
sized = lambda k, n: base.image(k).resize((n, n), Image.LANCZOS)
def tint(k, n):
    # 目は明るさだけ残し、人ごとに色を塗る
    im = sized(k, n); a = np.asarray(im, float); L = a[:, :, :3].max(2); return Image.merge('RGBA', [Image.fromarray(np.clip(L * 1.15, 0, 255).astype(np.uint8))] * 3 + [im.getchannel('A')])
tex = {
    'face': base.image('M00_000_00_Face_00').convert('RGB').resize((768, 768), Image.LANCZOS), 'mouth': sized('M00_000_00_FaceMouth_00', 256), 'white': sized('M00_000_00_EyeWhite_00', 256), 'iris': tint('M00_000_00_EyeIris_00', 512),
    'shine': sized('M00_000_00_EyeHighlight_00', 256), 'line': sized('M00_000_00_FaceEyeline_00', 512), 'lash': sized('M00_000_00_FaceEyelash_00', 512), 'brow': sized('M00_000_00_FaceBrow_00', 512),
    'suit': base.image('M00_001_00_Body_00').convert('RGB').resize((768, 768), Image.LANCZOS),
    'hairShort': bright(short.image('F00_000_Hair_00')),
}
tex['hairSpiky'] = tex['hairFar'] = tex['hairShort']; h = sized('M00_000_HairBack_00', 512); tex['hairBack'] = bright(h); tex['hairBack'].putalpha(h.getchannel('A'))
print('head', head, 'face', parts['face']['p'].min(0), parts['face']['p'].max(0), 'hair', parts['hairShort']['p'].min(0), parts['hairShort']['p'].max(0))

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
            b = io.BytesIO(); im.save(b, 'WEBP', quality=88, method=6); images.append({'bufferView': put(b.getvalue()), 'mimeType': 'image/webp', 'name': name}); textures.append({'source': len(images) - 1}); seen[id(im)] = len(textures) - 1
        m['pbrMetallicRoughness']['baseColorTexture'] = {'index': seen[id(im)]}
    materials.append(m)
    w = o['w'] / o['w'].sum(1, keepdims=True); wi = np.round(w * 255).astype(int); wi[:, 0] += 255 - wi.sum(1)
    j = np.where(wi > 0, o['j'], 0); ln = np.linalg.norm(o['n'], axis=1, keepdims=True); n4 = np.c_[np.round(o['n'] / np.maximum(ln, 1e-9) * 127), np.zeros(len(j))]
    at = {'POSITION': acc(o['p'], 'VEC3', 5126, box=True), 'TEXCOORD_0': acc(np.round(o['uv'] * 65535), 'VEC2', 5123, True), 'JOINTS_0': acc(j, 'VEC4', 5121), 'WEIGHTS_0': acc(wi, 'VEC4', 5121, True)}
    n3 = np.ascontiguousarray(n4.astype(np.int8)); accs.append({'bufferView': put(n3, 34962), 'componentType': 5120, 'count': len(n3), 'type': 'VEC3', 'normalized': True}); views[-1]['byteStride'] = 4; at['NORMAL'] = len(accs) - 1
    if 'sway' in o:
        sw = np.ascontiguousarray(np.c_[np.round(o['sway'] * 255), np.zeros((len(j), 3))].astype(np.uint8)); accs.append({'bufferView': put(sw, 34962), 'componentType': 5121, 'count': len(sw), 'type': 'SCALAR', 'normalized': True}); views[-1]['byteStride'] = 4; at['_SWAY'] = len(accs) - 1
    if 'rest' in o: at['_REST'] = acc(o['rest'], 'VEC3', 5126)
    pr = {'attributes': at, 'indices': acc(o['tri'].ravel()[:, None], 'SCALAR', 5123, target=34963), 'material': len(materials) - 1}
    assert len(o['p']) < 65536
    mesh = {'name': name, 'primitives': [pr]}
    if o['morph']: pr['targets'] = [{'POSITION': acc(x, 'VEC3', 5126, box=True)} for x in o['morph']]; mesh['extras'] = {'targetNames': list(MIX)}; mesh['weights'] = [0] * len(MIX)
    meshes.append(mesh); nodes.append({'name': name, 'mesh': len(meshes) - 1, 'skin': 0}); print(name, len(o['p']), 'verts', len(o['tri']), 'tris')
ibm = acc(inv, 'MAT4', 5126, target=None)
g = {'asset': {'version': '2.0', 'copyright': 'VRoid Project (pixiv) CC0 / shaped by tool/race3d/rider.py'}, 'scene': 0, 'scenes': [{'nodes': [0] + list(range(len(KEEP), len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'materials': materials,
     'images': images, 'textures': textures, 'skins': [{'joints': list(range(len(KEEP))), 'inverseBindMatrices': ibm, 'skeleton': 0}], 'accessors': accs, 'bufferViews': views}
while len(buf) % 4: buf.append(0)
g['buffers'] = [{'byteLength': len(buf)}]; js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
OUT.write_bytes(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + buf)
print(OUT, len(OUT.read_bytes()) // 1024, 'KB')
