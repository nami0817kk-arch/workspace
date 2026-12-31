// 必殺技の力。球・打つ人・弾んだ所から、技ごとの炎や水や雪を出す。
// 1つの点の群れ（粒）と、輪・光の柱・三日月だけで作る。暗い幕を1枚はさみ、技だけを明るく浮かせる。
import * as THREE from 'three';

const V = (x, y, z) => new THREE.Vector3(x, y, z), rand = (a, b) => a + Math.random() * (b - a);
// a 明るい色 b 濃い色 shape 粒の形（0 丸 1 星 2 羽根 3 しずく） dark 幕の濃さ d 球の届く秒 h 高さ bend 横への曲がり up 粒の昇り方 size 粒の大きさ rate 1秒の粒
export const ARTS = {
  untouchable: { a: 0xfff3b8, b: 0x6a5cff, shape: 1, dark: .62, d: .4, h: .1, bend: 0, up: .4, size: .3, rate: 260, slow: .5 },
  stepIn: { a: 0xc8f8ff, b: 0x1c8fd0, shape: 3, dark: .5, d: .46, h: .15, bend: 0, up: 1.6, size: .2, rate: 240, slow: .6 },
  backFlash: { a: 0xf0e8ff, b: 0x8a4dff, shape: 0, dark: .6, d: .74, h: .5, bend: 4.4, up: .1, size: .22, rate: 200, slow: .7 },
  impossibleGet: { a: 0xdcffe8, b: 0x1fbf86, shape: 0, dark: .42, d: .56, h: .9, bend: -1.6, up: 1.2, size: .24, rate: 240, slow: .6 },
  runningWinner: { a: 0xffd36a, b: 0xff2d00, shape: 0, dark: .5, d: .48, h: .3, bend: 0, up: 2.4, size: .5, rate: 330, slow: .6 },
  twentyBalls: { a: 0xb8e6ff, b: 0x1466e0, shape: 3, dark: .45, d: .62, h: .7, bend: 0, up: 1.4, size: .26, rate: 220, slow: .8 },
  fingertip: { a: 0xffffff, b: 0x9ad8ff, shape: 2, dark: .4, d: 1.5, h: 1.7, bend: 0, up: -.35, size: .22, rate: 120, slow: .9 },
  deepBreath: { a: 0xffffff, b: 0xaab6c8, shape: 0, dark: .78, d: .5, h: .3, bend: 0, up: .05, size: .1, rate: 90, slow: .35 },
};
const N = 1100;

export class Power {
  constructor(scene) {
    const g = this.g = new THREE.BufferGeometry(); this.pos = new Float32Array(N * 3); this.col = new Float32Array(N * 3); this.siz = new Float32Array(N); this.alp = new Float32Array(N); this.rot = new Float32Array(N);
    for (const [k, v, n] of [['position', this.pos, 3], ['tint', this.col, 3], ['size', this.siz, 1], ['alpha', this.alp, 1], ['spin', this.rot, 1]]) g.setAttribute(k, new THREE.BufferAttribute(v, n));
    this.u = { shape: { value: 0 }, high: { value: 800 } };
    this.dots = new THREE.Points(g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: this.u,
      vertexShader: 'attribute vec3 tint; attribute float size, alpha, spin; uniform float high; varying vec3 c; varying float a, r; void main() { c = tint; a = alpha; r = spin; vec4 p = modelViewMatrix * vec4(position, 1.); gl_Position = projectionMatrix * p; gl_PointSize = alpha > 0. ? clamp(size * high / -p.z, 1., 260.) : 0.; }',
      fragmentShader: `uniform float shape; varying vec3 c; varying float a, r; void main() { vec2 q = (gl_PointCoord - .5) * 2.; float s = sin(r), k = cos(r); q = mat2(k, -s, s, k) * q; float d = length(q), v;
        if (shape < .5) v = pow(max(0., 1. - d), 1.6);
        else if (shape < 1.5) v = max(0., 1. - d) * (.35 + min(3., .05 / (abs(q.x * q.y) + .012)));
        else if (shape < 2.5) v = smoothstep(1., .55, length(vec2(q.x * 2.6 + q.y * q.y * .5, q.y)));
        else v = smoothstep(1., .2, length(vec2(q.x * 2.2, q.y + .15)));
        gl_FragColor = vec4(c, v * a); 
        #include <colorspace_fragment>
      }` }));
    this.dots.frustumCulled = false; this.dots.renderOrder = 62; scene.add(this.dots);
    this.list = Array.from({ length: N }, () => ({ k: 1, v: V(0, 0, 0) })); this.i = 0;
    // 暗い幕。技より先に描く
    this.veil = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({ transparent: true, depthTest: false, depthWrite: false, uniforms: { o: { value: 0 }, c: { value: new THREE.Color() } }, vertexShader: 'void main() { gl_Position = vec4(position.xy, 0., 1.); }', fragmentShader: 'uniform float o; uniform vec3 c; void main() { gl_FragColor = vec4(c, o); }' })); this.veil.frustumCulled = false; this.veil.renderOrder = 50; this.veil.visible = false; scene.add(this.veil);
    const flat = o => new THREE.MeshBasicMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, opacity: o, fog: false });
    this.rings = Array.from({ length: 14 }, () => { const m = new THREE.Mesh(new THREE.RingGeometry(.86, 1, 64), flat(1)); m.renderOrder = 61; m.visible = false; scene.add(m); return { m, k: 1 }; }); this.ri = 0;
    this.moons = Array.from({ length: 6 }, () => { const s = new THREE.Shape(); s.absarc(0, 0, 1, -1.25, 1.25, false); s.absarc(-.42, 0, 1.03, 1.05, -1.05, true); const m = new THREE.Mesh(new THREE.ShapeGeometry(s, 40), flat(1)); m.renderOrder = 61; m.visible = false; scene.add(m); return { m, k: 1, v: V(0, 0, 0) }; }); this.mi = 0;
    // 弾んだ所に立つ光の柱
    this.pole = new THREE.Mesh(new THREE.CylinderGeometry(1, 1, 1, 40, 1, true).translate(0, .5, 0), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { c: { value: new THREE.Color() }, o: { value: 0 } }, vertexShader: 'varying float y, f; void main() { y = position.y; f = abs(normalize(normalMatrix * normal).z); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }', fragmentShader: 'uniform vec3 c; uniform float o; varying float y, f; void main() { gl_FragColor = vec4(c, o * pow(1. - y, 1.7) * f * f); }' })); this.pole.renderOrder = 61; this.pole.visible = false; scene.add(this.pole); this.pk = 1;
    this.shot = null; this.level = 0; this.owe = 0; this.dim = 0; this.sway = 0; this.a = new THREE.Color(); this.b = new THREE.Color();
  }
  get on() { return !!this.shot; }
  start(shot, level) { this.shot = shot; this.art = ARTS[shot]; this.level = level; this.a.set(this.art.a); this.b.set(this.art.b); this.u.shape.value = this.art.shape; this.veil.material.uniforms.c.value.set(this.b).multiplyScalar(.09); this.owe = this.beat = 0; }
  // 消えるのは、出ている粒が終わってから
  fade() { this.shot = null; }
  clear() { this.shot = null; this.dim = 0; this.veil.visible = this.pole.visible = false; for (const p of this.list) p.k = 1; for (const r of [...this.rings, ...this.moons]) { r.k = 1; r.m.visible = false; } }
  dot(at, v, life, size, mix = .35 + Math.random() * .65) { const p = this.list[this.i = (this.i + 1) % N], i = this.i; p.k = 0; p.life = life; p.v.copy(v); p.size = size; p.turn = rand(-3, 3); this.pos.set([at.x, at.y, at.z], i * 3); this.col.set([this.a.r + (this.b.r - this.a.r) * mix, this.a.g + (this.b.g - this.a.g) * mix, this.a.b + (this.b.b - this.a.b) * mix], i * 3); this.rot[i] = this.art.shape === 1 ? 0 : rand(0, 6.28); }
  ring(at, to, life, { up = false, eye } = {}) { const r = this.rings[this.ri = (this.ri + 1) % this.rings.length]; r.k = 0; r.life = life; r.to = to; r.m.position.copy(at); if (up) r.m.lookAt(eye); else r.m.rotation.set(-Math.PI / 2, 0, 0); r.m.material.color.copy(this.a).lerp(this.b, .55); r.m.visible = true; r.m.scale.setScalar(.01); }
  moon(at, eye, size, life, turn) { const r = this.moons[this.mi = (this.mi + 1) % this.moons.length]; r.k = 0; r.life = life; r.to = size; r.m.position.copy(at); r.m.lookAt(eye); r.m.rotateZ(turn); r.m.material.color.copy(this.a).lerp(this.b, .45); r.m.visible = true; }
  // 打つ人のまわりに力が集まる。毎こま呼ぶ
  gather(p, dt) {
    if (!this.shot) return; const s = this.shot, n = this.owe += dt * (120 + this.level * 60); this.owe = n % 1;
    for (let i = 0; i < Math.floor(n); i++) {
      const a = Math.random() * 6.28, r = rand(.5, 1.5), at = V(p.pos.x + Math.cos(a) * r, rand(.02, .5), p.pos.z + Math.sin(a) * r);
      const v = s === 'impossibleGet' || s === 'backFlash' ? V(-Math.sin(a) * 3.4, rand(.8, 2.4), Math.cos(a) * 3.4) : s === 'fingertip' ? V(rand(-.3, .3), rand(-.4, .3), rand(-.3, .3)) : s === 'untouchable' ? V(-Math.cos(a) * r * 1.6, rand(1.6, 3.4), -Math.sin(a) * r * 1.6) : V(-Math.cos(a) * .5, rand(1.2, 3.2), -Math.sin(a) * .5);
      if (s === 'fingertip' || s === 'deepBreath') at.y = rand(.2, 2.6); this.dot(at, v, rand(.35, .8), this.art.size * rand(.5, 1.1));
    }
    this.beat -= dt; if (this.beat <= 0 && s !== 'fingertip') { this.beat = s === 'deepBreath' ? .5 : .26; this.ring(V(p.pos.x, .04, p.pos.z), 1.5 + this.level * .5, .5); }
  }
  // 球を打ち出した瞬間
  burst(at, eye) {
    if (!this.shot) return; this.ring(at, .9 + this.level * .3, .4, { up: true, eye }); this.ring(at, 1.5 + this.level * .4, .6, { up: true, eye });
    for (let i = 0; i < 60 + this.level * 40; i++) { const a = Math.random() * 6.28, b = rand(-1, 1), v = rand(2, 7); this.dot(at, V(Math.cos(a) * v, b * v * .7 + 1, Math.sin(a) * v), rand(.25, .7), this.art.size * rand(.6, 1.4)); }
    if (this.shot === 'backFlash') for (let i = 0; i <= this.level + 1; i++) this.moon(at, eye, .45 + i * .2, .45 + i * .1, i * 1.1 - .4);
  }
  // 飛んでいる球のうしろ
  trail(ball, eye, dt) {
    if (!this.shot) return; const p = ball.m.position, r = this.art, s = this.shot, n = this.owe += dt * r.rate * (.5 + this.level * .3); this.owe = n % 1;
    for (let i = 0; i < Math.floor(n); i++) {
      const j = s === 'runningWinner' ? .16 : s === 'fingertip' ? .7 : s === 'impossibleGet' ? .5 : .1, at = V(p.x + rand(-j, j), Math.max(.05, p.y + rand(-j, j)), p.z + rand(-j, j) - i * .02);
      this.dot(at, V(rand(-.5, .5), r.up * rand(.4, 1.2), rand(-.5, .5)), rand(.3, .8) * (s === 'fingertip' ? 2.4 : 1), r.size * rand(.45, 1.2));
    }
    this.beat -= dt; if (this.beat > 0) return; this.beat = { stepIn: .07, twentyBalls: .14, impossibleGet: .06, backFlash: .09, untouchable: .08 }[s] ?? .16;
    if (s === 'stepIn' || s === 'twentyBalls') this.ring(V(p.x, .04, p.z), s === 'stepIn' ? 1.3 : 3.2, .7);
    if (s === 'impossibleGet' || s === 'untouchable') this.ring(p, .7 + this.level * .25, .32, { up: true, eye });
    if (s === 'backFlash') this.moon(p, eye, .55 + this.level * .16, .34, rand(-.5, .5));
    if (s === 'runningWinner') this.ring(V(p.x, .04, p.z), .7, .5);
  }
  // 弾んだ所
  land(at) {
    if (!this.shot) return; const s = this.shot, soft = s === 'fingertip', water = s === 'stepIn' || s === 'twentyBalls', wind = s === 'impossibleGet', k = 1 + this.level * .35; for (let i = 0; i < (soft || s === 'runningWinner' ? 2 : water ? 6 : s === 'deepBreath' ? 1 : 3); i++) this.ring(V(at.x, (wind ? .4 + i * .7 : .05 + i * .004), at.z), (soft ? 1.1 : wind ? 1 + i * .5 : 1.4 + i * .8) * k, .5 + i * (water ? .2 : .14));
    if (s === 'backFlash') for (let i = 0; i < 3 + this.level; i++) this.moon(V(at.x, .5 + i * .25, at.z), V(at.x, 1, at.z - 20), .9 + i * .4, .5 + i * .12, i * 2.1);
    for (let i = 0; i < (soft ? 50 : s === 'deepBreath' ? 12 : 120) * k; i++) { const a = Math.random() * 6.28, v = rand(.4, soft ? 1.2 : 5), up = rand(.6, soft ? 1.2 : 7) * k; this.dot(V(at.x + Math.cos(a) * .2, .08, at.z + Math.sin(a) * .2), wind ? V(-Math.sin(a) * v * 1.6, up, Math.cos(a) * v * 1.6) : V(Math.cos(a) * v, up, Math.sin(a) * v), rand(.4, 1.1), this.art.size * rand(.6, 1.5)); }
    if (s === 'untouchable' || s === 'runningWinner') { this.pole.position.set(at.x, 0, at.z); this.pole.material.uniforms.c.value.copy(this.b); this.pole.visible = true; this.pk = 0; }
  }
  update(dt, real, high) {
    this.u.high.value = high; const want = this.shot ? this.art.dark : 0; this.dim += (want - this.dim) * Math.min(1, real * (this.shot ? 9 : 4)); this.veil.visible = this.dim > .01; this.veil.material.uniforms.o.value = this.dim;
    // 時間を止めても粒は少し動かす
    const d = Math.max(dt, real * .25);
    this.dots.visible = false;
    for (let i = 0; i < N; i++) { const p = this.list[i]; if (p.k >= 1) { this.alp[i] = 0; continue; } this.dots.visible = true; p.k += d / p.life; p.v.y -= d * (this.art?.shape === 3 ? 6 : this.art?.shape === 2 ? .25 : 0); const j = i * 3; this.pos[j] += p.v.x * d; this.pos[j + 1] = Math.max(.03, this.pos[j + 1] + p.v.y * d); this.pos[j + 2] += p.v.z * d; p.v.multiplyScalar(Math.exp(-d * 1.8)); if (this.art?.shape !== 1) this.rot[i] += p.turn * d; this.siz[i] = p.size * (1 - p.k * .5); this.alp[i] = (this.art?.thick ?? .4) * (p.k < .15 ? p.k / .15 : Math.max(0, 1 - p.k) ** 1.2); }
    for (const k in this.g.attributes) this.g.attributes[k].needsUpdate = true;
    for (const r of this.rings) if (r.m.visible) { r.k += d / r.life; if (r.k >= 1) r.m.visible = false; else { r.m.scale.setScalar(r.to * (1 - (1 - r.k) ** 3)); r.m.material.opacity = .6 * (1 - r.k); } }
    for (const r of this.moons) if (r.m.visible) { r.k += d / r.life; if (r.k >= 1) r.m.visible = false; else { r.m.scale.setScalar(r.to * (.6 + .7 * r.k)); r.m.material.opacity = .7 * (1 - r.k ** 2); } }
    if (this.pole.visible) { this.pk += d / .7; if (this.pk >= 1) this.pole.visible = false; else { const w = (.35 + this.level * .15) * (1 - this.pk * .6); this.pole.scale.set(w, 6 + this.level * 3, w); this.pole.material.uniforms.o.value = .75 * (1 - this.pk); } }
  }
}
