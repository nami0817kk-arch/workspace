// ちび絵（tool/chibi/cast.js）の一人ひとりの特徴を、3Dの顔に付ける。人を足す・変える時は cast.js だけを直す
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { V, clamp, mix } from './look.js';

const hex = c => parseInt(c.slice(1), 16), PALE = new THREE.Color('#ffe9dc');
/* 目 [縦の倍率, つり上がり] 眉 [太さ, 下げ(m)] */
const EYE = { half: [.92, 0], sharp: [.96, .14], droop: [.96, -.18], big: [1.14, .02], fierce: [1.06, .18], sleepy: [.68, -.06], narrow: [.74, .12] }, BROW = { thin: [.9, 0], mid: [1.5, .001], thick: [3.0, .002] };
/* 髪の長さ。[顔の正面からの角度（＋が本人の左）, 倍率] と、横から後ろ・毛先のふぞろい。1=元の長さ。形は会話の絵と同じく、分け目が＋の側 */
const HAIR = {
  swept: { f: [[-1.1, 1.05], [-.5, 1.1], [0, .72], [.4, .5], [.8, .6], [1.2, .9]], back: 1 }, messy: { up: 1, f: [[-1.1, .8], [0, .58], [1.1, .75]], back: 1.05, jag: .2 }, buzz: { up: 1, f: [[-1.2, .4], [-.8, .16], [.8, .16], [1.2, .4]], back: .55 },
  part: { f: [[-1.1, 1.1], [-.55, 1.1], [-.1, .8], [.25, .22], [.6, .2], [1.1, .8]], back: .9 }, center: { f: [[-1.1, 1.5], [-.6, 1.45], [-.15, 1.15], [.2, .3], [.55, .16], [.9, .6], [1.2, 1.15]], back: 1 },
  curtain: { f: [[-1.1, 1.05], [-.4, .9], [0, .66], [.45, .8], [1.1, 1.05]], back: 1.05 }, wave: { f: [[-1.1, 1.2], [-.6, 1.2], [-.1, .85], [.3, .4], [.7, .42], [1.2, 1]], back: 1.15, wave: .006 }, up: { up: 1, f: [[-1, .34], [0, .22], [1, .34]], back: .75, jag: .14 },
  slick: { f: [[-1.2, .6], [-.7, .25], [.7, .16], [1.2, .6]], back: 1.05 }, spiky: { up: 1, f: [[-1.1, .7], [0, .5], [1.1, .7]], back: .95, jag: .24 }, bowl: { f: [[-1.2, .95], [0, .62], [1.2, .95]], back: .9 }, curly: { up: 1, f: [[0, .16]], back: .3 }, ahoge: { f: [[-1.1, .95], [0, .7], [1.1, .95]], back: 1, jag: .12 },
};
export const looks = p => { const e = EYE[p.eye] || EYE.half, b = BROW[p.brow || 'mid'], t = p.tilt || 0, s = new THREE.Color(p.skin || '#ffe9dc'); return { chibi: p, hair: hex(p.hair), eye: hex(p.iris), brow: hex(p.browC || p.hair), skin: new THREE.Color(s.r / PALE.r, s.g / PALE.g, s.b / PALE.b).getHex(), style: HAIR[p.style].up ? 'hairSpiky' : 'hairShort', flip: true, band: 0, glasses: p.extra?.includes('glasses') ? hex(p.glassC || '#3a3d46') : 0, shape: { eye: [e[0], e[1]], brow: [b[0], b[1], t / 65], jaw: { big: .1, slim: -.05 }[p.build] || 0, long: -.002, loud: 1.42, lips: 0 } }; };

/* ヘルメットのふち（頭の骨から .125 上）より下の髪を、角度ごとの長さにする */
export function trimHair(mesh, n, head, p) {
  const h = HAIR[p.style], g = mesh[n].geometry = mesh[n].geometry.clone(), a = g.attributes.position, top = head.y + .125, c = new THREE.Color();
  for (let i = 0; i < a.count; i++) { let x = a.getX(i); const y = a.getY(i), z = a.getZ(i) - head.z - .01; if (y >= top) continue; const w = Math.atan2(x, z), q = Math.abs(w); let k = h.f.at(w < 0 ? 0 : -1)[1]; for (let j = 1; j < h.f.length; j++) if (w >= h.f[j - 1][0] && w <= h.f[j][0]) k = mix(h.f[j - 1][1], h.f[j][1], (w - h.f[j - 1][0]) / (h.f[j][0] - h.f[j - 1][0]));
    k = mix(k, h.back * (p.back === 'nape' ? 1.25 : 1), clamp((q - 1.35) / .5)) * (1 + (h.jag || 0) * Math.sin(w * 11 + 1)); const d = (top - y) * k; if (h.wave) x += Math.sin(d * 90) * h.wave; a.setXYZ(i, x, top - d, a.getZ(i)); }
  a.needsUpdate = true;
}
/* 足す髪：もこもこ、後ろで結んだ髪。頭の骨の中の座標 */
export function moreHair(p) {
  const g = [], ball = (x, y, z, r) => g.push(new THREE.IcosahedronGeometry(r, 2).translate(x, y, z));
  if (p.style === 'curly') for (let i = 0; i < 44; i++) { const row = i % 2, w = (i >> 1) / 22 * Math.PI * 2 + row * .14, f = clamp(1 - Math.abs(Math.atan2(Math.sin(w), Math.cos(w))) / 1.3), y = row ? mix(.078, .106, clamp(f * 2.2)) : .118; ball(Math.sin(w) * .092, y, .004 + Math.cos(w) * .104, .021 + i % 3 * .002); }
  if (p.back === 'tail') { const C = new THREE.CatmullRomCurve3([V(0, .055, -.098), V(.008, .045, -.140), V(.016, -.02, -.165), V(.020, -.10, -.155), V(.018, -.155, -.135)]), t = new THREE.TubeGeometry(C, 22, 1, 9), a = t.attributes.position; for (let i = 0; i <= 22; i++) { const o = C.getPointAt(i / 22), r = .004 + .024 * Math.sin(Math.min(1, i / 22 * .95 + .14) * Math.PI) ** .8; for (let j = 0; j <= 9; j++) { const k = i * 10 + j; a.setXYZ(k, o.x + (a.getX(k) - o.x) * r, o.y + (a.getY(k) - o.y) * r, o.z + (a.getZ(k) - o.z) * r); } } t.computeVertexNormals(); g.push(t.toNonIndexed()); ball(0, .052, -.112, .014); }
  if (!g.length) return null; const m = mergeGeometries(g.map(x => { x.deleteAttribute('uv'); return x; })); m.setAttribute('_sway', new THREE.Float32BufferAttribute(new Float32Array(m.attributes.position.count), 1)); return m;
}
/* 顔に描くもの：ほおの赤み・ばんそうこう・そばかす・ほくろ。vR は素の姿勢での位置 */
export const FACE = /* glsl */`
  float ax = abs(vR.x), fr = step(.02, vR.z); vec2 b = (vec2(ax, vR.y) - vec2(.056, 1.5700)) / vec2(.021, .0125); float bl = 1. - smoothstep(.15, 1., length(b));
  col = mix(col, col * vec3(1.0, .60, .58), bl * .75 * fr); float st = fract((ax - .046 + (vR.y - 1.57) * .45) / .0068); col = mix(col, vec3(.86, .30, .28), step(st, .24) * step(.046, ax) * step(ax, .0665) * step(abs(vR.y - 1.5705), .0052) * .75 * fr);
  if (uTape > .5) { vec2 q = vec2(vR.x + .002, vR.y - 1.5800 + vR.x * .10); float e = max(abs(q.x) / .027, abs(q.y) / .0068); col = mix(col, vec3(.25, .17, .2), step(e, 1.) * fr); col = mix(col, vec3(1., .985, .95), step(max(abs(q.x) / .0255, abs(q.y) / .0054), 1.) * fr); }
  if (uCheek > .5) { vec2 q = vR.xy - vec2(.055, 1.5530); q = vec2(q.x * .94 - q.y * .34, q.x * .34 + q.y * .94); col = mix(col, vec3(.25, .17, .2), step(max(abs(q.x) / .0165, abs(q.y) / .0072), 1.) * fr); col = mix(col, vec3(.97, .84, .68), step(max(abs(q.x) / .0152, abs(q.y) / .0058), 1.) * fr); col = mix(col, vec3(.80, .60, .40), step(abs(abs(q.x) - .005), .0007) * step(abs(q.y), .0058) * fr); }
  if (uFreck > .5) { vec2 q = vec2(ax, vR.y); float d = min(min(length(q - vec2(.036, 1.5745)), length(q - vec2(.043, 1.5700))), min(length(q - vec2(.049, 1.5755)), length(q - vec2(.030, 1.5695)))); col = mix(col, col * vec3(.70, .50, .40), step(d, .0015) * fr); }
  if (uMole > .5) col = mix(col, vec3(.2, .12, .14), step(length(vR.xy - vec2(.026, 1.5330)), .0018) * fr);
`;
export const marks = p => Object.fromEntries([['uTape', 'tape'], ['uCheek', 'cheek'], ['uFreck', 'freckle'], ['uMole', 'mole']].map(([u, k]) => [u, { value: p.extra?.includes(k) ? 1 : 0 }]));
