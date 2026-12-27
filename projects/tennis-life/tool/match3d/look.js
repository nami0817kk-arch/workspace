// 絵柄。2段の影（影には色が付く）・縁の光・輪郭線。人もコートも同じ光で塗る。
import * as THREE from 'three';
import { dressed } from './wear.js';
import { FACE_FINE, hairFine } from './fine.js';

export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const smooth = (x, a = 0, b = 1) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };

// 場面の光。コートの側で決める
export const LIGHT = { uSun: { value: 3 }, uLit: { value: new THREE.Color(1, 1, 1) }, uShade: { value: new THREE.Color(.6, .6, .8) }, uRim: { value: new THREE.Color(1, .8, .5) }, uDusk: { value: 1 } };

// 夕日はスタンドの上から斜めに差す。日の当たる側と陰の側の境目
export const DUSK = 'float duskAt(vec3 w) { return 1. - smoothstep(-.6, .6, w.x + w.z * .18 - w.y * .95 - 4.); }';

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
const CLOTH = 'vec3 cl = texture2D(map, vMapUv).rgb; diffuseColor.rgb = mix(diffuseColor.rgb, uTrim, smoothstep(.4, .6, cl.g)); diffuseColor.rgb *= mix(vec3(.80, .82, .92), vec3(1.), smoothstep(.34, .5, cl.r)); diffuseColor.rgb = mix(diffuseColor.rgb, vec3(.035, .045, .07), smoothstep(.4, .6, cl.b));';

// shade: 影の色の濃さ（素材ごと）  cloth: 絵の R を布の陰、G を差し色、B を黒いゴムとして使う  sway: 揺れの向き
// 大人の顔。無精ひげと、目の下・口の横のしわを、素の顔の上の場所で描く
const FACE = `{ float fx = abs(vAt.x), fy = vAt.y; vec3 fc = diffuseColor.rgb; float ck = exp(-pow((fx - .043) / .017, 2.) - pow((fy - 1.572) / .0105, 2.)) * step(0., vAt.z);
fc *= mix(vec3(1.), vec3(1.02, .80, .78), ck * mix(.75, .35, uAged)); fc *= mix(vec3(1.), vec3(.95, .80, .80), smoothstep(1.622, 1.652, fy) * .75);
fc *= mix(vec3(1.), mix(vec3(.98, .70, .70), vec3(1., .82, .80), uBeard), exp(-pow(fx / .013, 2.) - pow((fy - 1.5335) / .0036, 2.)) * step(0., vAt.z)); fc = mix(fc, vec3(1., .985, .96), .55 * (1. - smoothstep(.0012, .0026, length(vec2(vAt.x - .0015, (fy - 1.572) * .7)))) * step(0., vAt.z)); diffuseColor.rgb = fc; }
`;
const AGED = `float ax = abs(vAt.x), ay = vAt.y, bd = (1. - smoothstep(-.014, .004, ay - (1.522 + ax * .66))) * step(-.02, vAt.z);
bd = max(bd, .75 * (1. - smoothstep(.012, .034, ax)) * smoothstep(1.541, 1.546, ay) * (1. - smoothstep(-.004, .003, ay - 1.556 + ax * .3)));
diffuseColor.rgb *= mix(vec3(1.), vec3(.62, .57, .60), bd * uBeard * uAged * .30);
float wr = min(seg(vec2(ax, ay), vec2(.0215, 1.564), vec2(.0345, 1.542)), min(seg(vec2(ax, ay), vec2(.024, 1.584), vec2(.040, 1.5815)), seg(vec2(ax, ay), vec2(.0665, 1.604), vec2(.0735, 1.608)))); diffuseColor.rgb *= mix(vec3(1.), vec3(.74, .58, .56), (1. - smoothstep(.0002, .0013, wr)) * uAged * .34);`;

export function cel(color, { map = null, shade = [1, 1, 1], bias = .02, soft = .05, rim = .55, cloth = false, trim = null, sway = null, sink = 0, dusk = false, cut = null, aged = null, at = null, wear = null, fit = null, sewn = false, fine = null, head = null, flush = 0, ...more } = {}) {
  const m = new THREE.MeshToonMaterial({ color, map, ...more });
  const own = m.userData = { uBias: { value: bias }, uSoft: { value: soft }, uRimK: { value: rim }, uShadeK: { value: new THREE.Color(...shade) }, uTrim: { value: new THREE.Color(trim ?? 0xffffff) } };
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, LIGHT, own);
    if (sway) { s.uniforms.uSway = sway; s.vertexShader = swayed(s.vertexShader); }
    if (sink) s.vertexShader = sunk(s.vertexShader, sink);
    if (cut) trimmed(s, cut);
    s.fragmentShader = s.fragmentShader.replace('#include <lights_toon_pars_fragment>', CEL);
    if (dusk) s.fragmentShader = s.fragmentShader.replace('#include <lights_fragment_end>', '#include <lights_fragment_end>\ngLit *= mix(1., duskAt(cameraPosition - transpose(mat3(viewMatrix)) * vViewPosition), uDusk);').replace('void main() {', `uniform float uDusk; ${DUSK}\nvoid main() {`);
    if (aged) { s.uniforms.uAged = aged; s.uniforms.uAt = { value: at }; s.uniforms.uBeard = { value: at.y ? 0 : 1 }; s.vertexShader = 'uniform vec3 uAt; varying vec3 vAt;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvAt = position + uAt;'); s.fragmentShader = s.fragmentShader.replace('void main() {', 'uniform float uAged, uBeard; varying vec3 vAt; float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0., 1.)); }\nvoid main() {').replace('#include <map_fragment>', '#include <map_fragment>\n' + FACE + AGED + FACE_FINE).replace('void main() {', 'uniform float uFine; uniform vec3 uSkin;\nvoid main() {'); s.uniforms.uFine = fine; s.uniforms.uSkin = { value: m.color }; s.vertexShader = s.vertexShader.replace('#include <beginnormal_vertex>', '#include <beginnormal_vertex>\nobjectNormal = normalize(mix(objectNormal, normalize(position + uAt - vec3(0., 1.585, -.015)), .88));'); }
    if (wear) dressed(s, wear, fit, sewn);
    if (head) hairFine(s, fine, head);
    if (cloth) s.fragmentShader = s.fragmentShader.replace('#include <map_fragment>', CLOTH);
    const was = 'vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance;';
    if (!s.fragmentShader.includes(was)) throw new Error('three.js の版が変わり、塗り方を差し込めない');
    s.fragmentShader = s.fragmentShader.replace(was, `vec3 outgoingLight = mix(diffuseColor.rgb * uShade * uShadeK, diffuseColor.rgb * uLit, clamp(gLit, 0., 1.)) + uRim * gBack * uRimK * (.35 + diffuseColor.rgb);${flush ? ` { float g = clamp(gLit, 0., 1.); outgoingLight *= mix(vec3(1.), vec3(1.05, .86, .82), 4. * g * (1. - g) * ${flush.toFixed(2)}); }` : ''}`);
  };
  m.customProgramCacheKey = () => `cel${cloth}${!!sway}${sink}${dusk}${!!cut}${!!aged}${wear}${sewn}${!!head}${flush}`;
  return m;
}
const swayed = v => v.replace('#include <common>', '#include <common>\nattribute float _sway; uniform vec3 uSway;').replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed += uSway * _sway;');

// 帽子の中の髪を消す。cut より上は描かない
const trimmed = (s, cut) => { s.uniforms.uCut = cut; s.vertexShader = 'varying float vCut;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvCut = position.y;'); s.fragmentShader = 'uniform float uCut; varying float vCut;\n' + s.fragmentShader.replace('void main() {', 'void main() { if (vCut > uCut) discard;'); };

// 奥行きの比べだけ、少し奥にあることにする。重ね着の下の服がもぐって見えないように
const sunk = (v, by) => v.replace('#include <project_vertex>', `#include <project_vertex>\n{ vec4 far = projectionMatrix * (mvPosition - vec4(0., 0., ${by.toFixed(3)}, 0.)); gl_Position.z = far.z / far.w * gl_Position.w; }`);

// 裏面を押し出した輪郭線。遠くても近くても同じくらいの太さに見せる
export function ink(k = 1, { color = 0x2a1f2c, sway = null, sink = 0, cut = null, hem = 0 } = {}) {
  const m = new THREE.MeshBasicMaterial({ color, side: THREE.BackSide });
  m.onBeforeCompile = s => {
    if (sway) { s.uniforms.uSway = sway; s.vertexShader = swayed(s.vertexShader); }
    if (cut) trimmed(s, cut);
    s.vertexShader = s.vertexShader.replace('#include <skinning_vertex>', `float away = clamp(length((modelViewMatrix * vec4(0., .9, 0., 1.)).xyz), 1.2, 16.);
      transformed += normalize(normal) * away * ${(k * .00105).toFixed(6)};
      #include <skinning_vertex>`);
    if (sink) s.vertexShader = sunk(s.vertexShader, sink);
    if (hem) { s.uniforms.uHemY = { value: hem }; s.vertexShader = 'varying float vHem;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvHem = position.y;'); s.fragmentShader = 'uniform float uHemY; varying float vHem;\n' + s.fragmentShader.replace('void main() {', 'void main() { if (vHem < uHemY) discard;'); }
  };
  m.customProgramCacheKey = () => `ink${hem}${k}${!!sway}${sink}${!!cut}`;
  return m;
}
