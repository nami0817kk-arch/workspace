"""選手の3D（people.glb）を作る。体・顔・髪は VRoid の公式モデル（CC0）、服はそこから切り出して仕立て直す。

  python -I tool/match3d/people.py <Base_Male.vrm と HairSample_Male.vrm と fumiriya.vrm のあるフォルダ> <出力.glb>

向きは「前（ネット側）が +z、選手の左が +x、床が y=0」。骨は素の姿勢で回転なし。
服の絵は R=布の陰、G=差し色の所。色は動かすときに塗る。
"""
import io, json, struct, sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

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


base = Vrm(SRC / 'Base_Male.vrm')
KEEP = [n for n in base.name if n.startswith('J_Bip') or n.startswith('J_Adj') and 'FaceEye' in n]
BONE = {n: k for k, n in enumerate(KEEP)}
short, spiky = Vrm(SRC / 'HairSample_Male.vrm'), Vrm(SRC / 'fumiriya.vrm')
idx = {n: base.name.index(n) for n in KEEP}
pos = {n: base.world(idx[n]) * FLIP for n in KEEP}
par = {n: (base.keep(base.parent[idx[n]]) if n != 'J_Bip_C_Hips' else None) for n in KEEP}

# ── 顔。使う表情だけを混ぜて作っておく ──
MIX = {
    'focus': {'BRW_Angry': .55, 'EYE_Angry': .35, 'MTH_Down': .25},
    'grit': {'BRW_Angry': 1, 'EYE_Angry': .8, 'MTH_I': .75, 'MTH_Angry': .35},
    'shout': {'BRW_Angry': 1, 'EYE_Angry': .5, 'MTH_A': 1.05, 'MTH_Angry': .2},
    'joy': {'BRW_Joy': .8, 'EYE_Joy': 1, 'MTH_Joy': 1},
    'regret': {'BRW_Sorrow': 1, 'EYE_Close': .55, 'MTH_I': .45, 'MTH_Down': .6},
    'blink': {'EYE_Close': 1},
}
def face(mat):
    o = base.part('Face', mat); n = o['morphNames']
    o['morph'] = [sum(w * o['morph'][n.index(k)] for k, w in m.items()) for m in MIX.values()]; return o

parts = {'face': face('M00_000_00_Face_00_SKIN'), 'mouth': face('M00_000_00_FaceMouth'), 'white': face('M00_000_00_EyeWhite'), 'iris': face('M00_000_00_EyeIris'),
         'shine': face('M00_000_00_EyeHighlight'), 'line': face('M00_000_00_FaceEyeline'), 'lash': face('M00_000_00_FaceEyelash'), 'brow': face('M00_000_00_FaceBrow')}

# ── 体。服の下は省く ──
body = base.part('Body', 'M00_001_01_Body_00_SKIN')
cen = lambda t: t.mean(1)
def bare(t):
    c = cen(t); x, y = np.abs(c[:, 0]), c[:, 1]
    torso = (y > .65) & (y < 1.40) & (x < .2); sleeve = (y > 1.3) & (y < 1.46) & (x > .1) & (x < .235)
    return ~torso & ~sleeve & (y > .16)
parts['skin'] = trim(body, bare)
def shell(o, keep, push):
    o = normals(trim(o, keep)); o['p'] = o['p'] + o['n'] * push(o['p'])[:, None]; return normals(o)
parts['sock'] = shell(body, lambda t: (cen(t)[:, 1] < .30) & (cen(t)[:, 1] > .06), lambda p: .004 + .004 * step(p[:, 1], .25, .3))
parts['band'] = shell(body, lambda t: (np.abs(cen(t)[:, 0]) > .52) & (np.abs(cen(t)[:, 0]) < .59) & (cen(t)[:, 1] > 1.3), lambda p: np.full(len(p), .006))

# ── ポロシャツ。裾を長く、ゆったりと ──
s = base.part('Body', 'M00_001_01_Tops'); p = s['p']; torso = 1 - step(np.abs(p[:, 0]), .13, .19); low = step(1.24 - p[:, 1], 0, .25) * torso
p[:, 1] -= np.maximum(0, 1.16 - p[:, 1]) * .42 * torso
normals(s); arm = step(np.abs(p[:, 0]), .17, .28)
p += s['n'] * (.004 + .03 * low + .010 * arm)[:, None]; s['sway'] = low * .8 + arm * .35; parts['shirt'] = normals(s)

# ── ショートパンツ。ズボンを膝の上で切って広げる ──
HEM = .63
s = base.part('Body', 'M00_001_01_Bottoms'); s = trim(s, lambda t: (t[:, :, 1] > HEM).any(1)); p = s['p']
p[:, 1] = np.maximum(p[:, 1], HEM); ax = np.sign(p[:, 0]) * .082; k = 1 + .42 * step(.93 - p[:, 1], 0, .3)
r = p[:, 0] - ax; out = np.where(r * ax > 0, k, 1 + (k - 1) * .45); p[:, 0] = ax + r * out; p[:, 2] *= k
normals(s); p += s['n'] * (.004 - .012 * step(p[:, 1], .9, .97))[:, None]; s['sway'] = step(.9 - p[:, 1], 0, .27) * .7; 
for S in 'LR': s['j'][s['j'] == BONE[f'J_Bip_{S}_LowerLeg']] = BONE[f'J_Bip_{S}_UpperLeg']     # 裾がひざに引っぱられないように
parts['shorts'] = normals(s)
parts['shoe'] = base.part('Body', 'M00_001_01_Shoes')

# ── 髪3種。頭に固定し、毛先ほど揺れる ──
head = pos['J_Bip_C_Head']
def hair(v, mesh, mat):
    o = v.part(mesh, mat); o['p'] += head - v.world(v.name.index('J_Bip_C_Head')) * FLIP
    o['j'] = np.full_like(o['j'], BONE['J_Bip_C_Head']); o['w'] = np.tile([1., 0, 0, 0], (len(o['p']), 1))
    c = head + [0, .1, 0]; o['sway'] = step(np.linalg.norm((o['p'] - c) * [1, .8, 1], axis=1), .1, .2) * step(.24 - (o['p'][:, 1] - head[1]), 0, .2); return o
parts['hairShort'] = hair(short, 'Hair', 'F00'); parts['hairSpiky'] = hair(spiky, 'Hair', 'F00'); parts['hairBack'] = hair(base, 'Body', 'M00_000_HairBack')

# ── 絵 ──
def cloth(key, size, mask, gain=1.0):
    im = base.image(key); L = np.asarray(im.convert('L').resize((size, size), Image.LANCZOS), float) + 6
    soft = np.asarray(Image.fromarray(L.clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(size / 26)), float)
    d = np.clip(.62 + (L / soft - 1) * gain, 0, 1); g = Image.new('L', (size, size)); mask(ImageDraw.Draw(g), size)
    return Image.merge('RGB', [Image.fromarray((d * 255).astype(np.uint8)), g, Image.new('L', (size, size))])
def shirtMask(d, s):
    u = s / 480
    for x in (40, 370): d.rectangle([x * u, 0, (x + 14) * u, 176 * u], fill=0)
    d.rectangle([20 * u, 0, 70 * u, 176 * u], fill=0)
    d.rectangle([150 * u, 0, 330 * u, 122 * u], fill=255)     # 襟
def plain(d, s): pass
def soles(d, s):
    # 靴底と、かかとの差し色を面ごとに塗る
    o = parts['shoe']; y = o['p'][:, 1]
    for t in o['tri']:
        if y[t].mean() < .022 or (o['p'][t, 2].mean() < -.045 and y[t].mean() > .05): d.polygon([tuple(u * s) for u in o['uv'][t]], fill=255, outline=255)
def bright(im):
    # 髪は明るさだけ残し、色は後から塗る
    L = np.asarray(im.convert('L').resize((512, 512), Image.LANCZOS), float); lo, hi = np.percentile(L, [2, 99]); L = np.clip((L - lo) / (hi - lo), 0, 1)
    return Image.fromarray((150 + 105 * L).astype(np.uint8)).convert('RGB')
tex = {
    'face': base.image('M00_000_00_Face_00').convert('RGB').resize((768, 768), Image.LANCZOS), 'mouth': base.image('M00_000_00_FaceMouth_00').resize((256, 256), Image.LANCZOS),
    'white': base.image('M00_000_00_EyeWhite_00').resize((256, 256), Image.LANCZOS), 'iris': base.image('M00_000_00_EyeIris_00').resize((512, 512), Image.LANCZOS),
    'shine': base.image('M00_000_00_EyeHighlight_00').resize((256, 256), Image.LANCZOS), 'line': base.image('M00_000_00_FaceEyeline_00').resize((512, 512), Image.LANCZOS),
    'lash': base.image('M00_000_00_FaceEyelash_00').resize((512, 512), Image.LANCZOS), 'brow': base.image('M00_000_00_FaceBrow_00').resize((512, 512), Image.LANCZOS),
    'skin': base.image('M00_001_00_Body_00').convert('RGB').resize((1024, 1024), Image.LANCZOS),
    'shirt': cloth('M00_001_01_Tops_01', 768, shirtMask, 1.1), 'shorts': cloth('M00_001_01_Bottoms_01', 512, plain, .8), 'shoe': cloth('M00_001_01_Shoes_01', 512, soles, .5),
    'hairShort': bright(short.image('F00_000_Hair_00')), 'hairBack': None,
}
tex['hairSpiky'] = tex['hairShort']; h = base.image('M00_000_HairBack_00').resize((512, 512), Image.LANCZOS); tex['hairBack'] = bright(h); tex['hairBack'].putalpha(h.getchannel('A'))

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
