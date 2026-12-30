// 絵柄。2段の影・縁の光・輪郭線・木漏れ日。人も自転車も道も同じ光で塗る。色は画面の色のまま計算する（ColorManagement を切ってある）。
import * as THREE from 'three';
THREE.ColorManagement.enabled = false;

export const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z);
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const ease = t => { t = clamp(t); return t * t * (3 - 2 * t); };
export const mix = (a, b, t) => a + (b - a) * t;
export const keys = (k, t) => { for (let i = 1; i < k.length; i++) if (t < k[i][0]) return mix(k[i - 1][1], k[i][1], ease((t - k[i - 1][0]) / (k[i][0] - k[i - 1][0]))); return k[k.length - 1][1]; };
let seed = 7; export const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
export function canvas(w, h, f) { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.anisotropy = 8; return t; }

// 場面の光。world.js が決める。uDapple = 木漏れ日の強さ（0 で無し）
export const LIGHT = { uSun: { value: 1 }, uLit: { value: new THREE.Color(0xfffaf0) }, uShade: { value: new THREE.Color(0x8e93c4) }, uRim: { value: new THREE.Color(0xfff0c8) }, uDapple: { value: 0 }, uSunDir: { value: V(.5, .8, .3) } };

const NOISE = /* glsl */`
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h21(i), h21(i + vec2(1., 0.)), f.x), mix(h21(i + vec2(0., 1.)), h21(i + vec2(1., 1.)), f.x), f.y); }
`;
const CEL = /* glsl */`
varying vec3 vViewPosition;
uniform float uSun, uBias, uSoft, uRimK, uDapple, uOpen; uniform vec3 uLit, uShade, uRim, uShadeK, uSunDir;
struct ToonMaterial { vec3 diffuseColor; };
float gLit = 0., gBack = 0., gSpec = 0.;
void RE_Direct_Toon(const in IncidentLight dl, const in vec3 gp, const in vec3 n, const in vec3 v, const in vec3 cc, const in ToonMaterial m, inout ReflectedLight r) {
  float d = dot(n, dl.direction) + gBump, s = clamp(dl.color.r / uSun, 0., 1.);
  if (uDapple > 0.) { vec2 q = vW.xz - uSunDir.xz / uSunDir.y * vW.y; float a = vnoise(q * .8) * .50 + vnoise(q * 2.3) * .28 + vnoise(q * 6.1) * .22; s *= mix(1., smoothstep(.45 - uOpen, .49 - uOpen, a), uDapple); }
  gLit += smoothstep(uBias, uBias + uSoft, d) * smoothstep(.3, .7, s);
  gBack = max(gBack, smoothstep(.60, .72, 1. - max(dot(n, v), 0.)) * smoothstep(-.2, .25, d) * mix(.35, 1., s));
  gSpec = max(gSpec, smoothstep(.965, .975, dot(n, normalize(dl.direction + v))) * s);
}
void RE_IndirectDiffuse_Toon(const in vec3 i, const in vec3 gp, const in vec3 n, const in vec3 v, const in vec3 cc, const in ToonMaterial m, inout ReflectedLight r) {}
#define RE_Direct RE_Direct_Toon
#define RE_IndirectDiffuse RE_IndirectDiffuse_Toon
`;
const swayed = v => v.replace('#include <common>', '#include <common>\nattribute float _sway; uniform vec3 uSway;').replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed += uSway * _sway;');

// 体つき。手首から先と足首・首は変えない
const bulky = v => v.replace('#include <common>', '#include <common>\nuniform float uBuild;').replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed += normal * uBuild * (1. - smoothstep(.45, .56, abs(position.x))) * smoothstep(.22, .40, position.y) * (1. - smoothstep(1.40, 1.45, position.y));');
// paint: 素の姿勢の位置 vR を使って色 col・陰の寄せ gBump・つや gloss を決める GLSL。uni: その中で使う値
export function cel(color, { map = null, shade = [1, 1, 1], bias = .02, soft = .05, rim = .5, gloss = 0, paint = '', uni = {}, sway = null, open = 0, key = '', ...more } = {}) {
  const m = new THREE.MeshToonMaterial({ color, map, ...more });
  const own = m.userData = { uBias: { value: bias }, uSoft: { value: soft }, uOpen: { value: open }, uRimK: { value: rim }, uShadeK: { value: new THREE.Color(...shade) }, ...uni };
  const decl = Object.entries(uni).map(([n, u]) => `uniform ${u.value.isTexture ? 'sampler2D' : u.value.isColor ? 'vec3' : u.value.isMatrix4 ? 'mat4' : 'float'} ${n};`).join('\n');
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, LIGHT, own); if (sway) { s.uniforms.uSway = sway; s.vertexShader = swayed(s.vertexShader); }
    if (uni.uBuild) s.vertexShader = bulky(s.vertexShader);
    s.vertexShader = s.vertexShader.replace('#include <common>', `#include <common>\nvarying vec3 vW;${paint ? 'attribute vec3 _rest; varying vec3 vR;' : ''}`)
      .replace('#include <project_vertex>', `#include <project_vertex>\nvec4 wq = vec4(transformed, 1.);\n#ifdef USE_INSTANCING\nwq = instanceMatrix * wq;\n#endif\nvW = (modelMatrix * wq).xyz;${paint ? 'vR = _rest;' : ''}`);
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\nvarying vec3 vW; vec3 gShade = vec3(1.); float gBump = 0., gGloss = ${gloss.toFixed(2)};\n${NOISE}\n${paint ? 'varying vec3 vR;' : ''}\n${decl}`)
      .replace('#include <lights_toon_pars_fragment>', CEL);
    if (paint) s.fragmentShader = s.fragmentShader.replace('#include <map_fragment>', `#include <map_fragment>\n{ vec3 col = diffuseColor.rgb; ${paint} diffuseColor.rgb = col; }`);
    const was = 'vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance;';
    if (!s.fragmentShader.includes(was)) throw new Error('three.js の版が変わり、塗り方を差し込めない');
    s.fragmentShader = s.fragmentShader.replace(was, `vec3 outgoingLight = mix(diffuseColor.rgb * uShade * uShadeK * gShade, diffuseColor.rgb * uLit, clamp(gLit, 0., 1.)) + uRim * gBack * uRimK * (.25 + diffuseColor.rgb * .6) + gSpec * gGloss;`);
  };
  m.customProgramCacheKey = () => `cel${key || paint}|${gloss}|${!!sway}`;
  return m;
}
// 裏面を押し出した輪郭線。遠くても近くても同じくらいの太さに見せる
export function ink(k = 1, { color = 0x241c2c, sway = null, build = null } = {}) {
  const m = new THREE.MeshBasicMaterial({ color, side: THREE.BackSide });
  m.onBeforeCompile = s => {
    if (sway) { s.uniforms.uSway = sway; s.vertexShader = swayed(s.vertexShader); }
    if (build) { s.uniforms.uBuild = build; s.vertexShader = bulky(s.vertexShader); }
    s.vertexShader = s.vertexShader.replace('#include <begin_vertex>', `#include <begin_vertex>\nfloat away = clamp(length((modelViewMatrix * vec4(position, 1.)).xyz), .5, 14.); transformed += normalize(normal) * (.0006 + away * ${(k * .00115).toFixed(6)});`);
  };
  m.customProgramCacheKey = () => `ink${k}${!!sway}${!!build}`; return m;
}
