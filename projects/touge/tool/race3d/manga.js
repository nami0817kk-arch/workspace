// 会話の絵（スポーツ漫画調）に、3Dの顔と髪を寄せる。骨格と等身は変えない
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { V, clamp, mix } from './look.js';

/* 前髪と横の長さ。[顔の正面からの角度（＋が本人の左）, 倍率] back=横から後ろ jag=毛先のふぞろい line=この長さで横まっすぐに切る more=ヘルメットの外に出る髪 */
export const HAIR = {
  sweep: { f: [[-1.2, .95], [-.6, 1.0], [-.1, .75], [.35, .42], [.8, .5], [1.2, .8]], back: .95 }, bangs: { f: [[-1.2, 1.1], [-.5, .95], [0, .85], [.5, .95], [1.2, 1.1]], back: 1.1, jag: .10 }, shag: { f: [[-1.2, 1.3], [-.5, 1], [0, .9], [.5, 1], [1.2, 1.3]], back: 1.05, jag: .14 },
  bowl: { f: [[-1.2, 1.3], [1.2, 1.3]], back: .8, line: .052 }, crop: { f: [[-1.2, 1.3], [1.2, 1.3]], back: .5, line: .030 }, spiky: { f: [[-1.2, .6], [0, .42], [1.2, .6]], back: .8, jag: .24 }, messy: { f: [[-1.2, .8], [0, .62], [1.2, .8]], back: 1, jag: .2 },
  up: { f: [[-1.2, .4], [-.8, .12], [.8, .12], [1.2, .4]], back: .6 }, slick: { f: [[-1.2, .5], [-.8, .14], [.8, .14], [1.2, .5]], back: .7 }, buzz: { f: [[-1.2, .28], [-.8, .10], [.8, .10], [1.2, .28]], back: .3 }, shaved: { f: [[0, .04]], back: .06 },
  curly: { f: [[0, .16]], back: .3, more: 'curly' }, afro: { f: [[0, .08]], back: .2, more: 'afro' }, long: { f: [[-1.2, 1.5], [-.7, 1.3], [-.2, .8], [.2, .4], [.7, 1.1], [1.2, 1.5]], back: 1.3, wave: .004, more: 'long' },
  tail: { f: [[-1.2, 1.1], [-.6, .9], [0, .75], [.5, .6], [1.2, 1.1]], back: .7, more: 'tail' }, dread: { f: [[-1.2, .3], [-.7, .10], [.7, .10], [1.2, .3]], back: .5, more: 'dread' },
};
/* ヘルメットのふち（頭の骨から .125 上）より下の髪を、角度ごとの長さにする */
export function trim(mesh, n, head, h) {
  const g = mesh[n].geometry = mesh[n].geometry.clone(), a = g.attributes.position, top = head.y + .125, c = V(), N = g.attributes.normal = g.attributes.normal.clone();
  for (let i = 0; i < a.count; i++) { let x = a.getX(i); const y = a.getY(i), z = a.getZ(i) - head.z - .01; if (y >= top) continue; const w = Math.atan2(x, z); let k = h.f.at(w < 0 ? 0 : -1)[1]; for (let j = 1; j < h.f.length; j++) if (w >= h.f[j - 1][0] && w <= h.f[j][0]) k = mix(h.f[j - 1][1], h.f[j][1], (w - h.f[j - 1][0]) / (h.f[j][0] - h.f[j - 1][0]));
    let d = (top - y) * mix(k, h.back, clamp((Math.abs(w) - 1.35) / .5)) * (1 + (h.jag || 0) * Math.sin(w * 11 + 1)); if (h.line) { const lim = h.line + .030 * clamp((Math.abs(w) - .75) / .4) + .0022 * Math.sin(w * 26); if (d > lim) d = lim + (d - lim) * .03; } if (h.wave) x += Math.sin(d * 90) * h.wave; a.setXYZ(i, x, top - d, a.getZ(i)); }
  // 面の向きを頭の丸みにそろえ、影を大きな面で落とす
  for (let i = 0; i < a.count; i++) { c.set(N.getX(i), N.getY(i), N.getZ(i)).normalize(); const d = V(a.getX(i), a.getY(i) - head.y - .06, a.getZ(i) - head.z).normalize(); c.lerp(d, c.dot(d) < 0 ? 1 : .7).normalize(); N.setXYZ(i, c.x, c.y, c.z); }
  a.needsUpdate = true; g.setAttribute('_rest', a.clone());
}
/* ヘルメットの外に出る毛束。頭の骨の中の座標。先へ向かって細くなる管 */
export function more(kind) {
  const g = [], lock = (pts, r0, blunt = .35) => { const C = new THREE.CatmullRomCurve3(pts), n = 20, t = new THREE.TubeGeometry(C, n, 1, 10), a = t.attributes.position;
    for (let i = 0; i <= n; i++) { const o = C.getPointAt(i / n), u = i / n, r = Math.max(.0008, r0 * Math.min(1, .6 + u * 2) * (1 - Math.max(0, u - blunt) / (1 - blunt)) ** .6); for (let j = 0; j <= 10; j++) { const k = i * 11 + j; a.setXYZ(k, o.x + (a.getX(k) - o.x) * r, o.y + (a.getY(k) - o.y) * r, o.z + (a.getZ(k) - o.z) * r); } } t.computeVertexNormals(); t.deleteAttribute('uv'); g.push(t.toNonIndexed()); };
  if (kind === 'tail') for (const [dx, dz, len, r] of [[0, 0, 1, .023], [.013, .010, .86, .017], [-.013, .008, .90, .017], [.006, -.013, .74, .015], [-.008, -.012, .80, .014]]) lock([V(dx * .3, .062, -.100), V(dx * .8, .066, -.132), V(dx * 1.4, .020, -.158 + dz), V(dx * 1.7, -.052 * len, -.160 + dz), V(dx * .9, -.125 * len, -.138 + dz * 1.6)], r);
  if (kind === 'dread') for (let i = 0; i < 52; i++) { const row = i % 2, w = mix(1.02, Math.PI * 2 - 1.02, (i >> 1) / 25 + row * .02), s = Math.sin(w), c = Math.cos(w), f = clamp((1.45 - Math.min(w, Math.PI * 2 - w)) / .5), l = (.150 + .022 * Math.sin(i * 2.7)) * (1 - f * .35), o = 1 + .05 * Math.sin(i * 1.9) - row * .07; lock([V(s * .084, .122, .002 + c * .098), V(s * .096 * o, .080, .000 + c * .110 * o), V(s * .100 * o, .122 - l * .6, -.004 + c * .110 * o), V(s * .096 * o, .122 - l, -.008 + c * .104)], .0088, .85); }
  if (kind === 'long') for (let i = 0; i < 17; i++) { const w = mix(1.30, Math.PI * 2 - 1.30, i / 16), s = Math.sin(w), c = Math.cos(w), l = .150 + .020 * Math.sin(i * 2.3), o = 1 + .08 * Math.sin(i * 1.7); lock([V(s * .076, .095, .002 + c * .090), V(s * .088 * o, .045, .000 + c * .100), V(s * .080 * o, .000, -.004 + c * .098 * o), V(s * .100 * o, .095 - l, -.008 + c * .108)], .017); }
  if (kind === 'curly' || kind === 'afro') for (let i = 0; i < 52; i++) { const row = i % 2, w = (i >> 1) / 26 * Math.PI * 2 + row * .12, f = clamp(1 - Math.abs(Math.atan2(Math.sin(w), Math.cos(w))) / 1.3), big = kind === 'curly' ? 1 : .72, y = row ? mix(kind === 'curly' ? .070 : .085, kind === 'curly' ? .100 : .112, clamp(f * 2.2)) : .118; const b = new THREE.IcosahedronGeometry((.020 + i % 3 * .002) * big, 2).translate(Math.sin(w) * .094, y, .004 + Math.cos(w) * .106); b.deleteAttribute('uv'); g.push(b); }
  if (!g.length) return null; const m = mergeGeometries(g); m.setAttribute('_sway', new THREE.Float32BufferAttribute(new Float32Array(m.attributes.position.count), 1)); return m;
}
