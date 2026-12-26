'use strict';
// 芝・木・岩・水・空・影の描き方。絵の素は art.js（tool/golf/pack.py がまとめる。木・岩・空は Poly Haven の CC0 の素材）
const SUN = new T.Vector3(-26, 34, 16), FOG = '#b4c6dc', time = { value: 0 };
const load = (url, o = {}) => { const t = new T.TextureLoader().load(url); return Object.assign(t, { anisotropy: 8 }, o); };
const wrap = { wrapS: T.RepeatWrapping, wrapT: T.RepeatWrapping }, grassTex = load(ART.grass, { ...wrap, colorSpace: T.SRGBColorSpace }), skyTex = load(ART.sky, { wrapS: T.MirroredRepeatWrapping, colorSpace: T.SRGBColorSpace, generateMipmaps: false, minFilter: T.LinearFilter });
const sunDir = { value: SUN.clone().normalize() }, inland = { value: 0 }, peaks = { value: 1 }, hillTone = { value: new T.Color('#8fc4d8') };
const SKY = `uniform sampler2D skyMap; uniform vec3 hill;
  vec3 skyAt(vec3 d) { return texture2D(skyMap, vec2(atan(d.x, -d.z) / 3.141593 + .5, asin(clamp(d.y, 0., 1.)) / 1.047198)).rgb; }`;

/* ---------- 土地の表。高さと、芝・砂・グリーンの別 ---------- */
const land = { box: { value: new T.Vector4() }, tall: { value: null }, kind: { value: null }, paint: { value: null }, shade: { value: null }, shadeM: { value: new T.Matrix4() }, grassMap: { value: grassTex }, mean: { value: new T.Vector3(...ART.grassMean) } };
const LANDS = `uniform vec4 box; uniform sampler2D tall, kind, paint, shade, grassMap; uniform mat4 shadeM; uniform vec3 mean;
  vec2 landUv(vec3 p) { return vec2((p.x - box.x) / box.z, (-p.z - box.y) / box.w); }
  float shadeAt(vec3 p) { vec3 s = (shadeM * vec4(p, 1.)).xyz * .5 + .5; float a = 0.; a += texture2D(shade, s.xy + vec2(.0004, .0002)).a; a += texture2D(shade, s.xy + vec2(-.0004, .0003)).a; a += texture2D(shade, s.xy + vec2(.0002, -.0004)).a; a += texture2D(shade, s.xy + vec2(-.0003, -.0002)).a; return a * .25; }
`;
function readLand(paint, kind) { // 高さは1ヤードごと
  const w = LW + 1, h = LF + 1, d = new Uint16Array(w * h); for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) d[j * w + i] = T.DataUtils.toHalfFloat(height(LAND.x0 + i, LAND.f0 + j));
  for (const k of ['tall', 'kind', 'paint']) land[k].value?.dispose();
  const t = new T.DataTexture(d, w, h, T.RedFormat, T.HalfFloatType); t.minFilter = t.magFilter = T.LinearFilter; t.needsUpdate = true; land.tall.value = t; land.kind.value = Object.assign(new T.CanvasTexture(kind), { anisotropy: 4 }); land.paint.value = Object.assign(new T.CanvasTexture(paint), { anisotropy: 8, colorSpace: T.SRGBColorSpace }); land.box.value.set(LAND.x0, LAND.f0, LW, LF);
}
const addUniforms = (s, ...o) => Object.assign(s.uniforms, ...o);

/* ---------- 地面 ---------- */
const groundMat = lam('#fff'); groundMat.onBeforeCompile = s => {
  addUniforms(s, land); s.vertexShader = 'varying vec3 vP;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvP = position;');
  s.fragmentShader = 'varying vec3 vP;\n' + LANDS + s.fragmentShader.replace('#include <map_fragment>', `
    vec2 q = vP.xz; vec3 a = texture2D(grassMap, q * .5).rgb / mean, b = texture2D(grassMap, vec2(q.y, -q.x) * .17 + .3).rgb / mean, m = texture2D(grassMap, q * .021).rgb / mean, m2 = texture2D(grassMap, q.yx * .006).rgb / mean, c = texture2D(grassMap, q * 1.25 + .5).rgb / mean;
    vec2 uv = landUv(vP), jig = (a.rg - 1.) * .32 / box.zw; vec3 k = texture2D(kind, uv + jig).rgb; diffuseColor.rgb = texture2D(paint, uv + jig).rgb;
    float rough = k.r, sand = k.g, green = k.b, fair = max(0., 1. - rough - sand - green);
    vec3 grassy = mix(vec3(1.), a, rough * .7 + fair * .36) * mix(vec3(1.), b, rough * .5 + fair * .22 + green * .1) * mix(vec3(1.), c, fair * .3 + green * .34);
    float big = clamp((m.g - 1.) * .5 + (m2.g - 1.) * .9, -.3, .3); grassy *= vec3(1. + big * .42, 1. + big * .24, 1. + big * .1);
    vec3 grit = vec3(1. + (c.g - 1.) * .16 + (a.g - 1.) * .07) * (1. + .045 * sin(q.x * 9. + q.y * 5. + (m.g - 1.) * 30.));
    diffuseColor.rgb *= mix(grassy, grit, sand);
    float wet = smoothstep(-.45, .5, vP.y + (a.g - 1.) * .25); diffuseColor.rgb = mix(vec3(.80, .64, .40) * grit * mix(.55, 1., smoothstep(-1.25, -.75, vP.y)), diffuseColor.rgb, wet);
    float steep = smoothstep(.55, 1.05, a.g * .4 + m.g * .6) * smoothstep(.76, .60, normalize(cross(dFdx(vP), dFdy(vP))).y); vec3 crag = mix(vec3(.30, .26, .21), vec3(.50, .45, .38), clamp(a.g * .5 + (sin(vP.y * 5. + (m.g - 1.) * 22. + (b.g - 1.) * 5.) * .5 + .5) * .5, 0., 1.)); diffuseColor.rgb = mix(diffuseColor.rgb, crag * mix(.7, 1.1, b.g * .5), steep * (1. - sand));
    float sh = shadeAt(vP);`)
    .replace('#include <opaque_fragment>', `outgoingLight *= mix(vec3(1.), vec3(.36, .47, .60), sh * .92);
    float graze = pow(1. - max(dot(normalize(vViewPosition), normal), 0.), 5.); outgoingLight += diffuseColor.rgb * graze * .3 * (1. - sh) * (1. - sand);\n#include <opaque_fragment>`);
};

/* ---------- 立っている芝。カメラの前だけに生やす ---------- */
const BLADES = 9000, PATCH = 25, turf = (() => {
  const r = rngOf(17), g = new T.InstancedBufferGeometry(), P = [], ix = [], at = new Float32Array(BLADES * 4);
  for (let k = 0; k < 5; k++) { const a = k * 1.257 + .3, x = cos(a) * .045, z = sin(a) * .045, w = .0085, dx = cos(a + 1.4) * w, dz = sin(a + 1.4) * w, lx = cos(a) * .055, lz = sin(a) * .055, o = P.length / 3, h = .72 + (k % 3) * .16; P.push(x - dx, 0, z - dz, x + dx, 0, z + dz, x + lx * .35 - dx * .7, h * .58, z + lz * .35 - dz * .7, x + lx * .35 + dx * .7, h * .58, z + lz * .35 + dz * .7, x + lx, h, z + lz); ix.push(o, o + 1, o + 2, o + 1, o + 3, o + 2, o + 2, o + 3, o + 4); }
  for (let i = 0; i < BLADES; i++) at.set([r(), r(), r() * 6.3, r()], i * 4);
  g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('at', new T.InstancedBufferAttribute(at, 4)); g.setIndex(ix); g.instanceCount = BLADES;
  const m = new T.ShaderMaterial({ side: T.DoubleSide, uniforms: { ...land, time, mid: { value: new T.Vector2() }, tee: { value: new T.Vector3() }, fogC: { value: new T.Color(FOG) } }, vertexShader: `attribute vec4 at; uniform vec2 mid; uniform vec3 tee; uniform float time; varying vec3 vC; ${LANDS}
    void main() { vec2 q = (fract(at.xy - mid / ${PATCH}.) - .5) * ${PATCH}. + mid; vec2 uv = landUv(vec3(q.x, 0., q.y)); vec3 k = texture2D(kind, uv).rgb; float y = texture2D(tall, (uv * box.zw + .5) / (box.zw + 1.)).r;
      float edge = 1. - smoothstep(.36, .5, length(q - mid) / ${PATCH}.), H = (k.r * .19 + max(0., 1. - k.r - k.g * 1.6 - k.b * 1.6) * .05) * (.6 + at.w * .8) * edge * smoothstep(-.1, .5, y); H *= mix(.3, 1., smoothstep(.2, .75, distance(q, tee.xy))); if (uv.x < 0. || uv.y < 0. || uv.x > 1. || uv.y > 1. || H < .012) { gl_Position = vec4(2., 2., 2., 1.); return; }
      float c = cos(at.z), s = sin(at.z); vec3 p = position; float w = 1. + H * 3.; p.xz = mat2(c, s, -s, c) * p.xz * w; p.xz += p.y * p.y * H * .35 * vec2(sin(time * 1.9 + q.x * .5 + q.y * .3), cos(time * 1.5 + q.y * .5)); vec3 W = vec3(q.x + p.x, y - .015 + p.y * H, q.y + p.z);
      vec3 base = texture2D(paint, uv).rgb; float sh = shadeAt(W); vC = base * mix(.62, 1.42, position.y) * (.82 + at.w * .36) * mix(vec3(1.), vec3(1.12, 1.04, .8), at.w * position.y) * mix(vec3(1.), vec3(.36, .47, .60), sh * .92) * ${'LIT'}; gl_Position = projectionMatrix * viewMatrix * vec4(W, 1.); }`.replace('LIT', '1.0'), fragmentShader: 'varying vec3 vC; void main() { gl_FragColor = vec4(vC, 1.);\n#include <colorspace_fragment>\n}' });
  const o = new T.Mesh(g, m); o.frustumCulled = false; scene.add(o); return o;
})();
const fwdV = new T.Vector3(); function moveTurf(b) { cam.getWorldDirection(fwdV); const l = hypot(fwdV.x, fwdV.z) || 1, u = turf.material.uniforms; u.mid.value.set(cam.position.x + fwdV.x / l * PATCH * .42, cam.position.z + fwdV.z / l * PATCH * .42); u.tee.value.set(b.x, -b.f, 0); turf.visible = cam.position.y - max(SEA, height(cam.position.x, -cam.position.z)) < 9; }

/* ---------- 空と遠くの山 ---------- */
{
  const m = new T.ShaderMaterial({ side: T.BackSide, depthWrite: false, uniforms: { skyMap: { value: skyTex }, hill: hillTone, grassMap: land.grassMap, mean: land.mean, peaks }, vertexShader: 'varying vec3 vD; void main() { vD = position; vec4 p = projectionMatrix * mat4(mat3(viewMatrix)) * vec4(position, 1.); gl_Position = p.xyww; }', fragmentShader: `varying vec3 vD; uniform float peaks; uniform sampler2D grassMap; uniform vec3 mean; ${SKY}
    float n1(float x) { float i = floor(x), f = fract(x); f = f * f * (3. - 2. * f); vec2 h = fract(sin(vec2(i, i + 1.) * 91.17) * 4375.85); return mix(h.x, h.y, f); }
    float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); vec4 h = fract(sin(vec4(i.x, i.x + 1., i.x, i.x + 1.) * 27.17 + vec4(i.y, i.y, i.y + 1., i.y + 1.) * 91.7) * 4375.85); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
    void main() { vec3 d = normalize(vD), c = skyAt(d); float a = atan(d.x, -d.z), e = d.y; vec3 hz = vec3(.42, .54, .74);
      for (int l = 0; l < 3; l++) { float L = float(l), s = 3.1 + L * 2.3, x = a * s + L * 17.; float r = .088 - L * .026 + (n1(x) - .5) * (.085 - L * .02) + (n1(x * 2.7) - .5) * .045 + (n1(x * 7.3) - .5) * .007 + (n1(x * 31.) - .5) * .0012 * (1. + L); r *= peaks;
        float g = n2(vec2(x * 5., e * 60.)) * .6 + n2(vec2(x * 15., e * 170.)) * .4, t = .8 + .4 * n2(vec2(x * 70., e * 620.)); vec3 tone = mix(pow(hill, vec3(1.3)) * (.36 + .5 * g) * t, hz, .62 - L * .17 + smoothstep(r, -.02, e) * .28); c = mix(tone, c, smoothstep(-.0009, .0009, e - r)); }
      gl_FragColor = vec4(c, 1.);\n#include <colorspace_fragment>\n}` });
  const o = new T.Mesh(new T.SphereGeometry(100, 40, 24), m); o.frustumCulled = false; o.renderOrder = -1; scene.add(o);
}

/* ---------- 水 ---------- */
const waveTex = (() => { // 波の傾き。端と端がつながる
  const N = 256, d = new Uint8Array(N * N * 4), r = rngOf(6), W = Array.from({ length: 26 }, () => { const a = r() * 6.28, k = 2 + r() * 15; return [round(cos(a) * k), round(sin(a) * k), r() * 6.28, 1 / (1 + k * .35)]; });
  for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { let x = 0, y = 0; for (const [a, b, p, w] of W) { const c = cos((a * i + b * j) / N * 2 * PI + p) * w; x += c * a; y += c * b; } d.set([128 + x * 5, 128 + y * 5, 0, 255], (j * N + i) * 4); }
  const t = new T.DataTexture(d, N, N); return Object.assign(t, wrap, { minFilter: T.LinearMipmapLinearFilter, magFilter: T.LinearFilter, generateMipmaps: true, anisotropy: 8, needsUpdate: true });
})();
{
  const m = new T.ShaderMaterial({ uniforms: { ...land, time, inland, skyMap: { value: skyTex }, hill: hillTone, waves: { value: waveTex }, sunDir }, vertexShader: 'varying vec3 vW; void main() { vec4 w = modelMatrix * vec4(position, 1.); vW = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }', fragmentShader: `varying vec3 vW; uniform sampler2D waves; uniform float inland; uniform float time; uniform vec3 sunDir; ${LANDS} ${SKY}
    void main() { vec2 q = vW.xz, uv = landUv(vW); float D = distance(cameraPosition, vW), in1 = step(0., uv.x) * step(uv.x, 1.) * step(0., uv.y) * step(uv.y, 1.), deep = mix(3.4, ${(-SEA).toFixed(2)} * -1. - texture2D(tall, (uv * box.zw + .5) / (box.zw + 1.)).r, in1);
      vec2 n = (texture2D(waves, q * .052 + time * vec2(.012, .019)).rg + texture2D(waves, q.yx * .021 - time * vec2(.009, .006)).rg - 1.004) * 1.25 / (1. + D * .014); vec3 N = normalize(vec3(n.x * .34, 1., n.y * .34)), V = normalize(cameraPosition - vW), R = reflect(-V, N); R.y = abs(R.y) + .02;
      float F = .03 + .82 * pow(1. - max(dot(V, N), 0.), 4.); vec3 body = mix(vec3(.10, .52, .56), vec3(.012, .15, .30), smoothstep(.1, 3.2, deep)); body = mix(vec3(.55, .55, .36), body, smoothstep(0., .55, deep));
      float sh = in1 * shadeAt(vW); vec3 c = mix(body * mix(1., .6, sh), skyAt(normalize(R)) * mix(vec3(1.), vec3(.30, .42, .34), sh * .8), F); c += vec3(1., .95, .82) * pow(max(dot(R, sunDir), 0.), 220.) * 1.4 * (1. - sh);
      float f = deep + n.x * .25 + sin(time * 1.1 + q.x * .2 + q.y * .16) * .05; c = mix(c, vec3(.93, .97, .97), in1 * (smoothstep(.16, .05, f) * .75 + smoothstep(.05, .0, abs(f - .34)) * .35) * step(-.2, deep));
      c = mix(c, vec3(.42, .54, .74), smoothstep(260., 1500., D) * .7); c = mix(c, mix(pow(hill, vec3(1.3)) * .6, vec3(.42, .54, .74), .22 + smoothstep(200., 1500., D) * .2), inland * (1. - in1)); gl_FragColor = vec4(c, 1.);\n#include <colorspace_fragment>\n}` });
  const o = new T.Mesh(new T.PlaneGeometry(4200, 4200), m); o.rotation.x = -PI / 2; o.position.set(0, SEA, -200); scene.add(o);
}

/* ---------- 木・茂み・花。まわり8方向から焼いた絵を、いつもこちらへ向ける。影を焼くときは太陽のほうを向く ---------- */
const plantMat = new T.ShaderMaterial({ alphaToCoverage: true, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.ZeroFactor, blendSrcAlpha: T.OneFactor, blendDstAlpha: T.OneFactor, uniforms: { ...land, time, trees: { value: load(ART.trees, { colorSpace: T.SRGBColorSpace }) }, fogC: { value: new T.Color(FOG) }, solid: { value: 0 } }, vertexShader: `attribute vec4 at; attribute vec4 cell; attribute vec4 more; attribute vec3 tone; uniform float time; varying vec4 vUv2; varying float vK, vD, vY, vTone, vTop; varying vec3 vTint, vW;
    void main() { vec2 d = cameraPosition.xz - at.xz; float l = length(d); d /= l; vec2 side = vec2(-d.y, d.x); float n = more.y, a = fract(atan(-d.y, d.x) / 6.283185 + 1.) * n, i = floor(a); vK = n > 1. ? smoothstep(.38, .62, a - i) : 0.;
      vec2 uv = vec2(position.x + .5, 1. - position.y) * cell.zw + cell.xy; uv.y = 1. - uv.y; vUv2 = vec4(uv + vec2(i * cell.z, 0.), uv + vec2(mod(i + 1., n) * cell.z, 0.)); if (n < 2.) vUv2 = uv.xyxy;
      float h = at.w, w = h * more.x, y = position.y; vec3 p = vec3(at.x, at.y + y * h - h * .018, at.z); p.xz -= side * position.x * w; p.xz += y * y * h * .011 * vec2(sin(time * 1.25 + at.x * .3), cos(time * 1.05 + at.z * .3)); vW = p; vY = y; vTone = more.z; vTint = tone; vec4 q = viewMatrix * vec4(p, 1.); vD = -q.z; vTop = more.w; gl_Position = projectionMatrix * q; }`,
  fragmentShader: `uniform sampler2D trees; uniform vec3 fogC; uniform float solid; varying vec4 vUv2; varying float vK, vD, vY, vTone, vTop; varying vec3 vTint, vW; ${LANDS}
    void main() { vec4 c = mix(texture2D(trees, vUv2.xy), texture2D(trees, vUv2.zw), vK); vec2 e = max(abs(dFdx(vUv2.xy)), abs(dFdy(vUv2.xy))) * vec2(4096., 2816.); float a = c.a * (1. + .3 * max(0., log2(max(e.x, e.y))));
      if (vY > vTop) discard; if (solid > .5) { if (a < .4) discard; gl_FragColor = vec4(1.); return; } a = clamp((a - .42) / max(fwidth(a), .02) + .5, 0., 1.); if (a < .04) discard;
      float leaf = smoothstep(.0, .05, c.g - max(c.r * .96, c.b)), l = dot(c.rgb, vec3(.3, .59, .11)); vec3 k = mix(c.rgb, l * vTint * 2.1, leaf * vTone); k *= .82 + .34 * smoothstep(.0, .8, vY); k = mix(k, fogC, smoothstep(190., 1250., vD) * .9); gl_FragColor = vec4(k, a);\n#include <colorspace_fragment>\n}` });
const quad = new T.PlaneGeometry(1, 1).translate(0, .5, 0);
let plants = []; const plant1 = (kind, x, y, f, high, tone = '#fff', amount = 0) => plants.push([kind, x, y, f, high, tone, amount]); // high は木のてっぺんまで
function growPlants() {
  const n = plants.length, g = new T.InstancedBufferGeometry(), at = new Float32Array(n * 4), cell = new Float32Array(n * 4), more = new Float32Array(n * 4), tone = new Float32Array(n * 3), c = new T.Color(); if (!n) return;
  plants.forEach(([k, x, y, f, high, t, amount], i) => { const [u, v, w, h, over, views] = ART.cells[k]; at.set([x, y, -f, high * over], i * 4); cell.set([u, v, w, h], i * 4); more.set([w * 4096 / (h * 2816), views, amount, 1 / over + .03], i * 4); c.set(t); tone.set([c.r, c.g, c.b], i * 3); });
  g.index = quad.index; g.setAttribute('position', quad.attributes.position); for (const [k, a, z] of [['at', at, 4], ['cell', cell, 4], ['more', more, 4], ['tone', tone, 3]]) g.setAttribute(k, new T.InstancedBufferAttribute(a, z)); g.instanceCount = n;
  const m = new T.Mesh(g, plantMat); m.frustumCulled = false; m.userData.keep = m.castTree = true; hole.add(m); plants = [];
}
/* ---------- 岩 ---------- */
const bytes = (b, K) => new K(Uint8Array.from(atob(b), c => c.charCodeAt(0)).buffer), rockGeo = {}, rockMat = {}, rocks = { stone: [], crag: [] };
for (const [k, r] of Object.entries(ART.rocks)) { const g = rockGeo[k] = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(Float32Array.from(bytes(r.p, Int16Array), a => a / 1000), 3)); g.setAttribute('normal', new T.BufferAttribute(Float32Array.from(bytes(r.n, Int8Array), a => a / 127), 3)); g.setAttribute('uv', new T.BufferAttribute(bytes(r.u, Uint16Array), 2, true)); g.setIndex(new T.BufferAttribute(bytes(r.i, Uint16Array), 1)); rockMat[k] = lam(k === 'crag' ? '#d9d2cc' : '#ffffff', { map: load(ART[k], { ...wrap, colorSpace: T.SRGBColorSpace }) }); }
const rock = (k, x, f, size, turn, sink = .25) => rocks[k].push([x, f, size, turn, sink]);
function setRocks() { for (const k in rocks) { const l = rocks[k]; if (!l.length) continue; const m = new T.InstancedMesh(rockGeo[k], rockMat[k], l.length), o = new T.Object3D(); l.forEach(([x, f, s, a, sink], i) => { o.position.set(x, height(x, f) - sink * s, -f); o.rotation.set(0, a, 0); o.scale.setScalar(s); o.updateMatrix(); m.setMatrixAt(i, o.matrix); }); m.computeBoundingSphere(); m.userData.shared = true; hole.add(m); rocks[k] = []; } }

// 木と家の影を、太陽から見た絵に1度だけ焼く。地面・芝・水がそれを読む
const shadeRT = new T.WebGLRenderTarget(2048, 2048, { generateMipmaps: true, minFilter: T.LinearMipmapLinearFilter }), shadeCam = new T.OrthographicCamera(); land.shade.value = shadeRT.texture;
function bakeShade() {
  const mx = (LAND.x0 + LAND.x1) / 2, mf = -(LAND.f0 + LAND.f1) / 2; shadeCam.position.set(mx, 0, mf).addScaledVector(sunDir.value, 600); shadeCam.up.set(0, 0, -1); shadeCam.lookAt(mx, 0, mf); shadeCam.updateMatrixWorld(); const inv = shadeCam.matrixWorld.clone().invert(), p = new T.Vector3(); let a = 1e9, b = -1e9, c = 1e9, d = -1e9;
  for (const x of [LAND.x0, LAND.x1]) for (const f of [LAND.f0, LAND.f1]) for (const y of [-6, 40]) { p.set(x, y, -f).applyMatrix4(inv); a = min(a, p.x); b = max(b, p.x); c = min(c, p.y); d = max(d, p.y); }
  Object.assign(shadeCam, { left: a, right: b, bottom: c, top: d, near: 1, far: 1400 }); shadeCam.updateProjectionMatrix(); land.shadeM.value.multiplyMatrices(shadeCam.projectionMatrix, inv);
  const vis = scene.children.map(o => o.visible), gv = hole.children.map(o => o.visible); scene.children.forEach(o => o.visible = o === hole || !!o.isLight); hole.children.forEach(o => o.visible = o.castTree || !!o.userData.shared); const fog = scene.fog; plantMat.uniforms.solid.value = 1; gl.setRenderTarget(shadeRT); gl.setClearColor(0, 0); gl.clear(); gl.render(scene, shadeCam); gl.setRenderTarget(null); plantMat.uniforms.solid.value = 0; scene.fog = fog; scene.children.forEach((o, i) => o.visible = vis[i]); hole.children.forEach((o, i) => o.visible = gv[i]);
}
