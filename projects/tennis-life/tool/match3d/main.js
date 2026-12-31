// 試合の見せ場。3D の打ち合いと、大きな絵のカットを切り替える。
// 計算と選択肢はアプリ（lib/match_screen.dart）が持ち、ここは言われた場面を演じて合図を返すだけ。
//   アプリ → stage.scene（本拠地・練習・対戦前の背景、人との話） / talk（せりふ1つぶんの身ぶり・表情・寄り） / open / point / idle / moment / aim / hit / finish / stop / sound
//   ここ   → ready（読み終えた） ask（選ぶ番） cut1・cut0（全面の絵） call（球が落ちて、どちらの点か決まった） artMe・artFoe（必殺技を打つ瞬間。名前の絵が終わると go で続ける） done（1点を決着まで見せた）
// 打つ球の速さ（kmh）・回転（rpm）・見せる言葉は、アプリが strokes に入れてくる。
import * as THREE from 'three';
import { loadKit, Player } from './body.js';
import { STROKE, LOOP } from './pose.js';
import { buildCourt, Ball, Aim, Fx, W, L } from './court.js';
import { buildRooms } from './room.js';
import { buildHouse, SPOTS, CX } from './house.js';
import { buildAway, AIR } from './away.js';
import { TOWN } from './town.js';
import { Power, ARTS } from './power.js';
import * as sound from './sound.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z), $ = id => document.getElementById(id);
const post = m => { if (window.Stage) window.Stage.postMessage(m); else window.onStage?.(m); };
const calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
const rand = (a, b) => a + Math.random() * (b - a), sign = x => x < 0 ? -1 : 1;

let renderer, scene, cam, court, room, house, away, ball, aim, fx, H, R, foe_, woman, OFF = {};
// 主人公。side は利き手（左なら -1。体ごと鏡に映す）、size は大人とくらべた背
let me = { woman: false, side: 1, size: 1, age: 18 }; const HERO = {};
// 試合の速さ。1 が実際の時間
const PACE = 1.3;
let T = 0, scale = PACE, real = 0, running = false, waits = [], view = 'rally', look = V(0, 1, 0), snap = true, last = 0, token = 0, jolt = 0;
// 早回しの倍率と、ふつうの1点での動き方（前へ出る打数・相手の下がり）
let rate = 1, ways = {};
// 必殺技の力と、それを集めている人。words は判定の言葉、gate は名前の絵が終わるのを待つ所
let power, gathering = null, words = {}, gate = null, calling;
let toss = null, target = null, at = null, now = null, rival = false, ground = '#3f8fcb', surface = 'hard', orbit = 0, held = false, lift = 0, still = null, odd = false, bare = false;

async function init() {
  await loadKit();
  renderer = new THREE.WebGLRenderer({ canvas: $('three'), antialias: true });
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  scene = new THREE.Scene(); cam = new THREE.PerspectiveCamera(50, .5, .1, 220);
  court = buildCourt(scene); room = buildRooms(scene); house = buildHouse(scene); away = buildAway(scene); fx = new Fx(scene); power = new Power(scene); ball = new Ball(scene, fx); aim = new Aim(scene);
  ball.onBounce = () => { if (still) return; const p = ball.m.position; if (ball.art) { power.land(ball.path.b); jolt = .35; if (ball.art.shot !== 'fingertip') sound.boom(); } sound.bounce(p.z > 0, p.x); };
  H = HERO.man = new Player(); R = foe_ = new Player(NOA); H.wet = R.wet = true;
  R.face = Math.PI; scene.add(H.root, R.root);
  // 当たる瞬間のラケット面の場所を、実際に振らせて測る
  H.pos.set(0, 0, 0);
  for (const [k, kind] of FORMS) OFF[k] = DY.map(dy => { H.swing(kind, 0, k, dy); for (let i = 0; i < 3; i++) { H.t = -.0001; H.update(.0001); } return H.head(); });
  for (const p of [H, R]) p.max = 7.2;
  become(me); place(V(1.2, 0, -12.6), V(-1, 0, 12.6)); size(); addEventListener('resize', size);
  renderer.compile(scene, cam); renderer.setAnimationLoop(frame);
  // 絵の先読み。遅くても始められるように長くは待たない
  await Promise.race([new Promise(r => setTimeout(r, 1200)), Promise.all(['impact', 'smash', 'volley', 'back'].map(n => { const i = new Image(); i.src = `art/${n}.webp`; return i.decode().catch(() => {}); }))]);
}
function size() { renderer.setPixelRatio(Math.min(devicePixelRatio, 2)); renderer.setSize(innerWidth, innerHeight, false); cam.aspect = innerWidth / innerHeight; if (lift) cam.setViewOffset(innerWidth, innerHeight, 0, (.5 - lift) * innerHeight, innerWidth, innerHeight); else cam.clearViewOffset(); cam.updateProjectionMatrix(); }
function place(h, r) {
  H.pos.copy(h); R.pos.copy(r);
  for (const p of [H, R]) { p.goal = p.pos.clone(); p.gt = 0; p.swing('fore', -9); p.hit = null; p.speed = 0; p.dir = 0; p.mood = 'focus'; p.gaze = 0; }
  ball.hide(); aim.hide(); ball.hot = 0; toss = null; snap = true;
}

// ── 動き ──
const kindFor = (p, c) => (p === H ? (c.x - p.pos.x) * p.hand < 0 : c.x > p.pos.x) ? 'fore' : 'back';
// 打ち方の表と体の側。高さは5段階で測っておき、あいだは混ぜる
const FORMS = Object.entries({ fore: 'fore', run: 'fore', jump: 'fore', lunge: 'fore', back: 'back', one: 'back', serve: 'serve' }), DY = [-.5, -.25, 0, .25, .5];
const offset = (form, y, tall = 1) => { y /= tall; const o = OFF[form]; let i = 0; while (i < 3 && y > o[i + 1].y) i++; const u = Math.max(0, Math.min(1, (y - o[i].y) / (o[i + 1].y - o[i].y))); return { o: o[i].clone().lerp(o[i + 1], u), dy: DY[i] + .25 * u }; };
// 球の高さと、そこまでの遠さで打ち方を選ぶ
function formFor(p, kind, c, when) { if (kind === 'serve') return kind; if (kind === 'back') return p.look.style === 'hairBack' ? 'one' : 'back'; if (c.y > 1.32) return 'jump'; return Math.abs(c.x - p.pos.x) / Math.max(.2, when - T) > 3.6 ? 'run' : 'fore'; }
const footing = (p, kind, c, form = kind) => { const { o } = offset(form, c.y, p.tall), s = (p.face ? -1 : 1) * p.root.scale.z * p.size; return V(c.x - s * p.hand * o.x, 0, c.z - s * o.z); };
// 球に合う場所へ走り、当たる時刻に合わせて振る
function strike(p, kind, c, when, form = formFor(p, kind, c, when)) { p.goal = footing(p, kind, c, form); p.gt = when - (kind === 'serve' ? 2 : form === 'run' || form === 'lunge' ? .1 : .2); p.hit = { kind, when, form, dy: offset(form, c.y, p.tall).dy }; }
function home(p, x = p.pos.x * .3) { p.goal = V(x, 0, p === H ? -12.6 : 12.6 + (ways.deep ?? 0)); p.gt = T + 1.3; }
function move(p, dt) {
  if (p.hit && T >= p.hit.when + STROKE[p.hit.form][0][0]) { p.swing(p.hit.kind, p.hit.when - T, p.hit.form, p.hit.dy); p.hit = null; }
  const d = p.goal.clone().sub(p.pos).setY(0), left = Math.max(p.gt - T, .05), far = d.length();
  let v = far < .02 ? 0 : Math.min(far / left, p.max);
  // 振り抜くまでは、その場で踏ん張る
  if (p.t > -.08 && p.t < .5 && (p.kind === 'fore' || p.kind === 'back' || p.kind === 'serve')) v = 0;
  // 時間に余裕があれば、ゆっくり動き出さず早めに着く
  if (v > .05 && v < 2.2) v = Math.min(2.6, far / .12);
  if (dt > 0) { p.speed += (v - p.speed) * Math.min(1, dt * 11); p.pos.addScaledVector(d.normalize(), Math.min(far, v * dt)); }
  // 走って来て踏ん張ると、足もとから土ぼこりが立つ
  const down = p.wl > .55; if (down && !p.down && p.fast > 2.4) fx.puff(p.pos, surface === 'hard' ? 4 : 14, surface === 'hard' ? .12 : .24, d.clone().multiplyScalar(.9)); if (down && !p.down && p.fast > 3) fx.mark(p.pos.clone().addScaledVector(d, .1), d, 7, .045); if (surface === 'clay' && v > 3 && Math.random() < dt * 9) fx.puff(p.pos, 2, .13); p.down = down; p.fast = Math.max(v, (p.fast || 0) * Math.exp(-dt * 5));
  if (v > .2) { const a = (Math.atan2(d.x, d.z) - p.face) * p.hand, w = Math.atan2(Math.sin(a), Math.cos(a)); p.dir += (Math.max(-1.75, Math.min(1.75, w)) - p.dir) * Math.min(1, dt * 12); }
}
// 打つ所の奥行き。浅い球には前へ駆け込み、深い球には下がる
const depth = (short, deep) => { const u = Math.random(); return u < short ? rand(7, 8.8) : u < short + deep ? rand(13.6, 14.6) : rand(11.4, 12.6); };
// ネットを越えるだけの高さ
function clear(a, b, h) { if (a.z * b.z >= 0) return h; const u = a.z / (a.z - b.z); return Math.max(h, (1.16 - (a.y + (b.y - a.y) * u)) / (4 * u * (1 - u))); }
// a から打って、c で相手のラケットに当てる。返すのは当たる時刻
function pass(a, c, { d = 1.4, h = 1, serve = false, rpm = 0, under = false } = {}) {
  const s = sign(c.z), far = Math.abs(c.z);
  // ネットぎわの相手には、弾む前に届く
  if (far < 5) { const t = T + d * .7; ball.fly(T, a, c, t, c, t + .01, clear(a, c, h * .6), 0, true); return t; }
  const z = s * (serve ? 5.4 : Math.max(2.2, far - 3.5)), u = (z - a.z) / (c.z - a.z), b = V(a.x + (c.x - a.x) * u, .035, z);
  ball.fly(T, a, b, T + d * (serve ? .5 : .66), c, T + d, clear(a, b, under ? h * .75 : h * Math.max(.75, Math.min(1.5, (rpm || 2700) / 2700))), under ? .16 : Math.max(.35, Math.min(.95, .5 + ((rpm || 2600) - 2600) / 3200))); return T + d;
}
function drive(a, b, d, h) { const c = b.clone().sub(a).setY(0).normalize().multiplyScalar(4.6).add(b).setY(.85); ball.fly(T, a, b, T + d, c, T + d + .5, clear(a, b, h), .55); return T + d; }
// ネットにかかって落ちる
async function netted(a, live) {
  const s = sign(a.z), n = V(a.x * .45, .8, s * .07), t = T + .5; ball.fly(T, a, n, t, n, t + .01, .12, 0, true);
  await until(t); if (!live()) return; ball.fly(T, n, V(n.x + .1, .035, s * .7), T + .42, V(n.x + .25, .05, s * 1.6), T + .8, .05, .12);
}

// p の前から角度 a だけ回った所に立つ。o は見る中心
const near = (p, a, dist, y, up, fov, o = p.pos) => { const f = p.face + a; return [V(o.x + Math.sin(f) * dist, y, o.z + Math.cos(f) * dist), V(o.x, up, o.z), fov]; };
const skull = p => p.root.localToWorld(p.P.J_Bip_C_Head.clone());
const eyeY = p => (p.P.J_Bip_C_Head.y + .06) * p.root.scale.y;
// 背に合わせて寄る。子どものあいだも、顔が画面の同じ所に来る
const fit = (a, dist, y, up, fov, o) => near(H, a, dist * H.tall, y * H.tall, up * H.tall, fov, o);
const CAM = {
  rally: () => { const go = (H.pos.z + 12.6) * .6; return [V(H.pos.x * .72, 3.3, -20.9 + go), V(H.pos.x * .42, 1.15, -1 + go), 47]; },
  // 下の欄に隠れないよう、選手を上に寄せる
  idle: () => [V(H.pos.x * .55, 4.7, -22.4), V(H.pos.x * .35, -3.4, 0), 56],
  intro: () => [V(H.pos.x + 1.2 - Math.min(real, 2) * .2, 1.15, -16.6), V(H.pos.x - 1.5, 1.4, 6), 46],
  choice: () => { const b = target?.b; return [V(H.pos.x + (now?.kind === 'back' ? .95 : -1.05) * H.hand, 1.95, H.pos.z - 3.5), V(H.pos.x * .55 + (b ? b.x * .16 : 0), cam.aspect > .5 ? -4 : -3.6, H.pos.z + 16.2), 60]; },
  serve: () => { const b = target?.b; return [V(H.pos.x - 1.2 * H.hand, 2.2, H.pos.z - 5.2), V(H.pos.x * .4 + (b ? b.x * .16 : 0), -1.2, H.pos.z + 16.2), 60]; },
  chase: () => { const b = ball.m.position; return [V(b.x * .8 + H.pos.x * .1, Math.max(at?.z < 4 ? 3 : at?.z < 8 ? 2.3 : 1.4, b.y + .6), b.z - 4.8), V(b.x * .9, .8, b.z + 5), 54]; },
  // 短い球は、ネットの上から見下ろす
  land: () => at.z < 4 ? [V(at.x * .6, 2.7, -2.4), V(at.x * .9, .2, at.z + 1.2), 50] : [V(at.x * .8, .8, at.z - 5.2), V(at.x * .8 + R.pos.x * .2, .85, at.z + 1.5), 54],
  // 寄り。目・振り抜き・相手の顔・決着
  eyes: () => H.kind === 'serve' ? near(H, (-.95 + orbit * .1) * H.hand, 1.45, eyeY(H) - .3, eyeY(H) + .02, 30, skull(H)) : near(H, (-.42 + orbit * .1) * H.hand, 1.25, eyeY(H) - .04, eyeY(H) - .02, 27, skull(H)),
  swing: () => { const s = (now?.kind === 'back' ? 1 : -1) * H.hand; return fit(s * (.8 - orbit * .55), 3.9, .7 + orbit * .1, 1.1, 46, now ? H.pos.clone().lerp(now.c, .5) : H.pos); },
  toss: () => fit((-.9 + orbit * .4) * H.hand, 4.2, .55, 1.65, 50),
  foe: () => near(R, .4 - orbit * .12, 1.3, eyeY(R) - .03, eyeY(R) - .03, 29, skull(R)),
  // 相手が必殺技を構える
  foeArt: () => near(R, .5 - orbit * .1, 3.6, .7, 1.15, 48),
  hero: () => fit(.5 - orbit * .11, 3.0 - Math.min(orbit, 1) * .5, 1.15, .86, 46),
  // 本拠地・練習・対戦前。ゆっくり左右に揺れる
  home: () => fit(.28 + Math.sin(real * .3) * .14, 3.3, 1.3, 1.12, 40),
  drill: () => fit(still.a + Math.sin(real * .3) * .08, still.run ? 5 : 4, 1.0, 1.15, 44, still.run ? H.pos : still.at),
  spy: () => near(R, .5 + Math.sin(real * .3) * .08, 4.0, 1.0, 1.15, 44, still.at),
  court: () => [V(H.pos.x * .4, 3.3, -19), V(H.pos.x * .3, 1.0, -2), 52],
  venue: () => [V(Math.sin(real * .16) * 3.2, 5.2, -23.5), V(Math.sin(real * .16) * 1.2, 6.2, 4), 56],
  versus: () => [V(Math.sin(real * .35) * .14, 1.62 * H.tall, -10.9), V(0, 1.2 * H.tall, -7.3), 37],
  // 人と話す。引き（2人）・胸から上・顔
  talk: () => { const s = Math.sin(real * .3) * .03, y = 1.43 * R.root.scale.y * R.size; return still.shot === 'wide' ? still.phone ? near(R, -.22 + s, 3.1, y - .1, y - .3, 36) : [V(-.95 + s, 1.55, -10.7), V(.42, 1.02 - (1 - H.tall) * .3, -7), 42] : still.shot === 'close' ? near(R, .2 + s, 1.7, y + .02, y + .01, 30) : near(R, -.16 + s, 2.5, y - .02, y - .06, 34); },
  // 年末の写真とテレビ。[目の位置, 見る所, 広さ] を場面ごとに決め、少しだけ流す
  shot: () => { const [a, b, f] = still.cut, s = Math.sin(real * .25); const k = still.low ? H.tall : 1; return [V(a[0] + s * .12, a[1] * k, a[2]), V(b[0], b[1] * k, b[2]), f]; },
  // 住む家。ふだんは部屋じゅうを、選んでいる間はその場所を見る。still.pan は指で見回した分
  house: () => { const s = Math.sin(real * .22) * .05, [a, b, f] = SPOTS[still.spot] ?? [[.15, 1.55, -12.3], [.1, 1.1, -5.5], 53], k = cam.aspect < .6 ? 1 : .8; return [V(a[0] + s + still.pan * .35, a[1], a[2] - (still.back ?? 0) * (k > .9 ? 1.6 : 1)), V(b[0] + still.pan, b[1] - (still.floor && !still.spot ? .5 : 0), b[2]), f * k]; },
  lost: () => fit(-.62 + orbit * .05, 2.7, .95, .72, 46),
};

function frame(ms) { const dt = Math.min(.05, (ms - last) / 1000 || 0); if (still && !still.full && (odd = !odd)) return; last = ms; if (running && !held) { step(dt); if (bare) H.root.visible = R.root.visible = false; renderer.render(scene, cam); } }
function step(dt) {
  real += dt; orbit = Math.min(orbit + dt, 4); const d = dt * scale * rate; T += d;
  for (const w of waits.filter(w => (w.real ? real : T) >= w.t)) { waits.splice(waits.indexOf(w), 1); w.go(); }
  if (toss) {
    const u = Math.min(1, (T - toss.t0) / (toss.t1 - toss.t0)), c = toss.c, p = toss.s > 0 ? H : R;
    // 手を離れるまでは左手の上
    if (u <= 0 || !toss.a) { toss.a = p.B.J_Bip_L_Hand.localToWorld(V(.085, .06, 0)); if (T > toss.t0 - .9) ball.hold(toss.a); }
    if (u > 0) ball.hold(V(toss.a.x + (c.x - toss.a.x) * u, toss.a.y + (c.y - toss.a.y) * u + 3.5 * u * (1 - u), toss.a.z + (c.z - toss.a.z) * u));
    if (u >= 1) toss = null;
  }
  for (const p of young ? [H, R, young] : [H, R]) { if (!p.root.visible) continue; const l = LOOP[p.kind]; if (still && l && p.t > l[1]) p.t -= l[1] - l[0]; if (still?.jog) { p.speed = still.jog * (p === R ? 1.04 : 1); p.dir = 0; } else move(p, d); p.eyes = ball.m.visible ? ball.m.position : still?.talk && p === R && !still.away ? cam.position : null; p.update(d); }
  ball.eye.copy(cam.position); ball.update(T, d); fx.update(d, dt); if (gathering) power.gather(gathering, dt); else if (ball.art && ball.path) power.trail(ball, cam.position, d); power.update(d, dt, innerHeight); aim.update(real); court.update(real, dt); room.update(real); house.update(real); away.update(real, still?.jog);
  const [p, l, f] = CAM[view](), k = snap ? 1 : 1 - Math.exp(-dt * (view === 'chase' ? 9 : view === 'swing' || view === 'toss' ? 7 : 4.5));
  cam.position.lerp(p, k); look.lerp(l, k); cam.fov += (f - cam.fov) * k; cam.updateProjectionMatrix(); cam.lookAt(look); snap = false;
  if (jolt > 0 && !calm) { jolt -= dt; cam.position.x += (Math.random() - .5) * jolt * .5; cam.position.y += (Math.random() - .5) * jolt * .5; }
  mini();
}
// 場面の中の時刻まで待つ／実時間で待つ。どちらも画面が止まれば止まる
const until = t => new Promise(go => waits.push({ t, go }));
const wait = ms => new Promise(go => waits.push({ t: real + ms / 1000, go, real: true }));

// ── 上から見た小さな図 ──
function mini() {
  const c = $('mini'), x = c.getContext('2d'), w = c.width, h = c.height, k = h / 29, X = v => w / 2 - v * k, Y = v => h / 2 - v * k;
  x.clearRect(0, 0, w, h); x.fillStyle = ground; x.fillRect(X(5.5), Y(L), 11 * k, L * 2 * k); x.strokeStyle = '#fff'; x.lineWidth = w / 90;
  x.strokeRect(X(5.5), Y(L), 11 * k, L * 2 * k); x.strokeRect(X(W), Y(L), W * 2 * k, L * 2 * k); x.strokeRect(X(W), Y(6.4), W * 2 * k, 12.8 * k);
  x.beginPath(); x.moveTo(X(0), Y(6.4)); x.lineTo(X(0), Y(-6.4)); x.moveTo(X(6.4), Y(0)); x.lineTo(X(-6.4), Y(0)); x.stroke();
  const dot = (p, r, f) => { x.fillStyle = f; x.beginPath(); x.arc(X(p.x), Y(p.z), r * k, 0, 7); x.fill(); };
  if (aim.g.visible) { x.strokeStyle = '#ffe14d'; x.lineWidth = w / 36; x.beginPath(); x.moveTo(X(aim.a.x), Y(aim.a.z)); x.lineTo(X(aim.b.x), Y(aim.b.z)); x.stroke(); dot(aim.b, .9, '#ffe14d'); }
  dot(R.pos, .95, '#24406e'); dot(H.pos, .95, '#fff'); if (ball.m.visible) dot(ball.m.position, .62, '#e4f531');
}

// 打つ音と、受ける側が軽く跳ぶ動き
function pop(p, power = 0) { const c = ball.m.visible ? ball.m.position : p.pos; sound.strike(power, p === R, c.x); (p === H ? R : H).split(); }

// ── 絵のカット ──
const lines = $('lines');
function rays(on) {
  clearInterval(rays.id); const x = lines.getContext('2d'); x.clearRect(0, 0, 300, 650); if (!on) return;
  const draw = () => {
    x.clearRect(0, 0, 300, 650);
    for (let i = 0; i < 46; i++) {
      const a = Math.random() * 6.283, r = 150 + Math.random() * 120, w = .008 + Math.random() * .025, far = 520; x.fillStyle = i % 4 ? 'rgba(255,255,255,.85)' : 'rgba(20,30,46,.8)';
      x.beginPath(); x.moveTo(150 + Math.cos(a) * r, 420 + Math.sin(a) * r); x.lineTo(150 + Math.cos(a - w) * far, 420 + Math.sin(a - w) * far); x.lineTo(150 + Math.cos(a + w) * far, 420 + Math.sin(a + w) * far); x.fill();
    }
  };
  draw(); if (!calm) rays.id = setInterval(draw, 55);
}
const bars = on => { $('bars').className = on ? 'on' : ''; };
function full(name, cls = '') { if (me.age < 18) return; const b = document.createElement('div'); b.className = `full ${cls} f-${name}`; b.style.backgroundImage = `url(art/${me.woman ? 'w_' : ''}${name}.webp)`; if (me.side < 0) $('cuts').style.transform = 'scaleX(-1)'; else $('cuts').style.transform = ''; $('cuts').append(b); $('mini').hidden = true; post('cut1'); }
function clearCuts() { $('cuts').replaceChildren(); rays(false); bars(false); $('mini').hidden = false; post('cut0'); }
function flash() { const f = $('flash'); f.classList.remove('go'); void f.offsetWidth; f.classList.add('go'); }
const say = t => { $('say').textContent = t; $('say').className = t ? 'on' : ''; };
function title(t, sub = '') { const e = $('call'); e.replaceChildren(); const b = document.createElement('b'); b.textContent = t; e.append(b); if (sub) { const s = document.createElement('span'); s.textContent = sub; e.append(s); } e.className = 'on'; }
const untitle = () => { $('call').className = ''; };

// 始めるたびに前の流れを捨てる。返すのは「まだ自分の番か」
function childOf(who, k, girl, more = {}) {
  young = girl === me.woman ? (girl ? her({ sex: 'woman' }) : foe_) : girl ? HERO.woman ??= newWoman() : HERO.man; if (young === R || young === H) { young = null; return false; }
  young.paint({ style: girl ? 'hairPony' : 'hairShort', wear: 'jacket', hair: FOLK[who].hair, eye: FOLK[who].eye, skin: 0xfff0e2, jacket: 0x5a9ad0, trim: 0xffffff, pants: 0x3a4a68, shirt: 0xf4f0ea, shoe: 0xffffff, gear: null, apron: null, build: [k * .98, k], head: 1 + (1 - k) * .55, ...more }); return true;
}
// 屋外の景色を見せるあいだ、コートのほうは空だけ残してしまう
let stowed = [];
function stow(keep) { const on = new Set([...court.sky(), away.root, H.root, R.root, young?.root, ...keep]); stowed = scene.children.filter(m => m.visible && !m.isLight && !on.has(m)); for (const m of stowed) m.visible = false; }
function unstow() { for (const m of stowed) m.visible = true; stowed = []; away.show(''); }
// 旅先の服や上着は、その場面だけ
let folded = null;
function wearOff(look) { folded ??= [H, { ...H.look, build: undefined }]; H.paint(look); }
function fold() { if (!folded) return; const [p, l] = folded; folded = null; p.paint({ ...l, build: p.look.build }); }
// 打った球の速さと回転を、打った人の色で出す
function speed(s) {
  $('verdict').className = ''; const e = $('ball'); if (!s?.kmh) { e.className = ''; return; } e.replaceChildren(); ball.rpm = s.rpm;
  for (const [k, t] of [['i', s.name], ['b', s.kmh], ['u', 'km/h'], ['span', s.spin]]) { const x = document.createElement(k); x.textContent = t; e.append(x); } e.className = (s.mine ? 'on me' : 'on foe') + (s.art ? ' art' : '');
}
// 判定。mine は自分の点か。無ければフォルト
function call(text, mine) { const e = $('verdict'); e.replaceChildren(); const b = document.createElement('b'); b.textContent = text; e.append(b); if (mine !== undefined) { const s = document.createElement('span'); s.textContent = mine ? words.mine : words.foe; e.append(s); post('call'); } e.className = `on ${mine === undefined ? '' : mine ? 'me' : 'foe'}`; clearTimeout(calling); calling = setTimeout(() => { e.className = ''; }, 1300); }
const verdictOf = (s, double) => call(s.end === 'into' ? s.serve ? words.ace : words.into : double ? words.double : words[s.end], s.mine === (s.end === 'into'));
// 必殺技の構え。名前の絵を待ってから、球に力を乗せる
async function charge(s, p, live) { if (!s.art) return; gathering = p; power.start(s.art, s.level ?? 0); scale = .02; gate = null; const done = new Promise(go => { gate = go; }); post(p === H ? 'artMe' : 'artFoe'); await done; gate = null; if (!live()) return; gathering = null; release(s); }
function release(s) { const k = ARTS[s.art]; power.start(s.art, s.level ?? 0); flash(); jolt = .4; power.burst(ball.m.visible ? ball.m.position : H.pos.clone().setY(1), cam.position); ball.cue = { ...k, shot: s.art, level: s.level ?? 0 }; sound.boom(); $('three').style.filter = s.art === 'deepBreath' ? 'grayscale(1) contrast(1.15)' : ''; }

function begin(v, kind) { power.clear(); gathering = null; gate = null; ball.cue = ball.art = null; $('three').style.filter = ''; $('count').className = ''; if (kind !== 'brief') $('ball').className = $('verdict').className = ''; unstow(); fold(); house.show(false); house.hold(null); if (young) { young.root.visible = false; young.pos.y = young.goal.y = 0; young = null; } const my = ++token; if (bare) { bare = false; H.root.visible = R.root.visible = true; Object.assign($('three').style, { filter: '', transform: '' }); } if (still) { still = null; lift = 0; size(); } waits = []; scale = PACE; rate = 1; ways = {}; real = 0; clearCuts(); untitle(); say(''); aim.hide(); running = true; view = v; return () => my === token; }

// ── 打ち方ごとの狙い ──
const NET = new Set(['approach', 'drop', 'fingertip', 'serveVolley']), FORM = { runningWinner: { fore: 'run' }, impossibleGet: { fore: 'lunge', back: 'one' }, fingertip: { fore: 'lunge', back: 'one' }, backFlash: { back: 'one' }, backLine: { back: 'back' } }, BACK = new Set(['backLine', 'backFlash']), SOFT = new Set(['drop', 'fingertip']), SERVES = new Set(['bigServe', 'spinServe', 'serveVolley', 'untouchable', 'deepBreath']);
function aimOf(shot, c) {
  // o は相手のいない側、s は打つ所の側、box はサーブを入れる側
  const o = -sign(R.pos.x), s = sign(c.x), box = now?.box ?? -sign(H.pos.x), p = (x, z, d, h) => ({ b: V(x, .035, z), d, h });
  switch (shot) {
    case 'bigServe': return p(box * 3.75, 5.9, .48, .1);
    case 'untouchable': return p(box * .35, 6.15, .42, .1);
    case 'deepBreath': if (now?.kind !== 'serve') return p(o * 3.1, 9.8, .8, .8); // サーブなら回転のサーブと同じ所へ
    case 'spinServe': return p(box * 2.2, 5.3, .7, .7);
    case 'serveVolley': return p(box * 3.6, 4.9, .58, .3);
    case 'line': case 'runningWinner': return p(s * 3.75, 10.9, .62, .4);
    case 'cross': return p(-s * 3.5, 9.4, .7, .5);
    case 'backLine': case 'backFlash': case 'attackReturn': case 'stepIn': return p(o * 3.6, 10.4, .66, .4);
    case 'lob': return p(o * 1.2, 10.8, 1.9, 6.2);
    case 'rally': case 'twentyBalls': return p(o * 1.8, 9.6, 1.0, 1.5);
    case 'drop': case 'fingertip': return p(s * 2.7, 2.6, 1.0, 1.2);
    case 'blockReturn': return p(0, 10.2, .95, 1.2);
    default: return p(o * 3.1, 9.8, .8, .8);
  }
}
// 弾んだ先で相手が追いつく所
function beyond(a, b, serve) { const far = serve ? 12.4 : Math.min(13.4, b.z + (b.z < 4 ? 1.4 : 3)), u = (far - a.z) / (b.z - a.z); return V(a.x + (b.x - a.x) * u, 1, far); }

// 顔への寄り。時間はほとんど止める
async function closeup(v, ms, live, slow = .05) { const was = scale; scale = slow; view = v; orbit = 0; snap = true; bars(true); post('cut1'); $('mini').hidden = true; await wait(ms); if (!live()) return; clearCuts(); snap = true; scale = was; }

// 終わる1打。end は into（決まる）net（ネット）long（長い）。tgt は狙った所、thru は振り抜きを見せてから移る絵、plain は寄らずに見せる、fault は1本目のサーブ
const under = s => ['slice', 'volley', 'drop'].includes(s.kind), quick = (s, base) => s.kmh ? Math.max(.7, Math.min(1.45, base / s.kmh)) : 1;
async function last1(s, from, live, { tgt, soft, thru, plain, fault, box = 1, double = false } = {}) {
  const { mine, end, serve } = s, art = s.art ? ARTS[s.art] : null, k = quick(s, serve ? 185 : 118);
  if (mine && !serve && !plain && from.z > -10) { H.goal = V(H.pos.x * .7, 0, Math.min(-3.2, H.pos.z + 3.5)); H.gt = T + 1; }
  const calls = () => { if (fault) call(words.fault); else verdictOf(s, double); sound.roar(fault ? .15 : (end === 'into') === mine ? 1 : .3); }, rest = () => plain || fault ? until(T + (fault ? .7 : .85)) : wait(700);
  if (end === 'net') { const n = netted(from, live); if (thru) { await thru('rally'); if (!live()) return; } else if (!plain) view = 'rally'; await n; if (!live()) return; sound.bounce(!mine); calls(); await rest(); return; }
  if (!mine || plain || fault) {
    if (rival && !mine && !plain && !fault && !art) { await closeup('foe', 420, live); if (!live()) return; view = 'rally'; scale = PACE; }
    const q = mine ? R : H, z = mine ? 1 : -1, side = serve ? box : -sign(q.pos.x), out = end === 'long';
    const to = tgt ? tgt.b.clone() : V(side * (serve ? 3.3 : 3.6), .035, z * (serve ? 5.8 : s.kind === 'drop' ? 2.4 : 10.6)); if (out) to.z = z * (serve ? 7.5 : 12.9);
    const t = drive(from, to, art?.d ?? (s.kind === 'lob' ? 1.7 : s.kind === 'drop' ? .95 : (serve ? .56 : .66) * k), art?.h ?? (s.kind === 'lob' ? 5.4 : s.kind === 'drop' ? .9 : serve ? .1 : .5)); if (art && !mine) scale = PACE * art.slow; if (thru) { await thru('rally'); if (!live()) return; }
    // 追っても、あと一歩届かない
    const reach = to.x + Math.sign(to.x - from.x) * (serve ? 1.4 : .4); q.goal = fault ? q.pos.clone() : V(reach - sign(reach - q.pos.x) * 1.5, 0, z * 12.6); q.gt = t + .3; if (!fault) q.mood = 'grit';
    await until(t); if (!live()) return; if (mine && end === 'into') court.cheer(1); calls(); await rest(); return;
  }
  const d = art?.d ?? (tgt?.d ?? (soft ? .95 : .66)) * (soft ? 1 : k), h = art?.h ?? tgt?.h ?? (soft ? .9 : .45), away = sign((tgt?.b.x ?? -R.pos.x) - R.pos.x);
  at = tgt ? tgt.b.clone() : V(away * 3.72, .035, 10.9); if (end === 'long') at.z = serve ? 7.5 : 12.9; ball.hot = 1;
  const t = drive(from, at, d, h); if (thru) { await thru('chase'); if (!live()) return; } else view = 'chase';
  // 相手は追うが、あと少しで届かない
  const wide = at.x + (serve ? (at.x - from.x) * .35 : 0), side = sign(wide - R.pos.x); R.goal = soft ? V(at.x * .8, 0, 6.8) : V(wide - side * 1.3, 0, 12.6); R.gt = t + .3; R.mood = 'grit'; if (!soft) R.hit = { kind: side < 0 ? 'back' : 'fore', form: side < 0 ? 'one' : 'lunge', dy: 0, when: t + (serve ? .3 : .45) };
  await until(t - .17); if (!live()) return; view = 'land'; if (serve) snap = true; scale = .32; await until(t + .02); if (!live()) return;
  // 線の上に落ちる瞬間をゆっくり見せる
  scale = .5; fx.puff(at, 16, .22, V(0, 0, 1.4)); verdictOf(s, double); if (end === 'into') { court.cheer(1); sound.roar(1); }
  await wait(art ? 620 : 380); if (!live()) return; scale = 1; await wait(art ? 700 : end === 'into' ? 480 : 600);
}

// ── サーブから始まる1点 ──
// サーブを打つ側。得点の合計が偶数なら右（ad でない）、奇数なら左。世界の x は、画面の右が負
const court1 = (p, ad) => (p === H ? -1 : 1) * (ad ? -1 : 1);
const tossAt = (p, ad) => V(court1(p, ad) * 1.1, OFF.serve[2].y * p.tall, p === H ? -11.6 : 11.6);
// 打つ前のしぐさ。speed で早回しにする
let habit = '';
async function settle(k, live, speed = 1) {
  const t0 = T, len = STROKE[k].at(-1)[0]; H.swing(k, 0); scale = speed;
  while (live() && T < t0 + len) { const u = (T - t0) / .62, h = H.B.J_Bip_L_Hand.localToWorld(V(.085, -.03, 0)); if (k === 'pBounce' && u < 3) { const n = Math.abs((u % 1) * 2 - 1) ** 2; ball.hold(V(h.x, .06 + Math.max(0, h.y - .06) * n, h.z)); } else ball.hold(h); await until(T + .001); }
}
// サーブの構えから当たるまで。返すのは当たった所
async function serveUp(p, ad, live, lead = 1.75) {
  const c = tossAt(p, ad), when = T + lead; ball.hide(); strike(p, 'serve', c, when); p.gt = T + .4; toss = { t0: when - .82, t1: when, c, s: p === H ? 1 : -1 };
  await until(when); if (!live()) return c; toss = null; return c;
}
// strokes を順に演じる。key は選んだ打ち方の番号で、そこだけ act が寄りの絵で見せる。goals は行き先の決まっている打、pause は最後の球を打ち返す直前で止める
async function exchange(strokes, { ad, live, from = null, key = -1, act, net, soft, plain, goals = {}, stay, pause }) {
  let c = from, t = T;
  for (const [i, s] of strokes.entries()) {
    const p = s.mine ? H : R, q = s.mine ? R : H, end = i === strokes.length - 1, ours = key >= 0 && i >= key; let tgt, thru;
    if (s.text) say(s.text); const twenty = s.art === 'twentyBalls' ? i : strokes.slice(0, i).findIndex(x => x.art === 'twentyBalls');
    if (i === key) { const a = await act(); if (!live()) return t; ({ tgt, thru } = a); }
    else { if (s.serve && !(i === 0 && c)) { if (habit && i === 0 && p === H) { await settle(habit, live, 1.6); if (!live()) return t; scale = PACE; } c = await serveUp(p, ad, live); if (!live()) return t; } pop(p, s.serve || p === H ? 1 : 0); ball.hot = 0; H.mood = 'focus'; if (key >= 0) view = 'rally'; if (s.art) { if (c) ball.hold(c); if (p === R) { view = 'foeArt'; snap = true; } await charge(s, p, live); if (!live()) return t; view = 'rally'; snap = true; scale = PACE; } else if (power.on && twenty < 0) { power.fade(); $('three').style.filter = ''; } }
    speed(s); if (twenty >= 0) { const n = $('count'); n.className = ''; void n.offsetWidth; n.textContent = Math.min(20, 4 + (i - twenty) * 4 - (i === strokes.length - 1 ? 4 : 0)); n.className = 'on'; scale = PACE * (1.1 + (i - twenty) * .16); if (!s.art && s.mine) { power.start('twentyBalls', strokes[twenty].level ?? 0); ball.cue = { ...ARTS.twentyBalls, shot: 'twentyBalls', level: strokes[twenty].level ?? 0 }; } }
    if (s.end !== 'on') { await last1(s, c, live, { tgt, thru, soft: soft && i === key, plain, fault: !end, box: -court1(p, ad), double: end && i > 0 && strokes[i - 1].serve }); if (!live() || end) return t; c = null; if (key >= 0) view = 'rally'; scale = PACE; continue; }
    let to = goals[i] ? goals[i].clone() : undefined; const up = q === H ? ways.rush !== undefined && i >= ways.rush : ways.foeRush !== undefined && i >= ways.foeRush; if (up && !s.serve && !tgt) { to ??= V(-sign(q.pos.x) * rand(.7, 1.5), 0, 0); to.y = rand(.95, 1.25); to.z = q === H ? -4.4 : 4.4; }
    if (tgt) {
      to = beyond(c, tgt.b, s.serve); const u = (tgt.b.z - c.z) / (to.z - c.z), d = Math.max((s.art ? ARTS[s.art].d : tgt.d) / u, R.pos.distanceTo(to) / (s.art ? 9 : 6.2));
      t = T + d; ball.fly(T, c, tgt.b, T + d * u, to, t, clear(c, tgt.b, tgt.h), .55);
    } else if (s.serve) {
      to ??= V(-court1(p, ad) * rand(2.4, 3.6), rand(.85, 1.25), q === H ? -12.5 : 12.5); t = pass(c, to, { d: Math.max(.95 * quick(s, 185), q.pos.distanceTo(to) / 6), h: .1, serve: true, rpm: s.rpm });
    } else {
      const close = q === H && net && ours; to ??= V(-sign(q.pos.x) * (close ? 1.4 : rand(1.2, 2.9)), close ? 1.15 : rand(.68, 1.4), q === R ? depth(.25, .3) : close ? -4.2 : -depth(.3, .3));
      t = pass(c, to, { d: Math.max((s.art ? .8 : 1.3) * quick(s, 118), q.pos.distanceTo(to) / (s.art ? 8 : 5.6)), h: s.art ? .6 : 1.1, rpm: s.rpm, under: under(s) });
    }
    const next = strokes[i + 1]?.kind; strike(q, next === 'fore' ? 'fore' : next === 'back' || next === 'slice' ? 'back' : kindFor(q, to), to, t); if (thru) { await thru('rally'); if (!live()) return t; }
    if (p === H && net && ours) { H.goal = V(H.pos.x * .4, 0, -7); H.gt = t; } else if (end && stay) { p.goal = stay; p.gt = T + 1; } else if (p === H ? ways.rush !== undefined && i + 1 >= ways.rush : ways.foeRush !== undefined && i + 1 >= ways.foeRush) { p.goal = V(p.pos.x * .4, 0, p === H ? -5.6 : 5.6); p.gt = t; } else home(p);
    // 次が選ぶ打、選んだ打なら、振り抜く前で止める
    const hold = (end && pause) || i + 1 === key; await until(hold ? t - .36 : t); if (!live()) return t; c = to;
    if (hold) now = { c, hit: t, kind: q.hit?.kind ?? q.kind };
  }
  return t;
}

// ── アプリから呼ぶ ──
const NOA = { style: 'hairSpiky', hair: 0xe3e8f2, skin: 0xfffaf8, shirt: 0x24406e, trim: 0xf0b13a, shorts: 0x18294a, shoe: 0xffffff, band: 0xf0b13a, eye: 0xbfe0ff, frame: 0xf0b13a, gear: null, build: [1, 1.03], calm: 'focus' };
const NOA_W = { ...NOA, sex: 'woman', style: 'hairShort' };
// 子どものころの背と頭の大きさ。大人は 1
const kid = k => me.age >= 18 ? {} : { build: [k * .98, k], head: 1 + (1 - k) * .55 };
const noaLook = () => { const L = me.woman ? NOA_W : NOA; return me.age >= 18 ? L : { ...L, ...kid(me.noa), gear: null }; };
// 4人のまわりの人
const FOLK = { dante: { wear: 'jacket', style: 'hairCrop', hair: 0x6b4a38, skin: 0xe9b48e, eye: 0xb98a5e, jacket: 0xe8742c, trim: 0x343a48, pants: 0x2b2f3a, shirt: 0xf4f0ea, shoe: 0xffffff, gear: null, build: [1.1, 1.05], head: .95, aged: 1, lids: .16, calm: 'warm' },
  get noa() { return { ...noaLook(), wear: 'jacket', jacket: 0x24406e, pants: 0x18294a }; },
  mira: { sex: 'woman', wear: 'jacket', style: 'hairShort', hair: 0x9a9ea6, skin: 0xffeadb, eye: 0x9a8c84, jacket: 0x2f7d5b, trim: 0xe4eadd, pants: 0x2b3a3a, shoe: 0xffffff, gear: null, build: [1.0, 1.03], head: .93, aged: 1, lids: .14, kind: .3, calm: 'focus' },
  yuna: { sex: 'woman', wear: 'jacket', style: 'hairPony', hair: 0x34333f, skin: 0xfff0e4, eye: 0x8a7468, jacket: 0x2f6fc0, trim: 0xf4f7fb, pants: 0x23304a, shoe: 0xffffff, gear: null, build: [1.0, 1.04], head: .93, aged: .45, lids: 0, calm: 'warm' },
  get mother() { return { sex: 'woman', wear: 'jacket', style: 'hairLow', hair: me.gran ? 0xc9c6c2 : 0x6a4a3c, skin: 0xfff0e2, eye: 0xb0785a, ...(FOLK[me.mom] ? { hair: FOLK[me.mom].hair, eye: FOLK[me.mom].eye } : null), jacket: 0xd98a86, trim: 0xd98a86, pants: 0x4a5670, apron: 0xf6ecd6, shoe: 0xd8c8b0, gear: null, build: [1.02, 1.0], head: .94, aged: me.gran ? 1 : .7, lids: me.gran ? .2 : .06, kind: .5, calm: 'warm' }; },
  // 前の主人公。me.elder が true なら女性
  get elder() { return { ...(me.elder ? { sex: 'woman', style: 'hairLow' } : { style: 'hairShort' }), wear: 'jacket', hair: 0x7d6f69, skin: 0xffeadb, eye: 0xc09468, jacket: 0x4d3f73, trim: 0xf0b13a, pants: 0x2b2f3a, shirt: 0xf4f0ea, shoe: 0xffffff, gear: null, build: [1.02, 1.03], head: .95, aged: .85, lids: .12, kind: .4, calm: 'warm' }; },
  // 大切な人。主人公と違う性別で、幼なじみは12歳から同じ人
  get aki() { return { ...(me.woman ? { style: 'hairShort' } : { sex: 'woman', style: me.age < 18 ? 'hairPony' : 'hairLow' }), wear: 'jacket', hair: 0xb0663a, skin: 0xfff0e2, eye: 0xc98a52, jacket: 0xf2a65e, trim: 0xf2a65e, collar: 0xffffff, pants: 0x4a6a8c, apron: 0xf6ecd6, shirt: 0xf4f0ea, shoe: 0xc8584a, gear: null, build: [1.0, 1.0], head: .97, kind: .25, calm: 'smile', ...kid(me.foe * .99) }; },
  get claire() { return { ...(me.woman ? { style: 'hairCrop' } : { sex: 'woman', style: 'hairPony' }), wear: 'jacket', hair: 0x2f3348, skin: 0xffeadb, eye: 0x7fa0c0, jacket: 0x34406e, trim: 0x34406e, collar: 0xe0574a, pants: 0x3a4058, shirt: 0xffffff, shoe: 0x2a2f3a, gear: null, build: [.99, 1.04], head: .94, aged: .3, lids: .1, calm: 'focus' }; },
  get frida() { return { ...(me.woman ? { style: 'hairSpiky' } : { sex: 'woman', style: 'hairShort' }), wear: 'jacket', hair: 0xe6c48c, skin: 0xfff2e8, eye: 0x8fb08a, jacket: 0x5f8a78, trim: 0x5f8a78, collar: 0xf0d9a8, pants: 0x5a4a52, apron: 0xe9dfd0, shirt: 0xf4f0ea, shoe: 0x8a5f3a, gear: null, build: [.97, .98], head: .97, aged: .1, lids: .08, calm: 'warm' }; },
  // 町のクラブの老コーチ
  gust: { wear: 'jacket', style: 'hairCrop', hair: 0xe6e6e2, skin: 0xe8b996, eye: 0x7a6a58, jacket: 0x8a5a3a, trim: 0xe8d9b8, pants: 0x4a4a44, shirt: 0xf4f0ea, shoe: 0xffffff, gear: 'cap', gearColor: 0x3f5a48, build: [1.02, .95], head: .97, aged: 1, lids: .26, kind: .6, calm: 'warm' },
  // 高校の先生と仲間、アカデミーのコーチと同室の仲間。仲間は主人公と同じ組で戦うので、性別もそろえる
  kosaka: { sex: 'woman', wear: 'jacket', style: 'hairLow', hair: 0x3a2f33, skin: 0xffefe2, eye: 0x9a7464, jacket: 0xe9dfca, trim: 0x8a5a6a, pants: 0x4a4458, shirt: 0xffffff, shoe: 0xf2f2f2, gear: null, build: [1.0, 1.0], head: .94, aged: .5, lids: .04, kind: .5, calm: 'warm' },
  viktor: { wear: 'jacket', style: 'hairBack', hair: 0xa9adb4, skin: 0xf0cdb4, eye: 0x8fb0c8, jacket: 0x22262e, trim: 0xc8463a, pants: 0x22262e, shirt: 0xf4f0ea, shoe: 0xffffff, gear: null, build: [1.08, 1.1], head: .94, aged: 1, lids: .2, calm: 'focus' },
  get chihiro() { return { ...(me.woman ? { sex: 'woman', style: 'hairShort' } : { style: 'hairShort' }), wear: 'jacket', hair: 0x7a4a34, skin: 0xffe6d2, eye: 0xc08a5a, jacket: 0x3f7a5a, trim: 0xf6f1e2, pants: 0x2b3a34, shirt: 0xf4f0ea, shoe: 0xffffff, gear: null, build: [.97, .96], head: 1, calm: 'smile', ...kid(me.foe * .98) }; },
  // 10歳下の若手
  get star() { return { ...(me.woman ? { sex: 'woman', style: 'hairPony' } : { style: 'hairSpiky' }), wear: 'jacket', hair: 0x8a3f2e, skin: 0xe2ab84, eye: 0x7fae6a, jacket: 0x2f8f7a, trim: 0xf4f7fb, pants: 0x22303c, shirt: 0xf4f0ea, shoe: 0xffffff, gear: null, build: [1, 1.02], head: 1, calm: 'joy' }; },
  get sasha() { return { ...(me.woman ? { sex: 'woman', style: 'hairPony' } : { style: 'hairSpiky' }), wear: 'jacket', hair: 0xe0b870, skin: 0xfff0e4, eye: 0x9ac8e0, jacket: 0xf0b13a, trim: 0x24406e, pants: 0x24406e, shirt: 0xf4f0ea, shoe: 0xffffff, gear: null, build: [.98, 1.02], head: .99, calm: 'joy', ...kid(me.foe * 1.02) }; },
  trainer: { wear: 'jacket', style: 'hairCrop', hair: 0xb9bcc2, skin: 0xf3cfb2, eye: 0x9ab0b8, jacket: 0xf2f5f4, trim: 0x3f9d86, pants: 0x3b5a62, shirt: 0xf4f0ea, shoe: 0xffffff, gear: null, build: [1.05, .99], head: .97, aged: 1, lids: .22, kind: .6, calm: 'warm' },
  trainer2: { wear: 'jacket', style: 'hairShort', hair: 0x4a3f3a, skin: 0xb98566, eye: 0x9a7a60, jacket: 0x3f9d86, trim: 0xf2f5f4, pants: 0x2b3a44, shirt: 0xf4f0ea, shoe: 0xffffff, gear: null, build: [1.08, 1.04], head: .96, aged: 1, lids: .16, kind: .5, calm: 'warm' } };
// 相手の見た目。型で体つき・かぶりもの・ふだんの顔が決まり、番号で髪と色が変わる。同じ相手はいつも同じ姿
const KIND = {
  power: { build: [1.09, 1.03], calm: 'grit', gears: [null, 'band', 'cap'], styles: ['hairShort', 'hairSpiky'] }, grinder: { build: [.96, .97], calm: 'focus', gears: ['band', 'band', null], styles: ['hairBack', 'hairSpiky', 'hairShort'] },
  net: { build: [.97, 1.05], calm: 'smile', gears: ['visor', 'visor', 'cap'], styles: ['hairBack', 'hairShort'] }, allRound: { build: [1, 1], calm: 'focus', gears: [null, null, 'cap', 'band'], styles: ['hairShort', 'hairBack', 'hairSpiky'] },
};
const SKIN = [0xffefe2, 0xd9a684, 0xfff2e6, 0xb98566, 0xe8bd98, 0x8f5f45], HAIR = [0x8a4a30, 0x2a2730, 0xb87a3c, 0xc9a25e, 0x4a5a7a, 0x5a3340, 0x9aa0a8, 0x30222a], EYE = [0xd8a070, 0x9a7a60, 0xa8d8a0, 0xb8d0ff, 0xa0e0e8];
// シャツ・差し色・短パン
const KIT = [[0xc8463a, 0xffffff, 0x23262e], [0x2f7d5b, 0xf6e27a, 0xf2f2ee], [0xf0b13a, 0x2b3a55, 0x2b3a55], [0x6a58a8, 0xffffff, 0x2a2a34], [0xe9e4dc, 0x7b2f3a, 0x7b2f3a], [0x2f8fa3, 0xf6f6f2, 0x18303a], [0x2b2f3a, 0xe4574a, 0x2b2f3a], [0xe58fa0, 0x3a2f4a, 0xf4f0ea], [0xbfd84a, 0x24303f, 0x24303f]];
function lookOf(id, style) {
  let n = id * 4 + Object.keys(KIND).indexOf(style); const next = () => { n = n + 0x6d2b79f5 | 0; let t = Math.imul(n ^ n >>> 15, 1 | n); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return (t ^ t >>> 14) >>> 0; }, pick = a => a[next() % a.length], k = KIND[style] ?? KIND.allRound, [shirt, trim, shorts] = pick(KIT), young = me.age < 18 ? kid(me.foe + (next() % 7 - 3) * .012) : null;
  return { style: pick(me.woman ? ['hairPony', 'hairShort', 'hairLow'] : k.styles), hair: pick(HAIR), skin: pick(SKIN), eye: pick(EYE), shirt, trim, shorts, shoe: 0xffffff, band: trim, frame: pick([shirt, trim, 0x222831]), gear: pick(k.gears), gearColor: pick([trim, 0xffffff, shorts]), build: k.build, calm: k.calm, ...young };
}
let worn = '';
function cast(foe, style, noa) { const key = `${foe}${style}${noa}${me.woman}${me.age}`; if (key !== worn) R.paint(noa ? noaLook() : lookOf(foe, style)); worn = key; }
const her = look => { if (!woman) { woman = new Player(look); woman.max = 7.2; scene.add(woman.root); } return woman; };
// 相手を、主人公と同じツアーの人に戻す
function rivals() { if (woman) woman.root.visible = false; foe_.root.visible = false; R = me.woman ? her(NOA_W) : foe_; R.phone = false; }
const newWoman = () => { const p = new Player({ sex: 'woman' }); p.max = 7.2; scene.add(p.root); return p; };
let young = null;   // 客席の子
function become(m) {
  fold();
  me = m; H.root.visible = false; const was = H;
  H = m.woman ? HERO.woman ??= newWoman() : HERO.man;
  H.paint({ ...(m.woman ? { style: 'hairPony', hair: 0x4a3732, eye: 0xd8a070 } : { style: 'hairShort' }), build: [1, 1], hand: m.side, ...kid(m.size), ...m.kit }); if (m.age >= 18) { H.paint({ build: [m.size, m.size], hand: m.side, ...(m.plain ? { wear: 'jacket', jacket: 0x4d3f73, trim: 0xf0b13a, pants: 0x2b2f3a, gear: null, aged: m.age > 40 ? .85 : .3 } : {}) }); }
  H.pos.copy(was.pos); H.goal = H.pos.clone(); worn = ''; rivals();
}
// where: { land（土地の個性。無ければいつものコート） size（0〜2） title（大会の名前） fans（名前を呼ぶ客） }
function dress(s, where) { unstow(); surface = s; court.dress(surface, where); fx.dust = { hard: 0xe8f0f8, clay: 0xe59a6c, grass: 0xd8d49a }[surface]; fx.scar = { hard: { color: 0x1d4a7c, opacity: .3 }, clay: { color: 0x8f4122, opacity: .5 }, grass: { color: 0xc9b56a, opacity: .5 } }[surface]; fx.wipe(); ground = { hard: '#3f8fcb', clay: '#cc6a3f', grass: '#74ad4e' }[surface]; }
// 終わりなく打ち合う
async function rallying(live) {
  let p = H, c = V(rand(-1, 1), 1, -12.2); now = target = toss = null; ball.hide(); ball.hot = 0; home(R, rand(-1, 1)); strike(H, 'fore', c, T + 1); await until(T + 1);
  while (live()) {
    if (still) (p === H ? R : H).split(); else pop(p);
    const q = p === H ? R : H, to = V(rand(-3, 3), rand(.62, 1.42), (q === H ? -1 : 1) * depth(.3, .25)), t = pass(c, to, { d: Math.max(rand(1.35, 1.6), q.pos.distanceTo(to) / 5), h: rand(.9, 1.6) });
    strike(q, kindFor(q, to), to, t); home(p); await until(t); p = q; c = to;
  }
}
const stage = window.stage = {
  // 主人公。{ woman, side（左利きは -1）, size, age, noa・foe（子どものあいだの、ノアと相手の背） }
  me(m) { become(m); },
  open({ surface: s, venue, foe, style, noa, top, ritual = '', words: w = {} }) {
    habit = ritual; words = w;
    rivals(); H.racket.visible = true; room.show(null); dress(s, venue); rival = noa; cast(foe, style, noa); court.crowd(true); H.face = 0; R.face = Math.PI; H.root.visible = R.root.visible = H.wet = true; sound.start();
    document.documentElement.style.setProperty('--top', top + 'px');
    place(V(1.2, 0, -12.6), V(-1, 0, 12.6)); stage.idle();
  },
  // 試合の外の背景。kind は venue（大会の会場） home（本拠地） practice（練習） versus（対戦前） lesson（決めた練習の4〜5秒。終わると done を返す）
  async scene({ kind, surface: s, venue, foe = 0, style = 'allRound', noa = false, pose = 'stand', mood = 'focus', drill = 'fore', day = 'plain', who = 'dante', place: spot = 'court', snap: photo = '', fresh = false, home = false, child = null, alone = false, set = {}, time = 'dusk', room: home_ = 'sea', act = 'sit', focus = '', town = {}, with: mate = '', car = '', keeps = [], titles = 0, books = 0, bare: empty = false }) {
    rivals(); R.pos.y = 0; const live = begin('home');
    // 人は絵で手前に立てるので、景色だけを少しぼかして映す
    if (empty) { bare = true; Object.assign($('three').style, { filter: 'blur(2.5px)', transform: 'scale(1.03)' }); } still = { a: .28, at: V(0, 0, 0) }; lift = kind === 'practice' ? .28 : kind === 'venue' ? .25 : kind === 'lesson' ? .37 : kind === 'ritual' ? .4 : kind === 'versus' ? .33 : kind === 'talk' ? .36 : kind === 'tv' ? .33 : kind === 'photo' || kind === 'house' || kind === 'off' ? .36 : innerHeight < 700 ? .56 : .49; size(); scale = 1; $('mini').hidden = true; sound.ambience(false);
    // 家ではラケットを持たない
    H.racket.visible = kind !== 'tv' && kind !== 'house' && !['gift', 'love', 'child'].includes(photo) && !me.plain;
    dress(s, venue); room.show(kind === 'tv' || photo === 'gift' || home ? 'living' : photo === 'love' ? { aki: 'bakery', claire: 'airport' }[who] ?? 'atelier' : photo === 'child' ? 'home' : kind !== 'talk' ? null : spot === 'phone' ? 'home' : spot, { surface: s, fresh: fresh || photo === 'gift' }); cast(foe, style, noa); court.crowd(kind === 'versus' || kind === 'venue' || kind === 'cheer' && !home); H.face = 0; R.face = Math.PI; H.root.visible = true; R.root.visible = kind === 'versus'; H.wet = pose === 'tired' || kind === 'practice' || kind === 'lesson'; R.wet = false; place(V(0, 0, -12), V(0, 0, 12));
    const pose_ = (p, k) => { p.kind = p.form = k; p.dy = 0; p.t = LOOP[k][0]; };
    if (kind === 'venue') { R.root.visible = true; view = 'venue'; rallying(live); return; }
    // 4人のまわりの人を、相手の代わりに立たせる
    const guest = (name, apron) => { const look = FOLK[name]; R.root.visible = false; R = look.sex ? her(look) : foe_; Object.assign(R, { gt: 0, hit: null, speed: 0, dir: 0, wet: false, phone: !!look.sex && spot === 'phone' }); worn = ''; R.paint({ ...look, apron: apron ? look.apron : null }); R.root.visible = true; R.say = 0; };
    const put = (p, x, z, face, pose, mood) => { p.pos.set(x, 0, z); p.goal = p.pos.clone(); p.face = face; pose_(p, pose); p.mood = mood; };
    if (kind === 'tv') { guest('mother', true); put(H, -.52, -6.9, .1, 'tHips', 'focus'); put(R, .56, -6.8, -.12, 'tOpen', 'warm'); still.cut = [[.05, 1.6, -12.6], [0, 1.0, -5], fresh ? 42 : 38]; view = 'shot'; return; }
    // 住む家の、暮らしの一瞬。set は家具、time は時刻、mate は大切な人がいるか、child は [背, 女の子か]
    if (kind === 'house') {
      const N = Math.PI, pair = mate === 'sit' && set.sofa > 0, off = pair ? set.sofa === 2 ? .42 : .37 : 0, up = act === 'window' || act === 'snap'; still.pan = 0; still.spot = focus; still.floor = act === 'floor'; still.back = { garage: 2.4, museum: 2, hut: 1 }[home_] ?? 0; if (mate) guest(who, mate === 'brush'); else R.root.visible = false;
      house.show(true, { room: home_, set, time, painting: mate === 'brush', playing: act === 'strum', car, keeps, titles, books });
      // 車庫・小屋・記念館。立って眺める
      if (['garage', 'hut', 'museum'].includes(home_)) {
        house.hold(null); const g = home_ === 'garage'; put(H, g ? 1.5 : 1.0, g ? -7.7 : -7.6, g ? N - .35 : act === 'look' ? .75 : N - .3, act === 'look' ? 'stand' : 'tHips', 'smile'); H.gaze = 0; if (mate) { put(R, g ? 2.05 : -1.1, g ? -6.9 : -7.5, g ? N - .3 : N + .3, 'tCross', 'warm'); R.gaze = 0; }
        if (child && childOf(who, ...child.slice(0, 2), { wear: 'kit', shirt: 0xf6f3ea, shorts: 0x3f7fb0, trim: 0x3f7fb0, frame: 0xe4574a })) { young.racket.visible = false; young.root.visible = true; put(young, g ? 1.0 : .1, -8.3, g ? N - .1 : .1, 'stand', 'joy'); }
        view = 'house'; return;
      }
      // 窓辺に立つか、床に座るか、いすに座るか
      put(H, act === 'floor' ? .15 : up ? .85 : CX - off, act === 'floor' ? -8.25 : up ? -5.25 : -6.12, act === 'snap' ? .5 : act === 'window' ? .15 : N, act === 'window' ? 'stand' : act, { doze: 'smile', read: 'focus', strum: 'smile', mend: 'focus', snap: 'focus' }[act] ?? (mate ? 'joy' : 'warm')); H.gaze = mate && !up && act !== 'floor' ? -.3 : 0; house.hold(act === 'floor' && !child ? null : act, H);
      if (mate) { const [x, z, f, p, m] = pair ? [CX + off, -6.12, N, 'sit', 'warm'] : mate === 'brush' ? [.9, -6.5, .75, 'brush', 'focus'] : mate === 'window' ? [1.45, -5.2, -.2, 'stand', 'warm'] : mate === 'floor' ? [-.55, -8.2, N - .2, 'floor', 'joy'] : [up ? 1.45 : .98, up ? -5.9 : -5.9, N - .1, mate === 'sit' ? 'tHips' : mate, 'joy']; put(R, x, z, f, p, m); R.gaze = pair ? .3 : 0; }
      if (child && childOf(who, ...child.slice(0, 2), { wear: 'kit', shirt: 0xf6f3ea, shorts: 0x3f7fb0, trim: 0x3f7fb0, frame: 0xe4574a })) {
        const how = child[2] ?? 'fore'; young.racket.visible = how === 'fore'; young.root.visible = true; view = 'house';
        if (how === 'floor') { put(young, .8, -8.1, N + .25, 'floor', 'joy'); if (act !== 'floor') house.hold('floor', young); return; }
        if (how === 'window') { put(young, .35, -5.2, 0, 'stand', 'joy'); return; }
        put(young, .75, -7.9, 2.3, how === 'fore' ? 'stand' : how, 'joy'); while (how === 'fore' && live()) { young.swing('fore', .95); await until(T + 2.6); } return;
      }
      view = 'house'; return;
    }
    // オフの過ごし方。photo は beach（ひとり・ふたり・3人） road（朝の走り込み） town（土や芝の町） court（町の子に教える。child は [背, 女の子か]）
    if (kind === 'off') {
      const N = Math.PI, bare = p => { p.racket.visible = false; }, sun = { wear: 'kit', gear: null, apron: null, shoe: 0xf2e2c4 }; dress(s, photo === 'court' || photo === 'town' ? venue : { land: photo === 'road' ? 'altitude' : '', size: 0, tone: AIR[photo] }); if (photo !== 'street') away.show(photo); H.wet = false; view = 'shot';
      if (photo === 'beach') {
        wearOff({ ...sun, shirt: 0xfffaf0, trim: 0x3f8fa8, shorts: 0x3f6f9f }); bare(H);
        if (!mate) { put(H, .35, -6.4, .55, 'floor', 'smile'); H.gaze = .15; still.cut = [[-1.5, 1.2, -9.8], [1.75, .95, -2], 50]; stow([]); return; }
        guest(who, false); R.paint({ ...FOLK[who], ...sun, shirt: 0xf6a98e, trim: 0xffffff, shorts: 0xfff6e4 }); bare(R); const w = child ? .14 : 0; put(H, .52 + w, -5.9, N + .5, 'tHips', 'joy'); put(R, -.28 - w, -5.75, N - .45, 'tChest', 'joy'); H.gaze = .25; R.gaze = -.25; still.cut = [[-.35, 1.35, -10.2 - w * 2], [.22, 1.22, -3], 46]; stow([]);
        if (child && childOf(who, ...child.slice(0, 2), { ...sun, shirt: 0xffe08a, shorts: 0xe8604c, trim: 0xe8604c })) { bare(young); young.root.visible = true; put(young, .08, -6.7, N + .1, 'tPump', 'joy'); fx.dust = 0xffffff;
          // 波まで走って行き、走って戻って来る
          const dash = async (z, face) => { young.swing('fore', -9); young.face = face; young.goal = V(.1, 0, z); young.gt = T + Math.abs(z - young.pos.z) / 2.6; await until(young.gt + .05); };
          while (live()) { await until(T + 2.6); if (!live()) return; await dash(-1.1, 0); if (!live()) return; for (let i = 0; i < 3 && live(); i++) { young.hop = 0; fx.puff(young.pos, 12, .16); await until(T + .5); } if (!live()) return; await dash(-6.7, N); if (!live()) return; young.face = N + .1; pose_(young, 'tPump'); } }
        return;
      }
      wearOff({ wear: 'jacket', jacket: 0x4d3f73, trim: 0xf0b13a, pants: 0x2b2f3a, gear: null });
      // 育った町の広場。town は { stage, title, street }。who は一緒にいる人、child は町の子
      if (photo === 'street') {
        dress(s, { land: 'home', size: 0, season: TOWN[town.stage] }); away.show('street', town); bare(H); put(H, .42, -6.6, .25, 'stand', 'smile'); H.gaze = .2; still.cut = [[-.3, 1.75, -13.4], [0, 2.1, 0], 50];
        guest(who || 'mother', false); R.root.visible = !!who; if (who) put(R, child ? -.12 : -.45, child ? -5.7 : -6.3, N + .2, 'tHips', 'warm'); if (who && child) H.pos.x = H.goal.x = .72;
        if (child && childOf('mother', ...child.slice(0, 2), { wear: 'kit', hair: 0x5a3a2e, eye: 0xb98a5e, shirt: 0xf2c14e, shorts: 0x2f5a7c, trim: 0xffffff, frame: 0x3f8fcb })) { young.root.visible = young.racket.visible = true; put(young, who ? -.86 : -.42, -6.2, N + .25, 'carry', 'joy'); }
        stow([]); return;
      }
      if (photo === 'road') {
        guest(who, false); bare(H); bare(R); put(H, .50, -6.1, N, 'stand', 'grit'); put(R, -.40, -5.6, N, 'stand', 'smile'); for (const p of [H, R]) p.swing('fore', -9); H.gaze = -.12; R.gaze = .3; R.ph = .4; still.jog = 3.1; still.cut = [[-.70, 1.0, -10.6], [.42, 1.25, -4], 48]; stow([]);
        for (let i = 0; live(); i++) { const p = i % 2 ? R : H; away.puff(skull(p).add(V(0, .03, -.16)), p.face); await until(T + .42); } return;
      }
      // 土や芝の町。教わりながら、足の運びをならす。who が無ければひとり
      if (photo === 'town') {
        if (who) { guest(who, false); put(R, -.52, -5.2, N - .5, 'tOpen', 'warm'); R.gaze = -.25; } put(H, who ? .5 : .1, -5.9, N + (who ? .35 : .1), 'stand', 'smile'); H.racket.visible = true; H.gaze = who ? .2 : 0; still.cut = [[-.35, 1.4, -11.0], [.10, 1.02, -4], 46];
        let side = 'back'; while (live()) { H.swing(side = side === 'fore' ? 'back' : 'fore', .95); await until(T + 2.3); } return;
      }
      guest('mother', false); put(R, .16, -3.5, N - .1, 'tChest', 'joy'); put(H, .72, -5.6, N + .55, 'carry', 'joy'); H.racket.visible = true; H.gaze = .35; still.cut = [[-.35, 1.5, -11.3], [.16, 1.0, -4], 46];
      if (child && childOf(who, ...child.slice(0, 2), { wear: 'kit', hair: 0x5a3a2e, eye: 0xb98a5e, shirt: 0xf2c14e, shorts: 0x2f5a7c, trim: 0xffffff, frame: 0x3f8fcb })) { young.racket.visible = young.root.visible = true; put(young, -.62, -6.6, 2.5, 'stand', 'joy'); while (live()) { young.swing('fore', .95); await until(T + 2.4); } }
      return;
    }
    // 勝った瞬間の、大切な人。客席の通路か、家のテレビの前。[child] は子の背と、女の子か
    if (kind === 'cheer') {
      guest(who, false); H.root.visible = false; if (!home) court.hold(1);
      const [x, y, z, a] = home ? [-.1, 0, -7.7, .1] : [-11.86, 1.84, 1.72, Math.PI / 2]; put(R, x, z, a, 'tPump', 'joy'); R.pos.y = y; R.goal.y = y;
      if (child) { const [k, girl] = child; if (childOf(who, k, girl)) { young.racket.visible = false; put(young, home ? x + .6 : x + .12, home ? z + .15 : z - .5, a, 'tPump', 'joy'); young.pos.y = young.goal.y = y; young.root.visible = true; } }
      still.cut = home ? [[1.9, 1.5, -5.0], [child ? .15 : -.1, .4, -7.7], 50] : [[-6.9, 2.75, 1.1], [-12, 2.2, 1.45], 38]; view = 'shot'; return;
    }
    if (kind === 'photo') {
      const B = Math.PI, big = venue?.size === 2; court.crowd(!!venue && venue.size < 3); still.low = !['slam', 'tour'].includes(photo); H.wet = ['bitter', 'win', 'title', 'champion', 'slamWin', 'rival'].includes(photo);
      const [face, how, mood_, cut] = {
        // 背中。目の前に、これから立つ所が広がる
        // 引退試合。客が総立ちの真ん中で、ひとり客席を見上げる
        sendoff: [.35, 'carry', 'smile', [[-1.3, .8, -10.4], [.7, 2.5, 0], 56]], start: [0, 'stand', 'focus', [[-.9, 1.5, -11.2], [.5, 1.25, -2], 46]], slam: [0, 'stand', 'focus', [[-.8, .75, -10.6], [.4, 2.9, 2], 62]], tour: [0, 'carry', 'focus', [[.9, .9, -10.4], [-.3, 2.2, 2], 56]], comeback: [0, 'carry', 'focus', [[-1.0, 1.2, -10.2], [.4, 1.5, 0], 48]], own: [0, 'carry', 'smile', [[-1.2, 1.7, -11.5], [.8, 1.7, 0], 48]],
        // 小さく立つ
        bitter: [B, 'slump', 'regret', [[2.6, 2.9, -13.5], [-.4, .9, -4], 38]], morning: [B, 'carry', 'focus', [[-2.4, 1.0, -11.5], [.5, 1.35, -3], 42]], last: [B, 'tired', 'grit', [[1.6, 1.1, -10.6], [-.3, 1.05, -5], 42]],
        club: [B, 'carry', 'joy', [[.9, 1.25, -10.2], [-.1, 1.5, -4], 44]], kids: [.35, 'stand', 'joy', [[-2.2, 1.7, -11.2], [2.0, 1.0, 0], 44]], through: [B, 'fist', 'joy', [[-1.3, .8, -9.4], [.1, 1.35, -5], 46]],
      }[photo] ?? [B, 'fist', photo === 'win' ? 'joy' : 'shout', big ? [[1.1, .6, -9.6], [-.8, 2.1, -3], 54] : photo === 'win' ? [[1.0, .75, -9.4], [-.5, 1.5, -4], 50] : [[-1.0, .7, -9.4], [.6, 1.6, -4], 50]];
      put(H, 0, -6, face, how, mood_); still.cut = cut; view = 'shot';
      if (['champion', 'title', 'slamWin', 'win', 'sendoff'].includes(photo)) court.hold(photo === 'win' ? .5 : 1);
      if (photo === 'gift') { guest('mother', true); put(R, .4, -7.2, B - .1, 'tChest', 'joy'); put(H, -.4, -7.0, B + .15, 'tHips', 'joy'); still.cut = [[.05, 1.4, -11.4], [0, 1.2, -6], 38]; }
      if (photo === 'journey') { guest(who, false); put(R, .46, -6.2, B - .08, 'tCross', 'warm'); put(H, -.42, -6, B + .1, 'carry', 'smile'); still.cut = [[.2, 1.2, -10.2], [0, 1.45, -4], 44]; }
      if (photo === 'love' || photo === 'child') { guest(who, false); put(R, .42, -6.15, B + .3, photo === 'love' ? 'tChest' : 'tOpen', 'joy'); put(H, -.2, -6, B - .3, 'stand', 'joy'); still.cut = [[.15, 1.3, -9.7], [0, 1.4, -4], 40]; }
      if (photo === 'meet') { cast(0, 'power', true); R.root.visible = true; put(R, -.55, -3.4, B - .1, 'carry', 'focus'); put(H, .5, -5.6, 0, 'stand', 'focus'); still.cut = [[1.5, 1.35, -9.4], [-.5, 1.1, -3], 44]; }
      if (photo === 'rival') { cast(0, 'power', true); R.root.visible = true; put(R, -.5, 1.2, B, 'slump', 'regret'); still.cut = [[1.2, 1.25, -9.9], [-.8, 1.3, -2], 44]; }
      return;
    }
    // サーブの前のしぐさ。snap は pBounce（球をつく） pStrings（ラケットの面を見る） pSky（息を吐いて空を見る）。child がいれば、となりでまねる
    if (kind === 'ritual') {
      still.full = true; ball.hide(); const c = tossAt(H, false), spot = footing(H, 'serve', c); H.pos.copy(spot); H.goal = spot.clone(); H.mood = 'focus'; still.a = -.62 * H.hand; still.at = spot.clone(); view = 'drill'; guest('mother', false); R.root.visible = false;
      if (child && childOf('mother', ...child.slice(0, 2), { wear: 'kit', hair: 0x5a3a2e, eye: 0xb98a5e, shirt: 0xf2c14e, shorts: 0x2f5a7c, trim: 0xffffff, frame: 0x3f8fcb })) { young.root.visible = young.racket.visible = true; put(young, spot.x - 1.15 * H.hand, spot.z + .55, 0, 'carry', 'focus'); still.at.x -= .3 * H.hand; }
      while (live()) {
        if (young) young.swing(photo, 0); view = 'drill'; await settle(photo, live);
        if (!live()) return; const t = T + 2.1; toss = { t0: t - .82, t1: t, c, s: 1 }; H.swing('serve', 2.1); H.mood = 'grit'; await until(t - .5); if (!live()) return; view = 'toss'; orbit = 0; scale = .6; await until(t); if (!live()) return;
        toss = null; fx.spark(c, 1.3); drive(c, V(2.2, .035, 5.6), .55, .5); scale = 1; await until(t + 1.1); if (!live()) return; ball.hide(); H.pos.copy(spot); H.goal = spot.clone(); H.speed = 0; snap = true;
      }
      return;
    }
    if (kind === 'talk') {
      guest(who, ['home', 'bakery', 'atelier'].includes(spot)); still.phone = spot === 'phone'; still.talk = still.full = true; still.shot = 'wide'; H.pos.set(.56, 0, -7.9); R.pos.set(0, 0, -7); H.face = -.4; R.face = Math.PI; H.mood = 'focus'; pose_(H, 'stand'); pose_(R, pose); R.mood = mood;
      for (const p of [H, R]) p.goal = p.pos.clone(); view = 'talk'; if (alone) { H.root.visible = false; still.shot = 'mid'; } return;
    }
    if (kind === 'lesson') {
      still.full = true; sound.ready(); const off = day === 'off', hot = day === 'grasp' || day === 'through';
      if (drill === 'spy' || drill === 'rally') { R.root.visible = true; still.at = R.pos; view = drill === 'spy' ? 'spy' : 'court'; const end = T + 3.6; rallying(() => live() && T < end); await until(end + .4); if (!live()) return; ball.hide(); }
      else {
        const g = H.hand, serve = drill === 'serve', run = drill === 'run', back = drill === 'back', kind_ = serve ? 'serve' : back ? 'back' : 'fore', form = { net: 'lunge', run: 'run', back: 'back', serve: 'serve' }[drill] ?? 'fore', side = back ? g : -g;
        const c = V(run ? -1.6 * g : 0, serve ? OFF.serve[2].y * H.tall : drill === 'net' ? .9 : 1, drill === 'net' ? -4.5 : -11.5), start = footing(H, kind_, c, form);
        still.a = serve ? -.75 * g : run ? .3 * g : side * .75; still.at = start.clone().lerp(c.clone().setY(0), .3); still.run = run; view = 'drill'; H.pos.copy(start); if (run) H.pos.x = 2.2 * g; H.goal = H.pos.clone();
        for (let i = 0; i < 3; i++) {
          const last = i === 2; scale = last ? 1 : 1.25; ball.hide(); H.mood = i ? 'grit' : 'focus'; let t = T + 1.15;
          if (serve) toss = { t0: t - .82, t1: t, c, s: 1 }; else t = pass(V(.6, 1, 11), c, { d: 1.15 });
          if (run && i) { H.goal = V(2.2 * g, 0, start.z); H.gt = T + .3; } strike(H, kind_, c, t, form); now = { c, kind: kind_ };
          if (last) { await until(t - .3); if (!live()) return; view = serve ? 'toss' : 'swing'; orbit = 0; scale = .55; }
          await until(t); if (!live()) return; toss = null; H.hit = null; const bad = !last || off; fx.spark(c, bad ? .7 : hot ? 1.9 : 1.3); sound.strike(bad ? 0 : hot ? 2 : 1, false, 0); R.split();
          if (!bad) { ball.hold(c); jolt = .25; if (hot) flash(); scale = .02; await wait(hot ? 150 : 80); if (!live()) return; scale = .7; ball.hot = hot ? 1 : 0; }
          if (bad && i !== 1) { netted(c, live); H.mood = 'regret'; await until(t + .75); } else { drive(c, V(side * 2.6, .035, bad ? 13.2 : serve ? 5.6 : 10), .6, .5); await until(t + (last ? .7 : .6)); }
          if (!live()) return;
        }
      }
      ball.hide(); ball.hot = 0; now = null; scale = 1; const at_ = H.pos.clone(); H.pos.set(at_.x, 0, Math.min(at_.z, -6)); H.goal = H.pos.clone(); H.speed = 0; H.dir = 0; R.root.visible = false; H.face = Math.PI; H.mood = off ? 'regret' : hot ? 'joy' : 'smile'; pose_(H, off ? 'slump' : hot ? 'fist' : 'carry'); view = 'home'; snap = true; post('done'); return;
    }
    if (kind !== 'practice') {
      H.face = Math.PI; H.mood = mood;
      if (kind === 'home') { H.pos.set(0, 0, -6); pose_(H, pose); } else { H.pos.set(.32, 0, -7.6); R.pos.set(-.31, 0, -7.25); pose_(H, 'stand'); pose_(R, noa || style === 'net' ? 'carry' : 'stand'); H.gaze = .1; R.gaze = -.06; }
      for (const p of [H, R]) p.goal = p.pos.clone(); view = kind; return;
    }
    const p = drill === 'spy' ? R : H, g = p === H ? 1 : -1; H.root.visible = p === H; R.root.visible = p === R || drill === 'rally';
    if (drill === 'rest') { lift = .38; size(); H.face = Math.PI; H.pos.set(0, 0, -6); H.goal = H.pos.clone(); H.mood = 'joy'; pose_(H, 'stand'); view = 'home'; return; }
    if (drill === 'rally') { view = 'court'; rallying(live); return; }
    if (drill === 'run') { still.a = .3; still.run = true; view = 'drill'; H.pos.set(-1.2, 0, -10); for (let x = 1.2; live(); x = -x) { H.goal = V(x, 0, -10); H.gt = T + .75; H.mood = 'grit'; await until(T + .9); } return; }
    const back = drill === 'back', serve = drill === 'serve', side = (back ? 1 : -1) * p.hand, form = { spy: 'fore', net: 'lunge' }[drill] ?? drill, z = drill === 'net' ? -4.5 : -11.5, c = V(0, serve ? OFF.serve[2].y * p.tall : drill === 'net' ? .9 : 1, z * g);
    still.a = serve ? -.75 * p.hand : side * .75; still.at = footing(p, serve ? 'serve' : back ? 'back' : 'fore', c, form).lerp(c.clone().setY(0), .3); view = p === R ? 'spy' : 'drill';
    while (live()) {
      const kind = serve ? 'serve' : back ? 'back' : 'fore', start = footing(p, kind, c, form); if (serve) p.pos.copy(start); let t = T + 2.0; ball.hide();
      if (serve) toss = { t0: t - .82, t1: t, c, s: 1 }; else { p.goal = start; p.gt = T + .8; await until(T + .5); if (!live()) return; t = pass(V(.6 * g, 1, 11 * g), c, { d: 1.35 }); }
      strike(p, kind, c, t, form); await until(t); if (!live()) return; toss = null; fx.spark(c, .8); drive(c, V(side * 2.4 * g, .035, (serve ? 5.6 : 9) * g), .6, .5); await until(T + 1.25);
    }
  },
  // 家の中の、どこを見るか（SPOTS の名前。空なら部屋じゅう）と、指で見回す分
  spot(k) { if (still) { still.spot = k; still.pan = 0; const on = house.near(k); if (H?.kind === 'strum') house.hold(on ? 'strum' : null, H); } },
  pan(dx) { if (still) still.pan = Math.max(-1.5, Math.min(1.5, (still.pan ?? 0) + dx)); },
  // せりふ1つ。secs のあいだ口が動く。shot は wide・mid・close、tilt は首のかしげ、away は目をそらす
  talk({ pose = 'tHips', mood = 'warm', shot = 'mid', secs = 0, tilt = 0, away = 0 }) {
    if (!still?.talk) return; if (shot !== still.shot) snap = true; still.shot = shot; still.away = away; H.root.visible = shot === 'wide' && !still.phone; R.gaze = away; R.gesture(pose); R.mood = mood; R.say = secs; R.tilt = tilt;
  },
  art(shot, level) { sound.art(shot, level); },
  // 必殺技の名前の絵が終わった
  go() { gate?.(); },
  // 決めた1球だけを手早く見せる。立っている所から続ける
  async brief({ server, ad, stroke: s, double = false, net = false }) {
    const p = s.mine ? H : R, q = s.mine ? R : H, z = p === H ? -1 : 1, was = [H.pos.clone(), R.pos.clone()], live = begin('idle', 'brief'); rate = 1.5; now = target = null; let c;
    if (s.serve) { place(H === p ? footing(H, 'serve', tossAt(H, ad)) : V(-court1(p, ad) * 3.2, 0, -12.8), R === p ? footing(R, 'serve', tossAt(R, ad)) : V(-court1(p, ad) * 3.2, 0, 12.8)); c = await serveUp(p, ad, live, .95); }
    else { place(...was.map(v => V(Math.max(-4, Math.min(4, v.x)), 0, v.z))); const k = s.kind === 'back' || s.kind === 'slice' ? 'back' : s.kind === 'volley' ? null : 'fore'; c = V(Math.max(-3.4, Math.min(3.4, p.pos.x + rand(-1.6, 1.6))), rand(.8, 1.2), z * (net || s.kind === 'volley' ? 4.4 : 12)); if (Math.abs(p.pos.z - c.z) > 4) { p.pos.set(c.x * .8, 0, c.z + z * .6); } const when = T + .55, from = V(-c.x * .5, .9, -z * 9); strike(p, k ?? kindFor(p, c), c, when); ball.fly(T, from, V(from.x + (c.x - from.x) * .7, .035, from.z + (c.z - from.z) * .7), T + .38, c, when, clear(from, c, .8), .4, Math.abs(c.z) < 5); await until(when); }
    if (!live()) return; pop(p, s.serve || p === H ? 1 : 0); ball.hot = 0; speed(s); await last1(s, c, live, { plain: true, box: -court1(p, ad), double }); if (live()) post('done');
  },
  sound(on) { sound.silence(!on); if (on && running && !still) sound.start(); },
  stop() { token++; waits = []; running = false; sound.ambience(false); clearCuts(); },

  // 点と点の合間。構え直して次を待つ
  async idle() {
    const live = begin('idle'); now = target = toss = null; ball.hide(); H.mood = R.mood = 'focus'; for (const p of [H, R]) { p.hit = null; p.swing('fore', -9); }
    while (live()) { home(H, rand(-1.6, 1.6)); home(R, rand(-1.6, 1.6)); await until(T + 1.8); }
  },

  // ふつうの1点。サーブから決着まで、寄らずに見せて done を返す
  async point({ server, ad, strokes, aim = 0, rush, foeRush, deep = 0 }) {
    const goals = {};
    // aim は相手のどちら側へ集めるか（相手から見て利き手側が +1）
    if (aim) strokes.forEach((s, i) => { if (s.mine && !s.serve && s.end === 'on' && Math.random() < .8) goals[i] = V(aim * rand(1.9, 3.1), rand(.7, 1.3), 11.8 + deep); });
    const live = begin('idle'), p = server === 'me' ? H : R, spot = footing(p, 'serve', tossAt(p, ad)), other = V(-court1(p, ad) * 3.2, 0, p === H ? 12.8 : -12.8);
    rate = 1.25; ways = { rush, foeRush, deep };
    now = target = null; place(p === H ? spot : other, p === H ? other : spot); await exchange(strokes, { ad, live, plain: true, goals }); if (live()) { const w = strokes.at(-1), won = w.mine === (w.end === 'into'); H.mood = won ? 'joy' : 'regret'; R.mood = won ? 'regret' : 'joy'; post('done'); }
  },

  // 勝負どころ。サーブから始め、選ぶ直前まで見せて ask を返す。me・foe は [右が+, 手前が+] の m
  async moment(m) {
    const serving = m.turn === 'serving', receiving = m.turn === 'receiving', p = m.server === 'me' ? H : R, far = court1(p, m.ad);
    // サーブの左右は得点で決まる。打ち合いの場面だけ、左利きは左右を入れ替えて同じ場面にする
    const x = (v, s) => serving || receiving ? s * Math.abs(v) : -v * H.hand, c = V(x(m.me[0], -far), 1, -m.me[1]), r = V(x(m.foe[0], -far), 1, -m.foe[1]);
    const live = begin(p === H && !m.second ? 'intro' : 'rally'), spot = footing(p, 'serve', tossAt(p, m.ad)), ready = serving ? r.clone().setY(0) : receiving ? V(c.x * .7, 0, -13) : V(-far * 3.2, 0, p === H ? 12.8 : -12.8);
    now = target = null; place(p === H ? spot : ready, p === H ? ready : spot); title(m.title, m.score); wait(1400).then(() => { if (live()) untitle(); });
    if (m.second) { const s1 = { mine: p === H, serve: true, end: 'net' }, at1 = await serveUp(p, m.ad, live); if (!live()) return; pop(p, 1); await last1(s1, at1, live, { plain: true, fault: true }); if (!live()) return; }
    if (serving) {
      if (habit && !m.second) { await settle(habit, live); if (!live()) return; scale = PACE; }
      const hit = T + 2; ball.hide(); now = { c: tossAt(H, m.ad), hit, kind: 'serve', box: -far }; strike(H, 'serve', now.c, hit); H.gt = T + .3; toss = { t0: hit - .82, t1: hit, c: now.c, s: 1 };
      await until(hit - 1.1); if (!live()) return; view = 'serve'; await until(hit - .48);
    } else {
      // 相手の最後の1打が c に来る。その前に、相手は r から打つ
      const on = (mine, serve = false) => ({ mine, serve, end: 'on' }), list = receiving ? [on(false, true)] : [on(p === H, true)]; if (!receiving) { while (list.length < (m.long ? 5 : 3) || list.at(-1).mine) list.push(on(!list.at(-1).mine)); }
      const n = list.length; if (p === H) wait(1700).then(() => { if (live() && view === 'intro') view = 'rally'; });
      await exchange(list, { ad: m.ad, live, plain: true, pause: true, goals: receiving ? { 0: c } : { [n - 2]: r, [n - 1]: c }, stay: receiving ? null : V(r.x * .9, 0, r.z) });
    }
    if (!live()) return; untitle(); scale = .03; if (view !== 'serve') view = 'choice'; post('ask');
  },
  // 選びかけの打ち方の狙いを見せる
  aim(shot) { if (!now) return; target = aimOf(now.kind === 'serve' && !SERVES.has(shot) ? 'spinServe' : shot, now.c); aim.show(now.c, target.b, clear(now.c, target.b, target.h)); },

  // 選んだ打ち方を、決着まで演じる
  async hit({ shot, name, hot, won, strokes }) {
    if (!now) { stage.finish(won); return; }
    // サーブの場面でサーブでない決め技を選んだら、ふつうに入れて、次の自分の1打で見せる
    const key = now.kind === 'serve' && !SERVES.has(shot) ? 2 : 0;
    const my = ++token, live = () => my === token, net = NET.has(shot), ad = now.box < 0, first = now; waits = []; aim.hide(); untitle(); say('');
    // 選んだ1打。当たるところまで見せて、狙った所と、振り抜きの見せ方を返す
    const act = async () => {
      const m = now, serve = m.kind === 'serve', tgt = aimOf(shot, m.c);
      if (BACK.has(shot)) m.kind = 'back';
      // 1. 目に寄る → 2. 横からゆっくり振り抜く → 3. 当たる瞬間で止める（決め技はここで大きな絵）
      H.mood = 'focus'; H.gaze = 0; await closeup('eyes', 360, live, .012); if (!live()) return;
      // 顔に寄っているあいだに、選んだ打ち方の姿勢と立ち位置へ替える
      const form = FORM[shot]?.[m.kind] ?? (H.hit?.form ?? H.form); if (!serve) { H.pos.copy(footing(H, m.kind, m.c, form)); H.goal = H.pos.clone(); H.speed = 0; H.hit = null; H.swing(m.kind, m.hit - T, form, offset(form, m.c.y, H.tall).dy); }
      view = serve ? 'toss' : 'swing'; orbit = 0; snap = true; bars(true); post('cut1'); $('mini').hidden = true; scale = serve ? .72 : .6; if (strokes[key].art) { power.start(strokes[key].art, strokes[key].level ?? 0); gathering = H; } else if (hot) rays(true);
      await until(m.hit - .1); if (!live()) return; scale = .3; await until(m.hit); if (!live()) return;
      toss = null; T = m.hit; H.hit = null; ball.hold(m.c); fx.sweat(skull(H)); fx.spark(m.c, hot ? 1.9 : 1.3); jolt = .3; sound.strike(hot ? 2 : 1, false, m.c.x); scale = .02; H.mood = hot ? 'shout' : 'grit'; await wait(hot ? 130 : 80); if (!live()) return;
      const mine_ = strokes[key];
      if (mine_.art) { rays(false); await charge(mine_, H, live); if (!live()) return; }
      else if (hot) { flash(); title(name); full(serve ? 'smash' : net ? 'volley' : m.kind === 'back' ? 'back' : 'impact', 'hot'); await wait(650); if (!live()) return; flash(); }
      ball.hot = hot ? 1 : 0; R.split();
      // 振り抜くところまで見せて、打ち合いの画面へ
      const thru = async v => { view = serve ? 'toss' : 'swing'; clearCuts(); bars(true); post('cut1'); $('mini').hidden = true; scale = .8; await until(m.hit + .3); if (!live()) return; clearCuts(); untitle(); snap = true; scale = PACE; view = v; };
      return { tgt, thru };
    };
    if (key) { scale = PACE; view = 'rally'; await until(first.hit); if (!live()) return; toss = null; }
    await exchange(strokes, { ad, live, from: first.c, key, act, net, soft: SOFT.has(shot) });
    if (live()) stage.finish(won);
  },

  // 決着の姿。画面を押して飛ばしたときも、ここへ来る
  finish(won) {
    // 飛ばしたときも、得点はここで動く
    begin(won ? 'hero' : 'lost'); scale = 1; snap = true; orbit = 0; H.speed = R.speed = 0; H.mood = won ? 'shout' : 'regret'; R.mood = won ? 'regret' : 'joy'; if (won) wait(1500).then(() => { if (view === 'hero' && H.kind === 'fist') H.mood = 'joy'; }); ball.hide(); now = target = toss = null; H.goal = H.pos.clone(); H.hit = R.hit = null; H.swing(won ? 'fist' : 'slump', .3);
    flash(); if (won) { court.cheer(1); sound.roar(1); } $('mini').hidden = true; post('done');
  },
  // 確かめ用
  debug: { step, get court() { return court; }, free: (p, l, f) => { cam.position.set(...p); look.set(...l); cam.fov = f; cam.updateProjectionMatrix(); cam.lookAt(look); snap = true; renderer.render(scene, cam); return renderer.domElement; }, sound: sound.loaded, hold: v => { held = v; }, draw: () => { renderer.render(scene, cam); return renderer.domElement; }, info: () => renderer.info.render, get T() { return T; }, get view() { return view; }, get H() { return H; }, get R() { return R; }, get ball() { return ball; } },
};
init().then(() => post('ready'), e => { console.error(e); post('failed'); });
