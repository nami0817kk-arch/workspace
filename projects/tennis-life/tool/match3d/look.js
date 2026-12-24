// 絵柄。2段の影（影には色が付く）・縁の光・輪郭線。人もコートも同じ光で塗る。
import * as THREE from 'three';

export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const smooth = (x, a = 0, b = 1) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };

// 場面の光。コートの側で決める
export const LIGHT = { uSun: { value: 3 }, uLit: { value: new THREE.Color(1, 1, 1) }, uShade: { value: new THREE.Color(.6, .6, .8) }, uRim: { value: new THREE.Color(1, .8, .5) } };

const CEL = /* glsl */`
varying vec3 vViewPosition;
uniform float uSun, uBias, uSoft, uRimK; uniform vec3 uLit, uShade, uRim, uShadeK, uTrim;
struct ToonMaterial { vec3 diffuseColor; };
float gLit = 0., gBack = 0.;
void RE_Direct_Toon(const in IncidentLight dl, const in vec3 gp, const in vec3 n, const in vec3 v, const in vec3 cc, const in ToonMaterial m, inout ReflectedLight r) {
  float d = dot(n, dl.direction), s = clamp(dl.color.r / uSun, 0., 1.);
  gLit += smoothstep(uBias, uBias + uSoft, d) * smoothstep(.3, .7, s);
  gBack = max(gBack, smoothstep(.62, .74, 1. - max(dot(n, v), 0.)) * smoothstep(-.15, .3, d) * s);
}
void RE_IndirectDiffuse_Toon(const in vec3 i, const in vec3 gp, const in vec3 n, const in vec3 v, const in vec3 cc, const in ToonMaterial m, inout ReflectedLight r) {}
#define RE_Direct RE_Direct_Toon
#define RE_IndirectDiffuse RE_IndirectDiffuse_Toon
`;
const CLOTH = 'vec3 cl = texture2D(map, vMapUv).rgb; diffuseColor.rgb = mix(diffuseColor.rgb, uTrim, step(.5, cl.g)); diffuseColor.rgb *= mix(vec3(.80, .82, .92), vec3(1.), smoothstep(.34, .5, cl.r));';

// shade: 影の色の濃さ（素材ごと）  cloth: 絵の R を布の陰、G を差し色として使う  sway: 揺れの向き
export function cel(color, { map = null, shade = [1, 1, 1], bias = .02, soft = .05, rim = .55, cloth = false, trim = null, sway = null, ...more } = {}) {
  const m = new THREE.MeshToonMaterial({ color, map, ...more });
  const own = m.userData = { uBias: { value: bias }, uSoft: { value: soft }, uRimK: { value: rim }, uShadeK: { value: new THREE.Color(...shade) }, uTrim: { value: new THREE.Color(trim ?? 0xffffff) } };
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, LIGHT, own);
    if (sway) { s.uniforms.uSway = sway; s.vertexShader = swayed(s.vertexShader); }
    s.fragmentShader = s.fragmentShader.replace('#include <lights_toon_pars_fragment>', CEL);
    if (cloth) s.fragmentShader = s.fragmentShader.replace('#include <map_fragment>', CLOTH);
    const was = 'vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance;';
    if (!s.fragmentShader.includes(was)) throw new Error('three.js の版が変わり、塗り方を差し込めない');
    s.fragmentShader = s.fragmentShader.replace(was, `vec3 outgoingLight = mix(diffuseColor.rgb * uShade * uShadeK, diffuseColor.rgb * uLit, clamp(gLit, 0., 1.)) + uRim * gBack * uRimK * (.35 + diffuseColor.rgb);`);
  };
  m.customProgramCacheKey = () => `cel${cloth}${!!sway}`;
  return m;
}
const swayed = v => v.replace('#include <common>', '#include <common>\nattribute float _sway; uniform vec3 uSway;').replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed += uSway * _sway;');

// 裏面を押し出した輪郭線。遠くても近くても同じくらいの太さに見せる
export function ink(k = 1, { color = 0x2a1f2c, sway = null } = {}) {
  const m = new THREE.MeshBasicMaterial({ color, side: THREE.BackSide });
  m.onBeforeCompile = s => {
    if (sway) { s.uniforms.uSway = sway; s.vertexShader = swayed(s.vertexShader); }
    s.vertexShader = s.vertexShader.replace('#include <skinning_vertex>', `float away = clamp(length((modelViewMatrix * vec4(0., .9, 0., 1.)).xyz), 1.2, 16.);
      transformed += normalize(normal) * away * ${(k * .00105).toFixed(6)};
      #include <skinning_vertex>`);
  };
  m.customProgramCacheKey = () => `ink${k}${!!sway}`;
  return m;
}
