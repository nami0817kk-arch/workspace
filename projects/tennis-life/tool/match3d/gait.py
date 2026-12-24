"""足の運び（UAL・CC0 の moves.glb）を、選手の骨に合わせて gait.json へ焼く。
  python -I tool/match3d/gait.py <moves.glb> <gait.json>
1コマごとに「素の姿勢からどれだけ向きが変わったか」（根元から見た四元数）だけを持つ。"""
import json, struct, sys
import numpy as np

b = open(sys.argv[1], 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; k = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[a['type']]; t = {5126: np.float32, 5122: np.int16}[a['componentType']]
    x = np.frombuffer(B, t, a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k).astype(float); return x / 32767 if t is np.int16 else x
N = j['nodes']; par = {c: i for i, x in enumerate(N) for c in x.get('children', [])}; at = {x['name']: i for i, x in enumerate(N)}
def mul(a, b): ax, ay, az, aw = a; bx, by, bz, bw = b; return np.array([aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx, aw*bz+ax*by-ay*bx+az*bw, aw*bw-ax*bx-ay*by-az*bz])
def rot(q, v): return mul(mul(q, [*v, 0]), [-q[0], -q[1], -q[2], q[3]])[:3]
def world(i, R, P):
    q, p = R.get(i, np.array(N[i].get('rotation', [0, 0, 0, 1.]))), P.get(i, np.array(N[i].get('translation', [0, 0, 0.])))
    if i not in par: return q, p
    Q, O = world(par[i], R, P); s = np.array(N[par[i]].get('scale', [1, 1, 1.])); return mul(Q, q), O + rot(Q, p * s)
MAP = [('J_Bip_C_Hips', 'pelvis'), ('J_Bip_C_Spine', 'spine_01'), ('J_Bip_C_Chest', 'spine_02'), ('J_Bip_C_UpperChest', 'spine_03'), ('J_Bip_C_Neck', 'neck_01'), ('J_Bip_C_Head', 'Head')]
for S, s in (('L', 'l'), ('R', 'r')): MAP += [(f'J_Bip_{S}_{a}', f'{c}_{s}') for a, c in [('Shoulder', 'clavicle'), ('UpperArm', 'upperarm'), ('LowerArm', 'lowerarm'), ('Hand', 'hand'), ('UpperLeg', 'thigh'), ('LowerLeg', 'calf'), ('Foot', 'foot'), ('ToeBase', 'ball')]]
rest = {c: world(at[c], {}, {}) for _, c in MAP}
for k in ('pelvis', 'thigh_l', 'calf_l', 'foot_l', 'ball_l', 'upperarm_l', 'lowerarm_l', 'hand_l'): print(k, rest[k][1].round(3))
leg = rest['pelvis'][1][1]; out = {'bones': [v for v, _ in MAP], 'clips': {}}
for a in j['animations']:
    T = max(acc(s['input'])[-1, 0] for s in a['samplers']); F = max(2, round(T * 24)); fr = []; hip = []
    for f in range(F):
        t = T * f / F; R, P = {}, {}
        for c in a['channels']:
            s = a['samplers'][c['sampler']]; x = acc(s['input'])[:, 0]; y = acc(s['output']); k = int(np.clip(np.searchsorted(x, t, 'right') - 1, 0, max(len(x) - 2, 0)))
            if len(x) == 1: v = y[0]
            else:
                u = np.clip((t - x[k]) / (x[k + 1] - x[k]), 0, 1); q0, q1 = y[k], y[k + 1]
                if c['target']['path'] == 'rotation' and q0 @ q1 < 0: q1 = -q1
                v = q0 * (1 - u) + q1 * u
            if c['target']['path'] == 'rotation': R[c['target']['node']] = v / np.linalg.norm(v)
            elif c['target']['path'] == 'translation': P[c['target']['node']] = v
        row = []
        for _, c in MAP:
            q, p = world(at[c], R, P); r = rest[c][0]; d = mul(q, [-r[0], -r[1], -r[2], r[3]]); d = d / np.linalg.norm(d); row += np.round(d * 9999).astype(int).tolist()
            if c == 'pelvis': hip.append(((p - rest['pelvis'][1]) / leg).round(4).tolist())
        fr.append(row)
    out['clips'][a['name']] = {'time': round(float(T), 4), 'rot': fr, 'hip': hip}; print(a['name'], T, F, hip[0])
json.dump(out, open(sys.argv[2], 'w'), separators=(',', ':'))
