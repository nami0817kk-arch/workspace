// 服の絵。素の姿勢での場所から、縫い目・しわ・ファスナー・切り替えを描く（絵の画素に縛られないので、寄っても荒れない）。
// 場所は男性の寸法（肩 1.405・腰 1.008・手首 .615）。女性は uFit で合わせる。
// height はしわの高さ（m）。法線を傾け、影の境目がしわに沿うようにする。
const TOOLS = /* glsl */`
uniform vec3 uFit; varying vec3 vWear;
float hash3(vec3 p) { p = fract(p * .3183 + .1); p *= 17.; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float puff(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3. - 2. * f); return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
float rule(float d, float w) { float a = fwidth(d) * .8; return (1. - smoothstep(w - a, w + a, abs(d))) * clamp(w * 2.5 / max(a, 1e-6), 0., 1.); }
float side(float d) { float a = fwidth(d) * .8 + 1e-6; return smoothstep(-a, a, d); }
float dash(float u) { return step(.38, fract(u)); }
// しわ1本ずつの形。谷が細く、山が広い
float crease(float u) { float s = .5 + .5 * sin(u); return s * s * (3. - 2. * s); }
`;
const PART = {
  shirt: /* glsl */`
    float ax = abs(P.x), th = atan(P.x, P.z - .018), ft = side(P.z - .02), arm = side(ax - .163), body = 1. - arm, n = puff(P * 13. + 3.);
    float panel = body * side(.25 + .16 * smoothstep(1.28, .92, P.y) - abs(abs(th) - 1.62)) * side(1.335 - P.y), cuff = side(ax - .284);
    trim = max(panel * PANEL, cuff);
    seam = max(rule(ax - .163, .0011), max(rule(ax - .278, .0009) * dash(atan(P.y - 1.397, P.z) * 16.), rule(P.y - .926, .0009) * dash(th * 34.) * body));
    seam = max(seam, rule(.25 + .16 * smoothstep(1.28, .92, P.y) - abs(abs(th) - 1.62), .012) * body * side(1.335 - P.y) * PANEL);
    float lap = ft * side(P.y - 1.325); seam = max(seam, lap * max(rule(abs(P.x) - .0145, .0009), side(.0145 - ax) * rule(P.y - 1.3265, .0011)));
    float by = abs(P.y - 1.398) - .026, bt = length(vec2(P.x, by)); dot_ = ft * side(.0052 - bt); seam = max(seam, ft * rule(bt - .0056, .0009));
    // わきから胸へ、腰から斜めへ、すそはたてに
    float pit = exp(-pow(length(vec2(ax - .150, (P.y - 1.29) * .8)) / .085, 2.)), low = smoothstep(1.20, .95, P.y);
    h = body * (pit * .0075 * crease((ax * .75 + (P.y - 1.29)) * 118. + n * 3.) + low * .0085 * crease(th * 6.5 + n * 5. + P.y * 6.) + .0045 * smoothstep(.16, .02, abs(P.y - 1.06)) * crease((P.y - ax * .55) * 74. + n * 5.));
    h += arm * .006 * crease(ax * 64. + n * 5. + (P.y - 1.40) * 28.) * smoothstep(.30, .19, ax);
    ao = .16 * smoothstep(1.425, 1.47, P.y) * body + .10 * low;`,
  jacket: /* glsl */`
    float ax = abs(P.x), th = atan(P.x, P.z - .018), ft = side(P.z - .02), arm = side(ax - .168), body = 1. - arm, n = puff(P * 12. + 7.), phi = atan(P.z - .004, P.y - 1.397);
    float yoke = P.y - 1.336 - ax * .16;
    float knit = max(side(ax - .548), side(.948 - P.y) * body);
    trim = max(side(ax - .10) * (rule(phi - .02, .20) + rule(phi - .40, .035) + rule(phi + .36, .035)) * side(.548 - ax) * step(1.33, P.y), body * rule(yoke, .0032) * side(.104 - ax));
    vec2 q = vec2(ax - .098, P.y - 1.015); float along = q.x * -.42 + q.y * .91, off = q.x * .91 + q.y * .42; float pk = ft * body * side(.052 - abs(along)); trim = max(trim, pk * rule(off, .0026)); seam = pk * max(rule(off - .0045, .0012), rule(off + .0045, .0009));
    seam = max(seam, max(rule(ax - .168, .0012), max(rule(ax - .548, .0013), rule(P.y - .948, .0013) * body)));
    seam = max(seam, body * side(.104 - ax) * (rule(yoke - .0052, .0008) + rule(yoke + .0052, .0008)));
    // ファスナー
    float zip = ft * side(.0052 - ax) * body, mid = ft * body * rule(ax - .0165, .0009) * dash(P.y * 170.); seam = max(seam, mid); metal = zip * (.55 + .45 * step(.5, fract(P.y * 190. + step(0., P.x) * .5))); metal = max(metal, ft * side(.0048 - ax) * side(.013 - abs(P.y - 1.425)));
    float pit = exp(-pow(length(vec2(ax - .155, (P.y - 1.29) * .8)) / .09, 2.)), low = smoothstep(1.16, .97, P.y), elbow = exp(-pow((ax - .37) / .075, 2.));
    h = (1. - knit) * (body * (pit * .010 * crease((ax * .75 + (P.y - 1.29)) * 96. + n * 3.) + low * .0095 * crease(th * 7. + n * 5.) + .0055 * smoothstep(.18, .03, abs(P.y - 1.10)) * crease((P.y - ax * .5) * 62. + n * 6.))
      + arm * (elbow * .0095 * crease(ax * 88. + n * 4. + sin(phi) * 1.6) + .0055 * crease(ax * 44. + n * 6. + phi) + .007 * smoothstep(.45, .54, ax) * crease(ax * 105. + n * 3.)));
    h += knit * .0035 * crease(mix(th * 46., phi * 22., arm)); ao = .14 * smoothstep(1.44, 1.50, P.y) * body + knit * .06;`,
  // 編んだ上着。家や店の人が着る
  knit: /* glsl */`
    float ax = abs(P.x), th = atan(P.x, P.z - .018), ft = side(P.z - .02), arm = side(ax - .168), body = 1. - arm, n = puff(P * 12. + 7.), phi = atan(P.z - .004, P.y - 1.397);
    float rib = max(side(ax - .530), max(side(.965 - P.y) * body, body * ft * side(.016 - ax))), neck = body * side(P.y - (1.452 + ax * .35));
    rib = max(rib, neck); trim = neck * .0; vec2 b = vec2(P.x, mod(P.y - .99, .092) - .046); float bt = length(b); dot_ = body * ft * side(.0078 - bt); seam = body * ft * max(rule(bt - .0083, .0011), rule(ax - .016, .0011));
    seam = max(seam, max(rule(ax - .168, .0013), max(rule(ax - .530, .0013), rule(P.y - .965, .0013) * body)));
    // 縄の編み目
    float u = mix(abs(th) - .62, abs(phi) - .1, arm), v = mix(P.y, ax, arm), rope = side(.15 - abs(u)); float tw = sin(v * 150.) * .055; seam = max(seam, (1. - rib) * rope * max(rule(abs(u) - .135, .012), max(rule(u - tw, .012), rule(u + tw, .012))) * .7);
    float pit = exp(-pow(length(vec2(ax - .155, (P.y - 1.29) * .8)) / .09, 2.)), low = smoothstep(1.16, .97, P.y), elbow = exp(-pow((ax - .37) / .075, 2.));
    h = (1. - rib) * (body * (pit * .011 * crease((ax * .75 + (P.y - 1.29)) * 78. + n * 3.) + low * .009 * crease(th * 5. + n * 5.)) + arm * (elbow * .010 * crease(ax * 74. + n * 4. + sin(phi) * 1.6) + .008 * smoothstep(.43, .52, ax) * crease(ax * 84. + n * 3.)));
    h += rib * .0032 * crease(mix(th * 52., phi * 24., arm)); ao = .14 * smoothstep(1.44, 1.50, P.y) * body;`,
  shorts: /* glsl */`
    float s = P.x > 0. ? 1. : -1., lx = P.x * s - .07, th = atan(lx, P.z), n = puff(P * 13. + 11.), low = smoothstep(.95, .70, P.y);
    float cut_ = .17 + .55 * smoothstep(.86, .66, P.y) - abs(th - 1.57); trim = side(cut_) * side(P.y - .60);
    seam = max(rule(cut_, .014), max(rule(P.y - uHem - .022, .0010) * dash(th * 26.), rule(P.x, .0011) * step(0., P.z) * step(.80, P.y)));
    h = low * .0095 * crease(th * 4.5 + n * 5. + P.y * 7.) + .0075 * exp(-pow(length(vec2(lx + .055, P.y - .885)) / .085, 2.)) * crease((P.y + lx * 1.1) * 92. + n * 3.);
    ao = .16 * smoothstep(.86, .98, P.y);`,
  pants: /* glsl */`
    float s = P.x > 0. ? 1. : -1., lx = P.x * s - .075, th = atan(lx, P.z), n = puff(P * 12. + 5.);
    trim = rule(th - 1.57, .16); seam = max(rule(abs(th - 1.57) - .24, .02), max(rule(P.x, .0011) * step(0., P.z) * step(.80, P.y), rule(P.y - .112, .0011) * dash(th * 22.)));
    float knee = exp(-pow((P.y - .56) / .085, 2.)), foot = smoothstep(.30, .12, P.y);
    h = knee * .008 * crease((P.y + abs(lx) * .5) * 86. + n * 4.) + foot * .010 * crease((P.y + lx * .5) * 74. + n * 4.) + .0055 * crease(th * 3. + n * 6. + P.y * 6.) + .008 * exp(-pow(length(vec2(lx + .055, P.y - .885)) / .085, 2.)) * crease((P.y + lx * 1.1) * 92. + n * 3.);
    ao = .14 * smoothstep(.88, 1.0, P.y);`,
};
// 仕立てた服（fine.glb）。しわは形にあるので描かず、谷を暗く、山を明るくする。近ければ編み目も見せる
const SEWN = 'h = 0.; ao = 0.; dot_ = 0.;', VALE = ` { float f = vFold, near = clamp(1. - fwidth(P.y) * 900., 0., 1.); diffuseColor.rgb *= mix(vec3(1.), vec3(.70, .64, .78), smoothstep(.56, .64, f) * .75 + smoothstep(.66, .85, f) * .5); diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * 1.14 + .02, smoothstep(.44, .34, f)); diffuseColor.rgb *= 1. - near * .07 * step(0., sin(P.x * 2400.) * sin(P.y * 2400.)); }`;
PART.collar = 'trim = rule(P.y - .915, .012) + side(.018 - abs(abs(P.x - .5) - .478)) * step(.35, P.y) * step(P.y, .927) * 0.; seam = rule(P.y - .965, .006) * dash(P.x * 120.);';
PART.button = 'seam = 1. - smoothstep(.0, .5, abs(vFold - .75) * 8.) ; seam *= .45;';
// 男性の寸法でのすそ。ここより下は描かず、まっすぐに見せる
export const HEM = { shirt: .905, shorts: .664 };

// cel の仕上げに重ねる
export function dressed(s, kind, fit, sewn = false) {
  s.uniforms.uFit = { value: fit }; s.uniforms.uHem = { value: HEM[kind] ?? 0 };
  s.vertexShader = 'uniform vec3 uFit; varying vec3 vWear;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvWear = vec3(position.x * uFit.x, position.y * uFit.y + uFit.z, position.z);');
  if (sewn) s.vertexShader = 'attribute vec3 _pat; attribute float _fold; varying float vFold;\n' + s.vertexShader.replace(/vWear = vec3\(.*?\);/, 'vWear = _pat * 2.; vFold = _fold;');
  s.fragmentShader = `uniform float uHem; ${sewn ? 'varying float vFold;' : ''}\n` + s.fragmentShader.replace('void main() {', `${TOOLS}\nvoid main() { ${sewn ? '' : 'if (vWear.y < uHem) discard;'}`)
    .replace('#include <map_fragment>', `vec3 P = vWear; float trim = 0., seam = 0., dot_ = 0., metal = 0., h = 0., ao = 0.; { ${PART[kind].replaceAll('PANEL', sewn ? 'step(P.y, 1.235)' : '1.')} } ${sewn ? SEWN : ''}
      diffuseColor.rgb = mix(diffuseColor.rgb, uTrim, clamp(trim, 0., 1.)); diffuseColor.rgb = mix(diffuseColor.rgb, mix(uTrim, vec3(.96), .5), dot_); diffuseColor.rgb = mix(diffuseColor.rgb, vec3(.80, .82, .86) * (.45 + .55 * metal), step(.01, metal));
      diffuseColor.rgb *= (1. - ao) * mix(vec3(1.), vec3(.56, .54, .64), clamp(seam, 0., 1.) * .8);${sewn ? VALE : ''}`)
    .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
      { vec3 dx = dFdx(-vViewPosition), dy = dFdy(-vViewPosition), r1 = cross(dy, normal), r2 = cross(normal, dx); float det = dot(dx, r1); vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2); vec3 was = normal; normal = normalize(abs(det) * normal - g * 1.15); diffuseColor.rgb *= 1. - .20 * smoothstep(.10, .20, was.y - normal.y); }`);
}
