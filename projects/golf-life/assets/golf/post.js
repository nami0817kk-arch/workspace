'use strict';
// 仕上げ。1こまを広い明るさのまま別の紙に描き、にじむ光・朝夕の光の筋・色の調子を足して画面へ出す
const post = (() => {
  const half = { type: T.HalfFloatType, depthBuffer: false }, full = new T.WebGLRenderTarget(4, 4, { type: T.HalfFloatType, samples: 4 }), A = new T.WebGLRenderTarget(4, 4, half), B = new T.WebGLRenderTarget(4, 4, half), C = new T.WebGLRenderTarget(4, 4, half), D = new T.WebGLRenderTarget(4, 4, half);
  const U = { from: { value: null }, wide: { value: null }, glowT: { value: null }, step1: { value: new T.Vector2() }, sunAt: { value: new T.Vector3() }, ray: { value: 0 }, look: { value: new T.Vector4() }, low: { value: new T.Vector3() }, high: { value: new T.Vector3() }, time };
  const make = f => new T.ShaderMaterial({ depthTest: false, depthWrite: false, toneMapped: false, uniforms: U, vertexShader: 'varying vec2 u; void main() { u = position.xy * .5 + .5; gl_Position = vec4(position.xy, 0., 1.); }', fragmentShader: 'varying vec2 u; uniform sampler2D from, wide, glowT; uniform vec2 step1; uniform vec3 sunAt, low, high; uniform vec4 look; uniform float ray, time;\n' + f });
  const pick = make('void main() { vec3 c = vec3(0.); for (int i = 0; i < 4; i++) { vec3 a = texture2D(from, u + step1 * (vec2(mod(float(i), 2.), floor(float(i) * .5)) * 2. - 1.)).rgb; if (a.r + a.g + a.b < 1e4) c += min(a, vec3(4.)); } c *= .25; float l = max(c.r, max(c.g, c.b)); gl_FragColor = vec4(c * smoothstep(.72, 1.25, l), 1.); }');
  const blur = make('void main() { vec3 c = texture2D(from, u).rgb * .227; c += (texture2D(from, u + step1 * 1.385).rgb + texture2D(from, u - step1 * 1.385).rgb) * .316; c += (texture2D(from, u + step1 * 3.231).rgb + texture2D(from, u - step1 * 3.231).rgb) * .0703; gl_FragColor = vec4(c, 1.); }');
  const last = make(`
    void main() { vec3 c = texture2D(from, u).rgb, g = texture2D(glowT, u).rgb * .55 + texture2D(wide, u).rgb * .75; c += g * look.x;
      if (ray > 0.) { vec2 d = (sunAt.xy - u) / 18.; vec2 p = u + d * fract(sin(dot(gl_FragCoord.xy, vec2(12.99, 78.23))) * 43758.5); vec3 s = vec3(0.); float w = 1.; for (int i = 0; i < 18; i++) { s += texture2D(glowT, clamp(p, .002, .998)).rgb * w; w *= .93; p += d; } c += s / 18. * ray; }
      c = mix(c * 12.92, 1.055 * pow(max(c, 0.), vec3(.41667)) - .055, step(.0031308, c));
      c = mix(c, c * c * (3. - 2. * c), look.y * step(c, vec3(1.))); float l = dot(c, vec3(.3, .59, .11)); c = mix(vec3(l), c, look.z); c *= mix(low, high, smoothstep(.1, .85, l));
      vec2 v = (u - vec2(.5, .52)) * vec2(.9, 1.); c *= 1. - look.w * smoothstep(.12, .52, dot(v, v) * 1.6);
      gl_FragColor = vec4(c + (fract(sin(dot(gl_FragCoord.xy, vec2(41.3, 289.1))) * 9731.7) - .5) / 255., 1.); }`);
  const s = new T.Scene(), c = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1), q = new T.Mesh(new T.PlaneGeometry(2, 2), blur); q.frustumCulled = false; s.add(q); const v = new T.Vector3();
  const pass = (m, from, to, x = 0, y = 0) => { q.material = m; U.from.value = from.texture; U.step1.value.set(x, y); gl.setRenderTarget(to); gl.render(s, c); };
  return {
    size(w, h) { full.setSize(w, h); const a = Math.ceil(w / 4), b = Math.ceil(h / 4), e = Math.ceil(w / 16), f = Math.ceil(h / 16); A.setSize(a, b); B.setSize(a, b); C.setSize(e, f); D.setSize(e, f); },
    mood(m) { U.look.value.set(...m.look); U.low.value.set(...m.low); U.high.value.set(...m.high); this.ray = m.ray; },
    draw() {
      gl.setRenderTarget(full); gl.render(scene, cam);
      pass(pick, full, A, 1 / full.width, 1 / full.height); pass(blur, A, B, 1 / A.width); pass(blur, B, A, 0, 1 / A.height); pass(blur, A, D, 2 / A.width); pass(blur, D, C, 0, 1 / C.height); pass(blur, C, D, 1.6 / C.width); pass(blur, D, C, 0, 1.6 / C.height);
      v.copy(cam.position).addScaledVector(sunDir.value, 500).project(cam); const front = cam.getWorldDirection(fwdV).dot(sunDir.value), out = max(abs(v.x), abs(v.y)); U.sunAt.value.set(v.x * .5 + .5, v.y * .5 + .5, 0); U.ray.value = front > .2 ? this.ray * smooth(3.4, 1.2, out) : 0;
      U.glowT.value = A.texture; U.wide.value = C.texture; pass(last, full, null);
    },
  };
})();
setMood('noon');
