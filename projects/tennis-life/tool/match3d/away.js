// オフの過ごし方の、屋外の景色。beach（冬でも暖かい海辺） road（夜明けの川ぞいの道） court（町のコートに足す、球のかごと待っている子）。
// 空と光は court.js の dress が受け持つ（AIR を tone で渡す）。x は画面の左が＋、カメラは手前（z の小さいほう）から見る。
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { cel, ink } from './look.js';
import { people } from './crowd.js';
import { TREES } from './land.js';
import { buildTown } from './town.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
export const AIR = {
  beach: { top: 0x2f8fdc, mid: 0x8fd6f0, low: 0xfff0d0, lit: [1.16, 1.08, .94], shade: [.66, .64, .82], rim: [1.2, .95, .6], haze: 0xe6f1ee, glow: .5, dusk: 0, dir: [10, 11, -8], cloud: .95, flap: .8 },
  road: { top: 0x44579c, mid: 0xb58fb4, low: 0xffc58e, lit: [1.08, .95, .90], shade: [.56, .54, .80], rim: [1.4, .82, .46], haze: 0xe3c3c0, glow: 1, dusk: 0, dir: [-13, 8, -7], cloud: .7, flap: .3 },
};

// 水。river なら波の寄せない川
const WATER = {
  vertexShader: 'varying vec3 w; void main() { w = (modelMatrix * vec4(position, 1.)).xyz; gl_Position = projectionMatrix * viewMatrix * vec4(w, 1.); }',
  fragmentShader: `varying vec3 w; uniform float t, river, flow; uniform vec3 near, far, haze, glint;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void main() {
  float edge = .45 * sin(w.x * .33) + .22 * sin(w.x * .9 + 1.) + w.x * .10 + .55 * sin(t * .55) + .12 * n(vec2(w.x * 3., t * .3));
  float d = river > .5 ? 9. : w.z - edge; if (d < -1.5) discard;
  if (d < 0.) { gl_FragColor = vec4(.50, .36, .26, .42 * smoothstep(-1.5, -.7, d)); }   // ぬれた砂
  else {
    vec2 q = vec2(w.x, w.z - flow); float away = length(w - cameraPosition), far_ = smoothstep(3., 34., river > .5 ? away : d);
    vec3 c = mix(near, far, far_); float k = 1. / (1. + away * .06);
    c += (n(q * vec2(.9, 2.2) + vec2(t * .35, t * .5)) - .5) * .20 * k + (n(q * vec2(2.6, 6.) - vec2(t * .5, t * .3)) - .5) * .12 * k;
    if (river < .5) {
      // 寄せてくる波。白い線がほどけながら浜へ近づく
      float r = d * .22 + t * .13 + .35 * n(vec2(w.x * .22, floor(d * .22 + t * .13))), f = fract(r), lace = n(q * vec2(3.2, 5.) + t * .2);
      c = mix(c, vec3(1.), smoothstep(.86, .97, f) * smoothstep(.30, .55, lace) * smoothstep(22., 3., d) * .9); c -= vec3(.10, .06, .03) * smoothstep(.70, .86, f) * (1. - smoothstep(.86, .9, f)) * smoothstep(18., 3., d);
      float foam = smoothstep(.55, .0, d) + smoothstep(1.6, .3, d) * step(.56, n(q * 6. + t * .3)); c = mix(c, vec3(1., .995, .98), clamp(foam, 0., 1.) * .95);
    }
    float s = n(vec2(q.x * 5., q.y * 13. * k * 2. - t * 1.7)); c += glint * smoothstep(.70, .86, s) * smoothstep(4., 16., away) * smoothstep(90., 24., away) * .7;
    c = mix(c, haze, smoothstep(45., 150., away) * .75); gl_FragColor = vec4(c, river > .5 ? 1. : mix(.80, 1., smoothstep(.0, 2.5, d)));
  }
  #include <colorspace_fragment>
}` };

export function buildAway(scene) {
  const sets = {}, root = new THREE.Group(); scene.add(root); let now = '', t0 = 0, run = 0;
  const paint = (w, h, f) => { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; };
  const soft = paint(64, 64, c => { const g = c.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,.9)'); g.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = g; c.fillRect(0, 0, 64, 64); });
  const kit = g => {
    const add = (geo, mat, x, y, z, line = .8) => { const m = new THREE.Mesh(geo, typeof mat === 'number' ? cel(mat, { rim: .2 }) : mat); m.position.set(x, y, z); m.castShadow = m.receiveShadow = true; if (line) m.add(new THREE.Mesh(geo, ink(line))); g.add(m); return m; };
    return { g, add, box: (w, h, d, c, x, y, z, l) => add(new THREE.BoxGeometry(w, h, d), c, x, y, z, l), rod: (r, h, c, x, y, z, l, r2 = r) => add(new THREE.CylinderGeometry(r, r2, h, 14), c, x, y, z, l), ball: (r, c, x, y, z, l) => add(new THREE.SphereGeometry(r, 20, 14), c, x, y, z, l) };
  };
  const water = (o, w, d) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, d).rotateX(-Math.PI / 2), new THREE.ShaderMaterial({ ...WATER, transparent: true, depthWrite: false, uniforms: { t: { value: 0 }, flow: { value: 0 }, river: { value: o.river ?? 0 }, near: { value: new THREE.Color(o.near) }, far: { value: new THREE.Color(o.far) }, haze: { value: new THREE.Color(o.haze) }, glint: { value: new THREE.Color(o.glint) } } })); m.renderOrder = 1; return m; };

  const BUILD = {
    beach(K) {
      const { g, add, box, rod, ball } = K, sand = paint(1024, 1024, (c, w) => { c.fillStyle = '#f3dfb4'; c.fillRect(0, 0, w, w); for (let i = 0; i < 2600; i++) { c.fillStyle = ['rgba(196,152,96,.16)', 'rgba(255,250,228,.34)', 'rgba(176,132,86,.12)'][i % 3]; c.beginPath(); c.ellipse((i * 397) % w, (i * 733) % w, 2 + i % 9, 1 + i % 3, 0, 0, 7); c.fill(); } c.lineWidth = 5; for (let i = 0; i < 34; i++) { c.strokeStyle = i % 2 ? 'rgba(190,146,92,.07)' : 'rgba(255,252,236,.16)'; c.beginPath(); for (let x = 0; x <= w; x += 32) c.lineTo(x, i * 30 + 7 * Math.sin(x * Math.PI * 2 / w * 3 + i)); c.stroke(); } }); sand.repeat.set(22, 9);
      add(new THREE.PlaneGeometry(200, 80).rotateX(-Math.PI / 2), cel(0xffffff, { map: sand, rim: 0 }), 0, 0, -30, 0);
      const sea = K.sea = water({ near: 0x6fdcd6, far: 0x1f86bd, haze: 0xdff0ee, glint: 0xfff4d0 }, 360, 180); sea.position.set(0, .012, 86); g.add(sea);
      // 足あと。波打ちぎわから、こちらへ
      const print = cel(0xd3b483, { rim: 0 }), foot = new THREE.CircleGeometry(1, 14).rotateX(-Math.PI / 2); for (const [x0, z0, dx, dz, n] of [[3.4, -2.0, -.36, -.42, 11], [2.9, -1.6, -.36, -.42, 11]]) for (let i = 0; i < n; i++) { const m = add(foot, print, x0 + dx * i + (i % 2) * .13, .006, z0 + dz * i, 0); m.scale.set(.05, 1, .10); m.rotation.y = .7; m.castShadow = false; }
      // 岬。白い家と灯台
      for (const [x, z, w, h, c] of [[46, 92, 30, 13, 0x7fae86], [30, 84, 17, 7, 0x8fbc84], [64, 104, 32, 19, 0x8fb0a8], [-74, 116, 34, 10, 0x9cbcc0]]) add(new THREE.SphereGeometry(1, 28, 14).scale(w, h, 14), cel(c, { rim: 0 }), x, -1, z, 0);
      for (let i = 0; i < 15; i++) { const a = i / 15, x = 22 + a * 30, y = 2.0 + 5.4 * Math.sin(a * 2.0) + (i % 3) * 1.1; box(2.1, 1.7, 1.6, [0xfffaf0, 0xfdebd2, 0xffffff][i % 3], x, y, 70 + (i % 4) * .6, .5); add(new THREE.ConeGeometry(1.7, 1.0, 4).rotateY(Math.PI / 4), [0xe0785a, 0xd98a5a, 0x4f8fb0][i % 3], x, y + 1.3, 70 + (i % 4) * .6, .5); }
      for (const [x, w, h] of [[19, 11, 2.6], [30, 16, 4]]) add(new THREE.SphereGeometry(1, 24, 12).scale(w, h, 7), cel(0x86b07c, { rim: 0 }), x, -.8, 74, 0);
      rod(.75, 7, 0xffffff, 17, 4.6, 72, .6, 1.05); for (const y of [3.4, 5.8]) rod(.86, 1.1, 0xe4574a, 17, y, 72, 0, .93); add(new THREE.ConeGeometry(1.1, 1.3, 12), 0xe4574a, 17, 8.9, 72, .5);
      // 帆。ゆっくり横へ
      K.boats = [[-9, 34, 1, 0xffffff, 0xe4574a], [6, 48, 1.1, 0xffe08a, 0x3f7f9f], [-24, 60, 1.2, 0xffffff, 0x2f5a7c]].map(([x, z, k, c, hull]) => { const b = new THREE.Group(), q = kit(b), sail = (p) => { const s = new THREE.Shape(p.map(v => new THREE.Vector2(...v))); return new THREE.ShapeGeometry(s); }; q.add(sail([[.1, .7], [2.0, .8], [.1, 5.2]]), cel(c, { side: THREE.DoubleSide, rim: 0 }), 0, 0, 0, 0); q.add(sail([[-.1, .7], [-1.3, .8], [-.1, 4.4]]), cel(c, { side: THREE.DoubleSide, rim: 0 }), 0, 0, 0, 0); q.add(new THREE.SphereGeometry(1, 16, 8, 0, 7, Math.PI / 2, 2).scale(2.2, .7, .6), hull, 0, .55, 0, 0); q.rod(.05, 5.2, 0x8a5c34, 0, 2.9, 0, 0); b.position.set(x, .1, z); b.scale.setScalar(k); g.add(b); return b; });
      // やしの木は、画面の右から差しかかる
      for (const [x, z, k, a] of [[-4.6, -.6, .62, 2.7], [-6.4, 1.2, .74, 2.2], [9.5, 2.0, .8, .4]]) for (const [geo, c] of TREES.palm()) { const m = add(geo, cel(c, { rim: .25, side: THREE.DoubleSide }), x, 0, z, 0); m.scale.setScalar(k); m.rotation.y = a; }
      // 日よけと敷物。ラケットも持って来ている
      const cloth = paint(512, 64, (c, w, h) => { for (let i = 0; i < 12; i++) { c.fillStyle = i % 2 ? '#fffaf0' : '#e8604c'; c.fillRect(i * w / 12, 0, w / 12 + 1, h); } }), u = new THREE.Group(), P = kit(u); P.add(new THREE.ConeGeometry(1.35, .5, 24, 1, true), cel(0xffffff, { map: cloth, side: THREE.DoubleSide, rim: .2 }), 0, 2.15, 0, .8); P.rod(.03, 2.3, 0xf6f1e6, 0, 1.12, 0, .6); P.ball(.05, 0xe8604c, 0, 2.42, 0, .5); u.position.set(2.15, 0, -3.6); u.rotation.z = -.14; g.add(u);
      const mat_ = paint(256, 160, (c, w, h) => { c.fillStyle = '#3f8fa8'; c.fillRect(0, 0, w, h); for (let i = 0; i < 5; i++) { c.fillStyle = i % 2 ? '#fff6e0' : '#f2c14e'; c.fillRect(18 + i * 48, 0, 14, h); } }); const mt = add(new THREE.PlaneGeometry(1.9, 1.15).rotateX(-Math.PI / 2), cel(0xffffff, { map: mat_, rim: 0 }), 2.0, .014, -4.1, 0); mt.rotation.y = .16; box(.5, .3, .32, 0xf6f8f8, 2.6, .17, -3.8, .8); box(.52, .07, .34, 0xe8604c, 2.6, .34, -3.8, .6);
      const ring = add(new THREE.TorusGeometry(.13, .011, 8, 28).scale(.85, 1.15, 1).rotateX(-Math.PI / 2), 0xe4574a, 1.65, .05, -4.25, .5); ring.rotation.y = .7; const grip = rod(.014, .3, 0x3a2f34, 1.86, .05, -4.0, .4); grip.rotation.set(Math.PI / 2, 0, -.9); ball(.034, 0xd6e84a, 1.35, .045, -4.0, .4);
      // 貝と海草
      for (const [x, z, c] of [[-.9, -5.0, 0xf6cdbb], [-1.5, -3.6, 0xffffff], [1.0, -7.2, 0xf0b9a4]]) ball(.045, c, x, .02, z, .4).scale.set(1.2, .5, .9);
      K.gulls = [0, 1, 2, 3].map(i => { const b = new THREE.Group(), wing = s => { const m = new THREE.Mesh(new THREE.PlaneGeometry(.75, .2, 3, 1).translate(s * .375, 0, 0), new THREE.MeshBasicMaterial({ color: 0xffffff, side: THREE.DoubleSide })); m.rotation.x = -Math.PI / 2; const w_ = new THREE.Group(); w_.add(m); b.add(w_); return w_; }; b.userData = { l: wing(1), r: wing(-1), i }; g.add(b); return b; });
    },
    road(K) {
      const { g, add, box } = K, way = K.way = paint(512, 1024, (c, w, h) => { c.fillStyle = '#8f8c98'; c.fillRect(0, 0, w, h); for (let i = 0; i < 1500; i++) { c.fillStyle = i % 2 ? 'rgba(255,250,255,.10)' : 'rgba(60,54,78,.12)'; c.fillRect((i * 397) % w, (i * 733) % h, 3 + i % 7, 2 + i % 4); } c.fillStyle = '#f6f2f0'; for (const x of [18, w - 32]) c.fillRect(x, 0, 14, h); for (let i = 0; i < 4; i++) c.fillRect(w / 2 - 7, i * 256, 14, 130); c.fillStyle = 'rgba(255,255,255,.85)'; for (let i = 0; i < 90; i++) { const l = i % 2, y = (i * 211) % h; c.beginPath(); c.ellipse(l ? w : 0, y, 12 + (i * 7) % 24, 26, 0, 0, 7); c.fill(); } }); way.repeat.set(1, 9);
      add(new THREE.PlaneGeometry(4.6, 92).rotateX(-Math.PI / 2), cel(0xffffff, { map: way, rim: 0 }), 0, 0, 26, 0);
      // 雪の地面と川。川は画面の左
      add(new THREE.PlaneGeometry(60, 92).rotateX(-Math.PI / 2), cel(0xf4f2fa, { rim: 0 }), -32.2, .02, 26, 0); add(new THREE.PlaneGeometry(1.9, 92).rotateX(-Math.PI / 2), cel(0xf4f2fa, { rim: 0 }), 3.2, .02, 26, 0);
      const river = K.sea = water({ river: 1, near: 0x7f86b8, far: 0xf0b49c, haze: 0xffd0ac, glint: 0xffe6b8 }, 16, 100); river.position.set(12.2, -.02, 30); g.add(river); add(new THREE.PlaneGeometry(50, 92).rotateX(-Math.PI / 2), cel(0xe6def0, { rim: 0 }), 45, .02, 26, 0);
      // 流れる物。z が 60 を越えたら手前へ戻す
      K.move = []; const go = (m, span) => { K.move.push([m, span]); return m; };
      const branch = (l, r, x, y, a, b = 0) => new THREE.CylinderGeometry(r * .45, r, l, 6).translate(0, l / 2, 0).rotateZ(a).rotateY(b).translate(x, y, 0), bare = mergeGeometries([branch(3.2, .17, 0, 0, .04), branch(2.0, .09, -.10, 2.0, .75), branch(1.9, .085, -.1, 2.3, -.7, .5), branch(1.8, .075, -.12, 2.9, .28, 1), branch(1.6, .065, -.12, 3.0, -.32, -1), branch(1.0, .04, -1.1, 3.0, .15), branch(.9, .04, 1.0, 3.3, .1), branch(.8, .035, -.9, 2.7, 1.3), branch(.8, .035, .7, 3.1, -1.2)]), cap = mergeGeometries([[-.95, 2.95, .34], [.85, 3.25, .30], [-.45, 4.4, .30], [.25, 4.5, .32], [-1.4, 3.7, .28], [1.15, 4.0, .26]].map(([x, y, r]) => new THREE.SphereGeometry(r, 10, 8).scale(1.3, .62, 1).translate(x, y, 0))), trunk = cel(0x6a5560, { rim: .5 }), snow = cel(0xffffff, { rim: .4 });
      for (let i = 0; i < 12; i++) { const t = new THREE.Group(), q = kit(t), k = .95 + (i * 5 % 4) * .12; q.add(bare, trunk, 0, 0, 0, .8); q.add(cap, snow, 0, 0, 0, .7); t.scale.setScalar(k); t.rotation.y = i * 1.3; t.position.set(-4.3 - (i % 3) * 1.5, 0, i * 6); g.add(go(t, 72)); }
      const bank = mergeGeometries([[0, 0, .6], [.35, .9, .42], [-.2, -1.0, .46]].map(([x, z, r]) => new THREE.SphereGeometry(r, 14, 8, 0, 7, 0, Math.PI / 2).scale(1, .55, 1.7).translate(x, 0, z))); for (let i = 0; i < 26; i++) { const m = add(bank, snow, i % 2 ? -3.05 : 3.05, 0, i * 2.8, .7); m.rotation.y = i * 2; go(m, 72.8); }
      // 川ぞいの手すりと、消えかけの街灯
      for (let i = 0; i < 24; i++) { const f = new THREE.Group(), q = kit(f); q.box(.09, .95, .09, 0x5b5f7c, 0, .47, 0, .6); q.box(.05, .06, 3, 0x5b5f7c, 0, .9, 1.5, .5); q.box(.05, .05, 3, 0x5b5f7c, 0, .5, 1.5, .4); q.box(.11, .05, 3, 0xffffff, 0, .955, 1.5, 0); f.position.set(3.95, 0, i * 3); g.add(go(f, 72)); }
      for (let i = 0; i < 4; i++) { const f = new THREE.Group(), q = kit(f); q.rod(.05, 4.4, 0x4a4e68, 0, 2.2, 0, .6, .07); q.box(.8, .07, .12, 0x4a4e68, -.35, 4.4, 0, .5); q.ball(.13, new THREE.MeshBasicMaterial({ color: 0xffe9b4 }), -.7, 4.28, 0, 0); const h = new THREE.Sprite(new THREE.SpriteMaterial({ map: soft, color: 0xffcf8a, transparent: true, opacity: .6, depthWrite: false, blending: THREE.AdditiveBlending })); h.position.set(-.7, 4.28, 0); h.scale.setScalar(1.5); f.add(h); f.position.set(3.4, 0, i * 18 + 5); g.add(go(f, 72)); }
      // 対岸の家と煙突
      for (let i = 0; i < 9; i++) { const x = 24 + (i * 7 % 5) * 3, z = 14 + i * 7; box(4, 2.6, 3.4, [0xcdb8c8, 0xe6cfc4, 0xb9b4d0][i % 3], x, 1.3, z, .5); add(new THREE.ConeGeometry(3.4, 1.7, 4).rotateY(Math.PI / 4), 0xffffff, x, 3.4, z, .5); const w_ = new THREE.Mesh(new THREE.PlaneGeometry(.8, .8).rotateY(Math.PI), new THREE.MeshBasicMaterial({ color: 0xffdf9a })); w_.position.set(x + .5, 1.4, z - 1.72); g.add(w_); }
      // 白い息と、舞う雪
      K.breath = Array.from({ length: 18 }, () => { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: soft, transparent: true, opacity: 0, depthWrite: false })); s.userData = { k: 1, v: V(0, 0, 0) }; g.add(s); return s; }); K.bi = 0;
      const p = new Float32Array(170 * 3); for (let i = 0; i < 170; i++) p.set([((i * .618) % 1 - .5) * 14, ((i * .377) % 1) * 5, ((i * .741) % 1) * 18 - 9.5], i * 3); const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.BufferAttribute(p, 3)); K.flakes = new THREE.Points(geo, new THREE.PointsMaterial({ map: soft, color: 0xffffff, size: .075, transparent: true, depthWrite: false })); K.flakes.frustumCulled = false; g.add(K.flakes);
    },
    court({ g, rod, ball }) {
      rod(.18, .30, 0x9aa6b2, .12, .42, -6.5, .8, .15); for (const a of [0, 2.1, 4.2]) rod(.012, .3, 0x5b6774, .12 + Math.cos(a) * .13, .13, -6.5 + Math.sin(a) * .13, .4); for (let i = 0; i < 16; i++) ball(.036, 0xd6e84a, .12 + Math.cos(i * 2.4) * .11 * ((i * 7 % 5) / 5), .6 + (i % 3) * .022, -6.5 + Math.sin(i * 2.4) * .11 * ((i * 7 % 5) / 5), .3); for (const [x, z] of [[.9, -5.2], [-.3, -3.4], [2.2, -4.4], [-1.6, -5.4], [.2, -7.6]]) ball(.036, 0xd6e84a, x, .036, z, .4);
      const kids = people([[-1.15, -1.3, 3.0], [-1.75, -1.0, 2.7], [1.35, -1.1, 3.4]].map(([x, z, turn]) => ({ p: V(x / .72, .3, z / .72), turn })), true, 'stand', 'stand'); kids.scale.setScalar(.72); g.add(kids);
    },
  };
  BUILD.street = (K, opt) => buildTown(K, paint, opt);
  return {
    root,
    // town は opt（年ごとの姿）で別の物になる
    show(name, opt) { for (const k in sets) sets[k].g.visible = false; now = BUILD[name] ? name + (opt ? JSON.stringify(opt) : '') : ''; if (!now) return; const K = sets[now] ??= (() => { const g = new THREE.Group(); root.add(g); const K = kit(g); BUILD[name](K, opt); return K; })(); K.g.visible = true; run = 0; },
    // 走る人の息
    puff(at, face) { const K = sets.road; if (now !== 'road') return; const s = K.breath[K.bi = (K.bi + 1) % K.breath.length]; s.position.copy(at); s.userData.k = 0; s.userData.v.set(Math.sin(face) * .5 + .12, .14, Math.cos(face) * .5 + 1.5); },
    // speed は道が後ろへ流れる速さ
    update(t, speed = 0) {
      const dt = Math.min(.05, Math.max(0, t - t0)); t0 = t; if (!now) return; const K = sets[now], u = K.sea?.material.uniforms; if (u) { u.t.value = t; u.flow.value = run; }
      if (K.boats) K.boats.forEach((b, i) => { b.position.x += dt * .12 * (i % 2 ? 1 : -1); b.rotation.z = .04 * Math.sin(t * .8 + i); }); if (K.gulls) for (const b of K.gulls) { const { l, r, i } = b.userData, a = t * .22 + i * 1.4, f = .35 * Math.sin(t * 5 + i * 2) * (Math.sin(t * .5 + i) > -.2 ? 1 : .2); b.position.set(Math.cos(a) * 6 - 1.5, 4.6 + i * .5 + Math.sin(a * 2) * .4, 13 + Math.sin(a) * 5); b.rotation.y = -a; l.rotation.z = f; r.rotation.z = -f; }
      if (!K.move) return; run += speed * dt; K.way.offset.y = run * 9 / 92; for (const [m, span] of K.move) { m.position.z += speed * dt; if (m.position.z > 58) m.position.z -= span; }
      for (const s of K.breath) { const q = s.userData; q.k = Math.min(1, q.k + dt / .9); s.position.addScaledVector(q.v, dt); s.scale.setScalar(.10 + q.k * .34); s.material.opacity = .62 * (1 - q.k) ** 1.3; }
      const p = K.flakes.geometry.attributes.position; for (let i = 0; i < p.count; i++) { let x = p.getX(i) + dt * .25 * Math.sin(t + i), y = p.getY(i) - dt * (.35 + (i % 5) * .06), z = p.getZ(i) + dt * speed * .8; if (y < 0) y += 5; if (z > 8.5) z -= 18; p.setXYZ(i, x, y, z); } p.needsUpdate = true;
    },
  };
}
