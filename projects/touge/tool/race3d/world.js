// 峠道。右は谷とガードレール、左は木の斜面。道は s（進んだ距離）と u（中央からの横のずれ。右が＋）で表す。
import * as THREE from 'three';
import { V, cel, ink, canvas, ease, rnd, mix, LIGHT } from './look.js';
import cedar0 from './art/cedar0.webp'; import cedar1 from './art/cedar1.webp'; import oak from './art/oak.webp'; import bush from './art/bush.webp'; import leaf from './art/leaf.webp';
import cloud0 from './art/cloud0.webp'; import cloud1 from './art/cloud1.webp'; import mount from './art/mount.webp'; import town from '../../assets/game/w_town.webp';

const { sin, cos, sqrt, PI } = Math, LEN = 470, FROM = -60;
const RX = s => 26 * sin(s / 62 + .4) + 3 * sin(s / 26), RD = s => 26 / 62 * cos(s / 62 + .4) + 3 / 26 * cos(s / 26), RY = s => .085 * s + .5 * sin(s / 38), RYD = s => .085 + .5 / 38 * cos(s / 38);
export const P = (s, u, h = 0) => { const d = RD(s); return V(RX(s) + u * sqrt(1 + d * d) ** .5, RY(s) + h, -s + u * d * .35); };
export const heading = s => Math.atan2(RD(s), -1), grade = s => Math.atan(RYD(s) / sqrt(1 + RD(s) ** 2));
const EDGE = 3.05;
function ground(s, u) {
  const a = Math.abs(u); if (a < EDGE + .1) return -.03; const d = a - EDGE - .1, n = sin(s * .23 + u) * .10 + sin(s * .071 - u * .4) * .5 * ease(d / 9);
  return u < 0 ? -.03 + .20 * ease(d / .8) + 1.25 * ease((d - .7) / 3.2) + Math.max(0, d - 2.5) * .62 + n : -.03 + .05 * ease(d / .7) - Math.max(0, d - 1.5) * .95 + n * ease((d - 1) / 3);
}
// 平らな所（川沿い・田んぼ・町）の地面
const plain = (s, u) => { const a = Math.abs(u); return a < EDGE + .1 ? -.03 : -.03 + .04 * sin(s * .4 + u); };
// 景色と天気。sky=地平・中ほど・天頂 fog=[色,始まり,終わり] sun=光の来る向き dapple=木漏れ日 leaf=木と草の色 grass=[明るい,暗い] tree=木の量 far=[雲の色,山の色,山の高さ]
const ENV = {
  clear: { sky: [0xccf0fd, 0x61bdf5, 0x146bd6], fog: [0xb4dcf2, 45, 420], sun: [.66, .74, -.18], lit: 0xfffaf0, shade: 0x8e93c4, rim: 0xfff0c8, dapple: .92, leaf: 0xffffff, grass: [0x90c550, 0x5c9e3e], tree: 1, far: [0xffffff, 0xffffff, 1] },
  rain: { sky: [0xa9b8c2, 0x8497a4, 0x5d707f], fog: [0x98a9b3, 14, 150], sun: [.30, .92, -.20], lit: 0xd9e2ea, shade: 0x94a2b8, rim: 0xdfeaf2, dapple: 0, leaf: 0x93a5a4, grass: [0x6d9a5c, 0x466f4a], tree: 1, far: [0x93a4b0, 0x8ea3b0, 1], rain: 1 },
  fog: { sky: [0xe9efef, 0xdae6ea, 0xb4d0de], fog: [0xe0e9ea, 5, 58], sun: [-.45, .70, -.40], lit: 0xfffaf0, shade: 0xaeb8cc, rim: 0xffffff, dapple: 0, leaf: 0xe2ebe6, grass: [0x9dc27a, 0x6a9a60], tree: 1, far: [0xf6f9f9, 0xe6eff2, 1], lift: 1 },
  high: { sky: [0xdff4fd, 0x3fa6ee, 0x0a49b4], fog: [0xc6e6f6, 90, 620], sun: [.55, .80, -.22], lit: 0xfffcf4, shade: 0x8f9bd0, rim: 0xfff6dc, dapple: 0, leaf: 0xf6f8d2, grass: [0xc9c95c, 0x86a94a], tree: .10, far: [0xffffff, 0xf4fbff, 1.45], fans: 1 },
  sunset: { sky: [0xffd9a0, 0xf08f66, 0x54408f], fog: [0xf2b48c, 55, 430], sun: [-.80, .34, -.48], lit: 0xffdcae, shade: 0x86699c, rim: 0xffc27a, dapple: 0, leaf: 0xf0b98c, grass: [0xd9a650, 0x8f7a4a], tree: .16, far: [0xffc9a8, 0xd79aa8, 1.35], fans: 1 },
};
// 抜き合いの景色。天気の上に重ねる（tree=木の量 grass・leaf=色 crowd=沿道の人 flat=山の斜面を平らな地面に替える。1 川沿い 2 田んぼ 3 町）
export const PLACE = { forest: {}, river: { tree: .16, flat: 1, dapple: 0, grass: [0x8fcf6a, 0x4f9a58] }, paddy: { tree: .03, flat: 2, dapple: 0, grass: [0xb9d64e, 0x7fae3c] }, town: { tree: 0, flat: 3, dapple: 0, grass: [0xc9c6bd, 0xa9a69e], crowd: 1 }, down: { tree: .3 }, last: { tree: .5, crowd: 1 }, alps: { tree: .1 } };
export const TRACK = LEN + FROM;
export function makeWorld(S, R, fansOf) {
  const SUN = V(), C = c => new THREE.Color(c), TINT = { value: C(0xffffff) }, WET = { value: 0 }, mir = new THREE.WebGLRenderTarget(384, 384), MIR = { value: mir.texture }, MIRM = { value: new THREE.Matrix4() }, SKY = { value: C(0) }, GA = { value: C(0) }, GB = { value: C(0) }; let E = ENV.clear;
  S.fog = new THREE.Fog(0xb4dcf2, 45, 420);
  const sun = new THREE.DirectionalLight(0xffffff, 1); sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); Object.assign(sun.shadow.camera, { left: -6, right: 6, top: 6, bottom: -6, near: 1, far: 50 }); sun.shadow.bias = -.0012; sun.shadow.normalBias = .012; S.add(sun, sun.target);
  const load = u => { const t = new THREE.TextureLoader().load(u); t.anisotropy = 4; return t; };
  // 帯。_rest に (u, 高さ, s) を入れて、塗りはシェーダーで決める
  function strip(us, ds, h, mat) {
    const n = Math.floor(LEN / ds), p = [], r = [], ix = [], m = us.length;
    for (let i = 0; i <= n; i++) { const s = FROM + i * ds; us.forEach((u, j) => { const y = h(s, u), v = P(s, u, y); p.push(v.x, v.y, v.z); r.push(u, y, s); if (i < n && j < m - 1) { const a = i * m + j; ix.push(a, a + 1, a + m, a + 1, a + m + 1, a + m); } }); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('_rest', new THREE.Float32BufferAttribute(r, 3)); g.setIndex(ix); g.computeVertexNormals(); const o = new THREE.Mesh(g, mat); o.receiveShadow = true; S.add(o); return o;
  }
  const cool = [.86, .90, 1.08];
  strip([-EDGE, -1.5, 0, 1.5, EDGE], 1.5, () => 0, cel(0x9aa0aa, { shade: [.90, .92, 1.02], rim: 0, key: 'road', uni: { uWet: WET, uMir: MIR, uMirM: MIRM, uSkyC: SKY }, paint: /* glsl */`
    vec2 q = vR.xz; float big = vnoise(q * vec2(.9, .22)), mid = vnoise(q * vec2(5., 2.4)), fine = vnoise(q * 58.), au = abs(q.x);
    col *= .92 + .13 * big + .07 * (mid - .5) + .10 * (fine - .5); col = mix(col, col * 1.07, smoothstep(.35, .0, abs(au - 1.25)));
    float pe = step(.74, h21(floor(q * 26.))) * step(.86, fine) ; col += pe * .12;
    vec2 w = q + vec2(vnoise(q * 3.1), vnoise(q * 3.1 + 9.)) * .45 + vec2(vnoise(q * 15.), vnoise(q * 15. + 9.)) * .09; float c1 = abs(vnoise(w * vec2(1.1, .55) + 3.) - .5), c2 = abs(vnoise(w * vec2(2.7, 1.8) + 31.) - .5), old = smoothstep(.45, .6, vnoise(q * .17 + 5.));
    float crack = max(smoothstep(.0065, .002, c1) * smoothstep(.52, .60, vnoise(q * .33)), smoothstep(.014, .005, c2) * old * .7); col *= 1. - crack * .38;
    float patchy = step(.80, h21(floor(vec2(q.x * .55 + 9., q.y / 7.)))); col = mix(col, col * vec3(.80, .81, .84), patchy * .8);
    float worn = smoothstep(.20, .42, vnoise(q * vec2(17., 6.)) * .6 + mid * .5), ed = step(2.60, au) * step(au, 2.74), mi = step(au, .065) * step(fract(q.y / 9.), .5); col = mix(col, vec3(.98, .98, .95), (ed + mi) * (.35 + .65 * worn) * (1. - crack * .6));
    float dirt = smoothstep(2.72, 3.05, au + (mid - .5) * .35); col = mix(col, vec3(.60, .56, .46) * (.9 + .25 * fine), dirt);
    if (uWet > .5) { // 雨：ぬれて暗くなり、選手と空が映りこむ
      float pud = smoothstep(.50, .60, vnoise(q * vec2(.55, .24) + 40.) * .75 + mid * .25), am = .28 + .50 * pud; vec4 rp = uMirM * vec4(vW, 1.); vec2 wob = vec2(vnoise(q * 9. + uSunDir.xz) - .5, vnoise(q * 7. + 5.) - .5) * mix(.035, .010, pud); vec4 rc = texture2D(uMir, rp.xy / rp.w + wob);
      col *= mix(.62, .50, pud); col = mix(col, uSkyC, am * .62); col = mix(col, rc.rgb * .82, rc.a * am);
    }` }));
  const soil = cel(0x6fae4a, { shade: [.72, .92, .86], rim: 0, key: 'soil', uni: { uGA: GA, uGB: GB }, paint: /* glsl */`
    vec2 q = vR.xz; float a = vnoise(q * .8), b = vnoise(q * 4.5), au = abs(q.x); col = mix(uGB, uGA, smoothstep(.35, .62, a * .6 + b * .4)); col = mix(col, uGB * .8, step(.62, b) * .6);
    col = mix(vec3(.62, .57, .45) * (.9 + .2 * b), col, smoothstep(3.10, 3.45, au + (b - .5) * .5));` });
  const FLAT = { value: 0 }, hill = [], level = []; // hill=山道だけの物 level=平らな所だけの物
  hill.push(strip([-70, -45, -30, -20, -14, -10, -7.5, -6, -5, -4.2, -3.7, -3.35, -EDGE], 1.5, ground, soil), strip([EDGE, 3.35, 3.7, 4.2, 5, 6.5, 9, 13, 20, 32, 60], 1.5, ground, soil));
  { const field = cel(0x6fae4a, { shade: [.76, .92, .90], rim: 0, key: 'field', uni: { uGA: GA, uGB: GB, uFlat: FLAT, uSkyC: SKY }, paint: /* glsl */`
    vec2 q = vR.xz; float a = vnoise(q * .8), b = vnoise(q * 4.5), au = abs(q.x); vec3 g = mix(uGB, uGA, smoothstep(.35, .62, a * .6 + b * .4)); col = g;
    if (uFlat > 1.5 && uFlat < 2.5) { // 田んぼ：あぜで区切り、植えた筋を付ける
      vec2 c = vec2((au - 6.) / 17., q.y / 26. + floor((au - 6.) / 17.) * .37), f = fract(c), i = floor(c + vec2(sign(q.x) * 9., 0.)); float ridge = max(step(f.x, .07), step(f.y, .045)), row = smoothstep(.25, .75, abs(fract(au * 1.15) - .5) * 2.); vec3 rice = mix(vec3(.93, .82, .26), vec3(.52, .76, .22), step(.42, h21(i))) * mix(1., .72, row * smoothstep(60., 14., au)) * (.92 + .16 * b); col = mix(rice, g * .82, ridge); col = mix(g, col, smoothstep(5.8, 6.2, au));
    } else if (uFlat < 1.5) { // 川：右に水面と河原
      float w = q.x + sin(q.y * .05) * 2. + (a - .5) * 1.2; vec3 water = mix(vec3(.16, .52, .74), uSkyC, .38 + .25 * vnoise(q * vec2(.25, .9))); water = mix(water, vec3(1.), smoothstep(.70, .76, vnoise(q * vec2(.7, 3.2) + 7.)) * .75); vec3 stone = vec3(.80, .77, .70) * (.86 + .28 * vnoise(q * 6.)); col = mix(col, stone, smoothstep(7.6, 8., w)); col = mix(col, vec3(1.), smoothstep(10.1, 10.3, w) * .8); col = mix(col, water, smoothstep(10.4, 10.6, w)); col = mix(col, g * .8, smoothstep(44., 44.4, w));
    } else col = vec3(.78, .77, .75) * (.94 + .08 * b) * (1. - .22 * max(step(.965, fract(q.y / 1.2)), step(.965, fract(au / 1.2))));
    col = mix(vec3(.62, .57, .45) * (.9 + .2 * b), col, smoothstep(3.10, 3.45, au + (b - .5) * .5));` });
    level.push(strip([-150, -80, -40, -20, -10, -6, -4.2, -EDGE], 3, plain, field), strip([EDGE, 4.2, 6, 8, 10, 12, 20, 40, 80, 150], 3, plain, field)); }
  // ガードレール：波形の板と支柱
  const rail = cel(0xf6f8f6, { side: THREE.DoubleSide, gloss: .25, rim: .3, key: 'rail', shade: [1, 1.02, 1.08], paint: 'float n = vnoise(vec2(vR.z * 1.3, vR.y * 40.)); col = mix(col, vec3(.70, .60, .50), smoothstep(.80, .95, n) * .35); col *= 1. - .35 * step(fract(vR.z / 4.), .006);' });
  { const pr = [[3.62, .44], [3.55, .49], [3.55, .53], [3.62, .575], [3.62, .605], [3.55, .65], [3.55, .69], [3.62, .74]], n = LEN, p = [], r = [], ix = [], m = pr.length;
    for (let i = 0; i <= n; i++) pr.forEach(([u, h], j) => { const s = FROM + i, v = P(s, u, h); p.push(v.x, v.y, v.z); r.push(u, h, s); if (i < n && j < m - 1) { const a = i * m + j; ix.push(a, a + 1, a + m, a + 1, a + m + 1, a + m); } });
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('_rest', new THREE.Float32BufferAttribute(r, 3)); g.setIndex(ix); g.computeVertexNormals(); const o = new THREE.Mesh(g, rail); o.castShadow = o.receiveShadow = true; S.add(o); hill.push(o);
    const N = Math.floor(LEN / 2), pg = new THREE.CylinderGeometry(.055, .055, .95, 10), post = new THREE.InstancedMesh(pg, cel(0xe9eeec, { rim: .3, key: 'post' }), N), M = new THREE.Matrix4(); for (let i = 0; i < N; i++) post.setMatrixAt(i, M.setPosition(P(FROM + i * 2, 3.70, .33))); post.castShadow = true; post.frustumCulled = false; S.add(post); hill.push(post); }
  // 草：1株7枚の葉。風でゆれる
  const wind = { value: 0 }, tufts = [];
  { const p = [], c = [], ix = []; for (let b = 0; b < 7; b++) { const a = b * 2.4, r = .05 * rnd(), h = .22 + .26 * rnd(), l = .10 + .12 * rnd(), w = .011 + .006 * rnd(), x = cos(a), z = sin(a), k = p.length / 3; for (const [t, ww] of [[0, 1], [.5, .85], [1, 0]]) { const o = r + l * t * t; p.push(x * o - z * w * ww, h * t, z * o + x * w * ww, x * o + z * w * ww, h * t, z * o - x * w * ww); c.push(t, t); } ix.push(k, k + 1, k + 2, k + 1, k + 3, k + 2, k + 2, k + 3, k + 4); }
    const pa = new THREE.Float32BufferAttribute(p, 3), ta = new THREE.Float32BufferAttribute(c, 1), c0 = new THREE.Color(), N = 1500;
    const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { ...THREE.UniformsUtils.clone(THREE.UniformsLib.fog), uWind: wind, uFlat: FLAT, uShade: LIGHT.uShade, uLit: LIGHT.uLit, uGA: GA, uGB: GB }, fog: true, vertexShader: `attribute vec4 at; attribute vec3 co; attribute float tip, dy; uniform float uWind, uFlat; varying vec3 vC; varying float vT;
      #include <fog_pars_vertex>
      void main() { vec3 q = position * at.w; float a = at.x * 7.3 + at.z * 3.1; q.xz = mat2(cos(a), sin(a), -sin(a), cos(a)) * q.xz; q.x += tip * tip * (.05 * sin(uWind * 5. + at.x * 1.3 + at.z) + .05); q += at.xyz; q.y += dy * step(.5, uFlat); vC = co; vT = tip; vec4 mvPosition = viewMatrix * vec4(q, 1.); gl_Position = projectionMatrix * mvPosition;
      #include <fog_vertex>
      }`, fragmentShader: `varying vec3 vC; varying float vT; uniform vec3 uShade, uLit, uGA, uGB;
      #include <fog_pars_fragment>
      void main() { vec3 k = mix(uGB, uGA, vC.x) * (.80 + .4 * vC.y) + vec3(.22, .14, .02) * vC.z; gl_FragColor = vec4(mix(k * uShade * .92, k * uLit * 1.10, smoothstep(.15, .75, vT)), 1.);
      #include <fog_fragment>
      }` });
    for (let q = FROM; q < LEN + FROM; q += 20) {
      const g = new THREE.InstancedBufferGeometry(), at = new Float32Array(N * 4), co = new Float32Array(N * 3), dy = new Float32Array(N); g.setAttribute('position', pa); g.setAttribute('tip', ta); g.setIndex(ix);
      for (let i = 0; i < N; i++) { const s = q + rnd() * 20, L = rnd() < .52, d = (rnd() ** 1.7) * 4.2, u = (L ? -1 : 1) * (EDGE + .16 + d), v = P(s, u, ground(s, u) - .02); at.set([v.x, v.y, v.z, (.55 + rnd() * .75) * (d < .25 ? .6 : 1)], i * 4); co.set([rnd(), rnd(), rnd() < .06 ? 1 : 0], i * 3); dy[i] = plain(s, u) - ground(s, u); }
      g.setAttribute('dy', new THREE.InstancedBufferAttribute(dy, 1));
      g.setAttribute('at', new THREE.InstancedBufferAttribute(at, 4)); g.setAttribute('co', new THREE.InstancedBufferAttribute(co, 3)); const o = new THREE.Mesh(g, m), c = P(q + 10, 0); o.frustumCulled = false; o.userData.c = c; tufts.push(o); S.add(o);
    } }
  // 絵の板。いつもカメラの方を向く
  function cards(url, items, { cut = .5, basic = false, tint = TINT } = {}) {
    const q = new THREE.PlaneGeometry(1, 1).translate(0, .5, 0), g = new THREE.InstancedBufferGeometry(); g.index = q.index; g.attributes.position = q.attributes.position; g.attributes.uv = q.attributes.uv; const at = [], sz = [], tn = [], dy = [];
    for (const { p, w, h, flip = 1, t = 1, lower = 0 } of items) { dy.push(lower); at.push(p.x, p.y, p.z); sz.push(w * flip, h); tn.push(t); }
    g.setAttribute('at', new THREE.InstancedBufferAttribute(new Float32Array(at), 3)); g.setAttribute('sz', new THREE.InstancedBufferAttribute(new Float32Array(sz), 2)); g.setAttribute('tn', new THREE.InstancedBufferAttribute(new Float32Array(tn), 1)); g.setAttribute('dy', new THREE.InstancedBufferAttribute(new Float32Array(dy), 1));
    const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: basic, depthWrite: !basic, fog: !basic, uniforms: { ...THREE.UniformsUtils.clone(THREE.UniformsLib.fog), map: { value: load(url) }, uWind: wind, uT: tint, uFlat: FLAT }, vertexShader: `attribute vec3 at; attribute vec2 sz; attribute float tn, dy; varying vec2 vU; varying float vT; uniform float uWind, uFlat;
      #include <fog_pars_vertex>
      void main() { vU = uv; vT = tn; vec3 c = ${basic ? '(modelMatrix * vec4(at, 1.)).xyz' : 'at'}; vec3 to = cameraPosition - c; vec3 r = normalize(vec3(to.z, 0., -to.x)); vec3 q = c + r * position.x * sz.x + vec3(0., position.y * sz.y + dy * step(.5, uFlat), 0.); q.x += position.y * position.y * sin(uWind * 1.7 + at.x) * .012 * sz.y; vec4 mvPosition = viewMatrix * vec4(q, 1.); gl_Position = projectionMatrix * mvPosition;
      #include <fog_vertex>
      }`, fragmentShader: `uniform sampler2D map; uniform vec3 uT; varying vec2 vU; varying float vT;
      #include <fog_pars_fragment>
      void main() { vec4 c = texture2D(map, vU); ${basic ? '' : `if (c.a < ${cut}) discard; c.a = 1.;`} gl_FragColor = vec4(c.rgb * vT * uT, c.a);
      #include <fog_fragment>
      }` });
    const o = new THREE.Mesh(g, m); o.frustumCulled = false; return o;
  }
  const T = { a: [], b: [], o: [], u: [], l: [] };
  for (let i = 0; i < 880; i++) {
    const s = FROM + rnd() * (LEN - 5), L = rnd() < .60, near = i % 5 === 0, u = L ? -(near ? 6.3 + rnd() * 3 : 9 + rnd() ** 1.4 * 46) : 11 + rnd() ** 1.2 * 45, k = 6.5 + rnd() * 5.5, h = L ? k * 1.15 : k, r = rnd(), y = ground(s, u), p = P(s, u, y - h * .08), t = .82 + rnd() * .26, flip = rnd() < .75 ? -1 : 1;
    (r < .36 ? T.a : r < .66 ? T.b : T.o).push({ p, w: h * (r < .66 ? .8 : .88), h, t, flip, lower: plain(s, u) - y });
  }
  for (let i = 0; i < 370; i++) { const s = FROM + rnd() * (LEN - 5), L = rnd() < .72, u = L ? -(4.6 + rnd() * 5) : 4.7 + rnd() * 5, h = .8 + rnd() * 1.3; T.u.push({ lower: plain(s, u) - ground(s, u), p: P(s, u, ground(s, u) - h * .16), w: h * 1.25, h, t: .85 + rnd() * .25, flip: rnd() < .5 ? -1 : 1 }); }
  for (let s = FROM; s < LEN - 70; s += 6.5) if (rnd() < .62) { const h = 2.3 + rnd() * 1.6; T.l.push({ p: P(s, -4.4 + rnd() * 1.6, 3.5 + rnd() * 1.3), w: h * 1.2, h, t: .9 + rnd() * .2, flip: -1 }); }
  const wood = [cards(cedar0, T.a), cards(cedar1, T.b), cards(oak, T.o), cards(bush, T.u), cards(leaf, T.l)]; S.add(...wood); wood.forEach(o => { o.userData.n = o.geometry.attributes.at.count; });
  // 町の家並み。道の両側に、道と平行に立てる
  const shops = new THREE.Group(); { const L = 14.6, H = 6.8, tx = load(town), p = [], uv = [], ix = [], m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, fog: true, uniforms: { ...THREE.UniformsUtils.clone(THREE.UniformsLib.fog), map: { value: tx }, uT: TINT }, vertexShader: `varying vec2 vU;
      #include <fog_pars_vertex>
      void main() { vU = uv; vec4 mvPosition = modelViewMatrix * vec4(position, 1.); gl_Position = projectionMatrix * mvPosition;
      #include <fog_vertex>
      }`, fragmentShader: `uniform sampler2D map; uniform vec3 uT; varying vec2 vU;
      #include <fog_pars_fragment>
      void main() { vec4 c = texture2D(map, vU); if (c.a < .5) discard; gl_FragColor = vec4(c.rgb * uT, 1.);
      #include <fog_fragment>
      }` }); let q = 0; for (const side of [-1, 1]) for (let s = FROM + (side > 0 ? 6 : 0); s < LEN + FROM - L; s += L * .99) for (let j = 0; j < 4; j++, q += 4) { for (const [a, b] of [[j / 4, 0], [(j + 1) / 4, 0], [j / 4, 1], [(j + 1) / 4, 1]]) { const v = P(s + a * L, side * 7.4, b * H - .05); p.push(v.x, v.y, v.z); uv.push(side < 0 ? a : 1 - a, b); } ix.push(q, q + 1, q + 2, q + 1, q + 3, q + 2); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(ix); shops.add(new THREE.Mesh(g, m)); S.add(shops); }
  // 空・雲・遠い山。カメラについて動く
  const far = new THREE.Group(); S.add(far);
  const sky = new THREE.Mesh(new THREE.SphereGeometry(1500, 32, 24), new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, uniforms: { a: { value: C(0) }, b: { value: C(0) }, c: { value: C(0) } }, vertexShader: 'varying vec3 v; void main() { v = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }', fragmentShader: 'varying vec3 v; uniform vec3 a, b, c; void main() { float h = normalize(v).y; gl_FragColor = vec4(mix(mix(a, b, smoothstep(-.02, .20, h)), c, smoothstep(.16, .62, h)), 1.); }' })); sky.renderOrder = -10; far.add(sky);
  const CLOUD = { value: C(0xffffff) }, ring = (R, a, y) => V(sin(a) * R, y, -cos(a) * R), c0 = cards(cloud0, [[.25, 620], [-1.2, 520], [2.4, 640], [3.6, 560]].map(([a, h]) => ({ p: ring(1300, a, -30), w: h * 1.25, h })), { basic: true, tint: CLOUD }), c1 = cards(cloud1, [[.95, 700], [-.45, 480], [1.75, 560], [3.0, 600], [4.3, 520]].map(([a, h], i) => ({ p: ring(1250, a, -40), w: h * 1.25, h, flip: i % 2 ? -1 : 1 })), { basic: true, tint: CLOUD }); c0.renderOrder = -9; c1.renderOrder = -8; far.add(c0, c1);
  const mt = load(mount); mt.wrapS = THREE.MirroredRepeatWrapping; mt.repeat.set(6, 1); const ridge = new THREE.Mesh(new THREE.CylinderGeometry(1000, 1000, 500, 72, 1, true), new THREE.MeshBasicMaterial({ map: mt, side: THREE.BackSide, transparent: true, depthWrite: false, fog: false })); ridge.position.y = -120; ridge.renderOrder = -7; far.add(ridge);
  // 大きな大会の旗
  const flags = new THREE.Group(); S.add(flags);
  { const n = 2 * Math.floor(TRACK / 12), m = new THREE.Matrix4(), c = C(0), pole = new THREE.InstancedMesh(new THREE.CylinderGeometry(.022, .022, 3.3, 6).translate(0, 1.6, 0), cel(0xf2f4f2, { key: 'pole' }), n), fg = new THREE.PlaneGeometry(.66, 1.9, 5, 1).translate(.35, 2.25, 0), f = new THREE.InstancedMesh(fg, cel(0xffffff, { side: THREE.DoubleSide, key: 'flag' }), n), p = fg.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, sin(p.getX(i) * 9) * .06); fg.computeVertexNormals();
    for (let i = 0; i < n; i++) { const s = (i >> 1) * 12, u = i % 2 ? -4.5 : 4.0; m.setPosition(P(s, u, ground(s, u) - .1)); pole.setMatrixAt(i, m); f.setMatrixAt(i, m); f.setColorAt(i, c.set([0x12806f, 0xff8a1f, 0xffffff, 0xc43d3d, 0x3f7fd0][(i >> 1) % 5])); } for (const o of [pole, f]) { o.frustumCulled = false; flags.add(o); } }
  // ゴールの門と、沿道の柵・観客
  const goal = new THREE.Group(), side = new THREE.Group(); S.add(goal, side);
  { const ban = canvas(1024, 176, (g, w, h) => { g.fillStyle = '#12806f'; g.fillRect(0, 0, w, h); g.fillStyle = '#ff8a1f'; g.beginPath(); g.moveTo(0, h); g.lineTo(150, h); g.lineTo(215, 0); g.lineTo(0, 0); g.moveTo(w, 0); g.lineTo(w - 150, 0); g.lineTo(w - 215, h); g.lineTo(w, h); g.fill(); g.fillStyle = '#fff'; g.font = '900 112px "Hiragino Sans","Yu Gothic",sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('山頂ゴール', w / 2, h / 2 + 6); });
    const add = (g, m, ...p) => { const o = new THREE.Mesh(g, m); o.position.set(...p); goal.add(o); return o; }, teal = cel(0x15937f, { gloss: .2, key: 'gate' }), box = new THREE.BoxGeometry(8.4, 1.45, .55); add(box, teal, 0, 4.75, 0); add(box, ink(1), 0, 4.75, 0);
    for (const z of [-1, 1]) { const o = add(new THREE.PlaneGeometry(8.2, 1.36), new THREE.MeshBasicMaterial({ map: ban }), 0, 4.75, z * .285); if (z < 0) o.rotation.y = PI; }
    for (const x of [-3.85, 3.85]) { const g = new THREE.CylinderGeometry(.34, .40, 5.5, 18); add(g, cel(0xffffff, { gloss: .2, key: 'gate' }), x, 2.7, 0).castShadow = true; add(g, ink(1), x, 2.7, 0); for (const y of [.9, 1.9]) add(new THREE.CylinderGeometry(.385, .395, .34, 18, 1, true), cel(0xff8a1f, { key: 'gate' }), x, y, 0); }
    const chk = canvas(256, 32, g => { for (let x = 0; x < 16; x++) for (let y = 0; y < 2; y++) { g.fillStyle = (x + y) % 2 ? '#fff' : '#23262c'; g.fillRect(x * 16, y * 16, 16, 16); } }), l = add(new THREE.PlaneGeometry(6.1, .72), new THREE.MeshBasicMaterial({ map: chk, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 }), 0, .025, 0); l.rotation.x = -PI / 2; }
  // 観客は、選手と同じ人の形に私服を着せて絵に焼く。1人につき2こま（手を下ろす・上げる）
  const FANS = fansOf.length, atlas = new THREE.WebGLRenderTarget(128 * FANS, 512, { samples: 4 });
  function bake() {
    const s = new THREE.Scene(), l = new THREE.DirectionalLight(0xffffff, 1), c = new THREE.OrthographicCamera(-.55, .55, 2.16, -.04, .1, 10); c.position.set(0, 0, 4); l.position.set(2, 3, 3); s.add(l, l.target, c); const keep = [LIGHT.uDapple.value, R.getClearAlpha(), R.shadowMap.enabled]; LIGHT.uDapple.value = 0; R.setClearColor(0, 0); atlas.scissorTest = true; const auto = R.autoClear; R.autoClear = false; R.setRenderTarget(atlas); R.clear();
    fansOf.forEach((f, i) => { s.add(f.root); f.root.rotation.y = (i % 3 - 1) * .35; for (let k = 0; k < 2; k++) { f.cheer(i % 2 === 0, !!k); atlas.viewport.set(i * 128, k * 256, 128, 256); atlas.scissor.set(i * 128, k * 256, 128, 256); R.setRenderTarget(atlas); R.render(s, c); } s.remove(f.root); });
    R.setRenderTarget(null); R.autoClear = auto; R.setClearColor(0, keep[1]); LIGHT.uDapple.value = keep[0];
  }
  const people = new THREE.Mesh(new THREE.InstancedBufferGeometry(), new THREE.ShaderMaterial({ side: THREE.DoubleSide, fog: true, uniforms: { ...THREE.UniformsUtils.clone(THREE.UniformsLib.fog), map: { value: atlas.texture }, uWind: wind, uLit: LIGHT.uLit }, vertexShader: `attribute vec4 at; attribute float who; varying vec2 vU; uniform float uWind;
      #include <fog_pars_vertex>
      void main() { float f = step(0., sin(uWind * (6. + fract(who * .37) * 4.) + at.w * 50.)); vU = vec2((floor(who) + uv.x) / ${FANS}., (uv.y + f) * .5); vec3 to = cameraPosition - at.xyz, r = normalize(vec3(to.z, 0., -to.x)); vec3 q = at.xyz + r * position.x * 1.1 * at.w + vec3(0., position.y * 2.2 * at.w + f * .07, 0.); vec4 mvPosition = viewMatrix * vec4(q, 1.); gl_Position = projectionMatrix * mvPosition;
      #include <fog_vertex>
      }`, fragmentShader: `uniform sampler2D map; uniform vec3 uLit; varying vec2 vU;
      #include <fog_pars_fragment>
      void main() { vec4 c = texture2D(map, vU); if (c.a < .5) discard; gl_FragColor = vec4(c.rgb * uLit, 1.);
      #include <fog_fragment>
      }` })); people.frustumCulled = false; side.add(people);
  { const q = new THREE.PlaneGeometry(1, 1).translate(0, .5, 0), g = people.geometry; g.index = q.index; g.attributes.position = q.attributes.position; g.attributes.uv = q.attributes.uv; g.setAttribute('at', new THREE.InstancedBufferAttribute(new Float32Array(340 * 4), 4)); g.setAttribute('who', new THREE.InstancedBufferAttribute(new Float32Array(340).map(() => rnd() * FANS), 1)); }
  // 柵。板に大会の色
  const fence = new THREE.InstancedMesh(new THREE.BoxGeometry(.05, .82, 2.3), cel(0xffffff, { gloss: .15, key: 'fence' }), 44); fence.frustumCulled = false; fence.castShadow = fence.receiveShadow = true; side.add(fence); for (let i = 0; i < 44; i++) fence.setColorAt(i, C([0x12806f, 0xffffff, 0xff8a1f, 0xffffff][(i >> 1) % 4]));
  function placeGoal(s) {
    goal.position.copy(P(s, 0)); goal.rotation.set(-grade(s), heading(s), 0, 'YXZ'); const a = people.geometry.attributes.at, n = E.fans ? 340 : 200; people.geometry.instanceCount = n; const m = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler();
    for (let i = 0; i < n; i++) { const z = s + 14 - (rnd() ** 1.25) * (E.fans ? 120 : 62), l = rnd() < .62, u = l ? -(3.75 + rnd() ** 1.5 * 2.2) : 3.72 + rnd() * .55, v = P(z, u, Math.max(-.05, E.flat ? plain(z, u) : ground(z, u)) - .03); a.setXYZW(i, v.x, v.y, v.z, .90 + rnd() * .16); } a.needsUpdate = true;
    for (let i = 0; i < 44; i++) { const z = s + 12 - (i >> 1) * 2.4, u = i % 2 ? 3.28 : -3.28; m.compose(P(z, u, .40), q.setFromEuler(e.set(-grade(z), heading(z), 0, 'YXZ')), V(1, 1, 1)); fence.setMatrixAt(i, m); } fence.instanceMatrix.needsUpdate = true;
  }
  // 雨。粒とはね返り、車輪のしぶき
  const RN = 900, rp = new Float32Array(RN * 6), rq = [], rg = new THREE.BufferGeometry(); rg.setAttribute('position', new THREE.BufferAttribute(rp, 3)); for (let i = 0; i < RN; i++) rq.push([(rnd() - .5) * 9, rnd() * 10, (rnd() - .5) * 9]);
  const rain = new THREE.LineSegments(rg, new THREE.LineBasicMaterial({ color: 0xeaf4fa, transparent: true, opacity: .55, fog: false })); rain.frustumCulled = false; S.add(rain);
  const dot = canvas(32, 32, g => { const q = g.createRadialGradient(16, 16, 0, 16, 16, 16); q.addColorStop(0, 'rgba(255,255,255,.95)'); q.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = q; g.fillRect(0, 0, 32, 32); });
  const SN = 260, sp = new Float32Array(SN * 3), sa = [], sg = new THREE.BufferGeometry(); sg.setAttribute('position', new THREE.BufferAttribute(sp, 3)); for (let i = 0; i < SN; i++) sa.push(rnd()); const splash = new THREE.Points(sg, new THREE.PointsMaterial({ map: dot, color: 0xf2f8fb, size: .075, transparent: true, opacity: .75, depthWrite: false })); splash.frustumCulled = false; S.add(splash);
  function pour(dt, cam, riders) {
    const c = cam.getWorldDirection(V()).multiplyScalar(5).add(cam.position); rq.forEach((q, i) => { q[1] -= dt * 16; if (q[1] < -4) q[1] += 10; rp.set([c.x + q[0], c.y + q[1], c.z + q[2], c.x + q[0] + .03, c.y + q[1] + .34, c.z + q[2] - .09], i * 6); }); rg.attributes.position.needsUpdate = true;
    for (let i = 0; i < SN; i++) { sa[i] = (sa[i] + dt * 2.4) % 1; const a = sa[i], r = riders[i % riders.length], b = (i >> 3) % 2, v = i % 3 ? P(r.s + (b ? .55 : -.45) - a * .9, r.u + sin(i * 7) * .16 * a, .06 + a * (1 - a) * (1.6 + (i % 5) * .25)) : P(r.s + ((i * 37) % 80) / 10 - 4, ((i * 53) % 60) / 10 - 3, .02 + a * (1 - a) * .30); sp.set([v.x, v.y, v.z], i * 3); } sg.attributes.position.needsUpdate = true;
  }
  // 路面への映りこみ。選手だけを、道の面で折り返したカメラで小さく描く
  const mc = new THREE.PerspectiveCamera(), bias = new THREE.Matrix4().set(.5, 0, 0, .5, 0, .5, 0, .5, 0, 0, .5, .5, 0, 0, 0, 1);
  function mirror(cam, look, s, riders) {
    const o = P(s, 0), n = V().crossVectors(P(s, 1).sub(P(s, -1)), P(s + 1, 0).sub(P(s - 1, 0))).normalize(); if (n.y < 0) n.negate(); const flip = (v, q = v.clone()) => q.addScaledVector(n, -2 * q.clone().sub(o).dot(n));
    mc.position.copy(flip(cam.position)); mc.up.copy(cam.up).addScaledVector(n, -2 * cam.up.dot(n)); mc.lookAt(flip(look)); mc.projectionMatrix.copy(cam.projectionMatrix); mc.projectionMatrixInverse.copy(cam.projectionMatrixInverse); mc.updateMatrixWorld(true); MIRM.value.copy(bias).multiply(mc.projectionMatrix).multiply(mc.matrixWorldInverse);
    const hid = []; for (const x of S.children) if (x.visible && !x.isLight && !x.target && !riders.some(r => r.root === x)) { x.visible = false; hid.push(x); } const au = R.shadowMap.autoUpdate; R.shadowMap.autoUpdate = false; R.info.render.frame++; /* 骨の姿勢を1こま前のままにさせない */ R.setRenderTarget(mir); R.setClearColor(0, 0); R.clear(); R.render(S, mc); R.setRenderTarget(null); R.shadowMap.autoUpdate = au; hid.forEach(x => { x.visible = true; });
  }
  function dress(k, more) {
    E = { ...(ENV[k] || ENV.clear), ...more }; FLAT.value = E.flat || 0; hill.forEach(o => { o.visible = !E.flat; }); level.forEach(o => { o.visible = !!E.flat; }); shops.visible = E.flat === 3; [sky.material.uniforms.a, sky.material.uniforms.b, sky.material.uniforms.c].forEach((u, i) => u.value.set(E.sky[i])); S.fog.color.set(E.fog[0]); S.fog.near = E.fog[1]; S.fog.far = E.fog[2]; SUN.set(...E.sun).normalize(); LIGHT.uSunDir.value.copy(SUN); LIGHT.uLit.value.set(E.lit); LIGHT.uShade.value.set(E.shade); LIGHT.uRim.value.set(E.rim); LIGHT.uDapple.value = E.dapple; TINT.value.set(E.leaf);
    GA.value.set(E.grass[0]); GB.value.set(E.grass[1]); CLOUD.value.set(E.far[0]); ridge.material.color.set(E.far[1]); ridge.scale.y = E.far[2]; ridge.position.y = 130 - 250 * E.far[2] + (E.far[2] > 1 ? 60 : 0); ridge.visible = !E.lift; c0.visible = c1.visible = !E.lift; SKY.value.set(E.sky[1]); WET.value = E.rain ? 1 : 0; rain.visible = splash.visible = !!E.rain; flags.visible = !!E.fans; wood.forEach((o, i) => { o.geometry.instanceCount = Math.floor(o.userData.n * (i === 3 ? E.flat === 3 ? 0 : E.flat ? .25 : Math.max(.45, E.tree) : i === 4 ? (E.tree < 1 ? 0 : 1) : E.tree)); });
  }
  const eye = V(); bake(); dress('clear'); R.domElement.addEventListener('webglcontextrestored', bake);
  return { sun, wind, dress, placeGoal, pour, mirror, get env() { return E; }, showGoal(v, crowd = v) { goal.visible = v; side.visible = crowd; }, lift(k) { S.fog.near = mix(E.fog[1], 60, k); S.fog.far = mix(E.fog[2], 400, k); }, follow(cam, at, un) { far.position.copy(cam.position); far.matrixAutoUpdate = !un; if (un) { far.matrix.makeTranslation(cam.position).premultiply(un); far.matrixWorldNeedsUpdate = true; } sun.target.position.copy(at); sun.position.copy(at).addScaledVector(SUN, 25); for (const o of tufts) { const d = o.userData.c.distanceTo(eye.setFromMatrixPosition(cam.matrixWorld)); o.visible = d < 48 && E.flat !== 3; } } };
}
