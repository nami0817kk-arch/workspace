'use strict';
// 1打の流れ・指・カメラ・音。
const over = $('over'), oc = over.getContext('2d');
let W = 400, H = 800, DPR = 1;
let b = null, pin = null, wind = [0, 0], shots = 0, club = 0, side = 0, back = 0;
let mode = 'title', drag = null, base = 0, sw = null, s = null, from = null, freeze = 0, trailWet = [], spinKick = 0, snap = true, fast = false;
let cq = 4, last = 0, show = null; // show：上がったあと、旗のうしろに立つ姿

/* ---------- アプリとのやり取り ---------- */
// アプリが golf.play(設定) を呼ぶ。ホールが終わるたびに hole、大会が終わったら done を返す。成長・クラブ・物語はアプリ側（lib/game/life.dart）
const plainLook = { size: 1, body: 'boy', shirt: '#1f5fbf', hat: '#ffffff' };
let cfg = { holes: [3, 4, 5], me: { ...plain, ...plainLook }, foe: { ...plain, ...plainLook, name: '氷室', sd: 90, shirt: '#39424e', hat: '#8fd8ff' }, marks: {}, card: [] };
const tell = (kind, more = {}) => window.Golf?.postMessage(JSON.stringify({ kind, ...more }));
let players = [cfg.me, cfg.foe];

/* ---------- 2人の番 ---------- */
let turn = 0, P = [], cup = { i: 0, order: cfg.holes, sum: [0, 0], card: [], on: false };
let hot = null, gauge = 0, foeHot = false; // hot：必殺技を構えた打つ人。gauge：会心の数（3でたまる）。foeHot：相手がこのホールで使ったか
const A = () => hot ?? players[turn], hole9 = () => cup.order[cup.i], foe = () => { const o = P[1 - turn]; return o.shots && !o.done ? o.b : null; };
const over0 = n => n > 0 ? '+' + n : n < 0 ? '−' + -n : '±0';
const dirOf = (x, f) => atan2(x - b.x, f - b.f), dPin = (o = b) => hypot(pin[0] - o.x, pin[1] - o.f);
const lie = () => shots ? surf(b.x, b.f) : 'tee';
const can = i => lie() === 'green' ? i === PUTT : i === PUTT ? lie() === 'fair' && dPin() < 34 : !(i === 0 && shots) && !(i < 2 && lie() === 'sand');
const reach = i => i === PUTT ? clamp(dPin() * 1.8, 4, 40) : CLUBS[i].d * farK(A(), i, lie());
const placeFlag = () => flag.position.set(pin[0], height(...pin), -pin[1]);
const swap = t => { Object.assign(P[turn], { b, shots }); turn = t; ({ b, shots } = P[t]); };

function setUp(i) { // 旗と風と球を置く
  buildHole(i); pin = PINS[(Math.random() * PINS.length) | 0]; const a = Math.random() * 6.3, w = Math.random() * (cfg.wind ?? 5); wind = [sin(a) * w, cos(a) * w];
  P = [0, 1].map(() => ({ b: { x: 0, f: 0, y: height(0, 0) }, shots: 0, done: false })); turn = 0; ({ b, shots } = P[0]); snap = true; s = null;
}
setUp(0); placeFlag();
const cp = V(1.2, height(0, 0) + 3.2, -7), cl = V(-10, 2, 160);

function play(c) {
  cfg = c; LEAN = c.lean ?? 1; players = [cfg.me, cfg.foe]; gauge = c.gauge ?? 0; day = c.day ?? [0, 0, 0]; const st = document.documentElement.style; st.setProperty('--top', (c.top ?? 0) + 'px'); st.setProperty('--bottom', (c.bottom ?? 0) + 'px'); st.setProperty('--hint', cfg.me.ult ? '158px' : '100px');
  cup = { i: c.card.length, order: [...c.holes], sum: [0, 0], card: c.card, on: true };
  c.card.forEach((h, i) => { if (i >= 3) cup.order.push(extra(i)); cup.sum = cup.sum.map((v, p) => v + h[p] - HOLES[cup.order[i]].par); });
  run(true); if (players.some(p => p.body && !BODY[p.body])) { $('card').hidden = false; $('card').innerHTML = '<p>コースを作っています</p>'; }
  Promise.all(players.map(p => fetchBody(p.body ?? 'boy'))).then(() => { if (cfg === c) begin(); });
}
function begin() {
  shootFans();
  if (cup.i >= 3 && cup.sum[0] !== cup.sum[1]) return cupEnd();
  if (cup.i >= 3) cup.order.push(extra(cup.i)); startHole();
}
const extra = i => cfg.holes[[1, 0, 1, 2][i % 4]]; // 延長戦のホール
const run = on => { last = performance.now(); gl.setAnimationLoop(on ? tick : null); };
function startHole() {
  $('card').hidden = false; $('card').innerHTML = '<p>コースを作っています</p>';
  foeHot = false; later(40, () => { setUp(hole9()); placeFlag(); $('card').hidden = true; const last = cup.card.at(-1); if (last && last[1] < last[0]) swap(1); say(`${cup.i < 3 ? cup.i + 1 + '番' : '延長戦'}`, `パー${PAR}`); ready(); });
}
function ready() {
  mode = 'aim'; $('data').hidden = true; dent.visible = divot.visible = false; hot = null; s = null; sw = null; show = null; side = back = 0; tailPts = []; drag = null; fast = false; aimEnd = null; dress(A());
  const d = dPin();
  if (lie() === 'green') club = PUTT; else { club = 6; const want = !shots && PAR > 3 ? 999 : d + (height(...pin) - b.y) * .8; while (club > 0 && reach(club) < want && can(club - 1)) club--; }
  base = shots ? dirOf(...pin) : PAR === 3 ? dirOf(...pin) : dirOf(...HOLE.aim);
  if (turn) { hint(`${cfg.foe.name}の番。押すと早送り`); hud(); drawMap(b, pin, null, foe()); const mine = b; later(350, () => { if (b !== mine || mode !== 'aim') return; const u = cfg.foe.ult; if (u && cup.i === 2 && !foeHot && ripe(u.k, !shots, b, pin)) { foeHot = true; hot = { ...cfg.foe, on: u }; } const o = aiShot(b, !shots, pin, wind, A(), cfg.foe.sd); if (hot) o.q = min(o.q, 1); club = o.club; base = o.a; hud(); later(fast ? 60 : 650, () => { sw = { ...o, t: 0, top: club === PUTT ? .4 : (.6 + o.p * 2.7) * big(), done: false }; mode = 'swing'; }); }); return; }
  spinUI(); hud(); drawMap(b, pin, null, foe());
  hint(gauge >= 3 && cfg.me.ult ? `「${cfg.me.ult.name}」が使える` : !shots ? '画面を下へ引いて、輪が重なったら離す' : { sand: '砂の上。輪の合う間が短い', rough: '深い芝。回転がかからず、止まりにくい', green: '青い粒は、低い方へ流れる' }[lie()] ?? '');
  { const t = leanText(), h = $('hint'); if (t) h.textContent += (h.textContent && '\n') + t; }
}
const big = () => .8 + .025 * (players[turn].lv?.[0] ?? 8); // 飛距離が伸びるほど、大きく振る
// 足元の傾き。いちばん効くものを1つ、ひと言で
function leanText() {
  if (lie() === 'tee' || club === PUTT) return ''; const [nx, nf] = slope(b.x, b.f), toe = (nx * cos(base) - nf * sin(base)) * LEAN, rise = (nx * sin(base) + nf * cos(base)) * LEAN;
  if (max(abs(toe), abs(rise)) < .045) return ''; return abs(toe) >= abs(rise) ? toe > 0 ? 'つま先上がり：左へ曲がる' : 'つま先下がり：右へ曲がる' : rise > 0 ? 'のぼり坂：高く上がる' : 'くだり坂：低く出る';
}
const strength = () => drag ? clamp((drag.y - drag.y0 - 14) / min(H * .24, 200), 0, 1) : 0;
const aimA = () => base + (drag ? clamp((drag.x0 - drag.x) / W, -1, 1) * (club === PUTT ? .7 : .9) : 0);
// 輪。1150ミリ秒で縮み、その78%のところで重なる
const LOOP = 1150, HIT = .78, ringAt = now => ((now - drag.t0) % LOOP) / LOOP;
function release(now) {
  const p = strength(), a = aimA(), ms = (ringAt(now) - HIT) * LOOP; drag = null; aimG.visible = arc.visible = false;
  if (p < .04) return hud();
  const q = judge(ms, tightK(A(), club, lie())); sw = { club, p, a, q, sign: ms < 0 ? -1 : 1, side, back, reach: reach(PUTT), t: 0, top: club === PUTT ? .25 + p * .5 : (.6 + p * 2.7) * big(), done: false }; mode = 'swing'; hud(); hint('');
}
function strike() {
  const { p, q } = sw, putt = club === PUTT, L = lie(); from = { ...b, lie: L, shots, club }; if (!shots) reach0 = CLUBS[0].d * farK(players[turn], 0, 'tee'); const on = q < 2 && hot?.on, lost = hot && !on; s = fire(b, sw, lost ? players[turn] : A(), L, wind); shots++;
  if (!turn) { stat.n++; if (!q) { stat.perf++; day[1]++; } gauge = hot ? 0 : min(3, gauge + !q); } hot = null;
  snd(putt ? 'putt' : 'hit', q, p); if (on) snd('ult');
  tailPts = [ball.position.clone()]; tailColor.set(on ? '#ff8a2b' : turn ? '#8fd8ff' : q ? ['#ffffff', '#b9f5c4', '#7fe3ff', '#d9a8ff'][[3, 5, 7].filter(n => (cfg.me.lv?.[0] ?? 0) >= n).length] : '#ffd84a'); mode = 'fly'; trailWet = [{ ...b }]; cq = 0; hud();
  if (!q) { if (!turn) { freeze = .075; navigator.vibrate?.(18); } spinKick = 1; burst(b.x, b.y + .1, b.f, '#ffd84a', 16, 3.2, .05); }
  if (on) { spinKick = 2.4; burst(b.x, b.y + .2, b.f, '#ff8a2b', 46, 5, .035, 2); }
  $('data').hidden = putt; if (!putt) $('data').innerHTML = `<tr><td>球の速さ<td>${round(s.v0 * 3.29)}<td>km/h</tr><tr><td>角度<td>${round(s.th / deg)}<td>度</tr><tr><td>回転<td>${round(s.w / BALL * 9.55 / 10) * 10}<td>/分</tr><tr><td>高さ<td id="top">0<td>ヤード</tr>`;
  if (!putt && L !== 'tee' && L !== 'sand') mark(divot, b.x + sin(sw.a) * .25, b.f + cos(sw.a) * .25);
  if (!putt && L !== 'tee') burst(b.x, b.y, b.f, L === 'sand' ? '#f7e6b4' : '#5aa53f', 12, 2.6, .06);
  if (on) say(who(on.name + '！'), '', 'ult'); else if (lost) say('不発', '輪を、大きく外した'); else if (!turn && (!putt || !q)) say(QUALITY[q].name, '', q ? '' : 'gold');
}
const who = t => turn ? cfg.foe.name + '　' + t : t, wait = (ms, f) => later(turn ? fast ? 250 : ms * .6 : ms, f);
function event(e) {
  const g = surf(s.x, s.f);
  if (e === 'bounce') { snd('land', g); if (s.hops === 1 && g !== 'sand') mark(dent, s.x, s.f); if (s.hops < 3) burst(s.x, s.y, s.f, g === 'sand' ? '#f7e6b4' : '#bfe88a', 7, 2, .05); if (s.hops === 1 && s.w > 9 && g === 'green') later(250, () => snd('spin')); }
  else if (e === 'skip') { snd('water'); burst(s.x, SEA, s.f, '#ffffff', 26, 4, .1, 1.8); say(who('水を切った！'), '', 'gold'); }
  else if (e === 'tree') { snd('tree'); say(who('木に当たった')); burst(s.x, s.y, s.f, '#4da545', 16, 3, .14, .4); }
  else if (e === 'pin') { snd('pin'); say(who('旗に当たった！'), '', 'gold'); }
  else if (e === 'lip') { snd('pin'); say('ふちに、けられた'); }
  else if (e === 'water') {
    mode = 'wait'; shots++; snd('water'); burst(s.x, SEA, s.f, '#ffffff', 26, 4, .12, 1.8); say(who('池に入った'), '1打足して、手前から');
    const d = [...trailWet].reverse().find(p => surf(p.x, p.f) !== 'water' && height(p.x, p.f) > .6 && !inTree(p.x, height(p.x, p.f) + 2, p.f)) ?? from;
    wait(1700, () => { b = { x: d.x, f: d.f, y: height(d.x, d.f) }; next(shots >= PAR + 5); });
  } else if (e === 'cup') {
    mode = 'wait'; b = { x: pin[0], f: pin[1], y: height(...pin) - .12 }; sync(); snd('cup'); $('dist').textContent = 'カップイン'; show = { good: shots <= PAR, t: 0, x: pin[0] + sin(sw.a) * 2.1 + cos(sw.a) * .75, f: pin[1] + cos(sw.a) * 2.1 - sin(sw.a) * .75, a: sw.a }; if (!turn) navigator.vibrate?.(30); burst(pin[0], b.y + .2, pin[1], '#ffd84a', 34, 3, .06, 2);
    const n = shots - PAR; if (n < 0 || from.club !== PUTT) snd('clap'); say(who(shots === 1 ? 'ホールインワン！' : nameOf(n)), from.club !== PUTT ? '直接、入った！' : '', n < 0 ? 'gold' : ''); wait(2100, () => next(true));
  } else if (e === 'stop') {
    mode = 'wait'; b = { x: s.x, f: s.f, y: s.y }; const run = round(hypot(b.x - from.x, b.f - from.f)), d = dPin(); let w = 500;
    if (!from.shots && !turn && PAR > 3) { cfg.marks[hole9()] = [b.x, b.f]; if ((g === 'fair' || g === 'green') && run > reach0 * .85) day[0]++; }
    if (from.club === PUTT && d < .55) { shots++; say(who('OK'), '1打足して、上がり'); return wait(1200, () => next(true)); }
    if (from.club !== PUTT && g === 'green') { say(who(d < 1.5 ? 'ピタリ！' : d < 4 ? 'ナイスオン！' : 'グリーンに乗った'), `あと${d.toFixed(1)}ヤード`, d < 4 ? 'gold' : ''); if (d < 4) { snd('clap'); if (!turn) day[2]++; } w = 1500; }
    else if (!from.shots) { say(who(run + 'ヤード'), { fair: 'フェアウェイ', rough: '深い芝', sand: '砂の中' }[g] ?? '', ''); w = 1500; }
    wait(w, () => next(shots >= PAR + 5));
  }
}
// 上がったか、旗から遠い人が次に打つ
function next(done) {
  P[turn].done = done; Object.assign(P[turn], { b, shots }); const o = P[1 - turn]; let t = turn;
  if (done && o.done) return holeEnd();
  if (done || (!o.done && (!o.shots || dPin(o.b) > dPin()))) t = 1 - turn;
  if (t !== turn) { swap(t); snap = true; } ready();
}
const nameOf = n => ({ '-3': 'アルバトロス！', '-2': 'イーグル！', '-1': 'バーディー！', 0: 'パー', 1: 'ボギー', 2: 'ダブルボギー' }[n] ?? `${shots}打`);
const later = (ms, f) => setTimeout(f, ms);
const table = () => `<table><thead><tr><th><th>${cup.card.map((c, i) => i < 3 ? i + 1 + '番' : '延長').join('<th>')}<th>合計</thead>${['あなた', cfg.foe.name].map((n, p) => `<tr><th>${n}<td>${cup.card.map(c => c[p]).join('<td>')}<td><b>${over0(cup.sum[p])}</b></tr>`).join('')}</table>`;
let stat = { n: 0, perf: 0 }, day = [0, 0, 0], reach0 = 0; // day：その日の良かったこと（遠くへ飛ばして道に残した・会心・旗のそばに寄せた）
function holeEnd() {
  snap = true; const c = [P[0].shots, P[1].shots]; cup.card.push(c); cup.sum = cup.sum.map((v, i) => v + c[i] - PAR); cup.i++;
  tell('hole', { card: cup.card, marks: cfg.marks, gauge, day, ...stat }); stat = { n: 0, perf: 0 }; const d = cup.sum[0] - cup.sum[1];
  if (cup.i >= 3 && d) return cupEnd();
  if (cup.i >= 3) cup.order.push(extra(cup.i));
  card(`<h1>${d ? `${abs(d)}打${d < 0 ? 'リード' : '差を追う'}` : '並んだ'}</h1>${table()}<button class="go" id="go">${cup.i >= 3 ? '延長戦へ' : cup.i === 2 ? '最後のホールへ' : '次のホールへ'}</button>`, startHole);
}
function cupEnd() {
  const won = cup.sum[0] < cup.sum[1]; if (won) snd('clap');
  card(`<h1>${won ? '勝った！' : '負けた'}</h1>${table()}<button class="go" id="go">次へ</button>`, () => { $('go').disabled = true; later(120, () => { cup.on = false; run(false); whoosh(0); }); tell('done'); });
}
function card(html, f) { mode = 'title'; $('bar').hidden = true; hint(''); $('say').className = ''; $('card').hidden = false; $('card').innerHTML = html; if (f) $('go').onclick = () => { snd('tap'); f(); }; }

/* ---------- 文字 ---------- */
function say(a, c = '', cls = '') { const e = $('say'), m = document.createElement('small'); e.className = ''; e.textContent = a; m.textContent = c; e.append(m); void e.offsetWidth; e.className = 'on ' + cls; }
const hint = t => $('hint').textContent = t;
function hud() {
  const d = dPin(), w = hypot(...wind);
  $('dist').textContent = `あと${d < 20 ? d.toFixed(1) : round(d)}ヤード`;
  $('lie').textContent = `${cup.i + 1}番 パー${PAR}`;
  $('score').innerHTML = ['あなた', cfg.foe.name].map((n, i) => `<tr${i === turn ? ' class="on"' : ''}><td>${n}<td>${over0(cup.sum[i])}<td>${P[i].done ? '終了' : (i === turn ? shots : P[i].shots) + '打'}</tr>`).join('');
  $('wind').innerHTML = `<svg width="30" height="30" viewBox="-15 -15 30 30"><path transform="rotate(${(atan2(...wind) - base) * 180 / PI})" d="M0-13 8 0H3V13H-3V0H-8Z" fill="#12324a"/></svg>風 ${w.toFixed(1)}m`;
  $('wind').style.visibility = club === PUTT ? 'hidden' : '';
  if (!turn && mode === 'aim') ultUI(); $('bar').hidden = mode !== 'aim' || !!turn; $('spin').hidden = club === PUTT;
  $('club').innerHTML = `<b>${CLUBS[club].name}</b><span>${club === PUTT ? '引く長さで強さが決まる' : `いっぱいで${round(reach(club))}ヤード`}</span>`;
  for (const [id, k] of [['prev', -1], ['next', 1]]) { let i = club + k; while (CLUBS[i] && !can(i)) i += k; $(id).disabled = !CLUBS[i]; $(id).onclick = () => { snd('tap'); club = i; hud(); }; }
}
function ultUI() {
  const u = cfg.me.ult, e = $('ult'); e.hidden = !u; if (!u) return; const ok = gauge >= 3 && (club !== PUTT || u.k === 1); if (hot && !ok) hot = null;
  e.disabled = !ok; e.className = hot ? 'on' : ok ? 'ok' : ''; e.innerHTML = `<b>${u.name}</b><span>${hot ? '次の1打で使う' : '●'.repeat(gauge) + '○'.repeat(3 - gauge)}</span>`; e.setAttribute('aria-label', `必殺技 ${u.name}。会心${gauge}回。3回でたまる`);
}
$('ult').onclick = () => { snd('tap'); hot = hot ? null : { ...cfg.me, on: cfg.me.ult }; hud(); hint(hot ? ['木を越えて、遠くへ飛ぶ', '風にも坂にも、流されない', '池は水面を跳ね、芝ではぴたりと止まる'][cfg.me.ult.k] : ''); };
function spinUI() { const i = $('spin').firstElementChild; i.style.left = 50 + side * 32 + '%'; i.style.top = 50 + back * 32 + '%'; }
$('spin').onpointerdown = $('spin').onpointermove = e => {
  if (e.type === 'pointermove' && !e.buttons) return; e.preventDefault();
  const r = $('spin').getBoundingClientRect(); let x = (e.clientX - r.left) / r.width * 2 - 1, y = (e.clientY - r.top) / r.height * 2 - 1; const d = hypot(x, y); if (d > .8) { x *= .8 / d; y *= .8 / d; } if (d < .22) x = y = 0;
  side = x / .8; back = y / .8; spinUI(); hint(d < .22 ? 'まっすぐ' : abs(y) > abs(x) ? y > 0 ? '下を打つ：高く上がって、止まる' : '上を打つ：低く出て、転がる' : x > 0 ? '右へ曲がる' : '左へ曲がる');
};

/* ---------- 指 ---------- */
const cv = $('gl');
cv.addEventListener('pointerdown', e => { e.preventDefault(); snd(); if (turn && mode !== 'title') { fast = true; hint(''); return; } if (mode !== 'aim' || drag) return; try { cv.setPointerCapture(e.pointerId); } catch { } drag = { id: e.pointerId, x0: e.clientX, y0: e.clientY, x: e.clientX, y: e.clientY, t0: 0 }; });
cv.addEventListener('pointermove', e => { if (drag?.id !== e.pointerId) return; drag.x = e.clientX; drag.y = e.clientY; if (!drag.t0 && strength() > .04) { drag.t0 = performance.now(); hint(''); $('bar').hidden = true; } });
cv.addEventListener('pointerup', e => { if (drag?.id !== e.pointerId) return; if (drag.t0) release(performance.now()); else drag = null; if (mode === 'aim') hud(); });
cv.addEventListener('pointercancel', () => { drag = null; if (mode === 'aim') hud(); aimG.visible = arc.visible = false; });
cv.addEventListener('contextmenu', e => e.preventDefault());

/* ---------- ねらい ---------- */
let aimEnd = null;
function preview() {
  const p = strength(), a = aimA(), at = arc.geometry.attributes.position, pts = []; aimG.visible = arc.visible = p > .04; if (p <= .04) return aimEnd = null;
  if (club === PUTT) { const d = reach(PUTT) * p; aimEnd = { x: b.x + sin(a) * d, f: b.f + cos(a) * d };
    if (A().gear[2].line && !hot) { const t = roll(b, a, d); let e, n = 0; while (e !== 'stop' && n++ < 900 && pts.length < 90) { e = advance(t, 1 / 60, [999, 999]); if (n % 8 === 0) pts.push(t.x, t.y + .06, -t.f); } while (pts.length < 90) pts.push(t.x, t.y + .06, -t.f); }
    else for (let i = 1; i <= 30; i++) { const x = lerp(b.x, aimEnd.x, i / 30), f = lerp(b.f, aimEnd.f, i / 30); pts.push(x, height(x, f) + .06, -f); } }
  else {
    const t = fire(b, { club, a, p: p / QUALITY[0].k, q: 0, sign: 1, side, back }, A(), lie(), [0, 0]); let e, n = 0; while (n++ < 500 && t.air && t.hops < 1 && e !== 'water') { e = advance(t, 1 / 45, [999, 999]); if (e === 'tree') break; if (n % 7 === 0 && pts.length < 90) pts.push(t.x, t.y, -t.f); }
    aimEnd = { x: t.x, f: t.f }; while (pts.length < 90) pts.push(t.x, t.y, -t.f);
  }
  at.array.set(pts); at.needsUpdate = true;
  const h = max(SEA, height(aimEnd.x, aimEnd.f)), D = hypot(aimEnd.x - b.x, aimEnd.f - b.f), k = club === PUTT ? .22 : clamp(D * .022, .7, 4.4);
  aimG.position.set(aimEnd.x, h + .08, -aimEnd.f); ring.scale.setScalar(k); beam.visible = club !== PUTT; beam.scale.set(k * .5, clamp(D / 110, .25, 1.4), k * .5); beam.position.y = 13 * beam.scale.y;
  const g = surf(aimEnd.x, aimEnd.f); ring.material.color.set({ water: '#39b6ff', sand: '#ffe08a', rough: '#ffffff', fair: '#ffffff', green: '#ffcf33' }[g]); aimEnd.g = g; aimEnd.d = D;
}

/* ---------- カメラ ---------- */
function camera(dt) {
  let p, l, q = 6; const a = drag ? aimA() : sw && mode === 'swing' ? sw.a : base, B = (d, up, side = 0, o = b) => V(o.x - sin(a) * d + cos(a) * side, o.y + up, o.f - cos(a) * d - sin(a) * side);
  if (mode === 'title') { const t = performance.now() / 9000; p = V(GREEN.x + sin(t) * 46, 19, GREEN.f - 12 - cos(t) * 46); l = V(GREEN.x, 3, GREEN.f); q = 1.5; if (!cup.on) { p = V(5, height(0, 0) + 5.4, -13); l = V(-22, -2, 170); } }
  else if (mode === 'aim' || mode === 'swing') {
    if (club === PUTT) { const d = dPin(); p = B(3 + d * .16, 1.5 + d * .1, .25); l = B(-max(1.6, d * .62), -.1); }
    else { const k = strength(), D = aimEnd && drag ? aimEnd.d : reach(club); p = B(6.8 + k * 1.6, 2.7 + k * 2.4, -.25); const y = aimEnd ? height(aimEnd.x, aimEnd.f) - b.y : -b.y + 2; l = B(-D * .75, y * .75 - .5 - D * (.03 + k * .1)); }
  } else {
    const o = s ?? b, h = max(SEA, height(o.x, o.f)), v = hypot(o.vx ?? 0, o.vf ?? 0), putt = from.club === PUTT, d = dPin(o); cq += dt;
    if (show) { p = B(3.6, 1.8, .3, { x: pin[0], f: pin[1], y: h }); l = B(-2, 1.65, .4, { x: pin[0], f: pin[1], y: h }); q = 3.5; }
    else if (putt) { p = B(2.2, 1.35, .3, { ...o, y: h }); l = V(lerp(o.x, pin[0], .35), h + .1, lerp(o.f, pin[1], .35)); q = 3; }
    else {
      const k = smooth(.25, 1.3, cq), fall = o.vy < 0 || !o.air, near = clamp(d / 30, .35, 1), ha = v > 2 ? atan2(o.vx, o.vf) : atan2(pin[0] - o.x, pin[1] - o.f); camera.h = lerp(camera.h ?? ha, camera.h === undefined ? ha : camera.h + atan2(sin(ha - camera.h), cos(ha - camera.h)), min(1, dt * 2));
      const back = lerp(6, fall ? 9 * near + 2 : 15, k), up = fall ? 2.4 + 2.6 * near : 3.4; p = V(o.x - sin(camera.h) * back, max(o.y + up, h + 1.8), o.f - cos(camera.h) * back); l = V(o.x + sin(camera.h) * (fall ? 16 : 2) * k, fall ? max(h, o.y - 3.5) : o.y, o.f + cos(camera.h) * (fall ? 16 : 2) * k); q = lerp(1.2, 5, k);
      if (d < 26 && fall) l.lerp(V(pin[0], height(...pin) + .4, pin[1]), .4);
    }
  }
  if (mode !== 'fly') camera.h = undefined; if (snap) { snap = false; dt = 9; }
  const m = max(SEA, height(p.x, -p.z)) + .8; if (p.y < m) p.y = m;
  cp.lerp(p, 1 - Math.exp(-q * dt)); cl.lerp(l, 1 - Math.exp(-q * 1.3 * dt)); cam.position.copy(cp); cam.lookAt(cl);
  spinKick *= .02 ** dt; const fov = (W < H ? 58 : 46) - spinKick * 5; if (abs(cam.fov - fov) > .01) { cam.fov = fov; cam.updateProjectionMatrix(); }
}

/* ---------- 毎こま ---------- */
function sync() { const o = mode === 'fly' && s ? s : b, d = cam.position.distanceTo(ball.position), k = clamp(d * .085, 1, 9), h = max(SEA, height(o.x, o.f)); ball.scale.setScalar(k); ball.position.set(o.x, o.y + .07 * k, -o.f); spot.visible = !!(mode === 'fly' && s?.air); spot.position.set(o.x, h + .05, -o.f); spot.scale.setScalar(.09 * k); { const o = P[1 - turn]; foeBall.visible = mode !== 'title' && o.shots > 0 && !o.done; if (foeBall.visible) { const q = clamp(cam.position.distanceTo(foeBall.position) * .085, 1, 9); foeBall.scale.setScalar(q); foeBall.position.set(o.b.x, o.b.y + .07 * q, -o.b.f); } } }
let clock = 0, slow = 0, fine = 2;
function ease(ms) { // 遅いこまが続いたら、細かさと芝の数を1段ずつ落とす
  slow = clamp(slow + (ms > 24 && ms < 200 ? 1 : -1.5), 0, 90); if (slow < 90 || fine < 1.2) return; slow = 0; fine -= .35; turf.geometry.instanceCount = round(turf.geometry.instanceCount * .6); size();
}
function tick(now) {
  let dt = min(.05, max(0, now - last) / 1000); ease(now - last); last = now; clock += dt;
  if (freeze > 0) { freeze -= dt; dt = 0; }
  if (turn && (mode === 'fly' || mode === 'swing')) dt *= fast ? 8 : 2.2;
  if (mode === 'swing') {
    sw.t += dt; const T = club === PUTT ? .2 : .13; if (sw.t >= T && !sw.done) { sw.done = true; pose(0, club === PUTT); strike(); }
  }
  if (mode === 'fly') {
    if (s.air && !s.hops) dt *= 1.2; // 本物の滞空は長いので、少しだけ早回し
    const n = max(1, Math.ceil(dt / .008)); for (let i = 0; i < n && mode === 'fly'; i++) { const e = advance(s, dt / n, pin); if (e) event(e); }
    if (mode === 'fly' && !s.putt) {
      if (s.air && !s.hops) { s.top = max(s.top, s.y - from.y); $('top').textContent = round(s.top); }
      if (!s.air && !s.pulled && s.w > 1 && s.vx * s.hd[0] + s.vf * s.hd[1] < -.5) { s.pulled = true; say(who('バックスピン！')); }
    }
    if (mode === 'fly') { const u = trailWet.at(-1); if (hypot(u.x - s.x, u.f - s.f) > 2.5) trailWet.push({ x: s.x, f: s.f }); }
  }
  // 打つ人
  const golfer = mode !== 'title' && (mode === 'aim' || mode === 'swing' || (sw && clock - (sw.end ??= clock) < 1.6)); if (mode === 'aim' || mode === 'swing') { if (sw && mode === 'aim') sw = null; { const a = sw ? sw.a : aimA(); man.position.set(b.x - sin(a) * .2, b.y, -b.f + cos(a) * .2); man.rotation.y = -a; } if (sw) sw.end = clock; }
  man.visible = golfer || !!show; hold(sw && mode !== 'aim' ? sw.club : club); const putting = (sw && mode !== 'aim' ? sw.club : club) === PUTT;
  if (mode === 'aim') pose(drag ? (club === PUTT ? .25 + strength() * .5 : strength() * 3.3 * big()) * min(1, strength() * 8) : sin(clock * 2) * .03, putting, clock, drag ? 0 : smooth(1.6, 2, clock % 5) * (1 - smooth(3, 3.4, clock % 5)));
  else if (mode === 'swing') pose(sw.top * (1 - (sw.t / (club === PUTT ? .2 : .13)) ** 1.8), putting);
  else if (sw) { const u = min(1, (clock - sw.end) / .28); pose(-(from.club === PUTT ? .5 : 3.4 * big()) * (1 - (1 - u) ** 2.4), putting); }
  flag.children[0].visible = cloth.visible = !show; // 上がったら旗を抜く
  if (show) { show.t += dt; man.position.set(show.x, height(show.x, show.f), -show.f); man.rotation.y = -show.a - PI / 2; react(show.good, show.t); }
  if (mode === 'aim' && drag) preview();
  sync(); if (mode === 'fly') { const p = ball.position.clone(); tailPts.push(p); if (tailPts.length > TAIL) tailPts.shift(); } else if (tailPts.length) tailPts.shift();
  camera(dt || .001); sync(); drawTail(); moveBits(dt);
  grid.visible = (mode === 'aim' || mode === 'swing') && lie() === 'green'; if (grid.visible) moveBeads(clock);
  { const p = cloth.geometry.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i) + .575; p.setZ(i, sin(clock * 6 - x * 4) * .1 * x); } p.needsUpdate = true; flag.rotation.y = -atan2(wind[0], wind[1]) + PI / 2; }
  { const k = clamp(cam.position.distanceTo(flag.position) * .028, 1, 4.6); flag.children[0].scale.set(k, k, k); flag.children[0].position.y = 1.3 * k; cloth.scale.setScalar(k); cloth.position.set(.58 * k, 2.2 * k, 0); }
  time.value = clock; cheer.value = +(clock < cheerTill); moveTurf(mode === 'fly' && s ? s : b);
  sun.target.position.set(b.x, b.y, -b.f); sun.position.copy(sun.target.position).add(SUN);
  if (mode === 'aim' && drag) drawMap(b, pin, aimEnd, foe()); else if (mode === 'fly' && s) { drawMap(s, pin, null, foe()); $('dist').textContent = `あと${round(dPin(s))}ヤード`; }
  gl.render(scene, cam); overlay(now); if (mode === 'fly' && from.club !== PUTT) whoosh(hypot(s.vx, s.vf, s.vy)); else whoosh(0);
}
const v3 = new T.Vector3(), at2 = (x, y, f) => { v3.set(x, y, -f).project(cam); return v3.z < 1 ? [(v3.x + 1) / 2 * W, (1 - v3.y) / 2 * H] : null; };
function tag(t, x, y, c) { oc.font = '800 15px "Hiragino Maru Gothic ProN","Hiragino Sans","Noto Sans JP",sans-serif'; const w = oc.measureText(t).width + 18; x = clamp(x, w / 2 + 6, W - w / 2 - 6); oc.beginPath(); oc.roundRect(x - w / 2, y - 13, w, 26, 13); oc.fillStyle = c; oc.fill(); oc.fillStyle = '#fff'; oc.textAlign = 'center'; oc.textBaseline = 'middle'; oc.fillText(t, x, y + 1); }
function overlay(now) {
  oc.setTransform(DPR, 0, 0, DPR, 0, 0); oc.clearRect(0, 0, W, H); if (mode === 'title') return;
  if (mode === 'aim' && club !== PUTT) { const p = at2(pin[0], height(...pin) + 2.6 * flag.children[0].scale.y, pin[1]); if (p && p[1] > 0) tag(`旗 ${round(dPin())}`, p[0], max((cfg.top ?? 0) + (p[0] < 130 ? 276 : 130), p[1] - 18), '#e5402f'); }
  { const m = !shots && mode === 'aim' && !turn && cfg.marks[hole9()]; if (m) { const p = at2(m[0], height(...m), m[1]); if (p && p[1] > 90) tag(`前回 ${round(hypot(...m))}`, p[0], p[1], '#2f8f4e'); } }
  if (mode !== 'aim' || !drag?.t0) return;
  if (aimEnd) { const p = at2(aimEnd.x, max(SEA, height(aimEnd.x, aimEnd.f)), aimEnd.f); if (p) tag(club === PUTT ? `平らなら${reach(PUTT) * strength() < 20 ? (reach(PUTT) * strength()).toFixed(1) : round(reach(PUTT) * strength())}` : `${round(aimEnd.d)}ヤード${{ water: '・池', sand: '・砂' }[aimEnd.g] ?? ''}`, p[0], p[1] + 24, '#12324a'); }
  const c = at2(b.x, b.y + .08, b.f); if (!c) return; const t = ringAt(now), R = 34, r = R * max(.5, 3.1 - 2.1 * t / HIT), e = abs(t - HIT) * LOOP, tight = tightK(A(), club, lie()), hot = e < 42 * tight, near = e < 105 * tight;
  oc.lineWidth = 7; oc.strokeStyle = '#12324a99'; oc.beginPath(); oc.arc(...c, R, 0, 7); oc.stroke(); oc.lineWidth = 4; oc.strokeStyle = '#fff'; oc.stroke();
  oc.lineWidth = hot ? 11 : 6; oc.strokeStyle = hot ? '#ffd21f' : near ? '#ff8a1f' : '#ff4f3d'; oc.beginPath(); oc.arc(...c, r, 0, 7); oc.stroke(); if (hot) { oc.fillStyle = '#ffd21f66'; oc.fill(); if (!drag.ping) { drag.ping = 1; snd('ring'); } } else drag.ping = 0;
}

/* ---------- 音 ---------- */
let AC, wn, quiet = false; try { quiet = !!localStorage.getItem('quiet'); } catch { }
let AC_out; const out = () => AC_out;
function tone(f, d, v, f2 = f, at = 0, w = 'triangle') { const t = AC.currentTime + at, o = AC.createOscillator(), g = AC.createGain(); o.type = w; o.frequency.setValueAtTime(f, t); o.frequency.exponentialRampToValueAtTime(f2, t + d); g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(.001, t + d); o.connect(g).connect(out()); o.start(t); o.stop(t + d); }
function hiss(d, v, f, q = 1, at = 0) { const t = AC.currentTime + at, B = AC.createBuffer(1, AC.sampleRate * d, AC.sampleRate), a = B.getChannelData(0), n = AC.createBufferSource(), p = AC.createBiquadFilter(), g = AC.createGain(); for (let i = 0; i < a.length; i++) a[i] = (Math.random() * 2 - 1) * (1 - i / a.length) ** 2.5; p.type = 'bandpass'; p.frequency.value = f; p.Q.value = q; g.gain.value = v; n.buffer = B; n.connect(p).connect(g).connect(out()); n.start(t); }
function whoosh(v) { if (!wn) return; wn.g.gain.setTargetAtTime(v ? min(.09, v * .0014) : 0, AC.currentTime, .1); wn.p.frequency.setTargetAtTime(300 + v * 14, AC.currentTime, .1); }
function snd(k, a, c) {
  if (k === 'clap' || (k === 'hit' && !a)) cheerTill = clock + 2.4;
  try {
    if (!AC) { AC = new (window.AudioContext || window.webkitAudioContext)(); AC_out = AC.createGain(); AC_out.connect(AC.destination); const B = AC.createBuffer(1, AC.sampleRate * 2, AC.sampleRate), d = B.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; const n = AC.createBufferSource(); n.buffer = B; n.loop = true; wn = { g: AC.createGain(), p: AC.createBiquadFilter() }; wn.p.type = 'bandpass'; wn.p.Q.value = .8; wn.g.gain.value = 0; n.connect(wn.p).connect(wn.g).connect(out()); n.start(); }
    AC_out.gain.value = quiet ? 0 : 1; if (AC.state !== 'running') AC.resume();
    ({
      tap: () => tone(700, .05, .14, 900), ring: () => tone(1500, .04, .05, 1500, 0, 'sine'),
      hit: () => { const w = club < 2; if (a < 2) { hiss(.05, 2.2, w ? 3400 : 2600, .7); tone(w ? 1250 : 860, .09, .5, w ? 520 : 300); tone(190, .11, .5, 70, 0, 'sine'); { const n = players[turn].lv?.[0] ?? 0; if (n > 2) tone(150 - n * 7, .1 + n * .02, .1 * n, 45, 0, 'sine'); } if (!a) { tone(2637, .5, .15, 2637, .02, 'sine'); tone(3951, .7, .09, 3951, .05, 'sine'); hiss(.5, .35, 5200, .6, .02); } } else { hiss(.08, 1.2, a > 2 ? 700 : 1500, .8); tone(a > 2 ? 210 : 420, .12, .4, 110); } },
      ult: () => { [330, 494, 659, 988, 1319].forEach((f, i) => tone(f, .5, .16, f * 1.02, i * .05, 'sawtooth')); hiss(.9, .8, 1800, .5); },
      putt: () => { tone(a ? 640 : 900, .06, .3, a ? 460 : 720); hiss(.03, .5, 2200); },
      land: () => a === 'sand' ? hiss(.25, .8, 700) : (tone(a === 'green' ? 210 : 150, .1, .4, 70, 0, 'sine'), hiss(.06, .4, 900)), spin: () => hiss(.22, .5, 2400, 3),
      tree: () => { hiss(.35, 1, 1700, .6); tone(260, .09, .4, 120); }, pin: () => { tone(1800, .3, .2, 1760); tone(2700, .2, .1, 2660); }, water: () => { hiss(.7, 1.2, 600, .6); tone(320, .35, .3, 80, 0, 'sine'); },
      cup: () => { tone(560, .06, .4, 420); tone(430, .07, .35, 330, .08); tone(360, .09, .3, 280, .15);[784, 988, 1175, 1568].forEach((f, i) => tone(f, .4, .16, f, .3 + i * .09)); },
      clap: () => { for (let i = 0; i < 46; i++) hiss(.05, .3, 1200 + Math.random() * 1400, 1, .25 + Math.random() * 1.5); },
    })[k]?.();
  } catch { }
}

function size() { const r = $('app').getBoundingClientRect(); W = r.width; H = r.height; DPR = min(fine, devicePixelRatio || 1); gl.setPixelRatio(DPR); gl.setSize(W, H, false); over.width = W * DPR; over.height = H * DPR; cam.aspect = W / H; cam.updateProjectionMatrix(); }
new ResizeObserver(size).observe($('app')); size();
placeFlag(); hud(); drawMap(b, pin);
{ const m = $('mute'), draw = () => { m.textContent = quiet ? '音なし' : '音あり'; }; m.onclick = () => { quiet = !quiet; try { localStorage.setItem('quiet', quiet ? 1 : ''); } catch { } draw(); snd('tap'); }; draw(); }
gl.compile(scene, cam); window.golf = { play };
if (window.Golf) { $('card').innerHTML = ''; tell('ready'); } else { cfg.card = []; play(cfg); } // アプリの外（ブラウザ）では、そのまま始めて試せる
