// 客・審判・ボールパーソン。1人を簡単な形で作り、「座る」と「立って両手を上げる」の2つの姿を頂点ごとに持たせて混ぜる。
import * as THREE from 'three';
import { LIGHT, DUSK } from './look.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647, pick = a => a[Math.floor(rnd() * a.length)];
// 色の場所: 0 服 1 顔 2 髪 3 肌 4 ズボン 5 帽子・旗  ／  kind: 0 いつも 1〜5 髪型 6 旗 8 タオル
const POSE = {
  sit: { lift: 0, leg: [[.08, .06, .02], [.09, .10, .36], [.09, -.27, .40]], arm: [[.165, .47, 0], [.215, .27, .09], [.09, .20, .27]], flag: [.09, .20, .27, .5] },
  cheer: { lift: .36, leg: [[.08, .42, 0], [.085, .10, .06], [.085, -.27, .03]], arm: [[.165, .84, 0], [.25, 1.02, .05], [.20, 1.27, .07]], flag: [.20, 1.27, .07, .12] },
  stand: { lift: .36, leg: [[.07, .42, 0], [.075, .08, .02], [.075, -.27, 0]], arm: [[.165, .84, 0], [.21, .62, -.05], [.05, .48, -.13]], flag: [0, 0, 0, 0] },
  kneel: { lift: .14, leg: [[.08, .20, 0], [.12, -.02, .24], [.12, -.24, .02]], arm: [[.165, .61, 0], [.20, .40, .08], [.10, .28, .26]], flag: [0, 0, 0, 0] },
};
function body(from, to, near) {
  const g = { position: [], alt: [], normal: [], tag: [] }, idx = [], P = [POSE[from], POSE[to]];
  const vert = (a, b, n, part, kind, wave = 0) => { g.position.push(a.x, a.y, a.z); g.alt.push(b.x, b.y, b.z); g.normal.push(n.x, n.y, n.z); g.tag.push(part, kind, wave); return g.tag.length / 3 - 1; };
  // 胴と頭は、立つと lift だけ上がる
  const solid = (geo, part, kind = 0) => { const p = geo.attributes.position, n = geo.attributes.normal, at = g.tag.length / 3; for (let i = 0; i < p.count; i++) { const a = V(p.getX(i), p.getY(i), p.getZ(i)); vert(a.clone().setY(a.y + P[0].lift), a.clone().setY(a.y + P[1].lift), V(n.getX(i), n.getY(i), n.getZ(i)), part, kind); } for (const i of geo.index.array) idx.push(at + i); };
  const limb = (key, s, r, parts, m) => {
    const rings = [0, 1, 2].map(k => { const c = P.map(p => V(p[key][k][0] * s, p[key][k][1], p[key][k][2])), d = P.map(p => V(...p[key][Math.min(2, k + 1)]).sub(V(...p[key][Math.max(0, k - 1)])).multiply(V(s, 1, 1)).normalize()); return { c, d, r: r[k] }; });
    for (let j = 0; j < 2; j++) { const at = g.tag.length / 3; for (const q of [rings[j], rings[j + 1]]) for (let i = 0; i < m; i++) { const a = i / m * Math.PI * 2, [x, y] = [0, 1].map(k => { const u = V(1, 0, 0).addScaledVector(q.d[k], -q.d[k].x).normalize(), w = q.d[k].clone().cross(u); return u.multiplyScalar(Math.cos(a)).addScaledVector(w, Math.sin(a)); }); vert(q.c[0].clone().addScaledVector(x, q.r), q.c[1].clone().addScaledVector(y, q.r), x, parts[j], 0); }
      for (let i = 0; i < m; i++) { const a = at + i, b = at + (i + 1) % m; idx.push(a, a + m, b, b, a + m, b + m); } }
    if (near) { const at = g.tag.length / 3, h = new THREE.SphereGeometry(r[2] * 1.35, 5, 3), p = h.attributes.position; for (let i = 0; i < p.count; i++) { const o = V(p.getX(i), p.getY(i), p.getZ(i)); vert(o.clone().add(rings[2].c[0]), o.clone().add(rings[2].c[1]), o.clone().normalize(), key === 'arm' ? 3 : 5, 0); } for (const i of h.index.array) idx.push(at + i); }
  };
  const n = near ? 9 : 6, trunk = [[.02, .0], [.165, .02], [.158, .16], [.165, .34], [.172, .44], [.13, .52], [.05, .56], [.045, .62]].map(([x, y]) => new THREE.Vector2(x, y));
  solid(new THREE.LatheGeometry(near ? trunk : [1, 4, 6].map(i => trunk[i]), n).scale(1, 1, .66), 0); solid(new THREE.SphereGeometry(.118, near ? 10 : 7, near ? 7 : 5).scale(1, 1.08, 1).translate(0, .73, .012), 1);
  const cap = (k, f = 1.75, r = .134) => new THREE.SphereGeometry(r, near ? 9 : 6, near ? 3 : 2, 0, 6.3, 0, f).rotateX(-k).translate(0, .745, -.006);
  solid(cap(.42), 2, 1); solid(cap(.36, 1.7), 2, 2); solid(new THREE.CylinderGeometry(.128, .15, .24, n, 1, true, Math.PI * .5, Math.PI).translate(0, .66, -.01), 2, 2);
  solid(cap(.5, 1.75, .127), 2, 3); solid(new THREE.SphereGeometry(.137, n, 2, 0, 6.3, 0, 1.45).translate(0, .755, 0), 5, 3); solid(new THREE.CylinderGeometry(.1, .1, .014, n).scale(1, 1, 1.1).translate(0, .772, .125), 5, 3);
  solid(cap(.42), 2, 4); solid(new THREE.SphereGeometry(.07, 5, 3).translate(0, .85, -.08), 2, 4);
  solid(cap(.5, 1.9, .127), 2, 5); solid(new THREE.SphereGeometry(.13, n, 2, 0, 6.3, 0, 1.4).translate(0, .765, 0), 5, 5); solid(new THREE.CylinderGeometry(.24, .25, .014, near ? 12 : 7).translate(0, .785, 0), 5, 5);
  for (const s of [-1, 1]) { limb('leg', s, [.062, .058, .045], [4, near ? 4 : 4], near ? 5 : 3); limb('arm', s, [.052, .042, .03], [0, 3], near ? 5 : 3); }
  if (to === 'cheer') {
    // 小旗。右手に持ち、布は風で波打つ
    const place = (p, x, y) => { const [hx, hy, hz, a] = p.flag; return V(-hx - Math.sin(a) * y - Math.cos(a) * x * .9, hy + Math.cos(a) * y - Math.sin(a) * x * .5, hz + x * .25); };
    const quad = (x0, y0, x1, y1, m, part, kind, f, w) => { const at = g.tag.length / 3; for (let i = 0; i <= m; i++) for (const y of [y0, y1]) { const x = x0 + (x1 - x0) * i / m; vert(f(P[0], x, y), f(P[1], x, y), V(0, .3, 1), part, kind, w * i / m); } for (let i = 0; i < m; i++) { const a = at + i * 2; idx.push(a, a + 2, a + 1, a + 1, a + 2, a + 3); } };
    quad(-.008, -.06, .008, .46, 1, 3, 6, place, 0); quad(.008, .24, .34, .46, near ? 6 : 3, 5, 6, place, 1);
    // 両手で広げるタオル。座っているときはひざの上
    quad(-.21, 0, .21, .15, near ? 6 : 3, 5, 8, (p, x, y) => p.lift ? V(x, 1.29 - y, .085) : V(x, .19, .2 + y), 0);
  }
  const o = new THREE.BufferGeometry(); for (const [k, a] of Object.entries(g)) o.setAttribute(k, new THREE.BufferAttribute(new Float32Array(a), 3)); o.setIndex(idx); return o;
}
export const CROWD = new THREE.ShaderMaterial({
  side: THREE.DoubleSide,
  uniforms: { ...LIGHT, uT: { value: 0 }, uCheer: { value: 0 }, uDir: { value: V(0, 1, 0) }, uHaze: { value: new THREE.Color() }, uFar: { value: 95 }, uDusk: { value: 1 } },
  vertexShader: `attribute vec3 alt, tag, cShirt, cSkin, cHair, cAcc; attribute vec4 who; uniform float uT, uCheer, uFar, uDusk; uniform vec3 uDir; varying vec3 vC, vH; varying float vL, vF, vP, vUp; ${DUSK}
    // 属性は16個までなので、部品の番号と人の番号はまとめて渡す
    void main() { float part = tag.x, kind = tag.y, wave = tag.z, seat = who.w, k = fract(seat * 7.13), up = smoothstep(k * .75, k * .75 + .25, uCheer) * who.z, on = kind < .5 || abs(kind - who.x) < .5 || abs(kind - who.y) < .5 ? 1. : 0.;
      // 4人に1人は座ったまま手だけ上げる
      vec3 a = alt; if (k > .74) a.y -= .36 * step(-.2, alt.y); if (k > .74 && part > 3.5 && part < 4.5) a = position;
      vec3 p = mix(position, a, up); float hand = up * smoothstep(.9, 1.25, p.y);
      p.x += sin(uT * (1.1 + k) + seat) * .018 * max(p.y, 0.) + sin(uT * (6. + k * 3.) + seat) * .09 * hand; p.y += abs(sin(uT * (6.5 + k * 3.) + seat)) * .09 * up * step(-.1, p.y);
      p.z += sin(uT * 8. - wave * 5. + seat) * .05 * wave; p = mix(vec3(0., .3, 0.), p, on);
      vH = position - vec3(0., .73, 0.); vP = part; vUp = up; vC = part < .5 ? cShirt : part < 1.5 ? cSkin : part < 2.5 ? cHair : part < 3.5 ? cSkin : part < 4.5 ? mix(cHair, vec3(.12, .17, .3), .6) : cAcc;
      if (kind > 5.5 && kind < 6.5 && part < 3.5) vC = vec3(.85); if (part > 4.5 && kind < .5) vC = vec3(.9);
      vec4 w = modelMatrix * instanceMatrix * vec4(p, 1.); vL = smoothstep(-.05, .2, dot(normalize(mat3(modelMatrix) * mat3(instanceMatrix) * normal), uDir)) * mix(1., duskAt(w.xyz), uDusk);
      vec4 v = viewMatrix * w; vF = clamp(-v.z / uFar, 0., 1.); gl_Position = projectionMatrix * v; }`,
  fragmentShader: `uniform vec3 uLit, uShade, uHaze; varying vec3 vC, vH; varying float vL, vF, vP, vUp;
    void main() { vec3 c = vC;
      if (vP > .5 && vP < 1.5 && vH.z > .03) { vec2 q = vec2(abs(vH.x), vH.y); float px = fwidth(vH.y) + .002;
        float eye = 1. - smoothstep(-px, px, length((q - vec2(.042, .004)) / vec2(.62, 1.)) - .021), brow = 1. - smoothstep(-px, px, max(abs(q.y - .042 - q.x * .1) - .005, abs(q.x - .044) - .022));
        float smile = 1. - smoothstep(-px, px, max(abs(q.y + .052 - q.x * q.x * 9.) - .005, q.x - .03)), open = 1. - smoothstep(-px, px, length((q - vec2(0., -.05)) / vec2(1.25, 1.)) - .026 * vUp);
        c = mix(c, vec3(.93, .45, .38), .35 * (1. - smoothstep(.0, .026, length(q - vec2(.062, -.03))))); c = mix(c, vec3(.13, .08, .1), max(max(eye, brow * .8), smile * (1. - vUp))); c = mix(c, vec3(.55, .12, .13), open * step(.3, vUp)); }
      c = mix(c, vec3(dot(c, vec3(.33))), .14); gl_FragColor = vec4(mix(mix(c * uShade, c * uLit, vL), uHaze, .04 + vF * .5), 1.);
      #include <colorspace_fragment>
    }`,
});
const SHIRTS = [0xf6f2e8, 0xe4574a, 0xf3b63f, 0x4f8fd0, 0xe9e4dc, 0x3f5b86, 0xf08a5d, 0xffffff, 0x7fb069, 0xd9a5b3, 0x8a93a6, 0x2f6fd6, 0xffffff], SKINS = [0xf6cfae, 0xe8b48c, 0xb97a52, 0xf9dcc2, 0x7d5138], HAIRS = [0x2a2024, 0x4b3328, 0x23232b, 0x8a5c34, 0xc9a25e, 0xb8b4b0], ACC = [0x2f6fd6, 0xffffff, 0xf0b13a, 0xe4574a, 0x24406e];
const GEO = {}; const shape = (from, to, near) => (GEO[from + to + near] ??= body(from, to, near)).clone();
// places: [{ p, turn, uniform }]。uniform があれば係の人（騒がない・同じ服）
export function people(places, near = false, from = 'sit', to = 'cheer') {
  const g = shape(from, to, near), n = places.length, m = new THREE.InstancedMesh(g, CROWD, n), M = new THREE.Matrix4(), c = new THREE.Color();
  const put = (name, k, f) => { const a = new Float32Array(n * k); places.forEach((p, i) => { const v = f(p, i); if (v.isVector4) v.toArray(a, i * 4); else c.set(v).toArray(a, i * 3); }); g.setAttribute(name, new THREE.InstancedBufferAttribute(a, k)); };
  places.forEach((o, i) => { const s = o.uniform ? 1.12 : .94 + rnd() * .16; m.setMatrixAt(i, M.makeRotationY(o.turn ?? (rnd() - .5) * .4).scale(V(s, s, s)).setPosition(o.p)); });
  put('cShirt', 3, o => o.uniform ?? pick(SHIRTS)); put('cSkin', 3, () => pick(SKINS)); put('cHair', 3, () => pick(HAIRS)); put('cAcc', 3, o => o.uniform ? 0xffffff : pick(ACC));
  put('who', 4, o => new THREE.Vector4(o.uniform ? 3 : pick([1, 1, 1, 2, 2, 3, 4, 5]), o.uniform ? 0 : pick([0, 0, 0, 0, 0, 6, 6, 8]), o.uniform ? 0 : 1, rnd() * 50)); m.computeBoundingSphere(); m.boundingSphere.radius += 1; return m;
}
