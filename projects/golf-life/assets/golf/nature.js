'use strict';
// 芝・木・岩・水・空・影の描き方。絵の素は art.js（tool/golf/pack.py がまとめる。木・岩・空は Poly Haven の CC0 の素材）
const SUN = new T.Vector3(-26, 34, 16), FOG = '#b4c6dc', time = { value: 0 };
const pics = [], load = (url, o = {}) => { let t; pics.push(new Promise(ok => { t = new T.TextureLoader().load(url, ok, undefined, ok); })); return Object.assign(t, { anisotropy: 8 }, o); };
const wrap = { wrapS: T.RepeatWrapping, wrapT: T.RepeatWrapping }, grassTex = load(ART.grass, { ...wrap, colorSpace: T.SRGBColorSpace }), skyTex = load(ART.sky, { wrapS: T.MirroredRepeatWrapping, colorSpace: T.SRGBColorSpace, generateMipmaps: false, minFilter: T.LinearFilter });
const sunDir = { value: SUN.clone().normalize() }, inland = { value: 0 }, peaks = { value: 1 }, hillTone = { value: new T.Color('#8fc4d8') };
// 空もようごとの光。sky2 は空の低い所の色、cloud は地面を流れる雲の影の濃さ、look・low・high・ray は仕上げ（post.js。にじみ・濃淡・あざやかさ・四隅の暗さ、暗い所と明るい所の色、光の筋）。haze は遠くの色、grade は焼いた絵にかける光、skyC と grey は空、glow は太陽のまわり、dim は影の濃さ、blow は揺れ
const mood = { haze: { value: new T.Vector3() }, grade: { value: new T.Vector3() }, skyC: { value: new T.Vector3() }, glow: { value: new T.Vector3() }, grey: { value: 0 }, dim: { value: .92 }, blow: { value: 1 }, sky2: { value: new T.Vector3() }, roll: { value: 0 }, cloud: { value: new T.Vector4() }, fogC: { value: new T.Color(FOG) }, fogR: { value: new T.Vector2(190, 1250) } };
const noon = { sun: [-26, 34, 16], sunC: '#fff1dc', sunI: 2.9, domeC: '#bcd4f6', domeI: 1.25, fog: FOG, far: [190, 1250], haze: [.42, .54, .74], grade: [1, 1, 1], sky: [1, 1, 1], glow: [0, 0, 0], grey: 0, dim: .92, blow: 1, sky2: [1.03, 1.02, 1], cloud: .62, look: [.34, .3, 1.08, .22], low: [.95, .99, 1.04], high: [1.03, 1.01, .98], ray: 0 };
const MOODS = {
  noon,
  dawn: { ...noon, sun: [30, 17, -31], sunC: '#ffdcb8', sunI: 2.9, domeC: '#c9c8ee', domeI: 1.45, fog: '#ead6d0', far: [45, 430], haze: [.80, .66, .62], grade: [1.03, .9, .86], sky: [.92, .9, 1.06], sky2: [1.32, .96, .84], glow: [.95, .58, .32], grey: .22, cloud: .35, look: [.42, .3, 1.14, .13], low: [1, .96, 1.05], high: [1.05, 1, .95], ray: .5 },
  dusk: { ...noon, sun: [-20, 14, -36], sunC: '#ffc894', sunI: 3.5, domeC: '#aeb2dc', domeI: 1.55, fog: '#e0ab8a', far: [150, 1100], haze: [.72, .40, .27], grade: [1, .75, .57], sky: [.72, .60, .86], sky2: [1.16, .68, .38], glow: [1.05, .46, .13], grey: .06, cloud: .3, look: [.36, .4, 1.16, .16], low: [.95, .95, 1.08], high: [1.05, 1, .92], ray: .2 },
  rain: { ...noon, sun: [-14, 42, 10], sunC: '#dfe6ee', sunI: .8, domeC: '#b4bfcc', domeI: 1.9, fog: '#98a3ad', far: [45, 560], haze: [.31, .36, .41], grade: [.64, .69, .74], sky: [.5, .55, .62], sky2: [.66, .71, .74], grey: .9, dim: .2, blow: 1.5, cloud: 0, look: [.3, .4, 1.06, .3], low: [.92, .99, 1.07], high: [1, 1.01, 1.03] },
  snow: { ...noon, sun: [-26, 26, 14], sunC: '#f4f3ff', sunI: 2.3, domeC: '#c9d8f0', domeI: 1.5, fog: '#d5dfea', far: [90, 800], haze: [.66, .76, .88], grade: [.94, .99, 1.07], sky: [.92, .98, 1.1], sky2: [1.05, 1.04, 1.06], grey: .3, dim: .7, blow: .7, cloud: .35, look: [.26, .34, 1.08, .18], low: [.93, .98, 1.08], high: [1.02, 1.01, 1] },
  wind: { ...noon, fog: '#b7c7d4', sky: [.86, .93, 1.02], sky2: [1.04, 1.02, 1], grey: .3, blow: 2.6, cloud: .8 },
};
function moveSky(t) { const k = mood.blow.value; mood.roll.value = .28 * sin(max(0, HOLES.indexOf(HOLE)) * 2.4) + t * .00012 * k; mood.cloud.value.x = t * 2.6 * k; mood.cloud.value.y = t * 1.1 * k; } // 雲が流れる。ホールごとに、ちがう雲。空の絵の折り返しは、正面に来ないようにする
function setMood(k) {
  const m = MOODS[k]; SUN.set(...m.sun); sunDir.value.copy(SUN).normalize(); sun.color.set(m.sunC); sun.intensity = m.sunI; dome.color.set(m.domeC); dome.intensity = m.domeI; scene.fog.color.set(m.fog); [scene.fog.near, scene.fog.far] = m.far;
  mood.fogC.value.set(m.fog); mood.fogR.value.set(...m.far); mood.haze.value.set(...m.haze); mood.grade.value.set(...m.grade); mood.skyC.value.set(...m.sky); mood.glow.value.set(...m.glow); mood.sky2.value.set(...m.sky2); mood.cloud.value.z = m.cloud; post.mood(m); for (const n of ['grey', 'dim', 'blow']) mood[n].value = m[n]; rain.visible = k === 'rain';
}
const SKY = `uniform sampler2D skyMap; uniform vec3 hill, haze, skyC, sky2, glow, sunDir, fogC; uniform float grey, roll; uniform vec2 fogR;
  vec3 skyAt(vec3 d) { vec3 c = texture2D(skyMap, vec2(atan(d.x, -d.z) / 3.141593 + .5 + roll, asin(clamp(d.y, 0., 1.)) / 1.047198)).rgb; float s = max(dot(normalize(d), sunDir), 0.); c = mix(c, vec3(.45 + .35 * dot(c, vec3(.3, .59, .11))), grey) * mix(sky2, skyC, smoothstep(.02, .55, d.y)); return c + glow * (pow(s, 5.) * .3 + pow(s, 60.) * .8 + smoothstep(.9988, .9994, s) * 2.); }`;

/* ---------- 土地の表。高さと、芝・砂・グリーンの別 ---------- */
const land = { box: { value: new T.Vector4() }, tall: { value: null }, kind: { value: null }, paint: { value: null }, shade: { value: null }, shadeM: { value: new T.Matrix4() }, grassMap: { value: grassTex }, mean: { value: new T.Vector3(...ART.grassMean) }, snow: { value: 0 } };
const LANDS = `uniform vec4 cloud; float cloudAt(vec3 p) { vec2 q = p.xz + cloud.xy; float n = sin(q.x * .031 + sin(q.y * .019) * 1.7) + sin(q.y * .037 + sin(q.x * .023) * 1.9) + .5 * sin(q.x * .083 + q.y * .061); return cloud.z * smoothstep(.35, 1.25, n) * smoothstep(12., 60., distance(p, cameraPosition)); }
  uniform float dim, blow, snow; uniform vec3 grade; uniform vec4 box; uniform sampler2D tall, kind, paint, shade, grassMap; uniform mat4 shadeM; uniform vec3 mean;
  vec2 landUv(vec3 p) { return vec2((p.x - box.x) / box.z, (-p.z - box.y) / box.w); }
  float shadeAt(vec3 p) { vec3 s = (shadeM * vec4(p, 1.)).xyz * .5 + .5; float a = 0.; a += texture2D(shade, s.xy + vec2(.0004, .0002)).a; a += texture2D(shade, s.xy + vec2(-.0004, .0003)).a; a += texture2D(shade, s.xy + vec2(.0002, -.0004)).a; a += texture2D(shade, s.xy + vec2(-.0003, -.0002)).a; return max(a * .25, cloudAt(p)); }
`;
function readLand(paint, kind) { // 高さは1ヤードごと
  const w = LW + 1, h = LF + 1, d = new Uint16Array(w * h); for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) d[j * w + i] = T.DataUtils.toHalfFloat(height(LAND.x0 + i, LAND.f0 + j));
  for (const k of ['tall', 'kind', 'paint']) land[k].value?.dispose();
  const t = new T.DataTexture(d, w, h, T.RedFormat, T.HalfFloatType); t.minFilter = t.magFilter = T.LinearFilter; t.needsUpdate = true; land.tall.value = t; land.kind.value = Object.assign(new T.CanvasTexture(kind), { anisotropy: 4 }); land.paint.value = Object.assign(new T.CanvasTexture(paint), { anisotropy: 8, colorSpace: T.SRGBColorSpace }); land.box.value.set(LAND.x0, LAND.f0, LW, LF);
}
const addUniforms = (s, ...o) => Object.assign(s.uniforms, ...o);

/* ---------- 地面 ---------- */
const cupAt = { value: new T.Vector2(1e6, 0) }; // 穴の場所。ここだけ地面を抜く
// 岩肌の写真を、つなぎ目が見えないように、半分ずらした2枚で並べる
const CRAG = `uniform sampler2D cragMap; vec3 cragAt(vec2 u, vec2 dx, vec2 dy) { vec2 e = abs(fract(u) - .5) * 2.; float w = smoothstep(.98, .7, max(e.x, e.y)); return mix(textureGrad(cragMap, u + .5, dx, dy).rgb, textureGrad(cragMap, u, dx, dy).rgb, w) * vec3(2.1, 2.1, 2.05); }`;
const cliffMat = lam('#fff', { vertexColors: true, side: T.DoubleSide }); cliffMat.onBeforeCompile = s => { s.uniforms.cragMap = { value: rockMat.crag.map }; s.vertexShader = 'varying vec3 vP;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvP = position;'); s.fragmentShader = 'varying vec3 vP;\n' + CRAG + '\n' + s.fragmentShader.replace('#include <map_fragment>', 'vec2 X = dFdx(vP.xy), Y = dFdy(vP.xy); diffuseColor.rgb *= cragAt(vP.xy * .055, X * .055, Y * .055) * .6 + cragAt(vP.yx * .16 + .2, X.yx * .16, Y.yx * .16) * .4;'); }; // 滝の岩の壁
const groundMat = lam('#fff'); groundMat.onBeforeCompile = s => {
  addUniforms(s, land, mood, { cupAt, sunDir, inland, cragMap: { value: rockMat.crag.map } }); s.vertexShader = 'varying vec3 vP, vN; attribute float soft; varying float vSoft;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvP = position; vN = normal; vSoft = soft;'); // soft は砂の皿だけ 1。壁を岩にしない
  s.fragmentShader = `varying vec3 vP, vN; varying float vSoft; uniform vec2 cupAt; uniform vec3 sunDir; uniform float inland;\n${CRAG}\n` + LANDS + s.fragmentShader.replace('#include <map_fragment>', `
    vec2 q = vP.xz; if (distance(q, cupAt) < ${CUP.toFixed(3)}) discard;
    vec3 a = texture2D(grassMap, q * .5).rgb / mean, b = texture2D(grassMap, vec2(q.y, -q.x) * .17 + .3).rgb / mean, m = texture2D(grassMap, q * .021).rgb / mean, m2 = texture2D(grassMap, q.yx * .006).rgb / mean, c = texture2D(grassMap, q * 1.25 + .5).rgb / mean, fine = texture2D(grassMap, vec2(q.x * .8 - q.y * .6, q.x * .6 + q.y * .8) * 2.6).rgb / mean;
    float up = texture2D(grassMap, vec2(q.x * .8 - q.y * .6, q.x * .6 + q.y * .8) * 2.6 + vec2(.004, .006)).g / mean.g, crisp = 1. - smoothstep(.004, .03, fwidth(q.x) + fwidth(q.y));
    vec2 uv = landUv(vP), jig = (c.rg - 1.) * .2 / box.zw; vec3 k = texture2D(kind, uv + jig).rgb; diffuseColor.rgb = texture2D(paint, uv + jig).rgb;
    float rough = k.r, sand = smoothstep(.3, .7, k.g), green = smoothstep(.25, .75, k.b), fair = max(0., 1. - rough - sand - green);
    vec3 grassy = mix(vec3(1.), a, rough * .7 + fair * .1) * mix(vec3(1.), b, rough * .5 + fair * .24) * mix(vec3(1.), c, rough * .15 + fair * .34 + green * .08) * mix(vec3(1.), fine, fair * .62 + green * .4);
    grassy *= 1. + clamp((fine.g - up) * 2.6, -.4, .5) * crisp * (1. - rough * .4) * (1. - green * .6); // 日の当たる側だけ明るくして、葉を立たせる
    float big = clamp((m.g - 1.) * .5 + (m2.g - 1.) * .9, -.3, .3) * (1. - green * .8 - fair * .45); grassy *= vec3(1. + big * .42, 1. + big * .24, 1. + big * .1);
    { float w = snow * rough, sp = fract(sin(dot(floor(q * 38.), vec2(12.99, 78.23))) * 43758.5); grassy = mix(grassy, vec3(1. + (m.g - 1.) * .1 + (b.g - 1.) * .07 + (a.g - 1.) * .05) + step(.994, sp) * .5 * (1. - smoothstep(.01, .05, fwidth(q.x) + fwidth(q.y))), w); } // 雪は、なめらかに積もって、ところどころ光る
    { vec2 S = normalize(sunDir.xz + vec2(-sunDir.z, sunDir.x) * .5); vec2 n = normalize(vN).xz; grassy *= 1. + clamp(dot(n, S) * 3.6 - max(0., length(n) - .05) * .8, -.44, .36) * (green + fair * .3); } // グリーンの起伏は、本物の日の当たり方だと見分けられない。日に向いた面と、かげる面の差を強める
    float ru = q.x * 15. + q.y * 8. + sin(q.y * .55 + q.x * .2) * 3.2 + sin(q.x * .8 - q.y * .3) * 1.4, rk = 1. - smoothstep(.5, 2.2, fwidth(ru)), sp = fract(sin(dot(floor(q * 90.), vec2(12.99, 78.23))) * 43758.5), near = 1. - smoothstep(.25, .9, fwidth(q.x) * 90. + fwidth(q.y) * 30.); // くま手の筋と、砂つぶ
    vec3 grit = vec3(1. + (fine.g - 1.) * .1 + (a.g - 1.) * .05 + (b.g - 1.) * .05) * (1. + rk * (.075 * sin(ru) + .035 * sin(ru * 2. + .6)) * (.7 + .3 * a.g)) * (1. + near * (sp - .5) * .2);
    diffuseColor.rgb *= mix(grassy, grit, sand);
    float wet = max(vSoft, smoothstep(-.3, -.04, vP.y + (a.g - 1.) * .1)); diffuseColor.rgb = mix(vec3(.80, .64, .40) * grit * mix(.55, 1., smoothstep(-1.25, -.75, vP.y)), diffuseColor.rgb, wet);
    vec3 vn = normalize(vN), sd = abs(vn) / (abs(vn.x) + abs(vn.z) + .001); float hem = min(min(uv.x, 1. - uv.x) * box.z, (1. - uv.y) * box.w), steep = smoothstep(.79, .64, vn.y + (a.g - 1.) * .05 + (m.g - 1.) * .08) * (1. - inland * smoothstep(70., 45., hem) * smoothstep(1., 3., vP.y)); // 岩肌は、水ぎわと谷だけ。土地のへりの丘は、草のまま
    steep *= (1. - sand) * (1. - vSoft) * (1. - snow * .6); vec3 X = dFdx(vP) * .11, Y = dFdy(vP) * .11; if (steep > .004) { vec3 crag = mix(cragAt(vP.xy * .11, X.xy, Y.xy), cragAt(vP.zy * .11 + .37, X.zy, Y.zy), smoothstep(.42, .58, sd.x + (m.g - 1.) * .3)); crag = mix(crag, cragAt(q * .11, X.xz, Y.xz), smoothstep(.55, .68, vn.y)); diffuseColor.rgb = mix(diffuseColor.rgb, crag, steep); } // 雪山の岩は、雪をかぶる
    float sh = shadeAt(vP);`)
    .replace('#include <opaque_fragment>', `outgoingLight *= mix(vec3(1.), vec3(.36, .47, .60), sh * dim); outgoingLight = mix(outgoingLight, vec3(dot(outgoingLight, vec3(.4, .5, .1))) * vec3(1.42, 1.2, .8), sand * min(1., (1. - grade.b) * 1.7) * step(grade.b, grade.r * .9)); // 夕日の砂が、粘土の色にならないように
    float graze = pow(max(0., 1. - max(dot(normalize(vViewPosition), normal), 0.)), 5.); outgoingLight += diffuseColor.rgb * graze * .3 * (1. - sh) * (1. - sand); { vec3 E = normalize(cameraPosition - vP); float shine = pow(max(dot(normalize(E * vec3(-1., 1., -1.) + vec3(0., .25, 0.)), sunDir), 0.), 6.); outgoingLight += diffuseColor.rgb * shine * .22 * (1. - sh) * (fair + green); }\n#include <opaque_fragment>`);
};

/* ---------- 立っている芝。カメラの前だけに生やす ---------- */
const BLADES = 12000, PATCH = 25, turf = (() => {
  const r = rngOf(17), g = new T.InstancedBufferGeometry(), P = [], ix = [], at = new Float32Array(BLADES * 4);
  for (let k = 0; k < 5; k++) { const a = k * 1.257 + .3, x = cos(a) * .045, z = sin(a) * .045, w = .0085, dx = cos(a + 1.4) * w, dz = sin(a + 1.4) * w, lx = cos(a) * .055, lz = sin(a) * .055, o = P.length / 3, h = .72 + (k % 3) * .16; P.push(x - dx, 0, z - dz, x + dx, 0, z + dz, x + lx * .35 - dx * .7, h * .58, z + lz * .35 - dz * .7, x + lx * .35 + dx * .7, h * .58, z + lz * .35 + dz * .7, x + lx, h, z + lz); ix.push(o, o + 1, o + 2, o + 1, o + 3, o + 2, o + 2, o + 3, o + 4); }
  for (let i = 0; i < BLADES; i++) at.set([r(), r(), r() * 6.3, r()], i * 4);
  g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('at', new T.InstancedBufferAttribute(at, 4)); g.setIndex(ix); g.instanceCount = BLADES;
  const m = new T.ShaderMaterial({ side: T.DoubleSide, uniforms: { ...land, ...mood, time, mid: { value: new T.Vector2() }, tee: { value: new T.Vector3() } }, vertexShader: `attribute vec4 at; uniform vec2 mid; uniform vec3 tee; uniform float time; varying vec3 vC; ${LANDS}
    void main() { vec2 q = (fract(at.xy - mid / ${PATCH}.) - .5) * ${PATCH}. + mid; vec2 uv = landUv(vec3(q.x, 0., q.y)); vec3 k = texture2D(kind, uv).rgb; float y = texture2D(tall, (uv * box.zw + .5) / (box.zw + 1.)).r;
      float edge = 1. - smoothstep(.36, .5, length(q - mid) / ${PATCH}.), H = (pow(k.r, 1.2) * .4 * (.8 + .3 * sin(q.x * .42 + 2. * sin(-q.y * .23)) * sin(-q.y * .37 + q.x * .11)) + max(0., 1. - k.r - k.g * 1.6 - k.b * 1.6) * .05) * (.6 + at.w * .8) * edge * smoothstep(-.1, .5, y); { vec2 g = vec2(texture2D(tall, (uv * box.zw + vec2(1.5, .5)) / (box.zw + 1.)).r, texture2D(tall, (uv * box.zw + vec2(.5, 1.5)) / (box.zw + 1.)).r) - y; H *= 1. - .9 * smoothstep(.4, .75, length(g)); } // 岩の斜面には生やさない
      H *= 1. - snow * step(.16, at.w) * k.r; H *= mix(.22 + .16 * tee.z, 1., smoothstep(.16, .75, distance(q - normalize(cameraPosition.xz - tee.xy) * .16, tee.xy))); // 球のまわり、とくに手前は、球が見えるだけ低く
      if (uv.x < 0. || uv.y < 0. || uv.x > 1. || uv.y > 1. || H < .012) { gl_Position = vec4(2., 2., 2., 1.); return; }
      float c = cos(at.z), s = sin(at.z); vec3 p = position; float w = 1. + H * 5.; p.xz = mat2(c, s, -s, c) * p.xz * w; p.xz += p.y * p.y * H * .35 * blow * vec2(sin(time * 1.9 + q.x * .5 + q.y * .3), cos(time * 1.5 + q.y * .5)); vec3 W = vec3(q.x + p.x, y - .015 + p.y * H, q.y + p.z);
      vec3 base = texture2D(paint, uv).rgb; float sh = shadeAt(W); float hi = smoothstep(.05, .24, H); vC = base * mix(mix(.62, .4, hi), mix(1.42, 1.85, hi), position.y) * (.82 + at.w * .36) * mix(vec3(1.), vec3(1.12, 1.04, .8), at.w * position.y) * mix(vec3(1.), vec3(.36, .47, .60), sh * dim) * grade; gl_Position = projectionMatrix * viewMatrix * vec4(W, 1.); }`, fragmentShader: 'varying vec3 vC; void main() { gl_FragColor = vec4(vC, 1.);\n#include <colorspace_fragment>\n}' });
  const o = new T.Mesh(g, m); o.frustumCulled = false; scene.add(o); return o;
})();
const fwdV = new T.Vector3(); function moveTurf(b) { cam.getWorldDirection(fwdV); const l = hypot(fwdV.x, fwdV.z) || 1, u = turf.material.uniforms; u.mid.value.set(cam.position.x + fwdV.x / l * PATCH * .42, cam.position.z + fwdV.z / l * PATCH * .42); u.tee.value.set(b.x, -b.f, ball.dip ?? 0); turf.visible = cam.position.y - max(SEA, height(cam.position.x, -cam.position.z)) < 9; }

/* ---------- 空と遠くの山 ---------- */
{
  const m = new T.ShaderMaterial({ side: T.BackSide, depthWrite: false, uniforms: { ...mood, sunDir, skyMap: { value: skyTex }, hill: hillTone, grassMap: land.grassMap, mean: land.mean, peaks, inland }, vertexShader: 'varying vec3 vD; void main() { vD = position; vec4 p = projectionMatrix * mat4(mat3(viewMatrix)) * vec4(position, 1.); gl_Position = p.xyww; }', fragmentShader: `varying vec3 vD; uniform float peaks, inland; uniform sampler2D grassMap; uniform vec3 mean; ${SKY}
    float n1(float x) { float i = floor(x), f = fract(x); f = f * f * (3. - 2. * f); vec2 h = fract(sin(vec2(i, i + 1.) * 91.17) * 4375.85); return mix(h.x, h.y, f); }
    float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); vec4 h = fract(sin(vec4(i.x, i.x + 1., i.x, i.x + 1.) * 27.17 + vec4(i.y, i.y, i.y + 1., i.y + 1.) * 91.7) * 4375.85); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
    float ridge(float x, float L) { return .088 - L * .026 + (n1(x) - .5) * (.085 - L * .02) + (n1(x * 2.7) - .5) * .045 + (n1(x * 7.3) - .5) * .007 + (n1(x * 31.) - .5) * .0012 * (1. + L); }
    void main() { vec3 d = normalize(vD), c = skyAt(d); float a = atan(d.x, -d.z), e = d.y; vec3 hz = haze, hue = mix(haze / vec3(.42, .54, .74), vec3(1.12, 1., 1.02), smoothstep(.45, .8, hill.g) * step(grey, .5));
      for (int l = 0; l < 3; l++) { float L = float(l), s = 3.1 + L * 2.3, x = a * s + L * 17., r = mix(ridge(x, L), ridge(x - 6.283185 * s, L), smoothstep(2.4, 3.141593, a)) * peaks; // 真うしろで、右の端と左の端がつながるように混ぜる
        float g = n2(vec2(x * 5., e * 60.)) * .6 + n2(vec2(x * 15., e * 170.)) * .4, t = .8 + .4 * n2(vec2(x * 70., e * 620.)); vec3 tone = mix(pow(hill, vec3(1.3)) * (.36 + .5 * g) * t * hue, hz, .62 - L * .17 + smoothstep(r, -.02, e) * .28 + grey * .34 * smoothstep(.09, .0, e)); c = mix(tone, c, smoothstep(-.0009, .0009, e - r)); }
      c = mix(c, haze, inland * smoothstep(.05, .0, e) * .92); // 陸のコースは、山のすそを遠くの地面の色へつなぐ（球が高く上がると、境目が見える）
      c = mix(c, fogC, smoothstep(1100., 420., fogR.y) * smoothstep(.13, .015, e)); // もやの日は、山のすそも林と同じ色にかすむ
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
  const m = new T.ShaderMaterial({ uniforms: { ...land, ...mood, time, inland, skyMap: { value: skyTex }, hill: hillTone, waves: { value: waveTex }, sunDir }, vertexShader: 'varying vec3 vW; void main() { vec4 w = modelMatrix * vec4(position, 1.); vW = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }', fragmentShader: `varying vec3 vW; uniform sampler2D waves; uniform float inland; uniform float time; ${LANDS} ${SKY}
    void main() { vec2 q = vW.xz, uv = landUv(vW); float D = distance(cameraPosition, vW), in1 = step(0., uv.x) * step(uv.x, 1.) * step(0., uv.y) * step(uv.y, 1.), deep = mix(3.4, ${(-SEA).toFixed(2)} * -1. - texture2D(tall, (uv * box.zw + .5) / (box.zw + 1.)).r, in1);
      vec2 n = (texture2D(waves, q * .052 + time * vec2(.012, .019)).rg + texture2D(waves, q.yx * .021 - time * vec2(.009, .006)).rg - 1.004) * 1.25 * (.7 + .3 * blow) / (1. + D * .014); vec3 N = normalize(vec3(n.x * .34, 1., n.y * .34)), V = normalize(cameraPosition - vW), R = reflect(-V, N); R.y = abs(R.y) + .02;
      float F = .03 + .82 * pow(max(0., 1. - max(dot(V, N), 0.)), 4.); vec3 body = mix(vec3(.10, .52, .56), vec3(.012, .15, .30), smoothstep(.1, 3.2, deep)); body = mix(vec3(.55, .55, .36), body, smoothstep(0., .55, deep)) * grade; { float s1 = texture2D(waves, q * .13 - time * vec2(.02, .013)).r + texture2D(waves, q.yx * .09 + time * vec2(.015, .02)).g - 1.004, s2 = texture2D(waves, q * .011 + time * .003).r - .502; body *= 1. + (clamp(s1 * 1.5, -.35, .6) / (1. + D * .01) + s2 * .7); } // 上から見ても、波が見える
      float sh = in1 * shadeAt(vW); vec3 c = mix(body * mix(1., .6, sh), min(skyAt(normalize(R)), vec3(1.1, 1., .92)) * mix(vec3(1.), vec3(.30, .42, .34), sh * .8), F); c += vec3(1., .95, .82) * pow(max(dot(R, sunDir), 0.), 220.) * 1.4 * (1. - sh) * (1. - grey);
      float f = deep + n.x * .25 + sin(time * 1.1 + q.x * .2 + q.y * .16) * .05; c = mix(c, vec3(.93, .97, .97) * grade, in1 * (smoothstep(.16, .05, f) * .75 + smoothstep(.05, .0, abs(f - .34)) * .35) * step(-.2, deep));
      c = mix(c, haze, smoothstep(fogR.x, fogR.y * 1.2, D) * .7); c = mix(c, mix(pow(hill, vec3(1.3)) * .6 * grade, haze, .22 + smoothstep(120., 1300., D) * .7), inland * (1. - in1)); c = mix(c, fogC, smoothstep(1100., 420., fogR.y) * smoothstep(fogR.x, fogR.y, D)); gl_FragColor = vec4(c, 1.);\n#include <colorspace_fragment>\n}` });
  const o = new T.Mesh(new T.PlaneGeometry(4200, 4200), m); o.rotation.x = -PI / 2; o.position.set(0, SEA, -200); scene.add(o);
}

/* ---------- 木・茂み・花。まわり8方向から焼いた絵を、いつもこちらへ向ける。影を焼くときは太陽のほうを向く ---------- */
// 構えているあいだは、カメラと球のあいだの木や花を描かない。clearing は球の場所と、構えているか
const clearing = { value: new T.Vector3() }, parted = (v, size = '0.') => v.replace('#include <project_vertex>', `#include <project_vertex>\n  if (clearing.z > 0.) { vec2 o = cameraPosition.xz, u = clearing.xy - o, e = instanceMatrix[3].xz; float t = dot(e - o, u) / dot(u, u); if (t > -.3 - ${size} / length(u) && t < 1.12 + ${size} * .7 / length(u) && distance(e, o + u * t) < 1. + 1.4 * t + ${size}) gl_Position = vec4(2., 2., 2., 1.); }`);
const plantMat = new T.ShaderMaterial({ alphaToCoverage: true, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.ZeroFactor, blendSrcAlpha: T.OneFactor, blendDstAlpha: T.OneFactor, uniforms: { ...land, ...mood, time, trees: { value: load(ART.trees, { colorSpace: T.SRGBColorSpace }) }, solid: { value: 0 }, clearing }, vertexShader: `uniform float solid; uniform vec3 clearing; attribute vec4 at; attribute vec4 cell; attribute vec4 more; attribute vec3 tone; uniform float time, blow; varying vec4 vUv2; varying float vK, vD, vY, vTone, vTop; varying vec3 vTint, vW;
    void main() { vec2 d = cameraPosition.xz - at.xz; float l = length(d); d /= l; vec2 side = vec2(-d.y, d.x); float n = more.y, a = fract(atan(-d.y, d.x) / 6.283185 + 1.) * n, i = floor(a); vK = n > 1. ? smoothstep(.38, .62, a - i) : 0.;
      vec2 uv = vec2(position.x + .5, 1. - position.y) * cell.zw + cell.xy; uv.y = 1. - uv.y; vUv2 = vec4(uv + vec2(i * cell.z, 0.), uv + vec2(mod(i + 1., n) * cell.z, 0.)); if (n < 2.) vUv2 = uv.xyxy;
      float h = at.w, w = h * more.x, y = position.y; vec3 p = vec3(at.x, at.y + y * h - h * .018, at.z); p.xz -= side * position.x * w; p.xz += y * y * h * .011 * blow * vec2(sin(time * 1.25 + at.x * .3), cos(time * 1.05 + at.z * .3)); vW = p; vY = y; vTone = more.z; vTint = tone; vec4 q = viewMatrix * vec4(p, 1.); vD = -q.z; vTop = more.w; gl_Position = projectionMatrix * q;
      if (solid < .5 && clearing.z > 0.) { vec2 o = cameraPosition.xz, u = clearing.xy - o; float t = dot(at.xz - o, u) / dot(u, u); if (t > -.3 && t < 1.12 && distance(at.xz, o + u * t) < w * .42 + 1.3 * t) gl_Position = vec4(2., 2., 2., 1.); } }`, // clearing：構えているあいだは、カメラと球のあいだの木を描かない
  fragmentShader: `uniform sampler2D trees; uniform vec3 fogC; uniform vec2 fogR; uniform float solid; varying vec4 vUv2; varying float vK, vD, vY, vTone, vTop; varying vec3 vTint, vW; ${LANDS}
    void main() { vec4 c = mix(texture2D(trees, vUv2.xy), texture2D(trees, vUv2.zw), vK); vec2 e = max(abs(dFdx(vUv2.xy)), abs(dFdy(vUv2.xy))) * vec2(4096., 2816.); float a = c.a * (1. + .3 * max(0., log2(max(e.x, e.y))));
      if (vY > vTop) discard; if (solid > .5) { if (a < .4) discard; gl_FragColor = vec4(1.); return; } a = clamp((a - .42) / max(fwidth(a), .02) + .5, 0., 1.) * smoothstep(1.5, 5., vD); if (a < .04) discard;
      float leaf = max(step(1.75, vTone), smoothstep(.0, .05, c.g - max(c.r * .96, c.b))), l = dot(c.rgb, vec3(.3, .59, .11)); vec3 k = mix(c.rgb, l * vTint * 2.1 * max(1., vTone * vTone), leaf * min(1., vTone)); k *= .82 + .34 * smoothstep(.0, .8, vY); k = mix(k * grade * mix(vec3(1.), vec3(.42, .52, .64), cloudAt(vW) * dim), fogC, smoothstep(fogR.x, fogR.y, vD) * .9); gl_FragColor = vec4(k, a);\n#include <colorspace_fragment>\n}` });
const quad = new T.PlaneGeometry(1, 1).translate(0, .5, 0);
let plants = []; const walled = (x, f) => { const w = HOLE.fall ?? HOLE.ice; return w && abs(x - w[0]) < w[3] * 3.6 && f > w[1] - 5 && f < w[1] + 20; }, plant1 = (kind, x, y, f, high, tone = '#fff', amount = 0) => walled(x, f) || plants.push([kind, x, y, f, high, tone, amount]); // high は木のてっぺんまで。岩や氷の壁から枝が突き出る所には、描かない
function growPlants() {
  const n = plants.length, g = new T.InstancedBufferGeometry(), at = new Float32Array(n * 4), cell = new Float32Array(n * 4), more = new Float32Array(n * 4), tone = new Float32Array(n * 3), c = new T.Color(); if (!n) return;
  plants.forEach(([k, x, y, f, high, t, amount], i) => { const [u, v, w, h, over, views] = ART.cells[k]; at.set([x, y, -f, high * over], i * 4); cell.set([u, v, w, h], i * 4); more.set([w * 4096 / (h * 2816), views, amount, 1 / over + .03], i * 4); c.set(t); tone.set([c.r, c.g, c.b], i * 3); });
  g.index = quad.index; g.setAttribute('position', quad.attributes.position); for (const [k, a, z] of [['at', at, 4], ['cell', cell, 4], ['more', more, 4], ['tone', tone, 3]]) g.setAttribute(k, new T.InstancedBufferAttribute(a, z)); g.instanceCount = n;
  const m = new T.Mesh(g, plantMat); m.frustumCulled = false; m.userData.keep = m.castTree = true; hole.add(m); plants = [];
}
/* ---------- 岩 ---------- */
const bytes = (b, K) => new K(Uint8Array.from(atob(b), c => c.charCodeAt(0)).buffer), rockGeo = {}, rockMat = {}, rocks = { stone: [], crag: [] };
for (const [k, r] of Object.entries(ART.rocks)) { const g = rockGeo[k] = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(Float32Array.from(bytes(r.p, Int16Array), a => a / 1000), 3)); g.setAttribute('normal', new T.BufferAttribute(Float32Array.from(bytes(r.n, Int8Array), a => a / 127), 3)); g.setAttribute('uv', new T.BufferAttribute(bytes(r.u, Uint16Array), 2, true)); g.setIndex(new T.BufferAttribute(bytes(r.i, Uint16Array), 1)); rockMat[k] = lam(k === 'crag' ? '#d9d2cc' : '#ffffff', { map: load(ART[k], { ...wrap, colorSpace: T.SRGBColorSpace }), side: k === 'crag' ? T.DoubleSide : T.FrontSide, emissive: '#1c1a18' }); g.computeBoundingSphere(); rockMat[k].onBeforeCompile = s => { s.uniforms.clearing = clearing; s.vertexShader = 'uniform vec3 clearing;\n' + parted(s.vertexShader, `length(instanceMatrix[0].xyz) * ${(g.boundingSphere.radius * .8).toFixed(2)}`); }; } // 崖の岩は裏側の無い殻なので、両面を描く。emissive は、逆光でまっ黒にならない分
const facing = (x, f, r) => atan2(x < roadX(f) ? .8 : -.8, .6) + (r - .5) * 1.4; // 崖の岩の表を、道とティーの側へ向ける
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

/* ---------- 雨。カメラのまわりの箱の中を、くり返し落ちる ---------- */
const rain = (() => {
  const n = 1400, r = rngOf(5), p = new Float32Array(n * 6), e = new Float32Array(n * 2); for (let i = 0; i < n; i++) { const a = [r(), r(), r()]; p.set([...a, ...a], i * 6); e[i * 2 + 1] = 1; }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(p, 3)); g.setAttribute('end', new T.BufferAttribute(e, 1));
  const m = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { time }, vertexShader: 'attribute float end; uniform float time; varying float vA; void main() { vec3 box = vec3(26., 18., 26.), q = position * box + vec3(0., -time * 24., 0.), w = mod(q - cameraPosition, box) - box * .5; vA = (1. - end * .8) * smoothstep(1., 4., length(w)); w += end * vec3(.05, .75, 0.); gl_Position = projectionMatrix * viewMatrix * vec4(cameraPosition + w, 1.); }', fragmentShader: 'varying float vA; void main() { gl_FragColor = vec4(.70, .79, .90, vA * .34); }' });
  const o = new T.LineSegments(g, m); o.frustumCulled = false; o.visible = false; o.renderOrder = 6; scene.add(o); return o;
})();
// 舞うもの（桜の花びら・雪）。雨と同じ、カメラのまわりの箱の中
const drift = (() => {
  const n = 420, r = rngOf(8), g = new T.BufferGeometry(), c = { value: new T.Color() }; g.setAttribute('position', new T.BufferAttribute(Float32Array.from({ length: n * 3 }, r), 3));
  const m = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { time, tint: c, grade: mood.grade }, vertexShader: 'uniform float time; varying float vA; void main() { vec3 box = vec3(30., 16., 30.), q = position * box + vec3(sin(time * .7 + position.y * 40.) * 1.2 + time * .5, -time * (1. + position.x * .7), cos(time * .6 + position.x * 30.) * 1.2), w = mod(q - cameraPosition, box) - box * .5; float l = length(w); vA = smoothstep(1.5, 4., l) * smoothstep(15., 9., l); vec4 p = viewMatrix * vec4(cameraPosition + w, 1.); gl_PointSize = 36. / max(1., -p.z); gl_Position = projectionMatrix * p; }', fragmentShader: 'uniform vec3 tint, grade; varying float vA; void main() { vec2 d = gl_PointCoord - .5; if (dot(d, d) > .2) discard; gl_FragColor = vec4(tint * mix(vec3(1.), grade, .6), vA * .9);\n#include <colorspace_fragment>\n}' });
  const o = new T.Points(g, m); o.frustumCulled = false; o.visible = false; o.renderOrder = 6; scene.add(o); return o;
})();
function setDrift(c) { drift.visible = !!c; if (c) drift.material.uniforms.tint.value.set(c); }

/* ---------- やし。幹と葉を1つの形にまとめて、並べる。葉は、細い小葉を描いた絵を、しなる帯に貼る ---------- */
const palmTex = (() => {
  const [c, g] = paper(512, 512), r = rngOf(31); g.fillStyle = 'rgba(86,132,52,.02)'; g.fillRect(0, 0, 384, 512);
  for (let i = 0; i < 58; i++) for (const e of [-1, 1]) { // 根もと（下）から先へ
    const t = i / 58, y = 500 - t * 470, w = 184 * min(1, .3 + t * 3.2) * Math.pow(1 - t * .93, .55) * (.9 + r() * .14), rise = 40 + 62 * t, h = 5.2 + 2.2 * (1 - t), k = r();
    const col = g.createLinearGradient(192, 0, 192 + e * w, 0); col.addColorStop(0, `hsl(${92 + k * 10},48%,${25 + k * 5}%)`); col.addColorStop(.7, `hsl(${84 + k * 10},50%,${37 + k * 9}%)`); col.addColorStop(1, `hsl(${66 + k * 12},52%,${46 + k * 8}%)`);
    g.fillStyle = col; g.beginPath(); g.moveTo(192, y + h); g.quadraticCurveTo(192 + e * w * .55, y - rise * .3 + h, 192 + e * w, y - rise); g.quadraticCurveTo(192 + e * w * .5, y - rise * .5 - h, 192, y - h); g.fill();
  }
  g.strokeStyle = '#a9a455'; g.lineCap = 'round'; for (let i = 0; i < 24; i++) { g.lineWidth = 9 - i * .3; g.beginPath(); g.moveTo(192, 508 - i * 20); g.lineTo(192, 490 - i * 20); g.stroke(); }
  for (let y = 0; y < 512; y++) for (let x = 392; x < 512; x += 4) { const n = y % 32 / 32, l = 34 + 16 * n - (n < .12 ? 14 : 0) + (r() - .5) * 9; g.fillStyle = `hsl(32,${20 + r() * 6}%,${l}%)`; g.fillRect(x, y, 4, 1); } // 幹の節
  g.fillStyle = '#ffffff'; g.fillRect(386, 0, 5, 512); return tex2(c);
})();
function tex2(c) { const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4; return t; }
const palm = (() => {
  const P = [], C = [], N = [], U = [], ix = [], r = rngOf(12), H = 6.1, lean = y => y * y * .018, put = (p, n, u, c) => { P.push(...p); N.push(...n); U.push(...u); C.push(...c); return P.length / 3 - 1; };
  for (let i = 0; i <= 12; i++) for (let j = 0; j <= 9; j++) { const y = i / 12 * H, a = j / 9 * 6.2832, R = .15 + .1 * Math.pow(1 - i / 12, 1.6) + (i ? 0 : .07), k = lerp(1, .62, smooth(.75, 1, i / 12)); const o = put([lean(y) + cos(a) * R, y, sin(a) * R], [cos(a), .1, sin(a)], [(394 + j / 9 * 114) / 512, y * .62 % 1 * .999], [k, k, k]); if (i && j) ix.push(o, o - 1, o - 11, o - 11, o - 10, o); }
  // 上の若い葉は立ち、下の古い葉は垂れる
  for (let i = 0; i < 21; i++) { const a = i * 2.39996 + r() * .25, k = i / 20, up = lerp(2.5, -.15, k), len = lerp(2.5, 3.5, min(1, k * 1.6)) * (.92 + r() * .16), fall = lerp(1.5, 2.5, k), dx = cos(a), dz = sin(a), tw = (r() - .5) * .5, W = .74, S = 7, tone = lerp(1.18, .74, k);
    for (let j = 0; j <= S; j++) { const t = j / S, d = len * t * (1 - t * .16), y = H + .05 + up * t - fall * t * t, fold = .3 + .25 * t, sh = tone * lerp(.5, 1, smooth(0, .4, t));
      for (const e of [-1, 0, 1]) put([lean(H) + dx * d - dz * e * W, y - abs(e) * fold + e * tw * t, dz * d + dx * e * W], [dx * .35 - dz * e * .3, .86, dz * .35 + dx * e * .3], [(192 + e * 188) / 512, .02 + t * .97], [sh, sh, sh * .96]);
      if (j) { const o = P.length / 3 - 1; for (const q of [0, 1]) ix.push(o - q, o - q - 1, o - q - 4, o - q - 4, o - q - 3, o - q); } } }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(N, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(U, 2)); g.setAttribute('color', new T.Float32BufferAttribute(C, 3)); g.setIndex(ix); return g;
})(), palmMat = lam('#fff', { vertexColors: true, side: T.DoubleSide, map: palmTex, alphaTest: .42 });
palmMat.onBeforeCompile = s => { s.uniforms.time = time; s.uniforms.blow = mood.blow; s.uniforms.clearing = clearing; s.vertexShader = 'uniform float time, blow; uniform vec3 clearing;\n' + parted(s.vertexShader).replace('#include <begin_vertex>', `#include <begin_vertex>
  { float ph = instanceMatrix[3].x * .3 + instanceMatrix[3].z * .2, far = length(position.xz) * smoothstep(5., 6., position.y + length(position.xz) * .5); transformed.xz += vec2(.018, .01) * blow * position.y * position.y * .12 * sin(time * 1.1 + ph); transformed.y += .05 * blow * far * sin(time * 2.1 + ph + atan(position.z, position.x) * 3.); }`);
  s.fragmentShader = s.fragmentShader.replace('#include <normal_fragment_begin>', '#include <normal_fragment_begin>\n  normal = normalize(vNormal); // 裏から見ても、空の光を受けた色にする'); };
// 竹。1株に6本。幹は4角の筒、葉は房の絵を貼った板
const bamboo = (() => {
  const [c, g] = paper(256, 256), r = rngOf(58); g.fillStyle = 'rgba(110,150,60,.02)'; g.fillRect(0, 0, 256, 256);
  for (let i = 0; i < 74; i++) { const x = 40 + r() * 176, y = 24 + r() * 150, a = .9 + r() * 1.3, l = 44 + r() * 40, w = 5 + r() * 4, X = x + cos(a) * l, Y = y + sin(a) * l; g.fillStyle = `hsl(${76 + r() * 22},${42 + r() * 16}%,${30 + r() * 24}%)`; g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo((x + X) / 2 + w, (y + Y) / 2 - w, X, Y); g.quadraticCurveTo((x + X) / 2 - w, (y + Y) / 2 + w, x, y); g.fill(); }
  g.fillStyle = '#fff'; g.fillRect(0, 248, 256, 8); const map = tex2(c);
  const P = [], C = [], N = [], U = [], ix = [], put = (p, n, u, k) => { P.push(...p); N.push(...n); U.push(...u); C.push(...k); return P.length / 3 - 1; };
  for (let k = 0; k < 6; k++) { const a = k * 1.1 + r(), X = cos(a) * (.5 + r() * 1.7), Z = sin(a) * (.5 + r() * 1.7), H = 11 + r() * 4.5, lx = cos(a) * (.8 + r()), lz = sin(a) * (.8 + r()), at = t => [X + lx * t * t * t, H * t, Z + lz * t * t * t], S = 5, hue = r();
    for (let i = 0; i <= S; i++) for (let j = 0; j <= 4; j++) { const t = i / S, b = j / 4 * 6.2832, R = .125 * (1 - t * .7), [x, y, z] = at(t), l = i % 2 ? 1 : .72, o = put([x + cos(b) * R, y, z + sin(b) * R], [cos(b), .1, sin(b)], [.5, .01], [(.5 + hue * .2) * l, (.72 + hue * .08) * l, .26 * l]); if (i && j) ix.push(o, o - 1, o - 6, o - 6, o - 5, o); }
    for (let i = 0; i < 11; i++) { const t = .55 + .45 * i / 10, [x, y, z] = at(t), b = i * 2.4 + k, d = .45 + r() * .5, w = 1.05 + r() * .4, h = 1.35 + r() * .5, cx = x + cos(b) * d, cz = z + sin(b) * d, e = b + .7 + r(), l = lerp(.5, 1.12, t), q = [[-1, 1], [1, 1], [1, -1], [-1, -1]].map(([u, v]) => put([cx + cos(e) * u * w, y + v * h / 2 - .2, cz + sin(e) * u * w], [cos(b) * .5, .8, sin(b) * .5], [(u + 1) / 2, .06 + (v + 1) * .47], [l, l, l * .92])); ix.push(q[0], q[3], q[1], q[1], q[3], q[2]); } }
  const o = new T.BufferGeometry(); o.setAttribute('position', new T.Float32BufferAttribute(P, 3)); o.setAttribute('normal', new T.Float32BufferAttribute(N, 3)); o.setAttribute('uv', new T.Float32BufferAttribute(U, 2)); o.setAttribute('color', new T.Float32BufferAttribute(C, 3)); o.setIndex(ix); return [o, sway(lam('#fff', { vertexColors: true, side: T.DoubleSide, map, alphaTest: .4 }), '.0011 * position.y * position.y')];
})();
// 風にゆれる。far は、高さなどから決めるゆれ幅の式
function sway(m, far) { m.onBeforeCompile = s => { s.uniforms.time = time; s.uniforms.blow = mood.blow; s.uniforms.clearing = clearing; s.vertexShader = 'uniform float time, blow; uniform vec3 clearing;\n' + parted(s.vertexShader).replace('#include <begin_vertex>', `#include <begin_vertex>\n  { float ph = instanceMatrix[3].x * .21 + instanceMatrix[3].z * .17; transformed.xz += vec2(1., .5) * (${far}) * blow * (sin(time * 1.2 + ph) + .35 * sin(time * 3.1 + ph * 2.3 + position.y)); }`); s.fragmentShader = s.fragmentShader.replace('#include <normal_fragment_begin>', '#include <normal_fragment_begin>\n  normal = normalize(vNormal);'); }; return m; }
// 同じ形を並べる。list は [x, y, f, 大きさ, 向き]
function rowOf([g, m], list, tint) { const n = new T.InstancedMesh(g, m, list.length), o = new T.Object3D(), c = new T.Color(); list.forEach(([x, y, f, s, a], i) => { o.position.set(x, y, -f); o.rotation.set(0, a, 0); o.scale.setScalar(s); o.updateMatrix(); n.setMatrixAt(i, o.matrix); if (tint) n.setColorAt(i, c.set(tint(i))); }); n.computeBoundingSphere(); n.userData.shared = true; hole.add(n); return n; }
const setBamboo = list => rowOf(bamboo, list.map(t => [t.x, t.y - .2, t.f, t.s * .95, t.a]));

// ひまわり。茎と葉は板2枚、花は東を向く
const sunflower = (() => {
  const [c, g] = paper(256, 512), r = rngOf(4); g.fillStyle = 'rgba(80,120,40,.02)'; g.fillRect(0, 0, 256, 512); g.strokeStyle = '#5f8a34'; g.lineWidth = 11; g.beginPath(); g.moveTo(128, 512); g.quadraticCurveTo(118, 300, 128, 120); g.stroke();
  for (const [y, e, l] of [[210, 1, 84], [250, -1, 92], [320, 1, 104], [360, -1, 108], [430, 1, 92], [455, -1, 88]]) { g.fillStyle = `hsl(${92 + r() * 12},46%,${27 + r() * 9}%)`; g.beginPath(); g.moveTo(126, y); g.quadraticCurveTo(128 + e * l * .4, y - 62, 128 + e * l, y - 6); g.quadraticCurveTo(128 + e * l * .5, y + 34, 126, y); g.fill(); }
  for (const [n, R, h] of [[20, 86, 40], [20, 74, 47]]) for (let i = 0; i < n; i++) { const a = (i + (R > 80 ? 0 : .5)) / n * 6.2832; g.save(); g.translate(128, 100); g.rotate(a); g.fillStyle = `hsl(${h + r() * 5},95%,${50 + r() * 8}%)`; g.beginPath(); g.ellipse(R * .66, 0, R * .4, 12, 0, 0, 7); g.fill(); g.restore(); }
  g.fillStyle = '#4a2c16'; g.beginPath(); g.arc(128, 100, 36, 0, 7); g.fill(); for (let i = 0; i < 120; i++) { const a = i * 2.4, R = sqrt(i / 120) * 33; g.fillStyle = i > 80 ? '#a8742c' : '#6d4420'; g.fillRect(126 + cos(a) * R, 98 + sin(a) * R, 4, 4); }
  const a = new T.PlaneGeometry(1, 2).translate(0, 1, 0), b = a.clone().rotateY(1.2), P = new T.BufferGeometry(); for (const k of ['position', 'normal', 'uv']) P.setAttribute(k, new T.Float32BufferAttribute([...a.attributes[k].array, ...b.attributes[k].array], k === 'uv' ? 2 : 3)); for (let i = 0; i < 8; i++) P.attributes.normal.setXYZ(i, 0, .9, .4); P.setIndex([...a.index.array, ...[...b.index.array].map(i => i + 4)]); return [P, sway(lam('#fff', { side: T.DoubleSide, map: tex2(c), alphaTest: .45, emissive: '#2a2410' }), '.018 * position.y')];
})();
// 茶の木。丸く刈った畝を、短く切って並べる
const hedge = (base, dab) => {
  const [c, g] = paper(256, 128), r = rngOf(21); g.fillStyle = base; g.fillRect(0, 0, 256, 128); for (let i = 0; i < 2600; i++) { const y = r() * 128, k = 1 - abs(y - 64) / 64; g.fillStyle = dab(r, k); g.save(); g.translate(r() * 256, y); g.rotate(r() * 3); g.fillRect(-4, -1.5, 8, 3); g.restore(); }
  const t = tex2(c); t.wrapS = T.RepeatWrapping; const S = 3.3, P = [], N = [], U = [], ix = []; for (let e = 0; e < 2; e++) for (let i = 0; i <= 8; i++) { const a = i / 8 * PI, y = pow4(sin(a)); P.push((e - .5) * S, y * 1.05 - .25, cos(a) * .92); N.push(0, .35 + sin(a), cos(a)); U.push(e, i / 8); if (e && i) { const o = P.length / 3 - 1; ix.push(o - 10, o - 1, o - 9, o - 9, o - 1, o); } }
  for (const e of [0, 1]) { const m = P.length / 3; P.push((e - .5) * S, .3, 0); N.push(e * 2 - 1, .3, 0); U.push(.5, .2); for (let i = 1; i <= 8; i++) ix.push(m, e * 9 + i - 1, e * 9 + i); }
  const o = new T.BufferGeometry(); o.setAttribute('position', new T.Float32BufferAttribute(P, 3)); o.setAttribute('normal', new T.Float32BufferAttribute(N, 3)); o.setAttribute('uv', new T.Float32BufferAttribute(U, 2)); o.setIndex(ix); const m = lam('#fff', { map: t, side: T.DoubleSide }); m.onBeforeCompile = s => { s.uniforms.clearing = clearing; s.vertexShader = 'uniform vec3 clearing;\n' + parted(s.vertexShader, '1.7'); }; return [o, m]; // 1.7 は畝ひとつの長さの半分
};
const teaRow = hedge('#3f6b26', (r, k) => `hsl(${84 + r() * 18},${46 + r() * 14}%,${17 + k * 21 + r() * 13}%)`), purpleRow = hedge('#4c5a34', (r, k) => r() < k + .12 ? `hsl(${262 + r() * 18},${42 + r() * 18}%,${40 + k * 16 + r() * 14}%)` : `hsl(${90 + r() * 20},24%,${26 + r() * 12}%)`);
// いくつかの形を1つにまとめる
function weld(...gs) { const o = new T.BufferGeometry(), a = gs.map(g => g.index ? g.toNonIndexed() : g); for (const [k, n] of [['position', 3], ['normal', 3], ['uv', 2]]) o.setAttribute(k, new T.Float32BufferAttribute(a.flatMap(g => [...g.attributes[k].array]), n)); return o; }
// 部品の多い建物を、材質ごとに1つの形へまとめる（描く回数を減らす）
function fuse(g) { g.updateMatrixWorld(true); const by = new Map(); g.traverse(o => { if (o.isMesh) by.set(o.material, [...by.get(o.material) ?? [], o]); }); const out = new T.Group(); for (const [m, os] of by) { const n = new T.Mesh(weld(...os.map(o => o.geometry.clone().applyMatrix4(o.matrixWorld))), m); n.castShadow = true; out.add(n); for (const o of os) o.geometry.dispose(); } return out; }
const stoneMap = (() => { const [c, g] = paper(256, 256), r = rngOf(12); g.fillStyle = '#8d8778'; g.fillRect(0, 0, 256, 256); for (let y = 0; y < 16; y++) for (let x = -1; x < 9; x++) { const l = 56 + r() * 16; g.fillStyle = `hsl(${36 + r() * 14},${8 + r() * 8}%,${l}%)`; g.fillRect(x * 32 + (y % 2) * 16 + 1, y * 16 + 1, 30, 14); } const t = tex2(c); t.wrapS = t.wrapT = T.RepeatWrapping; return t; })();
const cyl = (a, b, h, n, x, y, z) => new T.CylinderGeometry(a, b, h, n).translate(x, y, z), slab = (w, h, d, x, y, z) => new T.BoxGeometry(w, h, d).translate(x, y, z);
const lantern = [weld(cyl(.42, .5, .25, 6, 0, .1, 0), cyl(.16, .2, 1, 8, 0, .7, 0), cyl(.42, .24, .22, 6, 0, 1.28, 0), cyl(.26, .26, .42, 6, 0, 1.58, 0), cyl(.08, .58, .34, 6, 0, 1.94, 0), cyl(.02, .1, .2, 6, 0, 2.2, 0)), lam('#b5b1a6')];
const cactus = [weld(new T.CapsuleGeometry(.32, 3, 4, 9).translate(0, 1.7, 0), new T.CapsuleGeometry(.2, .55, 3, 8).rotateZ(PI / 2).translate(.62, 1.6, 0), new T.CapsuleGeometry(.2, .95, 3, 8).translate(.98, 2.1, 0), new T.CapsuleGeometry(.18, .5, 3, 8).rotateZ(PI / 2).translate(-.55, 2.2, 0), new T.CapsuleGeometry(.18, .7, 3, 8).translate(-.86, 2.55, 0)), lam('#5f8f4a')];
const berg = (() => { const g = new T.IcosahedronGeometry(1, 2).toNonIndexed(), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), k = 1 + .28 * sin(x * 4 + z * 3) + .2 * sin(y * 5 - x * 3); p.setXYZ(i, x * k, y * k * (.8 + .4 * sin(x * 3 + 1)), z * k); } g.computeVertexNormals(); const m = lam('#d3ecf8', { flatShading: true, emissive: '#1d3f55' }); m.onBeforeCompile = s => { s.uniforms.clearing = clearing; s.vertexShader = 'uniform vec3 clearing;\n' + parted(s.vertexShader, 'length(instanceMatrix[0].xyz) * 1.2'); }; return [g, m]; })();
function pow4(v) { return v ** .4; }
function setPalms() { const m = new T.InstancedMesh(palm, palmMat, TREES.length), o = new T.Object3D(); TREES.forEach((t, i) => { o.position.set(t.x, t.y - .15, -t.f); o.rotation.set(0, t.a, 0); o.scale.setScalar(t.s * (.95 + t.c * .2)); o.updateMatrix(); m.setMatrixAt(i, o.matrix); }); m.computeBoundingSphere(); m.userData.shared = true; hole.add(m); }
