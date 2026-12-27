# VRoid Studio で作った人（VRM 1.0）を、試合の骨15本と1枚の絵にまとめ直して man.js にする
#   python -I tool/golf/vrm.py <vrm の置き場> assets/golf [名前…]   → man.js（骨の並び）と man_<名前>.js
# VRM は前が +z・左手が +x。試合は前が +x・左手が -z
import base64, io, json, re, struct, sys
import numpy as np
from PIL import Image
KIND = {'COMPONENT': {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}, 'N': {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}}
S = 2048
SHEET = {'Body_': (0, 0, 1024, 1024), 'Face_': (1024, 0, 1024, 1024), 'Tops': (0, 1024, 512, 1024), 'Bottoms': (512, 1024, 512, 512), 'Shoes': (512, 1536, 512, 512), 'Hair_': (1024, 1024, 512, 1024), 'EyeIris': (1536, 1024, 512, 256), 'EyeHighlight': (1536, 1280, 512, 256), 'FaceBrow': (1536, 1536, 512, 128), 'FaceEyelash': (1536, 1664, 512, 128), 'FaceEyeline': (1536, 1792, 512, 128), 'EyeWhite': (1536, 1920, 256, 128), 'FaceMouth': (1792, 1920, 128, 128), 'HairBack': (1920, 1920, 128, 128)}
OVER = ['EyeIris', 'EyeHighlight', 'FaceEyeline', 'FaceEyelash', 'FaceBrow']  # 顔の上へ、この順に重ねる
TINT = {'Tops': 1, 'Hair_': 2, 'HairBack': 2}  # 0 絵のまま、1 シャツの色、2 髪の色、3 手袋
MORPH = {'joy': 'Fcl_ALL_Joy', 'sad': 'Fcl_ALL_Sorrow', 'shut': 'Fcl_EYE_Close'}
BONES = [['pelvis', 'pel', 'waist'], ['chest', 'chest', 'neck'], ['head', 'head', 'top']] + [[n + s, a + s, b + s] for s in 'LR' for n, a, b in (('arm', 'sh', 'el'), ('fore', 'el', 'wr'), ('hand', 'wr', 'ha'), ('thigh', 'hi', 'kn'), ('shin', 'kn', 'an'), ('foot', 'an', 'to'))]
at = {b[0]: i for i, b in enumerate(BONES)}

def quat(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def spin(axis, a): v = np.array(axis, float); v /= np.linalg.norm(v); return quat([*(v * np.sin(a / 2)), np.cos(a / 2)])
ours = lambda p: np.stack([p[..., 2], p[..., 1], -p[..., 0]], -1)
b64 = lambda a, t: base64.b64encode(np.ascontiguousarray(a).astype(t).tobytes()).decode()

# 体つき：頭・脚・腕の長さ、胴と手足の太さ、（あれば）ズボンの色。元は頭が大きく手足が短い
WHO = {'boy': (.80, 1.22, 1.10, 1), 'girl': (.80, 1.22, 1.10, 1),
       'chichi': (.69, 1.22, 1.12, 1.30, '#4d5560'), 'shota': (.88, 1.10, 1.04, 1.10, '#5b7fa6'), 'himuro': (.75, 1.32, 1.16, .92, '#d9e4f0'), 'kurose': (.77, 1.18, 1.12, 1.26, '#8f9398'), 'amano': (.80, 1.28, 1.14, .96, '#3f5a50'),
       'himuro_f': (.76, 1.30, 1.14, .96, '#2b3a66'), 'kurose_f': (.79, 1.20, 1.10, 1.14, '#2a2c31'), 'amano_f': (.82, 1.22, 1.10, .98, '#3f5a50')}
GROWN = {'papa': 'boy', 'mama': 'girl'}  # 2代目からの親。前の主人公の顔のまま、体つきだけ大人にする
WHO |= {'papa': (.70, 1.24, 1.13, 1.24, '#4d5560'), 'mama': (.72, 1.24, 1.12, 1.10, '#4d5560')}
GIRLS = ('girl', 'mama', 'himuro_f', 'kurose_f', 'amano_f')  # 短いズボンの人は、腿も描く

def person(path, long, head, leg, arm, wide, pants=None):
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); data = b[28 + n:]; nodes = g['nodes']
    def acc(i):
        a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; t = np.dtype(KIND['COMPONENT'][a['componentType']]); k = KIND['N'][a['type']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', t.itemsize * k)
        r = np.lib.stride_tricks.as_strided(np.frombuffer(data, 'u1', offset=o)[:st * (a['count'] - 1) + t.itemsize * k], (a['count'], t.itemsize * k), (st, 1)).copy().view(t).reshape(a['count'], k)
        assert 'sparse' not in a; return r
    hum = {k: v['node'] for k, v in g['extensions']['VRMC_vrm']['humanoid']['humanBones'].items()}; up = {c: i for i, a in enumerate(nodes) for c in a.get('children', [])}
    def world(curl):
        W = {}
        def go(i):
            if i in W: return W[i]
            a = nodes[i]; m = np.eye(4); m[:3, :3] = quat(a.get('rotation', [0, 0, 0, 1])) @ curl.get(i, np.eye(3)); m[:3, 3] = a.get('translation', [0, 0, 0]); W[i] = go(up[i]) @ m if i in up else m; return W[i]
        return [go(i) for i in range(len(nodes))]
    rest = world({}); curl = {}  # 指を、クラブを握った形に曲げて焼き込む。指の骨の向きに合わせ、手前の軸で回す
    for side, k in (('left', -1), ('right', 1)):
        for f in ('Index', 'Middle', 'Ring', 'Little'):
            for j, a in (('Proximal', 1.15), ('Intermediate', 1.45), ('Distal', .9)): i = hum[side + f + j]; curl[i] = spin(rest[i][:3, :3].T @ [0, 0, k], a)
        now, want = rest[hum[side + 'ThumbDistal']][:3, 3] - rest[hum[side + 'ThumbProximal']][:3, 3], rest[hum[side + 'MiddleProximal']][:3, 3] * .75 + rest[hum[side + 'Hand']][:3, 3] * .25 + [0, -.03, .075] - rest[hum[side + 'ThumbProximal']][:3, 3]; now /= np.linalg.norm(now); want /= np.linalg.norm(want); turn = np.arccos(now @ want)  # 親指は、握りの棒に沿わせる
        for j, a in (('Proximal', .8), ('Distal', .2)): i = hum[side + 'Thumb' + j]; curl[i] = spin(rest[i][:3, :3].T @ np.cross(now, want), turn * a)
    W = world(curl); pos = lambda k, m=rest: m[hum[k]][:3, 3]
    # VRM の骨 → 試合の骨（2つにまたがるものは半分ずつ）
    names = {hum[k]: v for k, v in {'hips': 'pelvis', 'spine': 'pelvis chest', 'chest': 'chest', 'upperChest': 'chest', 'neck': 'chest head', 'head': 'head'}.items()}
    for side, s in (('left', 'L'), ('right', 'R')): names |= {hum[side + k]: v if v == 'chest' else v + s for k, v in {'Shoulder': 'chest', 'UpperArm': 'arm', 'LowerArm': 'fore', 'Hand': 'hand', 'UpperLeg': 'thigh', 'LowerLeg': 'shin', 'Foot': 'foot'}.items()}
    def belongs(i):
        while i not in names: i = up.get(i, hum['hips'])
        return i
    P, N, U, K, J, Q, D, solid, over, base = [], [], [], [], [], [], {k: [] for k in MORPH}, [], {}, 0
    neck = pos('neck')[1]
    for node in nodes:
        if 'mesh' not in node: continue
        mesh = g['meshes'][node['mesh']]; skin = g['skins'][node['skin']]; pr = mesh['primitives']; A = pr[0]['attributes']; assert all(p['attributes'] == A for p in pr)
        p, nr, uv, jn, wt = (acc(A[k]).astype(float) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0')); jn = jn.astype(int); wt /= wt.sum(1, keepdims=True); inv = acc(skin['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float); js = skin['joints']
        M = np.stack([W[j] @ inv[i] for i, j in enumerate(js)]); m = (M[jn] * wt[..., None, None]).sum(1); lin = m[:, :3, :3]; p1 = np.einsum('nij,nj->ni', lin, p) + m[:, :3, 3]; n1 = np.einsum('nij,nj->ni', lin, nr)
        own = np.array([belongs(j) for j in js]); w15 = np.zeros((len(p), 15))
        for i, j in enumerate(own):
            t = names[j].split()
            for q in t: np.add.at(w15, (np.nonzero(jn == i)[0], at[q]), wt[jn == i] / len(t))
        top = np.argsort(-w15, 1)[:, :4]; tw = np.take_along_axis(w15, top, 1); tw /= tw.sum(1, keepdims=True); tw = np.round(tw * 255); tw[:, 0] += 255 - tw.sum(1); main = np.array([names[j] for j in own])[jn[np.arange(len(p)), wt.argmax(1)]]
        tn = mesh.get('extras', {}).get('targetNames') or pr[0].get('extras', {}).get('targetNames') or []; kind = np.zeros(len(p)); used = np.zeros(len(p), bool)
        for q in pr:
            name = g['materials'][q['material']]['name']; key = next(k for k in SHEET if k in name.replace('_00_FACE', '').replace('_00_SKIN', '_').replace('_00_EYE', '').replace('Hair_00_HAIR', 'Hair_').replace('HairBack_00_HAIR', 'HairBack')); x, y, w, h = SHEET[key]; ix = acc(q['indices']).reshape(-1, 3).astype(int)
            if key == 'Body_':  # 服の下は描かない
                low = p[:, 1] < neck - .075; hide = np.isin(main, ['pelvis', 'pelvis chest', 'chest']) & low
                if long: hide |= np.isin(main, ['thighL', 'thighR'])
                ix = ix[~hide[ix].all(1)]; kind[main == 'handL'] = 3
            v = np.unique(ix); assert not used[v].any(), name; used[v] = True; kind[v] = TINT.get(key, kind[v]); t = uv[v]; print('  ', key, len(ix), 'uv', t.min(0).round(2), t.max(0).round(2)); t = 1 - np.abs(t % 2 - 1); uv[v] = (np.array([x, y]) + t * [w, h]) / S
            if key == 'Face_': c = pos('head') + [0, .1, -.02]; r = p1[v] - c; n1[v] = n1[v] * .35 + r / np.linalg.norm(r, axis=1, keepdims=True) * .65  # 顔の陰をなめらかに
            if key == 'Bottoms': d = np.clip((p[v][:, 1] - p[v][:, 1].max() + .17) / .05, 0, 1); p1[v] -= n1[v] * .022 * d[:, None]  # シャツに隠れる所は細くする
            if key == 'Tops': d = np.clip((neck - .12 - p[v][:, 1]) / .2, 0, 1); p1[v] += n1[v] * .022 * d[:, None]  # 裾を少しふくらませ、下のズボンが突き抜けないように
            (over.__setitem__(key, ix + base) if key in OVER else solid.append(ix + base))
        n1 /= np.linalg.norm(n1, axis=1, keepdims=True); P.append(p1); N.append(n1); U.append(uv); K.append(kind); J.append(top); Q.append(tw)
        for k, t in MORPH.items(): D[k].append(acc(pr[0]['targets'][tn.index(t)]['POSITION']).astype(float) if tn else np.zeros_like(p))
        base += len(p)
    P, N, U, K, J, Q = (np.concatenate(a) for a in (P, N, U, K, J, Q)); D = {k: np.concatenate(v) for k, v in D.items()}; over = np.concatenate([over[k] for k in OVER if k in over]); solid = np.concatenate(solid)
    use = np.unique(np.concatenate([solid, over])); to = np.zeros(len(P), int); to[use] = np.arange(len(use)); P, N, U, K, J, Q = P[use], N[use], U[use], K[use], J[use], Q[use]; D = {k: v[use] for k, v in D.items()}; solid, over = to[solid], to[over]
    hip, ank, sho, wri, nek = pos('leftUpperLeg')[1], pos('leftFoot')[1], pos('leftUpperArm')[0], pos('leftHand')[0], pos('head')
    def shape(p, h):  # h は頭に付いている割合
        x, y, z = np.moveaxis(np.array(p, float), -1, 0); a = np.abs(x); limb = (a > sho) & (y > hip); x, z = np.where(limb, x, x * wide), np.where(y > ank, z * (wide * .5 + .5), z)
        x = np.sign(x) * (np.where(limb, sho * wide, np.abs(x)) + np.where(limb, np.clip(a, sho, wri) - sho, 0) * arm + np.where(limb, np.maximum(a - wri, 0), 0)); y = y + (np.clip(y, ank, hip) - ank) * (leg - 1)
        q = np.stack([x, y, z], -1); up = nek + [0, (hip - ank) * (leg - 1), 0]; r = np.array(p, float) - nek; return q + (up + r * head - q) * np.asarray(h)[..., None]
    h = (Q * (J == at['head'])).sum(1) / 255; P = shape(P, h); D = {a: d * (1 + (head - 1) * h[:, None]) for a, d in D.items()}
    face = int(np.nonzero(sum(np.abs(v).sum(1) for v in D.values()))[0].max()) + 1; k = 1.76 / P[:, 1].max(); print('床', P[:, 1].min())
    jt = {'pel': 'hips', 'waist': 'spine', 'chest': 'chest', 'neck': 'neck', 'head': 'head'}; X = {a: pos(b) for a, b in jt.items()}; X['top'] = X['head'] + [0, .3, 0]
    for side, s in (('left', 'L'), ('right', 'R')):
        for a, c in (('sh', 'UpperArm'), ('el', 'LowerArm'), ('wr', 'Hand'), ('hi', 'UpperLeg'), ('kn', 'LowerLeg'), ('an', 'Foot'), ('to', 'Toes')): X[a + s] = pos(side + c)
        X['ha' + s] = pos(side + 'MiddleProximal') * .8 + pos(side + 'Hand') * .2 + [0, -.045, 0]
    X = {a: shape(np.array(v), np.array(float(a in ('head', 'top')))) for a, v in X.items()}; joints = {a: [round(float(c), 4) for c in ours(v) * k] for a, v in X.items()}
    # 絵を1枚に。シャツと髪は明るさだけにして、色は試合の側で付ける
    sheet = Image.new('RGBA', (S, S))
    for q in (q for m in g['meshes'] for q in m['primitives']):
        mt = g['materials'][q['material']]; name = mt['name']; key = next(k for k in SHEET if k in name.replace('_00_FACE', '').replace('_00_SKIN', '_').replace('_00_EYE', '').replace('Hair_00_HAIR', 'Hair_').replace('HairBack_00_HAIR', 'HairBack')); v = g['bufferViews'][g['images'][g['textures'][mt['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]['bufferView']]; o = v.get('byteOffset', 0)
        a = np.asarray(Image.open(io.BytesIO(data[o:o + v['byteLength']])).convert('RGBA')).astype(float); al = a[..., 3:] / 255; c = a[..., :3]
        if key in TINT: l = (c * [.3, .59, .11]).sum(-1); c = np.repeat(np.clip(l / np.percentile(l[al[..., 0] > .5], 90) * 235, 0, 255)[..., None], 3, 2)
        if key == 'Bottoms' and pants: l = (c * [.3, .59, .11]).sum(-1); c = np.clip((.35 + .65 * l / np.percentile(l[al[..., 0] > .5], 85))[..., None] * [int(pants[i:i + 2], 16) for i in (1, 3, 5)], 0, 255)
        mean = (c * al).sum((0, 1)) / max(al.sum(), 1); x, y, w, h = SHEET[key]; pm = Image.fromarray(np.uint8(np.concatenate([np.where(al > .02, c, mean), al * 255], 2).round())).resize((w, h), Image.LANCZOS); sheet.paste(pm, (x, y))
    im = io.BytesIO(); sheet.save(im, 'WEBP', quality=84, method=6, exact=True); print(path, len(P), 'verts', len(solid) + len(over), 'tris', len(im.getvalue()) // 1024, 'KB', {a: joints[a] for a in ('pel', 'top', 'shL', 'elL', 'wrL', 'haL', 'hiL', 'knL', 'anL', 'toL')})
    assert len(P) < 65536 and np.abs(P * k).max() < 2
    return {'joints': joints, 'n': len(P), 'face': face, 'p': b64(ours(P) * k * 16000, '<i2'), 'nr': b64(np.concatenate([ours(N) * 127, K[:, None]], 1).round(), 'i1'), 'uv': b64(np.clip(U, 0, 1) * 65535, '<u2'), 'j': b64(J, 'u1'), 'w': b64(Q, 'u1'), 'morph': {a: b64(ours(v[:face]) * k * 16000, '<i2') for a, v in D.items()}, 'solid': b64(solid, '<u2'), 'over': b64(over, '<u2'), 'map': 'data:image/webp;base64,' + base64.b64encode(im.getvalue()).decode()}

TOP = "'use strict';\n// tool/golf/vrm.py が作る。手で直さない\n"
put = lambda name, s: open(f'{sys.argv[2]}/{name}.js', 'w', encoding='utf-8', newline='\n').write(TOP + s + ';\n')
put('man', 'const MAN = ' + json.dumps({'bones': BONES}, separators=(',', ':')))
for n in sys.argv[3:] or WHO: put('man_' + n, f'MAN.{n} = ' + json.dumps(person(f'{sys.argv[1]}/{GROWN.get(n, n)}.vrm', n not in GIRLS, *WHO[n]), separators=(',', ':')))
