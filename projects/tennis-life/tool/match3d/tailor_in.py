"""tailor.py（Blender）に渡す、体と服の型を書き出す。
  python tool/match3d/tailor_in.py <VRM のあるフォルダ> <出力フォルダ>
"""
import runpy, sys
from pathlib import Path
import numpy as np

here, src, out = Path(__file__).parent, sys.argv[1], Path(sys.argv[2])
sys.argv = ['people.py', src, str(out / 'tmp.glb')]
g = runpy.run_path(str(here / 'people.py')); dense, weld, clip, step, finer, relax = (g[k] for k in ('dense', 'weld', 'clip', 'step', 'finer', 'relax'))
trim, body, normals = g['trim'], g['body'], g['normals']; b = weld(dense(body))
def puff(o, by): o['n'] = 0; normals(o); o['p'] += o['n'] * by[:, None]; del o['n']; return o
# シャツ。縁は大きめに残し、面を整えてからまっすぐ切る（tailor.py の CUT）
s = weld(dense(trim(body, lambda t: (t[:, :, 1].max(1) > .95) & (np.abs(t[:, :, 0]).min(1) < .38))))
s = clip(clip(clip(s, lambda p: p[:, 1] - .975), lambda p: .345 - np.abs(p[:, 0])), lambda p: 1.512 - p[:, 1] - .65 * p[:, 2])
s = relax(finer(relax(s, 3)), 9); p = s['p']; y = p[:, 1].copy(); torso = 1 - step(np.abs(p[:, 0]), .14, .19)
kx = np.interp(y, [.97, 1.05, 1.15, 1.25, 1.34], [.98, 1.06, 1.18, 1.13, 1.0]); kz = np.interp(y, [.97, 1.05, 1.15, 1.25, 1.34], [1.20, 1.20, 1.20, 1.10, 1.0])
p[:, 0] *= 1 + (kx - 1) * torso; p[:, 2] = .018 + (p[:, 2] - .018) * (1 + (kz - 1) * torso); p[:, 1] -= np.maximum(0, 1.16 - y) * .85 * torso
s = puff(s, .010 + .010 * step(1.2 - p[:, 1], 0, .2) * torso + .024 * (1 - torso) * step(np.abs(p[:, 0]), .15, .30))
# 短パンは脚から起こす（元の服は面が粗くて、しわが出ない）
q = relax(finer(relax(clip(clip(weld(dense(trim(body, lambda t: (t[:, :, 1].min(1) < 1.12) & (np.abs(t[:, :, 0]).max(1) < .3)))), lambda p: p[:, 1] - .600), lambda p: 1.075 - p[:, 1]), 2)), 6)
p = q['p']; ax = np.sign(p[:, 0]) * .082; k = 1 + .42 * step(.95 - p[:, 1], 0, .30); r = p[:, 0] - ax; p[:, 0] = ax + r * np.where(r * ax > 0, k, 1 + (k - 1) * .5); p[:, 2] *= 1 + (k - 1) * .9
q = puff(q, np.full(len(p), .008))
for S in 'LR': W = q['W']; W[:, g['BONE'][f'J_Bip_{S}_UpperLeg']] += W[:, g['BONE'][f'J_Bip_{S}_LowerLeg']]; W[:, g['BONE'][f'J_Bip_{S}_LowerLeg']] = 0
np.savez(out / 'in.npz', names=np.array(g['KEEP']), pos=np.array([g['pos'][n] for n in g['KEEP']]), par=np.array([g['KEEP'].index(g['par'][n]) if g['par'][n] else -1 for n in g['KEEP']]),
         **{f'{n}_{k}': o[k] for n, o in (('body', b), ('shirt', s), ('shorts', q)) for k in ('p', 'W', 'tri')})
for n, o in (('body', b), ('shirt', s), ('shorts', q)): print(n, len(o['p']), o['p'].min(0).round(3), o['p'].max(0).round(3))
