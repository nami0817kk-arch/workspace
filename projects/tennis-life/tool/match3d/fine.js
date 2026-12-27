// 近くで映るときだけ使う、細かい塗り。uFine が 1 の人にだけ効く（試合中は 0 のまま、軽い塗りで描く）。
// 顔の場所は素の姿勢の男性の寸法（目 1.603・鼻先 1.572・口 1.538）。
import * as THREE from 'three';

const NOISE = /* glsl */`float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); } float n1(float x) { float i = floor(x), f = fract(x); return mix(h1(i), h1(i + 1.), f * f * (3. - 2. * f)); }`;

// 顔。元の絵の鼻と口の線を消し、影・つや・色みを重ねて描き直す
export const FACE_FINE = /* glsl */`if (uFine > .5) {
  float ax = abs(vAt.x), x = vAt.x, y = vAt.y, front = step(0., vAt.z); vec3 base = uSkin, c = diffuseColor.rgb;
  float nose = exp(-pow(ax / .009, 4.) - pow((y - 1.572) / .017, 4.)) * front, lips = exp(-pow(ax / .030, 6.) - pow((y - 1.5335) / .012, 4.)) * front;
  c = mix(c, base * vec3(1., .905, .82), max(nose, lips));
  // 目のまわりのくぼみ・ほお・額の生え際・あごの下
  float sock = exp(-pow((ax - .032) / .026, 2.) - pow((y - 1.617) / .012, 2.)) * front, ck = exp(-pow((ax - .046) / .016, 2.) - pow((y - 1.573) / .010, 2.)) * front;
  c *= mix(vec3(1.), vec3(.96, .80, .76), sock * .55); c *= mix(vec3(1.), vec3(1.03, .84, .82), ck * .62);
  c *= mix(vec3(1.), vec3(.93, .76, .76), smoothstep(.052, .078, ax) * smoothstep(1.60, 1.555, y) * .45);
  // 鼻。片側の影・鼻の下・鼻すじと先の光
  float wide = .0022 + .0042 * smoothstep(1.590, 1.567, y), shade = smoothstep(-.0006, .0010, -x) * (1. - smoothstep(wide - .0012, wide + .0010, -x)) * smoothstep(1.5665, 1.5700, y + x * .25) * (1. - smoothstep(1.574, 1.593, y));
  float under = exp(-pow(ax / .0066, 4.) - pow((y - 1.5655 + ax * ax * 30.) / .0016, 2.)), hole = exp(-pow((ax - .0042) / .0016, 2.) - pow((y - 1.5662) / .0010, 2.));
  c *= mix(vec3(1.), vec3(.88, .66, .62), shade * .60 * front); c *= mix(vec3(1.), vec3(.80, .52, .48), max(under * .55, hole * .75) * front);
  c = mix(c, vec3(1., .985, .95), front * (.75 * (1. - smoothstep(.0011, .0023, length(vec2(x - .0014, (y - 1.5735) * .8)))) + .22 * exp(-pow((x - .0012) / .0014, 2.)) * smoothstep(1.576, 1.584, y) * (1. - smoothstep(1.596, 1.606, y))));
  // 口。上唇は薄い影、下唇は色とつや、合わせ目は端が細い線
  float mw = .0215, my = 1.5333 + .0003 * pow(ax / mw, 2.) - .0003 * exp(-pow(ax / .0035, 2.)), in_ = 1. - smoothstep(mw * .86, mw, ax);
  float up = in_ * smoothstep(my + .0044 * (1. - pow(ax / mw, 2.)) - .0010 * exp(-pow(ax / .003, 2.)) + .0004, my + .0030 * (1. - pow(ax / mw, 2.)) - .0002, y) * step(my, y), lo = in_ * step(y, my) * smoothstep(my - .0066 * (1. - pow(ax / (mw * .92), 2.)) - .0006, my - .0050 * (1. - pow(ax / (mw * .92), 2.)), y);
  c *= mix(vec3(1.), vec3(.93, .70, .68), up * .8 * front); c *= mix(vec3(1.), vec3(1., .76, .74), lo * .8 * front); c = mix(c, vec3(1., .95, .93), front * .38 * exp(-pow((x - .002) / .0062, 2.) - pow((y - my + .0029) / .0007, 2.)));
  c *= mix(vec3(1.), vec3(.86, .66, .62), front * .55 * exp(-pow(ax / .011, 2.) - pow((y - my + .0088) / .0015, 2.)));
  c = mix(c, vec3(.36, .13, .12), front * (1. - smoothstep(mw * .80, mw * 1.05, ax)) * exp(-pow((y - my) / (.00042 + .00062 * (1. - ax / mw * .8)), 2.)) * .92);
  // 二重の線
  float lid = 1.6215 - pow((ax - .034) / .0185, 2.) * .0052; c *= mix(vec3(1.), vec3(.62, .40, .38), front * .62 * smoothstep(.0185, .024, ax) * (1. - smoothstep(.046, .0535, ax)) * exp(-pow((y - lid) / .00055, 2.)));
  diffuseColor.rgb = c;
}`;

// 髪。束ごとの明暗、頭を一周するつや、毛先の透け
export function hairFine(s, fine, head) {
  s.uniforms.uFine = fine; s.uniforms.uHead = { value: head };
  s.vertexShader = 'varying vec3 vHair;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvHair = position;');
  s.fragmentShader = `varying vec3 vHair; uniform vec3 uHead; uniform float uFine; ${NOISE}\n` + s.fragmentShader.replace('#include <map_fragment>', /* glsl */`#include <map_fragment>
    if (uFine > .5) { vec3 d = vHair - uHead - vec3(0., .095, -.005); float a = atan(d.x, d.z), up = d.y / length(d), low = smoothstep(.02, -.09, d.y);
      float fine1 = n1(a * 70. + d.y * 30.), fine2 = n1(a * 190. - d.y * 60.), lock = n1(a * 17. + 3.);
      vec3 c = diffuse * mix(.88, 1.10, texture2D(map, vMapUv).r); c *= .50 + .20 * lock + .14 * fine1 + .06 * fine2; c = mix(c, c * 1.3 + vec3(.010, .008, .016), low * .7);
      float ring = .56 + .10 * (n1(a * 20.) - .5) + .05 * (fine1 - .5), w = .055 + .05 * n1(a * 13. + 9.), g = smoothstep(w, w * .35, abs(up - ring)) * smoothstep(.25, .55, n1(a * 24. + 5.) + .15 * fine2);
      c = mix(c, c * 2.4 + vec3(.11, .12, .19), g * .8); g = smoothstep(.05, .01, abs(up - ring + .17)) * smoothstep(.55, .8, n1(a * 44. + 1.)); c = mix(c, c * 1.6 + vec3(.05, .05, .07), g * .6);
      diffuseColor.rgb = c; }`);
}

// 目。白目には上まぶたの影、瞳は奥行きのある塗り
export function eyeFine(m, n, fine, tint) {
  m.onBeforeCompile = s => {
    s.uniforms.uFine = fine; s.uniforms.uTint = tint; s.vertexShader = 'varying vec3 vEye;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvEye = position;');
    s.fragmentShader = `varying vec3 vEye; uniform float uFine; uniform vec3 uTint; ${NOISE}\n` + s.fragmentShader.replace('#include <map_fragment>', '#include <map_fragment>\nif (uFine > .5) {' + (n === 'mouth' ? 'diffuseColor.rgb = mix(diffuseColor.rgb, vec3(.36, .13, .12), exp(-pow((vEye.y - 1.5333) / .0011, 4.)));' : n === 'white'
      ? 'diffuseColor.rgb = vec3(.93, .93, .95) * mix(vec3(1.), vec3(.60, .60, .74), smoothstep(1.603, 1.6135, vEye.y)); diffuseColor.rgb *= mix(vec3(1.), vec3(1., .86, .84), smoothstep(.040, .050, abs(vEye.x)) * .5);'
      : /* glsl */`vec2 q = vec2((vMapUv.x - (vMapUv.x < .5 ? .245 : .755)) / .112, (.5 - vMapUv.y) / .255); q.y = -q.y; float r = length(q), a = atan(q.x, q.y); 
        vec3 deep = uTint * .34, mid = uTint * 1.25, light = uTint * 1.7 + vec3(.10, .26, .34); float down = smoothstep(.40, -.62, q.y), ray = n1(a * 14.) * .6 + n1(a * 31. + 4.) * .4;
        vec3 c = mix(deep, mid, smoothstep(.40, -.25, q.y) * .85 + .15); c = mix(c, light, down * smoothstep(.95, .55, r) * smoothstep(.25, .6, r) * (.55 + .6 * ray) * .85);
        c *= 1. - .30 * ray * smoothstep(.35, .7, r) * (1. - down); c = mix(c, deep * .55, smoothstep(.76, .92, r)); c = mix(c, deep * .30, 1. - smoothstep(.30, .37, r)); c = mix(c, light * .75, (smoothstep(.36, .39, r) - smoothstep(.41, .47, r)) * .35 * down);
        c *= mix(vec3(1.), vec3(.46, .44, .62), smoothstep(.12, .66, q.y)); c = mix(c, vec3(.75, .88, 1.), .55 * (1. - smoothstep(.10, .16, length((q - vec2(.36, -.52)) * vec2(1., 1.3)))));
        diffuseColor.rgb = c;`) + '}');
  }; m.customProgramCacheKey = () => 'eye' + n; return m;
}

// 前髪が顔に落とす影。顔の写った所にだけ、髪を右下へずらして1度だけ重ねる
export function hairShadow() {
  const m = new THREE.MeshBasicMaterial({ color: new THREE.Color(.84, .66, .68), blending: THREE.MultiplyBlending, premultipliedAlpha: true, transparent: true, depthWrite: false, side: THREE.DoubleSide, stencilWrite: true, stencilRef: 1, stencilFunc: THREE.EqualStencilFunc, stencilZPass: THREE.IncrementStencilOp });
  m.onBeforeCompile = s => { s.vertexShader = s.vertexShader.replace('#include <project_vertex>', 'vec4 mvPosition = modelViewMatrix * vec4(transformed, 1.); mvPosition.xy += vec2(.0045, -.0105); gl_Position = projectionMatrix * mvPosition;'); }; m.customProgramCacheKey = () => 'hairShadow'; return m;
}
export const stencil = (m, ref) => Object.assign(m, { stencilWrite: true, stencilRef: ref, stencilFunc: THREE.AlwaysStencilFunc, stencilZPass: THREE.ReplaceStencilOp });

// 近くの主人公の顔立ち。目じりを上げ、鼻すじを通し、あごを締める
export function sculpt(v, n) {
  const g = (x, a, w) => Math.exp(-(((x - a) / w) ** 2)), ax = Math.abs(v.x), sm = (x, a, b) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
  v.y -= (v.y - 1.602) * .10 * g(v.y, 1.602, .024); v.y += .0022 * sm(ax, .026, .052) * g(v.y, 1.606, .016);
  if (n === 'brow') v.y = 1.632 + (v.y - 1.632) * 1.35 - .0035 + (.040 - ax) * -.02;
  const d = 1.585 - v.y; if (d > 0 && v.z > -.02) { v.y -= d * .055; v.x *= 1 - .045 * sm(d, .030, .062) + .03 * g(d, .022, .016); }
  if (n === 'face') { v.z += .0050 * g(v.x, 0, .0062) * sm(v.y, 1.562, 1.572) * (1 - sm(v.y, 1.590, 1.612)) + .0016 * g(v.x, 0, .016) * g(v.y, 1.5345, .005); v.z -= .0016 * g(ax, .034, .016) * g(v.y, 1.590, .008); }
}
