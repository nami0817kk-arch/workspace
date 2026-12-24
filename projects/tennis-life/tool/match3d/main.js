// 試合の見せ場。3D の打ち合いと、大きな絵のカットを切り替える。
// 計算と選択肢はアプリ（lib/match_screen.dart）が持ち、ここは言われた場面を演じて合図を返すだけ。
//   アプリ → stage.open / idle / moment / aim / hit / finish / stop / sound
//   ここ   → ready（読み終えた） ask（選ぶ番） cut1・cut0（全面の絵） done（決着まで見せた）
import * as THREE from 'three';
import { loadKit, Player, STROKE } from './player.js';
import { buildCourt, Ball, Aim, W, L } from './court.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z), $ = id => document.getElementById(id);
const post = m => { if (window.Stage) window.Stage.postMessage(m); else window.onStage?.(m); };
const calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
const rand = (a, b) => a + Math.random() * (b - a), sign = x => x < 0 ? -1 : 1;

let renderer, scene, cam, court, ball, aim, H, R, OFF = {};
let T = 0, scale = 1, real = 0, running = false, waits = [], view = 'rally', look = V(0, 1, 0), snap = true, last = 0, token = 0, jolt = 0;
let toss = null, target = null, at = null, now = null, rival = false, ground = '#3f8fcb';

async function init() {
  await loadKit();
  renderer = new THREE.WebGLRenderer({ canvas: $('three'), antialias: true });
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  scene = new THREE.Scene(); cam = new THREE.PerspectiveCamera(50, .5, .1, 220);
  court = buildCourt(scene); ball = new Ball(scene); aim = new Aim(scene);
  H = new Player({ hair: 0x20222b, spiky: true }); R = new Player({ shirt: 0x24406e, shorts: 0x24406e, hair: 0xdfe6ec, skin: [1.08, 1.06, 1.04], spiky: true });
  R.face = Math.PI; scene.add(H.root, R.root);
  // 当たる瞬間のラケット面の場所を、実際に振らせて測る
  for (const k of ['fore', 'back', 'serve']) {
    H.pos.set(0, 0, 0); H.kind = k; H.w = 1; for (let i = 0; i < 4; i++) { H.t = -.0001; H.update(.0001); }
    OFF[k] = H.head();
  }
  for (const p of [H, R]) p.max = 7.2;
  place(V(1.2, 0, -12.6), V(-1, 0, 12.6)); size(); addEventListener('resize', size);
  renderer.compile(scene, cam); renderer.setAnimationLoop(frame);
  await Promise.all(['impact', 'smash', 'volley', 'eyes', 'shoe', 'line', 'noa', 'fist', 'back', 'slump'].map(n => { const i = new Image(); i.src = `art/${n}.webp`; return i.decode().catch(() => {}); }));
}
function size() { renderer.setPixelRatio(Math.min(devicePixelRatio, 2)); renderer.setSize(innerWidth, innerHeight, false); cam.aspect = innerWidth / innerHeight; cam.updateProjectionMatrix(); }
function place(h, r) {
  H.pos.copy(h); R.pos.copy(r);
  for (const p of [H, R]) { p.goal = p.pos.clone(); p.gt = 0; p.kind = 'fore'; p.t = 9; p.hit = null; p.speed = 0; p.dir = 0; }
  ball.hide(); aim.hide(); ball.hot = 0; toss = null; snap = true;
}

// ── 動き ──
const kindFor = (p, c) => (p === H ? c.x < p.pos.x : c.x > p.pos.x) ? 'fore' : 'back';
const footing = (p, kind, c) => { const o = OFF[kind], s = p === H ? 1 : -1; return V(c.x - s * o.x, 0, c.z - s * o.z); };
// 球に合う場所へ走り、当たる時刻に合わせて振る
function strike(p, kind, c, when) { p.goal = footing(p, kind, c); p.gt = when - (kind === 'serve' ? 1.6 : .12); p.hit = { kind, when }; }
function home(p, x = p.pos.x * .3) { p.goal = V(x, 0, p === H ? -12.6 : 12.6); p.gt = T + 1.3; }
function move(p, dt) {
  if (p.hit && T >= p.hit.when + STROKE[p.hit.kind][0][0]) { p.swing(p.hit.kind, p.hit.when - T); p.hit = null; }
  const d = p.goal.clone().sub(p.pos).setY(0), left = Math.max(p.gt - T, .05), far = d.length();
  let v = far < .02 ? 0 : Math.min(far / left, p.max);
  // 時間に余裕があれば、ゆっくり動き出さず早めに着く
  if (v > .05 && v < 2.2) v = Math.min(2.6, far / .12);
  if (dt > 0) { p.speed += (v - p.speed) * Math.min(1, dt * 11); p.pos.addScaledVector(d.normalize(), Math.min(far, v * dt)); }
  if (v > .2) { const a = Math.atan2(d.x, d.z) - p.face, w = Math.atan2(Math.sin(a), Math.cos(a)); p.dir += (Math.max(-1.75, Math.min(1.75, w)) - p.dir) * Math.min(1, dt * 12); }
}
// ネットを越えるだけの高さ
function clear(a, b, h) { if (a.z * b.z >= 0) return h; const u = a.z / (a.z - b.z); return Math.max(h, (1.16 - (a.y + (b.y - a.y) * u)) / (4 * u * (1 - u))); }
// a から打って、c で相手のラケットに当てる。返すのは当たる時刻
function pass(a, c, { d = 1.4, h = 1, serve = false } = {}) {
  const s = sign(c.z), far = Math.abs(c.z);
  // ネットぎわの相手には、弾む前に届く
  if (far < 5) { const t = T + d * .7; ball.fly(T, a, c, t, c, t + .01, clear(a, c, h * .6), 0, true); return t; }
  const z = s * (serve ? 5.4 : Math.max(2.2, far - 3.5)), u = (z - a.z) / (c.z - a.z), b = V(a.x + (c.x - a.x) * u, .035, z);
  ball.fly(T, a, b, T + d * (serve ? .5 : .66), c, T + d, clear(a, b, h), .5); return T + d;
}
function drive(a, b, d, h) { const c = b.clone().sub(a).setY(0).normalize().multiplyScalar(4.6).add(b).setY(.85); ball.fly(T, a, b, T + d, c, T + d + .5, clear(a, b, h), .55); return T + d; }
// ネットにかかって落ちる
async function netted(a, live) {
  const s = sign(a.z), n = V(a.x * .45, .8, s * .07), t = T + .5; ball.fly(T, a, n, t, n, t + .01, .12, 0, true);
  await until(t); if (!live()) return; pock(.5, 200); ball.fly(T, n, V(n.x + .1, .035, s * .7), T + .42, V(n.x + .25, .05, s * 1.6), T + .8, .05, .12);
}

const CAM = {
  rally: () => [V(H.pos.x * .7, 3.9, -21.8), V(H.pos.x * .4, .7, -1), 50],
  // 下の欄に隠れないよう、選手を上に寄せる
  idle: () => [V(H.pos.x * .55, 5.0, -23.0), V(H.pos.x * .35, -3.4, 0), 56],
  intro: () => [V(2.9 - Math.min(real, 2) * .5, 1.3, -17.2), V(-.4, 1.4, 6), 46],
  choice: () => { const b = target?.b; return [V(H.pos.x - 1.05, 2.0, H.pos.z - 3.7), V(H.pos.x * .55 + (b ? b.x * .16 : 0), cam.aspect > .5 ? -2.5 : -1.7, H.pos.z + 16.2), 60]; },
  serve: () => { const b = target?.b; return [V(H.pos.x - 1.2, 2.3, H.pos.z - 5.4), V(H.pos.x * .4 + (b ? b.x * .16 : 0), -1.2, H.pos.z + 16.2), 60]; },
  chase: () => { const b = ball.m.position; return [V(b.x * .8 + H.pos.x * .1, Math.max(1.5, b.y + .7), b.z - 5.2), V(b.x * .9, .8, b.z + 5), 54]; },
  land: () => [V(at.x * .55, 1.0, at.z - 5.2), V((at.x + R.pos.x) / 2, .8, at.z + 1.5), 52],
  hero: () => [V(H.pos.x + 1.5, 1.35, H.pos.z + 3.6), V(H.pos.x - .05, .65, H.pos.z), 46],
  lost: () => [V(H.pos.x + 1.0, 1.9, H.pos.z - 4.6), V(H.pos.x - .1, .3, H.pos.z), 48],
};

function frame(ms) { const dt = Math.min(.05, (ms - last) / 1000 || 0); last = ms; if (running) { step(dt); renderer.render(scene, cam); } }
function step(dt) {
  real += dt; const d = dt * scale; T += d;
  for (const w of waits.filter(w => (w.real ? real : T) >= w.t)) { waits.splice(waits.indexOf(w), 1); w.go(); }
  if (toss) {
    const u = Math.min(1, (T - toss.t0) / (toss.t1 - toss.t0)), c = toss.c;
    if (u > 0) ball.hold(V(c.x + toss.s * .25 * (1 - u), 1.75 + (c.y - 1.75) * u + 4.6 * u * (1 - u), c.z - toss.s * .1 * (1 - u)));
    if (u >= 1) toss = null;
  }
  for (const p of [H, R]) { move(p, d); p.update(d); }
  ball.update(T, d); aim.update(real); court.update(real, dt);
  const [p, l, f] = CAM[view](), k = snap ? 1 : 1 - Math.exp(-dt * (view === 'chase' ? 9 : 4.5));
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

// ── 音（その場で作る） ──
let ac, mute = false;
function pock(v = 1, f = 520) {
  if (mute) return; try {
    ac ||= new AudioContext(); if (ac.state === 'suspended') ac.resume(); const t = ac.currentTime, o = ac.createOscillator(), g = ac.createGain(); o.type = 'triangle'; o.frequency.setValueAtTime(f, t); o.frequency.exponentialRampToValueAtTime(f * .3, t + .09);
    g.gain.setValueAtTime(.5 * v, t); g.gain.exponentialRampToValueAtTime(.001, t + .13); o.connect(g).connect(ac.destination); o.start(t); o.stop(t + .15);
  } catch { /* 音が出せない環境 */ }
}
function roar(v = 1, len = 2.6) {
  if (mute || !ac) return; const n = ac.sampleRate * len, b = ac.createBuffer(1, n, ac.sampleRate), d = b.getChannelData(0); let y = 0;
  for (let i = 0; i < n; i++) { y += (Math.random() * 2 - 1 - y) * .16; d[i] = y * Math.min(1, i / ac.sampleRate / .25) * (1 - i / n); }
  const s = ac.createBufferSource(), g = ac.createGain(); s.buffer = b; g.gain.value = .55 * v; s.connect(g).connect(ac.destination); s.start();
}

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
function band(name, cls) { const b = document.createElement('div'), i = document.createElement('i'); b.className = 'band ' + cls; i.style.backgroundImage = `url(art/${name}.webp)`; b.append(i); $('cuts').append(b); }
function full(name, cls = '') { const b = document.createElement('div'); b.className = `full ${cls} f-${name}`; b.style.backgroundImage = `url(art/${name}.webp)`; $('cuts').append(b); $('mini').hidden = true; post('cut1'); }
function clearCuts() { $('cuts').replaceChildren(); rays(false); $('mini').hidden = false; post('cut0'); }
function flash() { const f = $('flash'); f.classList.remove('go'); void f.offsetWidth; f.classList.add('go'); }
const say = t => { $('say').textContent = t; $('say').className = t ? 'on' : ''; };
function title(t, sub = '') { const e = $('call'); e.replaceChildren(); const b = document.createElement('b'); b.textContent = t; e.append(b); if (sub) { const s = document.createElement('span'); s.textContent = sub; e.append(s); } e.className = 'on'; }
const untitle = () => { $('call').className = ''; };

// 始めるたびに前の流れを捨てる。返すのは「まだ自分の番か」
function begin(v) { const my = ++token; waits = []; scale = 1; real = 0; clearCuts(); untitle(); say(''); aim.hide(); running = true; view = v; return () => my === token; }

// ── 打ち方ごとの狙い ──
const NET = new Set(['approach', 'drop', 'fingertip', 'serveVolley']), BACK = new Set(['backLine', 'backFlash']), SOFT = new Set(['drop', 'fingertip']);
function aimOf(shot, c) {
  // o は相手のいない側、s は打つ所の側、box はサーブを入れる側
  const o = -sign(R.pos.x), s = sign(c.x), box = -sign(H.pos.x), p = (x, z, d, h) => ({ b: V(x, .035, z), d, h });
  switch (shot) {
    case 'bigServe': return p(box * 3.75, 5.9, .48, .1);
    case 'untouchable': return p(box * .35, 6.15, .42, .1);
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
function beyond(a, b) { const far = Math.min(13.4, b.z + (b.z < 4 ? 1.4 : 3)), u = (far - a.z) / (b.z - a.z); return V(a.x + (b.x - a.x) * u, 1, far); }

// 最後の1打。end は into（決まる）net（ネット）long（長い）
async function last1({ mine, end }, from, soft, live) {
  if (end === 'net') { view = 'rally'; await netted(from, live); if (!live()) return; roar(mine ? .3 : 1); await wait(950); return; }
  if (!mine) {
    if (rival) { scale = .05; full('noa', 'pan'); await wait(620); if (!live()) return; clearCuts(); scale = 1; }
    const side = -sign(H.pos.x), t = drive(from, V(side * 3.6, .035, -10.6), .62, .5); H.goal = V(side * 1.6, 0, -12.6); H.gt = t + .3;
    await until(t); if (!live()) return; pock(.6, 300); roar(.5); await wait(900); return;
  }
  const side = -sign(R.pos.x); at = soft ? V(side * 2.6, .035, 2.7) : V(side * 3.72, .035, end === 'long' ? 12.9 : 10.9); ball.hot = 1;
  const t = drive(from, at, soft ? .95 : .66, soft ? .9 : .45); view = 'chase';
  // 相手は追うが、あと少しで届かない
  R.goal = soft ? V(at.x * .8, 0, 6.8) : V(at.x - side * 1.2, 0, 12.6); R.gt = t + .3; if (!soft) R.hit = { kind: side < 0 ? 'back' : 'fore', when: t + .45 };
  await until(t - .15); if (!live()) return; view = 'land';
  if (end === 'into' && !soft) {
    scale = .05; if (rival) { full('noa', 'pan'); await wait(700); if (!live()) return; clearCuts(); }
    band('line', 'mid'); await wait(780); if (!live()) return; clearCuts();
  }
  scale = .5; pock(.6, 300); if (end === 'into') { court.cheer(1); roar(1); }
  await wait(end === 'into' ? 650 : 1000);
}

// ── アプリから呼ぶ ──
const LOOKS = [[0xc8463a, 0x23262e, 0x3a2a22], [0x2f7d5b, 0xf2f2ee, 0x1c1c22], [0xf0b13a, 0x2b3a55, 0x6b4628], [0x6a58a8, 0x2a2a34, 0xc9a25e], [0xe9e4dc, 0x7b2f3a, 0x23232a], [0x2f8fa3, 0x18303a, 0x8a5c34]];
const stage = window.stage = {
  open({ surface, indoor, foe, noa, top }) {
    rival = noa; court.dress(surface, indoor); ground = { hard: '#3f8fcb', clay: '#cc6a3f', grass: '#74ad4e' }[surface];
    if (noa) R.paint(0x24406e, 0x24406e, 0xdfe6ec); else R.paint(...LOOKS[Math.abs(foe) % LOOKS.length]);
    document.documentElement.style.setProperty('--top', top + 'px');
    place(V(1.2, 0, -12.6), V(-1, 0, 12.6)); stage.idle();
  },
  sound(on) { mute = !on; },
  stop() { token++; waits = []; running = false; clearCuts(); },

  // 勝負どころの合間。打ち合いを続けておく
  async idle() {
    const live = begin('idle'); let p = H, c = V(rand(-1, 1), 1, -12.2); now = target = toss = null; ball.hide(); ball.hot = 0; home(R, rand(-1, 1)); strike(H, 'fore', c, T + 1); await until(T + 1);
    while (live()) {
      pock(.55, 500); const q = p === H ? R : H, to = V(rand(-3, 3), 1, (q === H ? -1 : 1) * rand(11.8, 12.8)), t = pass(c, to, { d: rand(1.35, 1.6), h: rand(.9, 1.6) });
      strike(q, kindFor(q, to), to, t); home(p); await until(t); p = q; c = to;
    }
  },

  // 勝負どころ。選ぶ直前まで見せて ask を返す。me・foe は [右が+, 手前が+] の m
  async moment(m) {
    const live = begin('rally'), c = V(-m.me[0], 1, -m.me[1]), r = V(-m.foe[0], 1, -m.foe[1]); now = { c }; target = null; T = 0; title(m.title, m.score);
    if (m.turn === 'serving') {
      c.set(-m.me[0], 2.72, -11.6); place(footing(H, 'serve', c), r.clone().setY(0)); view = 'intro'; now.hit = 2.1; now.kind = 'serve'; strike(H, 'serve', c, now.hit); H.gt = 0;
      toss = { t0: 1.1, t1: now.hit, c, s: 1 }; await until(1.0); if (!live()) return; untitle(); view = 'serve'; await until(1.62);
    } else {
      let t;
      if (m.turn === 'receiving') {
        const s = V(r.x, 2.72, 11.6); place(V(c.x * .7, 0, -13), footing(R, 'serve', s)); strike(R, 'serve', s, 1.9); R.gt = 0; toss = { t0: .95, t1: 1.9, c: s, s: -1 };
        await until(1.2); if (!live()) return; untitle(); await until(1.9); if (!live()) return; toss = null; pock(.9, 460); t = pass(s, c, { d: 1.0, serve: true, h: .1 }); home(R);
      } else {
        const a = V(-sign(c.x) * 1.2, 1, -12.4); place(V(a.x + .6, 0, -12.8), V(r.x * .3, 0, Math.min(12.6, r.z + 3))); strike(H, 'fore', a, .9);
        await until(.9); if (!live()) return; pock(.9); t = pass(a, r, { h: 1.2 }); strike(R, kindFor(R, r), r, t); home(H, 0);
        await until(Math.min(t, 1.5)); if (!live()) return; untitle(); await until(t); if (!live()) return; pock(.9, 460); t = pass(r, c, { d: 1.5, h: 1.1 }); R.goal = V(r.x * .9, 0, r.z); R.gt = T + 1;
      }
      now.hit = t; now.kind = c.x < 0 ? 'fore' : 'back'; strike(H, now.kind, c, t); await until(t - .36);
    }
    if (!live()) return; scale = .03; if (view !== 'serve') view = 'choice'; post('ask');
  },
  // 選びかけの打ち方の狙いを見せる
  aim(shot) { if (!now) return; target = aimOf(shot, now.c); aim.show(now.c, target.b, clear(now.c, target.b, target.h)); },

  // 選んだ打ち方を、決着まで演じる
  async hit({ shot, name, hot, won, strokes }) {
    if (!now) { stage.finish(won); return; }
    const m = now, my = ++token, live = () => my === token, net = NET.has(shot), serve = m.kind === 'serve', tgt = aimOf(shot, m.c); waits = []; aim.hide(); untitle(); say('');
    if (BACK.has(shot)) m.kind = 'back';
    scale = .012; clearCuts(); band(serve ? 'eyes' : 'shoe', 'top'); await wait(400); if (!live()) return; band(serve ? 'shoe' : 'eyes', 'low'); await wait(580); if (!live()) return;
    flash(); clearCuts(); rays(true); if (hot) title(name); pock(1.3, 380);
    full(serve ? 'smash' : net ? 'volley' : m.kind === 'back' ? 'back' : 'impact', hot ? 'hot' : ''); await wait(hot ? 1150 : 800); if (!live()) return;
    flash(); clearCuts(); untitle();
    // 絵の裏で、当たる瞬間の姿勢にそろえる
    toss = null; T = m.hit; H.hit = null; H.pos.copy(footing(H, m.kind, m.c)); H.goal = H.pos.clone(); H.swing(m.kind, 0); scale = 1; jolt = .35; ball.hot = hot ? 1 : 0; pock(1.3, 420);
    let from = m.c;
    for (const [i, s] of strokes.entries()) {
      const p = s.mine ? H : R, q = s.mine ? R : H; say(s.text);
      if (i === strokes.length - 1) { await last1(s, from, SOFT.has(shot), live); break; }
      let to, t; view = 'rally';
      if (i === 0) {
        to = beyond(from, tgt.b); const u = (tgt.b.z - from.z) / (to.z - from.z), d = Math.max(tgt.d / u, R.pos.distanceTo(to) / 6.2);
        t = T + d; ball.fly(T, from, tgt.b, T + d * u, to, t, clear(from, tgt.b, tgt.h), .55);
      } else {
        const close = q === H && net; to = V(-sign(q.pos.x) * (close ? 1.4 : 2.7), close ? 1.15 : 1, q === R ? 12.2 : close ? -4.2 : -11.9);
        t = pass(from, to, { d: Math.max(1.35, q.pos.distanceTo(to) / 5.6), h: 1.1 });
      }
      strike(q, kindFor(q, to), to, t); if (p === H && net) { H.goal = V(H.pos.x * .4, 0, -7); H.gt = t; } else home(p);
      await until(t); if (!live()) return; pock(1, 480); ball.hot = 0; from = to;
    }
    if (live()) stage.finish(won);
  },

  // 決着の姿。画面を押して飛ばしたときも、ここへ来る
  finish(won) {
    begin(won ? 'hero' : 'lost'); snap = true; ball.hide(); now = target = toss = null; H.goal = H.pos.clone(); H.hit = R.hit = null; H.swing(won ? 'fist' : 'slump', .3);
    flash(); if (won) court.cheer(1); full(won ? 'fist' : 'slump', 'slow'); post('done');
  },
  // 確かめ用
  debug: { step, info: () => renderer.info.render, get T() { return T; }, get view() { return view; }, get H() { return H; }, get R() { return R; }, get ball() { return ball; } },
};
init().then(() => post('ready'), e => { console.error(e); post('failed'); });
