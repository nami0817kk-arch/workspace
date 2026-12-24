// 峠道。右は谷とガードレール、左は木の斜面。道は s（進んだ距離）と u（中央からの横のずれ。右が＋）で表す。
import * as THREE from 'three';
import { V, cel, ease, rnd, clamp, mix, LIGHT } from './look.js';
import cedar0 from './art/cedar0.webp'; import cedar1 from './art/cedar1.webp'; import oak from './art/oak.webp'; import bush from './art/bush.webp'; import leaf from './art/leaf.webp';
import cloud0 from './art/cloud0.webp'; import cloud1 from './art/cloud1.webp'; import mount from './art/mount.webp';

const { sin, cos, sqrt, PI } = Math, LEN = 330, FROM = -60;
const RX = s => 26 * sin(s / 62 + .4) + 3 * sin(s / 26), RD = s => 26 / 62 * cos(s / 62 + .4) + 3 / 26 * cos(s / 26), RY = s => .085 * s + .5 * sin(s / 38), RYD = s => .085 + .5 / 38 * cos(s / 38);
export const P = (s, u, h = 0) => { const d = RD(s); return V(RX(s) + u * sqrt(1 + d * d) ** .5, RY(s) + h, -s + u * d * .35); };
export const heading = s => Math.atan2(RD(s), -1), grade = s => Math.atan(RYD(s) / sqrt(1 + RD(s) ** 2));
const EDGE = 3.05;
function ground(s, u) {
  const a = Math.abs(u); if (a < EDGE + .1) return -.03; const d = a - EDGE - .1, n = sin(s * .23 + u) * .10 + sin(s * .071 - u * .4) * .5 * ease(d / 9);
  return u < 0 ? -.03 + .20 * ease(d / .8) + 1.25 * ease((d - .7) / 3.2) + Math.max(0, d - 2.5) * .62 + n : -.03 + .05 * ease(d / .7) - Math.max(0, d - 1.5) * .95 + n * ease((d - 1) / 3);
}
const SUN = V(.66, .74, -.18).normalize();
export function makeWorld(S, small = false) {
  S.fog = new THREE.Fog(0xb4dcf2, 45, 420); LIGHT.uSunDir.value.copy(SUN); LIGHT.uDapple.value = .92;
  const sun = new THREE.DirectionalLight(0xffffff, 1); sun.castShadow = true; sun.shadow.mapSize.set(small ? 1024 : 2048, small ? 1024 : 2048); Object.assign(sun.shadow.camera, { left: -6, right: 6, top: 6, bottom: -6, near: 1, far: 50 }); sun.shadow.bias = -.0012; sun.shadow.normalBias = .012; S.add(sun, sun.target);
  const load = u => { const t = new THREE.TextureLoader().load(u); t.anisotropy = 4; return t; };
  // 帯。_rest に (u, 高さ, s) を入れて、塗りはシェーダーで決める
  function strip(us, ds, h, mat) {
    const n = Math.floor(LEN / ds), p = [], r = [], ix = [], m = us.length;
    for (let i = 0; i <= n; i++) { const s = FROM + i * ds; us.forEach((u, j) => { const y = h(s, u), v = P(s, u, y); p.push(v.x, v.y, v.z); r.push(u, y, s); if (i < n && j < m - 1) { const a = i * m + j; ix.push(a, a + 1, a + m, a + 1, a + m + 1, a + m); } }); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('_rest', new THREE.Float32BufferAttribute(r, 3)); g.setIndex(ix); g.computeVertexNormals(); const o = new THREE.Mesh(g, mat); o.receiveShadow = true; S.add(o); return o;
  }
  const cool = [.86, .90, 1.08];
  strip([-EDGE, -1.5, 0, 1.5, EDGE], 1.5, () => 0, cel(0x9aa0aa, { shade: [.90, .92, 1.02], rim: 0, key: 'road', paint: /* glsl */`
    vec2 q = vR.xz; float big = vnoise(q * vec2(.9, .22)), mid = vnoise(q * vec2(5., 2.4)), fine = vnoise(q * 58.), au = abs(q.x);
    col *= .92 + .13 * big + .07 * (mid - .5) + .10 * (fine - .5); col = mix(col, col * 1.07, smoothstep(.35, .0, abs(au - 1.25)));
    float pe = step(.74, h21(floor(q * 26.))) * step(.86, fine) ; col += pe * .12;
    vec2 w = q + vec2(vnoise(q * 3.1), vnoise(q * 3.1 + 9.)) * .45 + vec2(vnoise(q * 15.), vnoise(q * 15. + 9.)) * .09; float c1 = abs(vnoise(w * vec2(1.1, .55) + 3.) - .5), c2 = abs(vnoise(w * vec2(2.7, 1.8) + 31.) - .5), old = smoothstep(.45, .6, vnoise(q * .17 + 5.));
    float crack = max(smoothstep(.0065, .002, c1) * smoothstep(.52, .60, vnoise(q * .33)), smoothstep(.014, .005, c2) * old * .7); col *= 1. - crack * .38;
    float patchy = step(.80, h21(floor(vec2(q.x * .55 + 9., q.y / 7.)))); col = mix(col, col * vec3(.80, .81, .84), patchy * .8);
    float worn = smoothstep(.20, .42, vnoise(q * vec2(17., 6.)) * .6 + mid * .5), ed = step(2.60, au) * step(au, 2.74), mi = step(au, .065) * step(fract(q.y / 9.), .5); col = mix(col, vec3(.98, .98, .95), (ed + mi) * (.35 + .65 * worn) * (1. - crack * .6));
    float dirt = smoothstep(2.72, 3.05, au + (mid - .5) * .35); col = mix(col, vec3(.60, .56, .46) * (.9 + .25 * fine), dirt);` }));
  const soil = cel(0x6fae4a, { shade: [.72, .92, .86], rim: 0, key: 'soil', paint: /* glsl */`
    vec2 q = vR.xz; float a = vnoise(q * .8), b = vnoise(q * 4.5), au = abs(q.x); col = mix(vec3(.36, .62, .24), vec3(.56, .77, .31), smoothstep(.35, .62, a * .6 + b * .4)); col = mix(col, vec3(.27, .50, .24), step(.62, b) * .6);
    col = mix(vec3(.62, .57, .45) * (.9 + .2 * b), col, smoothstep(3.10, 3.45, au + (b - .5) * .5));` });
  strip([-70, -45, -30, -20, -14, -10, -7.5, -6, -5, -4.2, -3.7, -3.35, -EDGE], 1.5, ground, soil); strip([EDGE, 3.35, 3.7, 4.2, 5, 6.5, 9, 13, 20, 32, 60], 1.5, ground, soil);
  // ガードレール：波形の板と支柱
  const rail = cel(0xf6f8f6, { side: THREE.DoubleSide, gloss: .25, rim: .3, key: 'rail', shade: [1, 1.02, 1.08], paint: 'float n = vnoise(vec2(vR.z * 1.3, vR.y * 40.)); col = mix(col, vec3(.70, .60, .50), smoothstep(.80, .95, n) * .35); col *= 1. - .35 * step(fract(vR.z / 4.), .006);' });
  { const pr = [[3.62, .44], [3.55, .49], [3.55, .53], [3.62, .575], [3.62, .605], [3.55, .65], [3.55, .69], [3.62, .74]], n = LEN, p = [], r = [], ix = [], m = pr.length;
    for (let i = 0; i <= n; i++) pr.forEach(([u, h], j) => { const s = FROM + i, v = P(s, u, h); p.push(v.x, v.y, v.z); r.push(u, h, s); if (i < n && j < m - 1) { const a = i * m + j; ix.push(a, a + 1, a + m, a + 1, a + m + 1, a + m); } });
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('_rest', new THREE.Float32BufferAttribute(r, 3)); g.setIndex(ix); g.computeVertexNormals(); const o = new THREE.Mesh(g, rail); o.castShadow = o.receiveShadow = true; S.add(o);
    const N = Math.floor(LEN / 2), pg = new THREE.CylinderGeometry(.055, .055, .95, 10), post = new THREE.InstancedMesh(pg, cel(0xe9eeec, { rim: .3, key: 'post' }), N), M = new THREE.Matrix4(); for (let i = 0; i < N; i++) post.setMatrixAt(i, M.setPosition(P(FROM + i * 2, 3.70, .33))); post.castShadow = true; post.frustumCulled = false; S.add(post); }
  // 草：1株7枚の葉。風でゆれる
  const wind = { value: 0 };
  { const p = [], c = [], ix = []; for (let b = 0; b < 7; b++) { const a = b * 2.4, r = .05 * rnd(), h = .22 + .26 * rnd(), l = .10 + .12 * rnd(), w = .011 + .006 * rnd(), x = cos(a), z = sin(a), k = p.length / 3; for (const [t, ww] of [[0, 1], [.5, .85], [1, 0]]) { const o = r + l * t * t; p.push(x * o - z * w * ww, h * t, z * o + x * w * ww, x * o + z * w * ww, h * t, z * o - x * w * ww); c.push(t, t); } ix.push(k, k + 1, k + 2, k + 1, k + 3, k + 2, k + 2, k + 3, k + 4); }
    const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('tip', new THREE.Float32BufferAttribute(c, 1)); g.setIndex(ix); const N = small ? 9000 : 20000, at = new Float32Array(N * 4), co = new Float32Array(N * 3), c0 = new THREE.Color();
    for (let i = 0; i < N; i++) { const s = rnd() * 200 - 30, L = rnd() < .52, d = (rnd() ** 1.7) * 4.2, u = (L ? -1 : 1) * (EDGE + .16 + d), v = P(s, u, ground(s, u) - .02); at.set([v.x, v.y, v.z, (.55 + rnd() * .75) * (d < .25 ? .6 : 1)], i * 4); c0.setHSL(mix(.22, .33, rnd()), mix(.45, .65, rnd()), mix(.34, .50, rnd())); if (rnd() < .06) c0.set(0xd8c46a); co.set([c0.r, c0.g, c0.b], i * 3); }
    g.setAttribute('at', new THREE.InstancedBufferAttribute(at, 4)); g.setAttribute('co', new THREE.InstancedBufferAttribute(co, 3));
    const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { ...THREE.UniformsUtils.clone(THREE.UniformsLib.fog), uWind: wind, uShade: LIGHT.uShade }, fog: true, vertexShader: `attribute vec4 at; attribute vec3 co; attribute float tip; uniform float uWind; varying vec3 vC; varying float vT;
      #include <fog_pars_vertex>
      void main() { vec3 q = position * at.w; float a = at.x * 7.3 + at.z * 3.1; q.xz = mat2(cos(a), sin(a), -sin(a), cos(a)) * q.xz; q.x += tip * tip * (.05 * sin(uWind * 5. + at.x * 1.3 + at.z) + .05); q += at.xyz; vC = co; vT = tip; vec4 mvPosition = viewMatrix * vec4(q, 1.); gl_Position = projectionMatrix * mvPosition;
      #include <fog_vertex>
      }`, fragmentShader: `varying vec3 vC; varying float vT; uniform vec3 uShade;
      #include <fog_pars_fragment>
      void main() { gl_FragColor = vec4(mix(vC * uShade * .95, vC * 1.25, smoothstep(.15, .75, vT)), 1.);
      #include <fog_fragment>
      }` });
    const o = new THREE.Mesh(g, m); o.frustumCulled = false; S.add(o); }
  // 絵の板。いつもカメラの方を向く
  function cards(url, items, { cut = .5, basic = false } = {}) {
    const q = new THREE.PlaneGeometry(1, 1).translate(0, .5, 0), g = new THREE.InstancedBufferGeometry(); g.index = q.index; g.attributes.position = q.attributes.position; g.attributes.uv = q.attributes.uv; const at = [], sz = [], tn = [];
    for (const { p, w, h, flip = 1, t = 1 } of items) { at.push(p.x, p.y, p.z); sz.push(w * flip, h); tn.push(t); }
    g.setAttribute('at', new THREE.InstancedBufferAttribute(new Float32Array(at), 3)); g.setAttribute('sz', new THREE.InstancedBufferAttribute(new Float32Array(sz), 2)); g.setAttribute('tn', new THREE.InstancedBufferAttribute(new Float32Array(tn), 1));
    const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: basic, depthWrite: !basic, fog: !basic, uniforms: { ...THREE.UniformsUtils.clone(THREE.UniformsLib.fog), map: { value: load(url) }, uWind: wind }, vertexShader: `attribute vec3 at; attribute vec2 sz; attribute float tn; varying vec2 vU; varying float vT; uniform float uWind;
      #include <fog_pars_vertex>
      void main() { vU = uv; vT = tn; vec3 c = ${basic ? '(modelMatrix * vec4(at, 1.)).xyz' : 'at'}; vec3 to = cameraPosition - c; vec3 r = normalize(vec3(to.z, 0., -to.x)); vec3 q = c + r * position.x * sz.x + vec3(0., position.y * sz.y, 0.); q.x += position.y * position.y * sin(uWind * 1.7 + at.x) * .012 * sz.y; vec4 mvPosition = viewMatrix * vec4(q, 1.); gl_Position = projectionMatrix * mvPosition;
      #include <fog_vertex>
      }`, fragmentShader: `uniform sampler2D map; varying vec2 vU; varying float vT;
      #include <fog_pars_fragment>
      void main() { vec4 c = texture2D(map, vU); ${basic ? '' : `if (c.a < ${cut}) discard; c.a = 1.;`} gl_FragColor = vec4(c.rgb * vT, c.a);
      #include <fog_fragment>
      }` });
    const o = new THREE.Mesh(g, m); o.frustumCulled = false; return o;
  }
  const T = { a: [], b: [], o: [], u: [], l: [] };
  for (let i = 0; i < 620; i++) {
    const s = FROM + rnd() * (LEN - 5), L = rnd() < .60, near = i < 130, u = L ? -(near ? 6.3 + rnd() * 3 : 9 + rnd() ** 1.4 * 46) : 11 + rnd() ** 1.2 * 45, k = 6.5 + rnd() * 5.5, h = L ? k * 1.15 : k, r = rnd(), y = ground(s, u), p = P(s, u, y - h * .08), t = .82 + rnd() * .26, flip = rnd() < .75 ? -1 : 1;
    (r < .36 ? T.a : r < .66 ? T.b : T.o).push({ p, w: h * (r < .66 ? .8 : .88), h, t, flip });
  }
  for (let i = 0; i < 260; i++) { const s = FROM + rnd() * (LEN - 5), L = rnd() < .72, u = L ? -(4.6 + rnd() * 5) : 4.7 + rnd() * 5, h = .8 + rnd() * 1.3; T.u.push({ p: P(s, u, ground(s, u) - h * .16), w: h * 1.25, h, t: .85 + rnd() * .25, flip: rnd() < .5 ? -1 : 1 }); }
  for (let s = FROM; s < LEN - 70; s += 6.5) if (rnd() < .62) { const h = 2.3 + rnd() * 1.6; T.l.push({ p: P(s, -4.4 + rnd() * 1.6, 3.5 + rnd() * 1.3), w: h * 1.2, h, t: .9 + rnd() * .2, flip: -1 }); }
  S.add(cards(cedar0, T.a), cards(cedar1, T.b), cards(oak, T.o), cards(bush, T.u), cards(leaf, T.l));
  // 空・雲・遠い山。カメラについて動く
  const far = new THREE.Group(); S.add(far);
  const sky = new THREE.Mesh(new THREE.SphereGeometry(1500, 32, 24), new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, vertexShader: 'varying vec3 v; void main() { v = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }', fragmentShader: 'varying vec3 v; void main() { float h = normalize(v).y; vec3 c = mix(vec3(.80, .94, .99), vec3(.38, .74, .96), smoothstep(-.02, .20, h)); c = mix(c, vec3(.08, .42, .84), smoothstep(.16, .62, h)); gl_FragColor = vec4(c, 1.); }' })); sky.renderOrder = -10; far.add(sky);
  const ring = (R, a, y) => V(sin(a) * R, y, -cos(a) * R), c0 = cards(cloud0, [[.25, 620], [-1.2, 520], [2.4, 640], [3.6, 560]].map(([a, h]) => ({ p: ring(1300, a, -30), w: h * 1.25, h })), { basic: true }), c1 = cards(cloud1, [[.95, 700], [-.45, 480], [1.75, 560], [3.0, 600], [4.3, 520]].map(([a, h], i) => ({ p: ring(1250, a, -40), w: h * 1.25, h, flip: i % 2 ? -1 : 1 })), { basic: true }); c0.renderOrder = -9; c1.renderOrder = -8; far.add(c0, c1);
  const mt = load(mount); mt.wrapS = THREE.MirroredRepeatWrapping; mt.repeat.set(6, 1); const ridge = new THREE.Mesh(new THREE.CylinderGeometry(1000, 1000, 500, 72, 1, true), new THREE.MeshBasicMaterial({ map: mt, side: THREE.BackSide, transparent: true, depthWrite: false, fog: false })); ridge.position.y = -120; ridge.renderOrder = -7; far.add(ridge);
  return { sun, wind, follow(cam, at) { far.position.copy(cam.position); sun.target.position.copy(at); sun.position.copy(at).addScaledVector(SUN, 25); } };
}
