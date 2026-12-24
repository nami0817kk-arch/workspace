import * as THREE from 'three';
import { V, clamp, ease, mix, keys, LIGHT } from './look.js';
import { Rider, loadKit } from './rider.js';
import { makeWorld, P, heading, grade } from './world.js';

const KIRYU = { kind: 1, main: 0x4b2c86, sub: 0xff9224, dark: 0x24163f, hair: 0x6b4030, eye: 0xd9742c, style: 'hairShort', frame: 0x23262e, accent: 0xff9224, cap: 0x34425a, capLine: 0xff9224, num: '1', shoe: 0x2a2440 };
const HERO = { kind: 0, main: 0x1f9a82, sub: 0xffffff, dark: 0x0f4c44, hair: 0x2c2228, eye: 0xa03a26, style: 'hairSpiky', frame: 0xf7f9f8, accent: 0x1f9a82, cap: 0xf7f7f4, capLine: 0x1f9a82, num: '47' };
const PACK = [{ kind: 0, main: 0xd8342f, sub: 0xffffff, dark: 0x5a1416, num: '21', cap: 0xd8342f }, { kind: 1, main: 0x2a6fd0, sub: 0xf4e04a, dark: 0x15305e, num: '33', cap: 0xffffff }, { kind: 1, ...KIRYU, num: '4', hair: 0x202028, style: 'hairSpiky' }, { kind: 0, main: 0xf0bd2c, sub: 0x222222, dark: 0x333333, num: '58', cap: 0x222222 }];

// 「桐生が仕掛ける」。act は時刻→値の表。u=横の位置 off=基準より前に出た距離
export async function make(canvas, over) {
  await loadKit(); const R = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true, powerPreference: 'high-performance' }); R.outputColorSpace = THREE.LinearSRGBColorSpace; R.setPixelRatio(1); R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFSoftShadowMap;
  const S = new THREE.Scene(), cam = new THREE.PerspectiveCamera(40, 1, .05, 4000), world = makeWorld(S), g = over.getContext('2d'), kiryu = new Rider(KIRYU), hero = new Rider(HERO), pack = PACK.map(x => new Rider(x, true)), all = [kiryu, hero, ...pack];
  all.forEach(r => S.add(r.root)); let W = 1, H = 1, t = 0, dist = 0;
  const size = (w, h, k = 1) => { W = Math.round(w * k); H = Math.round(h * k); R.setSize(W, H, false); over.width = W; over.height = H; cam.aspect = W / H; };
  const END = 11.6, slow = x => x > 4.15 && x < 5.05 ? .28 : x > 9.5 ? .55 : 1;
  const at = (r, s, u, k = 0) => { r.root.position.copy(P(s, u)); r.root.rotation.set(-grade(s), heading(s) + k, 0, 'YXZ'); r.s = s; r.u = u; };
  function step(dt) {
    t += dt; const q = dt * slow(t), v = 6.4; dist += q * v; const s = 20 + dist, k = t;
    const ko = keys([[0, -.5], [2.2, -.25], [4.0, .1], [6.2, 5.2], [8.4, 5.6], [END, 5.0]], k), ho = keys([[0, -.9], [4.4, -.9], [6.2, -.2], [8.6, 3.9], [END, 4.85]], k), ku = keys([[0, .95], [3.6, .9], [5.2, .15], [END, .1]], k), hu = keys([[0, -.15], [5, -.2], [8, .72], [END, .95]], k);
    Object.assign(kiryu, { speed: v + (k > 4 ? 2 : 0), cad: keys([[0, 1.25], [4, 1.3], [4.8, 1.75], [END, 1.55]], k), stand: keys([[0, 0], [3.75, 0], [4.25, 1], [END, 1]], k), push: keys([[0, .2], [3.8, .4], [4.3, 1], [END, .8]], k), yaw: keys([[0, 0], [1.75, 0], [2.15, .82], [3.3, .82], [3.6, 0], [7.4, 0], [END, 0]], k), pitch: keys([[0, .02], [2, .02], [2.4, .10], [3.6, .02], [4.6, .14], [END, .02]], k),
      mood: k < 1.8 ? { calm: 1 } : k < 3.4 ? { smirk: 1 } : k < 8.8 ? { focus: 1 } : { grit: .45, focus: .5 }, sweat: .7 });
    Object.assign(hero, { speed: v + (k > 5 ? 2 : 0), cad: keys([[0, 1.2], [5, 1.25], [6.3, 1.7], [END, 1.62]], k), stand: keys([[0, 0], [5.3, 0], [5.9, 1], [END, 1]], k), push: keys([[0, .3], [5.2, .5], [6, 1], [END, 1]], k), yaw: keys([[0, 0], [2.6, 0], [3.1, -.35], [3.9, -.2], [4.6, 0], [END, 0]], k), pitch: keys([[0, .10], [2.8, .02], [5.4, .02], [6.0, .20], [7, .04], [END, 0]], k), mood: k < 2.8 ? { gasp: .8 } : k < 5.2 ? { focus: .8, gasp: .3 } : k < 7.1 ? { grit: 1 } : { shout: .75, grit: .3 }, sweat: 1 });
    at(kiryu, s + ko, ku); at(hero, s + ho, hu);
    pack.forEach((r, i) => { at(r, s + [-2.7, -3.3, -4.9, -5.4][i] - (k > 4.2 ? (k - 4.2) * .9 : 0), [.55, -.75, .1, -1.1][i]); Object.assign(r, { speed: v, cad: 1.2 + i * .04, push: .4, mood: { gasp: .8 } }); r.root.visible = true; });
    all.forEach(r => r.update(q)); world.wind.value += q;
  }
  // カメラ。どれも選手の位置を基準に、道に沿って置く
  const local = (r, x, y, z) => r.root.localToWorld(V(x, y, z)), shake = (k, f) => V(Math.sin(f * 31) * k, Math.sin(f * 43 + 1) * k, Math.sin(f * 37 + 2) * k);
  function shoot() {
    all.forEach(r => r.root.updateMatrixWorld(true)); let p, a, fov, roll = 0; const j = t;
    if (t < 1.7) { const u = t / 1.7; p = P(20 + 11.5, 2.35, .42); a = local(hero, .3, .85 + .1 * u, .1); fov = mix(34, 46, u); p.add(shake(.004 + .01 * u, j)); }        // 道ばたの低い所。目の前を通りすぎる
    else if (t < 3.35) { const u = (t - 1.7) / 1.65, h = kiryu.head(); a = h.clone().add(V(0, .055, 0)); p = local(kiryu, 1.15 - .16 * u, 1.50, 1.18 - .15 * u); fov = 24; p.add(shake(.003, j)); }  // 桐生の横顔から目線
    else if (t < 4.15) { const u = (t - 3.35) / .8; p = local(kiryu, -.95, .30, .42 - .1 * u); a = local(kiryu, 0, .36, -.05); fov = 40; roll = -.10; p.add(shake(.006, j)); }              // 足もと。踏みこむ
    else if (t < 6.0) { const u = ease((t - 4.15) / 1.85); p = local(kiryu, mix(-1.05, -.75, u), mix(.42, .62, u), mix(2.1, 3.4, u)); a = local(kiryu, .02, mix(1.02, .95, u), .1); fov = mix(50, 44, u); roll = mix(.16, .04, u); p.add(shake(t < 5.05 ? .004 : .014, j)); } // 正面の低い所から。立ちこぎ
    else if (t < 7.3) { const u = (t - 6) / 1.3, h = hero.head(); a = h.clone().add(V(0, .06, 0)); p = local(hero, -.42 + .1 * u, 1.36, 1.55 - .22 * u); fov = 26; roll = -.07; p.add(shake(.006, j)); }     // 主人公の顔
    else if (t < 9.3) { const u = ease((t - 7.3) / 2); p = local(hero, mix(-1.5, -.8, u), mix(.55, .95, u), mix(-2.5, -2.2, u)); a = local(kiryu, -.1, .95, .2); fov = 48; roll = .05; p.add(shake(.012, j)); }  // 後ろから追う
    else { const u = ease((t - 9.3) / 2.3); p = local(kiryu, mix(-.75, -.42, u), mix(.50, .72, u), mix(2.9, 2.55, u)); a = kiryu.head().lerp(hero.head(), .42).add(V(0, -.30, 0)); fov = mix(58, 63, u); roll = .05; p.add(shake(.006, j)); }  // 並ぶ2人
    if (W > H) fov *= .72; cam.position.copy(p); cam.up.set(Math.sin(roll), Math.cos(roll), 0); cam.fov = fov; cam.updateProjectionMatrix(); cam.lookAt(a); cam.updateMatrixWorld(true); world.follow(cam, t < 1.7 ? hero.root.position.clone() : a); LIGHT.uDapple.value = .92;
  }
  // 上に重ねる絵：集中線・せりふ・光
  const cuts = [[1.7, 3.35, '桐生', 'ついて来られるか。'], [6.1, 7.3, 'あなた', '行かせるか！']];
  function overlay() {
    g.clearRect(0, 0, W, H); const k = W / 390, f = Math.floor(t * 14), lines = Math.max(keys([[0, 0], [4.1, 0], [4.2, 1], [5.3, .75], [5.95, 0], [99, 0]], t), keys([[0, 0], [5.98, 0], [6.05, .8], [7.25, .6], [7.32, .0], [99, 0]], t), keys([[0, 0], [7.35, 0], [7.8, .45], [9.2, .35], [9.35, 0], [99, 0]], t));
    if (lines > .02) { const cx = W / 2, cy = H * (t > 6 && t < 7.3 ? .47 : .45), rx = Math.hypot(W, H) * .62; let z = f * 97 + 13; const r = () => (z = (z * 16807) % 2147483647) / 2147483647; for (let i = 0; i < 100; i++) { const a = r() * 6.283, w = (.004 + r() * .015) * lines, q = .56 + r() * .36, e = H / W > 1 ? 1.25 : .7; g.fillStyle = r() < .72 ? `rgba(255,255,255,${.85 * lines})` : `rgba(26,18,44,${.6 * lines})`; g.beginPath(); g.moveTo(cx + Math.cos(a) * W * q * .85, cy + Math.sin(a) * W * q * e); g.lineTo(cx + Math.cos(a - w) * rx * 1.3, cy + Math.sin(a - w) * rx * 1.3); g.lineTo(cx + Math.cos(a + w) * rx * 1.3, cy + Math.sin(a + w) * rx * 1.3); g.fill(); } }
    const v = g.createRadialGradient(W / 2, H * .46, H * .30, W / 2, H * .46, H * .75); v.addColorStop(0, 'rgba(20,16,60,0)'); v.addColorStop(1, 'rgba(20,16,60,.38)'); g.fillStyle = v; g.fillRect(0, 0, W, H);
    const fl = clamp(1 - Math.abs(t - 4.17) / .09) * .9; if (fl > 0) { g.fillStyle = `rgba(255,255,255,${fl})`; g.fillRect(0, 0, W, H); }
    for (const [a, b, who, say] of cuts) if (t > a + .12 && t < b) { const e = ease((t - a - .12) / .18), y = H - 120 * k; g.save(); g.globalAlpha = e; g.translate((1 - e) * -30 * k, 0); g.fillStyle = 'rgba(18,14,36,.80)'; g.beginPath(); g.moveTo(0, y - 40 * k); g.lineTo(W, y - 52 * k); g.lineTo(W, y + 30 * k); g.lineTo(0, y + 38 * k); g.fill(); g.fillStyle = who === '桐生' ? '#ffb05a' : '#7fe3cd'; g.font = `700 ${14 * k}px "Yu Gothic UI","Hiragino Sans",sans-serif`; g.fillText(who, 24 * k, y - 18 * k); g.fillStyle = '#fff'; g.font = `800 ${25 * k}px "Yu Gothic UI","Hiragino Sans",sans-serif`; g.fillText(say, 24 * k, y + 15 * k); g.restore(); }
  }
  const draw = () => { shoot(); R.render(S, cam); overlay(); };
  const reset = () => { t = 0; dist = 0; all.forEach((r, i) => Object.assign(r, { t: i * 1.7, ph: i * 1.3, blinkAt: 2 + i, roll: 0 })); step(1e-4); };
  reset(); return { R, S, cam, size, END, all, kiryu, hero, world, V, draw, reset, step(dt) { step(dt); }, get t() { return t; }, seek(x) { if (x < t) reset(); while (t < x) step(1 / 60); draw(); } };
}
