'use strict';
// 1打の流れ・指・カメラ・音。
const over = $('over'), oc = over.getContext('2d');
let W = 400, H = 800, DPR = 1;
let b = null, pin = null, wind = [0, 0], shots = 0, club = 0, side = 0, back = 0;
let mode = 'title', drag = null, base = 0, sw = null, s = null, from = null, freeze = 0, trailWet = [], spinKick = 0, snap = true, fast = false;
let leap = 0, flash = 0, jolt = 0, drop = null; // leap：会心のあと、ゆっくり見せる残り。flash：光の筋。jolt：画面の揺れ。drop：穴へ落ちる球
let cq = 4, last = 0, show = null; // show：上がったあと、旗のうしろに立つ姿

/* ---------- アプリとのやり取り ---------- */
// アプリが golf.play(設定) を呼ぶ。ホールが終わるたびに hole、大会が終わったら done を返す。成長・クラブ・物語はアプリ側（lib/game/life.dart）
const plainLook = { size: 1, body: 'boy', shirt: '#1f5fbf', hat: '#ffffff' };
let cfg = { holes: [3, 4, 5], me: { ...plain, ...plainLook }, foe: { ...plain, ...plainLook, name: '氷室', sd: 90, shirt: '#39424e', hat: '#8fd8ff' }, marks: {}, card: [] };
const tell = (kind, more = {}) => window.Golf?.postMessage(JSON.stringify({ kind, ...more }));
let players = [cfg.me, cfg.foe];

/* ---------- 2人の番 ---------- */
let drill = null, slump = null, turn = 0, P = [], cup = { i: 0, order: cfg.holes, sum: [0, 0], card: [], on: false };
let hot = null, gauge = 0, foeHot = false; // hot：必殺技を構えた打つ人。gauge：会心の数（3でたまる）。foeHot：相手がこのホールで使ったか
// 流れ。続けての会心で上がり、大きなミスと池で下がる。breathed：深呼吸を使ったか
let breathed = false; const FLOW = { 2: '流れが来ている', 3: '観客が沸いている', '-2': '体が重い', '-3': '手が動かない' };
function setFlow(n) { const was = cfg.me.flow ?? 0; cfg.me.flow = n; if (n > 1 && n > was && mode === 'fly') later(500, () => { snd(n > 2 ? 'cheer' : 'clap'); }); }
const A = () => hot ?? players[turn], hole9 = () => cup.order[cup.i], foe = () => { const o = P[1 - turn]; return o.shots && !o.done ? o.b : null; };
const over0 = n => n > 0 ? '+' + n : n < 0 ? '−' + -n : '±0';
const dirOf = (x, f) => atan2(x - b.x, f - b.f), dPin = (o = b) => hypot(pin[0] - o.x, pin[1] - o.f);
const lie = () => shots && !b.tee ? surf(b.x, b.f) : 'tee', teeing = () => lie() === 'tee'; // tee は、OB の打ち直し
const can = i => lie() === 'green' ? i === PUTT : i === PUTT ? lie() === 'fair' && dPin() < 34 : !(i === 0 && !teeing()) && !(i < 3 && lie() === 'sand');
const reach = i => i === PUTT ? clamp((dPin() + max(0, climb(b, pin))) * 1.8, 4, 40) : CLUBS[i].d * farK(A(), i, lie(), b.sink);
const placeFlag = () => { flag.position.set(pin[0], height(...pin), -pin[1]); cupAt.value.set(pin[0], -pin[1]); paintFlag(max(0, HOLES.indexOf(HOLE)) % 3 + (cfg.start ? 16 : 1)); };
const swap = t => { Object.assign(P[turn], { b, shots }); turn = t; ({ b, shots } = P[t]); };

let made = null, built = false, sky = 'noon', fansFor = null; // fansFor：見物の人の絵を先に作ったときの空もよう。 made：開く前に作っておいたホールの印（prep）。built：コースが1つでもあるか
function setUp(i) { // 旗と風と球を置く
  const k = [i, gate, sky, tees].join(); if (made !== k) buildHole(i); made = null; if (cup.on) run(true); /* 先に作っておいたホールでも、ここから動き出す */ built = true; pin = PINS[(Math.random() * PINS.length) | 0]; wind = newWind(cfg.wind ?? 5);
  P = [0, 1].map(() => ({ b: { x: 0, f: 0, y: height(0, 0) }, shots: 0, done: false })); turn = 0; ({ b, shots } = P[0]); snap = true; s = null;
}
if (window.Golf) setHole(0); else { setUp(0); placeFlag(); } // アプリでは、使わない1番ホールを作らない
const cp = V(1.2, height(0, 0) + 3.2, -7), cl = V(-10, 2, 160);

let sill = 104, raise = 0; // sill：画面の下の、札（無ければ案内）が並ぶ高さ。raise：球が札に隠れないように、景色を持ち上げた量
const setSky = c => { sky = c.sky ?? 'noon'; setWeather(sky); setMood(sky); };
// 大会の前の画面を見ているあいだに、アプリが呼ぶ。最初に打つホールと人を先に作っておき、play ではそれを使う
function prep(c) {
  if (cup.on) return; const i = c.holes[c.card.length]; if (i === undefined) return;
  setTees(c.tees); LEAN = c.lean ?? 1; setSky(c); gate = c.rivals?.length ? (c.crowd ?? 0) + (c.card.length > 1) : 0;
  setUp(i); placeFlag(); made = [i, gate, sky, tees].join(); tick(performance.now()); // 1こま描いて、絵の用意まで済ませる
  Promise.all([c.me, c.foe].map(p => fetchBody(p.body ?? 'boy'))).then(() => { if (!cup.on) { shootFans(); fansFor = sky; } });
}
function play(c) {
  cfg = c; setTees(c.tees); LEAN = c.lean ?? 1; players = [cfg.me, cfg.foe]; gauge = c.gauge ?? 0; setFlow(c.flow ?? 0); breathed = !!c.breath; day = c.day ?? [0, 0, 0]; const st = document.documentElement.style; st.setProperty('--top', (c.top ?? 0) + 'px'); st.setProperty('--bottom', (c.bottom ?? 0) + 'px'); { const h = cfg.me.ult || cfg.caddie ? 164 : 104; st.setProperty('--hint', h + 'px'); sill = (c.bottom ?? 0) + max(h, 154); }
  if (c.quiet !== undefined) { quiet = c.quiet; drawMute(); } for (const n of ['crowd', ...players.map(bodyOf)]) grab('voice_' + n);
  setSky(c); said.clear(); tense = null;
  cup = { i: c.card.length, order: [...c.holes], sum: [...c.start ?? [0, 0]], base: c.start ? [...c.start, ...c.rivals.map(r => r.start)] : [], card: c.card, on: true, field: c.mid?.field ?? (c.field?.length ? c.field : playField(c.rivals ?? [], c.holes)), open: [] };
  c.card.forEach((h, i) => { if (i >= 3) cup.order.push(extra(i)); cup.sum = cup.sum.map((v, p) => v + h[p] - HOLES[cup.order[i]].par); });
  if (built && !made) run(true); if (made || !built || players.some(p => p.body && !BODY[p.body])) { $('card').hidden = false; $('card').innerHTML = '<p>コースを作っています</p>'; }
  Promise.all(players.map(p => fetchBody(p.body ?? 'boy'))).then(() => { if (cfg === c) begin(); });
}
const bodyOf = p => ({ papa: 'boy', mama: 'girl' })[p.body] ?? p.body ?? 'boy'; // 声の名前。親になっても、声は前の主人公のまま
function begin() {
  if ($('app').getBoundingClientRect().width !== W) size(); // 開く前に作ったページは、ここで画面の大きさになる
  shootFaces(); if (fansFor !== sky) shootFans(); fansFor = null; gl.setClearColor('#8fc4d8', 1); gl.clear(); /* 顔を写したこまを残さない */ drill = null; if (cfg.drill) return startDrill(); const v = ended(); if (v) { if (!built) setUp(cup.order[0]); born = true; run(true); return cupEnd(v); }
  if (cup.i >= 3) cup.order.push(extra(cup.i)); startHole();
}
// 大会では、1日の最後の3ホール（16〜18番）を打つ。親子の3ホールだけは1番から
const noOf = i => i + (cfg.start ? 16 : 1);
const extra = i => cfg.holes[[1, 0, 1, 2][i % 4]]; // 延長戦のホール
// ホールの途中。球を置いたときと打った瞬間にアプリへ送る。抜けても、同じ旗と風で、打った球の続きから始まる（打ち直しはできない）。fly は、飛んでいる球
let born = false; // ホールができて、まだ1こまも描いていないか。描けたら start を送る。アプリは、届かなければ開き直す
function keep(fly) {
  if (drill || !cup.on) return; Object.assign(P[turn], { b, shots });
  tell('shot', { mid: { i: cup.i, pin, wind, turn, P, stat, gauge, day, reach0, foeHot, flow: cfg.me.flow ?? 0, breath: breathed, field: cup.field, open: cup.open, said: [...said], best: cfg.best, mark: cfg.marks[hole9()], fly } });
}
function goBack(m) { // keep の続きから
  ({ pin, wind, turn, P, stat, gauge, day, reach0, foeHot } = m); breathed = m.breath; cfg.me.flow = m.flow; cup.open = m.open; cfg.best = m.best ?? cfg.best; if (m.mark) cfg.marks[hole9()] = m.mark; for (const t of m.said) said.add(t);
  ({ b, shots } = P[turn]); placeFlag(); if (!m.fly) return shots || P[1 - turn].shots ? ready() : startTour();
  shots--; ready(); shots++; ({ s, sw, from, club } = m.fly); sw.end = clock; film = [{ x: b.x, f: b.f, y: b.y, t: 0 }]; trailWet = [{ ...b }]; tailColor.set('#ffffff'); $('data').hidden = true; mode = 'fly'; tvSpot(); hud(); hint(''); say('打った球の続きから', '');
}
const run = on => { last = performance.now(); gl.setAnimationLoop(on ? tick : null); };
function startHole() {
  $('card').hidden = false; $('card').innerHTML = '<p>コースを作っています</p>';
  foeHot = false; tell('making'); later(40, () => { try { layHole(); } catch (e) { tell('fell'); throw e; } });
}
function layHole() {
  const m = cfg.mid?.i === cup.i ? cfg.mid : null; cfg.mid = null; born = true; gate = cup.field.length ? (cfg.crowd ?? 0) + (cup.i > 1) : 0; setUp(hole9()); placeFlag(); $('card').hidden = true; const last = cup.card.at(-1); cfg.me.final = cfg.foe.final = cup.i > 1; cfg.me.sad = !!last && last[0] > HOLES[cup.order[cup.i - 1]].par; cfg.me.lead = leadNow(); if (!m && last && last[1] < last[0]) swap(1); say(`${cup.i < 3 ? noOf(cup.i) + '番' : '延長戦'}`, `${HOLE.name ? '難所「' + HOLE.name + '」　' : ''}パー${PAR}　${round(dPin({ x: 0, f: 0 }))}ヤード`); if (m) goBack(m); else { cup.i < 3 ? startTour() : ready(); keep(); } playTune(TUNES[floor(hole9() / 3)]); if (cup.field.length && !m) { const h = 'h' + (cup.i < 3 ? noOf(cup.i) : 'x'); later(350, () => voice('crowd', h, .8)); later(1800, () => voice('crowd', 'p' + PAR, .8)); } if (cup.i === 2) later(3100, () => talk('last'));
}
/* ---------- ホールの紹介と、もう一度見る ---------- */
let tour = 0, film = [], reel = null; // tour：紹介の経った秒。film：打った球の通り道。reel：いま見せ直している球
const TOUR = 5;
function startTour() { mode = 'tour'; tour = 0; show = drop = s = sw = peer.at = hot = null; tailPts = []; $('data').hidden = true; dent.visible = divot.visible = false; hud(); drawMap(b, pin); { const n = noteNow(); hint((n ? `ここは${n.n}回${n.best ? `。最高は${n.best}打` : ''}\n${n.tips[0]}\n` : '') + (hasOB() && !cup.i ? '白い杭の外は、OB\n' : '') + '押すと、すぐ打つ'); } }
// 攻略帳。いまのホールの覚え書き（n 回った数・best いちばん良い打数・tips 1打目、グリーンのまわり、傾き）
const noteNow = () => drill || cup.i > 2 ? null : cfg.notes?.[cup.i], tipNow = () => { const n = noteNow(), t = n?.tips[lie() === 'green' ? 2 : shots ? 1 : 0]; return t ? '攻略帳：' + t : ''; };
// 良い1打だけ、旗のそばから見せ直す。見せ終えたら then
function replay(good, then) {
  if (turn || !good || film.length < 12) return then();
  const end = film.at(-1).t, k = max(0, film.findIndex(p => p.t > end - 3.2)), far = film[max(0, film.findIndex(p => p.t > end - 1.6))], z = film.at(-1);
  reel = { t: film[k].t, end, k, then, at: film[k], a: hypot(z.x - far.x, z.f - far.f) > .6 ? atan2(z.x - far.x, z.f - far.f) : atan2(pin[0] - from.x, pin[1] - from.f), sunk: !!drop }; mode = 'replay'; show = drop = peer.at = null; tailPts = []; snap = true; hint('もう一度　押すと次へ');
}
function endReel() { const f = reel.then; reel = null; hint(''); f(); }
function runReel(dt) {
  const r = reel, d = hypot(r.at.x - pin[0], r.at.f - pin[1]); r.t += dt * (d < 3 ? .5 : .9); while (r.k < film.length - 2 && film[r.k + 1].t < r.t) r.k++;
  const p = film[r.k], q = film[r.k + 1], u = clamp((r.t - p.t) / max(.001, q.t - p.t), 0, 1); r.at = { x: lerp(p.x, q.x, u), f: lerp(p.f, q.f, u), y: lerp(p.y, q.y, u) };
  if (r.sunk && r.t > r.end) { const w = min(1, (r.t - r.end) / .12); r.at = { x: lerp(q.x, pin[0], w), f: lerp(q.f, pin[1], w), y: q.y - .3 * w * w }; if (!r.rang) { r.rang = 1; snd('cup'); } }
  if (r.t > r.end + .7) endReel();
}

/* ---------- 練習場 ---------- */
// 5球の、旗までの残りの合計。cfg.drill があるときだけ動く。cfg.balls があれば、その数だけ打って、出来（marks）をアプリへ返す（月の練習）
let marks = []; const balls = () => cfg.balls ?? 5, NAMES = { near: '旗に寄せる', out: '脱出', putt: 'パット', tee: '1打目' }, MARKS = ['しっぱい', 'まずまず', '上手い！', 'お見事！']; const MISS = 25; // 池に入れたとき・大きく外したときの、1球の残り
function startDrill() {
  $('card').hidden = false; $('card').innerHTML = '<p>練習場を用意しています</p>'; tell('making');
  later(40, () => { born = true; const open = HOLES.flatMap((h, i) => h.par > 3 ? [i] : []); cup.order = [open[floor(Math.random() * open.length)]]; setUp(cup.order[0]); drill = []; marks = []; $('card').hidden = true; playTune(TUNES[floor(cup.order[0] / 3)]); say(NAMES[cfg.drill], balls() + '球'); nextBall(); });
}
function nextBall() {
  pin = PINS[floor(Math.random() * PINS.length)]; wind = newWind(cfg.wind ?? 5); placeFlag(); b = drillSpot(cfg.drill, drill.length, pin, cfg.me); shots = cfg.drill === 'tee' ? 0 : 1; P = [{ b, shots, done: false }, { b, shots: 0, done: true }]; turn = 0; snap = true; ready(); if (!drill.length) hint('画面を下へ引いて、輪が重なったら離す');
}
function drillNext() {
  if (cfg.balls) return lessonNext();
  drill.push(b.in ? 0 : shots > 2 ? MISS : min(MISS, round(dPin() * 10) / 10)); if (drill.length < 5) return nextBall();
  const sum = round(total(drill) * 10) / 10, was = cfg.best?.drill, top = was == null || sum < was; if (top) { cfg.best = { ...cfg.best, drill: sum }; tell('drill', { sum }); }
  playTune(top ? 'win' : 'lose', true); if (top) snd('cheer');
  card(`<h1${top ? ' class="win"' : ''}>合計 ${sum.toFixed(1)}ヤード</h1><p>${top ? was == null ? '最初の記録' : `自己ベスト！（前は${was.toFixed(1)}）` : `自己ベストは${was.toFixed(1)}ヤード`}</p><table><tbody>${drill.map((d, i) => `<tr><th>${i + 1}球目<td>${d ? d.toFixed(1) + 'ヤード' : '直接、入った'}</tr>`).join('')}</tbody></table><button class="go" id="go">もう1回</button><button class="go sub" id="quit">おわる</button>`, startDrill);
  $('quit').onclick = () => { snd('tap'); run(false); whoosh(0); if (AC) stopTune(); tell('quit'); };
}

// 打った瞬間に、止まる所まで計算した出来。飛んでいる間に抜けても、その1球は打ったことになる
function willBe() { const t = JSON.parse(JSON.stringify(s)), e = settle(t, pin); return markOf(cfg.drill, e === 'cup' ? 0 : dPin(t), surf(t.x, t.f), e === 'water' || e === 'ob', hypot(t.x, t.f), CLUBS[0].d * farK(cfg.me, 0, 'tee')); }
// 月の練習。1球ごとにアプリへ返すので、途中でやめても、そこまでの分は残る
function lessonNext() {
  const sunk = b.in, wet = shots > (cfg.drill === 'tee' ? 1 : 2), m = markOf(cfg.drill, sunk ? 0 : dPin(), surf(b.x, b.f), wet, hypot(b.x, b.f), CLUBS[0].d * farK(cfg.me, 0, 'tee')), plus = n => round(n * cfg.unit);
  drill.push(m); marks.push(m); tell('ball', { marks }); if (m > 1) snd('clap'); say(MARKS[m], `点が＋${plus(total(marks)) - plus(total(marks) - m)}`, m > 1 ? 'gold' : '');
  later(1300, () => { if (marks.length < balls()) return nextBall(); if (total(marks) > 5) snd('cheer');
    card(`<h1${total(marks) > 5 ? ' class="win"' : ''}>点が＋${plus(total(marks))}</h1><table><tbody>${marks.map((m, i) => `<tr><th>${i + 1}球目<td>${MARKS[m]}<td>＋${plus(total(marks.slice(0, i + 1))) - plus(total(marks.slice(0, i)))}</tr>`).join('')}</tbody></table><button class="go" id="go">点を振る</button>`, () => { run(false); whoosh(0); if (AC) stopTune(); tell('quit'); }); });
}

function ready() {
  mode = 'aim'; if (tv?.on) snap = true; tv = null; $('data').hidden = true; dent.visible = divot.visible = false; buildNest(b); hot = null; s = null; sw = null; show = drop = null; leap = 0; side = back = 0; tailPts = []; drag = null; fast = false; aimEnd = null; lift = null; since = clock; dress(A()); dressPeer(players[1 - turn]); peer.at = lie() === 'green' && !drill ? placePeer(dirOf(...pin)) : null;
  const d = dPin();
  if (lie() === 'green') club = PUTT; else { club = PUTT - 1; const want = teeing() && PAR > 3 ? 999 : d + (height(...pin) - b.y) * .8; while (club > 0 && reach(club) < want && can(club - 1)) club--; }
  base = !teeing() ? dirOf(...pin) : PAR === 3 ? dirOf(...pin) : dirOf(...HOLE.aim);
  const st = stake(); tense = st?.k === 1 && lie() === 'green' ? st : null; $('app').classList.toggle('tense', !!tense);
  if (tense) $('talk').className = '';
  if (tense) say(turn ? cfg.foe.name + 'の1打' : tense.win ? '入れれば' + WIN() : '入れれば延長戦', turn ? tense.win ? '入れられると、負け' : '入れられると、延長戦' : '', 'big');
  if (turn) { hint(`${cfg.foe.name}の番。押すと早送り`); hud(); drawMap(b, pin, null, foe()); const mine = b; later(350, () => { if (b !== mine || mode !== 'aim') return; const u = cfg.foe.ult; if (u && cup.i === 2 && !foeHot && ripe(u.k, teeing(), b, pin)) { foeHot = true; hot = { ...cfg.foe, on: u }; } const o = aiShot(b, teeing(), pin, wind, A(), cfg.foe.sd); if (hot) o.q = min(o.q, 1); club = o.club; base = o.a; hud(); lift = { o, t: fast ? 0 : tense ? -1.2 : -.3, top: club === PUTT ? .4 : (.6 + o.p * 2.7) * big() }; }); return; }
  if ($('say').foe) $('say').classList.add('slim'); // 相手の結果は、小さくして脇へ
  spinUI(); hud(); drawMap(b, pin, null, foe()); advise(); news();
  { const sky = !shots && !cup.i && cfg.skyText?.[1] ? cfg.skyText.join('：') : '', green = lie() === 'green', deepIn = !teeing() && !green && lieText()[1];
    hint(st && !turn ? st.win ? st.k === 1 ? '入れれば' + WIN() : `あと${st.k}打以内で${WIN()}` : '入れれば延長戦' : deepIn || [tipNow(), sky].filter(Boolean).join('\n') || (gauge >= 3 && cfg.me.ult ? `「${cfg.me.ult.name}」が使える` : !shots ? '画面を下へ引いて、輪が重なったら離す' : green ? '青い粒は、低い方へ流れる' : '')); }
  { const t = leanText(), h = $('hint'); if (t) h.textContent += (h.textContent && '\n') + t; const w = artsNow(); if (w.length) h.textContent += (h.textContent && '\n') + '技　' + w.join('・'); }
}
// キャディの読み。trust（0〜1）は風の読みの確かさ。押すと、すすめのクラブと向きになる。引く強さは自分で決める
function advise() {
  const e = $('cad'); e.hidden = true; if (!cfg.caddie || drill || lie() === 'green') return; const mine = b;
  later(60, () => {
    if (b !== mine || mode !== 'aim' || turn) return; const o = plan(b, teeing(), pin, wind.map(w => w * cfg.caddie.trust), A()), t = shot(b, o.a, o.club, o.p, A(), lie(), 0, gearOf(A(), o.club).back ?? 0, wind.map(w => w * cfg.caddie.trust)); settle(t, pin);
    const left = hypot(t.x - pin[0], t.f - pin[1]), wet = (from, to) => { for (let i = 1; i < 30; i++) if (surf(lerp(from.x, to[0], i / 30), lerp(from.f, to[1], i / 30)) === 'water') return true; }, yards = round(CLUBS[o.club].d * farK(A(), o.club, lie(), b.sink) * o.p);
    const goal = left < 14 ? wet(b, pin) ? '池を越えて、旗へ' : '旗を狙おう' : wet(t, pin) ? '池の手前に、置こう' : /rough|sand/.test(lie()) ? 'まず、短い芝へ戻そう' : surf(t.x, t.f) === 'fair' ? '道の真ん中へ' : '次が打ちやすい所へ';
    e.innerHTML = `<b>${cfg.caddie.name}「${goal}」</b><span>${CLUBS[o.club].name}で、<i>約${yards}ヤード</i></span>`; e.className = ''; e.hidden = false;
    e.onclick = () => { if (mode !== 'aim' || drag) return; snd('tap'); club = o.club; base = o.a; e.className = 'on'; hud(); drawMap(b, pin, null, foe()); };
  });
}
// 球の沈みの名前と、打つ前のひと言
const lieText = (g = lie(), k = b.sink ?? 0) => ({ rough: [['浮いた球', '芝の上に浮いている。飛ぶ力は、ほとんど落ちない'], ['半分沈んだ球', '芝に半分沈んでいる。飛ばず、止まりにくい'], ['埋まった球', '深い芝に埋まっている。まず外へ出すのも手']], sand: [['砂の上', '砂の上に乗っている。輪の合う間が短い'], ['沈んだ球', '砂に沈んでいる。いつもより強めに'], ['目玉', '砂に埋まった「目玉」。サンドなら、出しやすい']] }[g]?.[k < .34 ? 0 : k < .62 ? 1 : 2] ?? ['', '']);
// 札。球が芝や砂にどれだけ沈んでいるかの断面と、残る飛ぶ力の幅
function lieUI() {
  const e = $('sunk'), g = lie(); e.hidden = mode !== 'aim' || !LIE[g]; if (e.hidden) return; const k = b.sink ?? 0, [lo, hi] = lieRange(A(), club, g, b.sink).map(v => round(v * 100)), y = 25 + k * 13, sand = g === 'sand', c = k < .34 ? '#c9f2d2' : k < .62 ? '#ffcf33' : '#ff8a5c';
  const blades = (n, o) => Array.from({ length: n }, (_, i) => { const x = (i + o) * 88 / n, h = 13 + k * 13 + (i * 7 % 5) * 1.6; return `<path d="M${x - 2} 48 Q${x} ${46 - h * .6} ${x + (i % 3 - 1) * 4} ${46 - h} Q${x + 2} ${46 - h * .5} ${x + 2.4} 48Z"/>`; }).join('');
  const ballAt = `<circle cx="44" cy="${y}" r="11" fill="#fff" stroke="#8fa09a" stroke-width="1"/><circle cx="40" cy="${y - 4}" r="1.2" fill="#cfd8d6"/><circle cx="46" cy="${y - 5}" r="1.2" fill="#cfd8d6"/><circle cx="43" cy="${y}" r="1.2" fill="#cfd8d6"/>`;
  e.innerHTML = `<svg viewBox="0 0 88 56" width="88" height="56" aria-hidden="true"><rect width="88" height="56" rx="10" fill="#a9dcf5"/>${sand ? `${ballAt}<path d="M0 37 H${26 - k * 4} Q${30 - k * 2} ${36 - k * 9} 34 ${37 - k * 3} Q44 ${41 + k * 4} 54 ${37 - k * 3} Q${58 + k * 2} ${36 - k * 9} ${62 + k * 4} 37 H88 V46 Q88 56 78 56 H10 Q0 56 0 46Z" fill="#ecd9a8"/>` : `<g fill="#3f7f35">${blades(13, .2)}</g>${ballAt}<g fill="#69ad4b">${blades(11, .6)}</g><path d="M0 45 H88 V46 Q88 56 78 56 H10 Q0 56 0 46Z" fill="#6b4c2e"/>`}</svg><span>${lieText()[0]}</span><b style="color:${c}">${lo === hi ? lo : lo + '〜' + hi}<small>%</small></b>`;
}
const big = () => .8 + .025 * (players[turn].lv?.[0] ?? 8); // 飛距離が伸びるほど、大きく振る
// いま効いている技の名前
const lagged = () => club === PUTT && dPin() > [99, 10, 5][art(cfg.me, 'lag')], artsNow = () => Object.entries({ slope: club !== PUTT && leanText(), sand: lie() === 'sand', dig: LIE[lie()] && b.sink > [1, .5, .25][art(cfg.me, 'dig')], fringe: lie() === 'fair' && can(PUTT), lag: lagged(), short: club === PUTT && dPin() <= 3, back: cfg.me.sad, last: cfg.me.final }).filter(([k, on]) => on && art(cfg.me, k)).map(([k]) => cfg.me.artNames[k]);
// 足元の傾き。いちばん効くものを1つ、ひと言で
function leanText() {
  if (club === PUTT) { const k = climb(b, pin), n = round(abs(k)); return n ? k > 0 ? `のぼり：${n}ヤード分、強く` : `くだり：${n}ヤード分、弱く` : ''; }
  if (lie() === 'tee') return ''; const [nx, nf] = slope(b.x, b.f), toe = (nx * cos(base) - nf * sin(base)) * LEAN, rise = (nx * sin(base) + nf * cos(base)) * LEAN;
  if (max(abs(toe), abs(rise)) < .045) return ''; return abs(toe) >= abs(rise) ? toe > 0 ? 'つま先上がり：左へ曲がる' : 'つま先下がり：右へ曲がる' : rise > 0 ? 'のぼり坂：高く上がる' : 'くだり坂：低く出る';
}
// 相手の振り上げ。上げきって、間をおいて、振り下ろす
let lift = null, since = 0;
const habit = () => turn ? HABIT[keyOf(cfg.foe)] ?? EVEN : EVEN, backT = () => club === PUTT ? .42 : habit().back;
function windUp(dt) { lift.t += dt * (fast ? 8 : 1); if (lift.t < backT() + (club === PUTT ? .06 : habit().stop)) return; sw = { ...lift.o, t: 0, top: lift.top, done: false }; lift = null; mode = 'swing'; }
function waggle() { const [n, k] = habit().wag, w = (clock - since) / .7; return sin(clock * 2) * .03 + (turn && club !== PUTT && w < 1 ? k * abs(sin(PI * n * w)) : 0); }
// 待っている人の立つ所。旗の向こう側で、芝の上
function placePeer(a, spots = [[3.4, -1.7], [3.4, 1.9], [4.6, -2], [4.6, 2.2], [2, -2.8], [2, 2.8]]) {
  const o = P[1 - turn].b, y = height(...pin); for (const [d, k] of spots) { const x = pin[0] + sin(a) * d + cos(a) * k, f = pin[1] + cos(a) * d - sin(a) * k; if (/water|sand/.test(surf(x, f)) || abs(height(x, f) - y) > .9 || inTree(x, y + 1, f) || (o && hypot(o.x - x, o.f - f) < .8)) continue; return { x, f, a }; } return null;
}
const strength = () => drag ? clamp((drag.y - drag.y0 - 14) / min(H * .24, 200), 0, 1) : 0;
const aimA = () => base + (drag ? clamp((drag.x0 - drag.x) / W, -1, 1) * (club === PUTT ? .7 : .9) : 0);
// 輪。1150ミリ秒で縮み、その78%のところで重なる
const LOOP = 1150, HIT = .78, ringAt = now => ((now - drag.t0) % LOOP) / LOOP;
function release(now) {
  const p = strength(), a = aimA(), ms = (ringAt(now) - HIT) * LOOP; drag = null; aimG.visible = arc.visible = false;
  if (p < .04) return hud();
  const q = judge(ms, tightK(A(), club, lie(), b.sink, p, dPin()) * spotK(A(), club, lie(), b, pin)); sw = { club, p, a, q, sign: ms < 0 ? -1 : 1, side, back, luck: luckOf(q), reach: reach(PUTT), t: 0, top: club === PUTT ? .25 + p * .5 : (.6 + p * 2.7) * big(), done: false }; mode = 'swing'; hud(); hint('');
}
function strike() {
  const { p, q } = sw, putt = club === PUTT, L = lie(); from = { ...b, lie: L, shots, club }; if (!shots) reach0 = CLUBS[0].d * farK(players[turn], 0, 'tee'); const on = q < 2 && hot?.on, lost = hot && !on; s = fire(b, sw, lost ? players[turn] : A(), L, wind); shots++;
  if (!turn) { stat.n++; stat.used[kitOf(club)]++; if (putt) stat.putt++; if (!q) { stat.perf++; day[1]++; } if (!drill) slump = flowOn(cfg.me.flow ?? 0, q); gauge = hot ? 0 : min(3, gauge + !q); } hot = null;
  snd(putt ? 'putt' : 'hit', q, p); if (on) { snd('ult'); voice(bodyOf(players[turn]), on.name); } else if (!q && !turn && L === 'tee' && cup.field.length) voice('crowd', 'nice', .55, .75);
  film = [{ x: b.x, f: b.f, y: b.y, t: 0 }]; tailPts = [ball.position.clone()]; tailColor.set(on ? '#ff8a2b' : turn ? '#8fd8ff' : q ? ['#ffffff', '#b9f5c4', '#7fe3ff', '#d9a8ff'][[3, 5, 7].filter(n => (cfg.me.lv?.[0] ?? 0) >= n).length] : '#ffd84a'); mode = 'fly'; if (slump !== null) { setFlow(slump); slump = null; } trailWet = [{ ...b }]; cq = 0; tvSpot(); hud();
  if (!putt) jolt = (.35 + p * .65) * (q ? .5 : 1);
  if (!q) { if (!turn) { freeze = .09; navigator.vibrate?.(18); if (!putt) { leap = .42; flash = 1; } } spinKick = 1; shock(b.x, b.f, on ? '#ff8a2b' : '#ffe27a'); burst(b.x, b.y + .1, b.f, '#fff1b0', 26, 5, .022, .9); burst(b.x, b.y + .1, b.f, '#ffc83a', 16, 3.6, .03); }
  if (on) { spinKick = 2.4; burst(b.x, b.y + .2, b.f, '#ff8a2b', 46, 5, .035, 2); }
  $('data').hidden = putt; if (!putt) $('data').innerHTML = `<tr><td>球の速さ<td>${round(s.v0 * 3.29)}<td>km/h</tr><tr><td>角度<td>${round(s.th / deg)}<td>度</tr><tr><td>回転<td>${round(s.w / BALL * 9.55 / 10) * 10}<td>/分</tr><tr><td>高さ<td id="top">0<td>ヤード</tr>`;
  if (!putt && L !== 'tee' && L !== 'sand') mark(divot, b.x + sin(sw.a) * .25, b.f + cos(sw.a) * .25);
  if (!putt && L !== 'tee') { const k = b.sink ?? 0; burst(b.x, b.y, b.f, L === 'sand' ? '#f7e6b4' : '#5aa53f', round((L === 'sand' ? 26 : 12) + k * 34), 2.6 + k * 1.6, .05, 1 + k * .6); if (L === 'sand') burst(b.x, b.y, b.f, '#e2cb92', 30, 1.8, .035, 1.5); }
  if (cfg.balls) tell('ball', { marks: [...marks, willBe()] }); else keep({ s, sw, from, club });
  if (on) say(who(on.name + '！'), '', 'ult'); else if (lost) say('不発', '輪を、大きく外した'); else if (!turn && (!putt || !q)) say(QUALITY[q].name, '', q ? '' : 'gold');
}
// 1打足す。上限（パー＋5）は越えない。表示の打数も、すぐに直す
const penal = () => { mode = 'wait'; shots = min(shots + 1, PAR + 5); const t = $('dist').textContent; hud(); $('dist').textContent = t; };
const who = t => turn ? cfg.foe.name + '　' + t : t, wait = (ms, f) => later(turn ? fast ? 250 : ms * .6 : ms, f);
let tv = null; // 旗の側のカメラ（tvPlace）。on は、もう切り替えたか
function tvSpot() { const o = from.club === PUTT || (turn && fast) ? null : tvPlace(s, from, pin); tv = o && { p: V(...o.at), t: o.t }; }
function event(e) {
  const g = surf(s.x, s.f);
  if (e === 'water' || e === 'tree') later(1500, () => turn ? talk('oops', 'sad') : e === 'water' && talk('bad'));
  if (e === 'bounce') { snd('land', g); if (s.hops === 1 && g === 'green' && from.club !== PUTT && dPin(s) < 6) stir(.35); if (s.hops === 1 && g !== 'sand') { mark(dent, s.x, s.f); const k = g === 'green'; dent.scale.set(k ? .07 : .2, k ? .09 : .26, 1); dent.material.opacity = k ? .45 : .75; } if (s.hops < 3) burst(s.x, s.y, s.f, g === 'sand' ? '#f7e6b4' : '#bfe88a', g === 'sand' ? 26 : 7, 2, .05); if (s.hops === 1 && s.w > 9 && g === 'green') later(250, () => snd('spin')); }
  else if (e === 'skip') { snd('water'); burst(s.x, SEA, s.f, '#ffffff', 26, 4, .1, 1.8); say(who('水を切った！'), '', 'gold'); }
  else if (e === 'wall') { snd('land', 'sand'); say(who(HOLE.ice ? '氷に当たった' : '岩に当たった')); burst(s.x, s.y, s.f, HOLE.ice ? '#e8f6ff' : '#b9a894', 16, 3, .12, .4); }
  else if (e === 'house') { snd('land', 'fair'); say(who('建物に当たった')); burst(s.x, s.y, s.f, '#d8cfc0', 12, 3, .1, .4); }
  else if (e === 'tree') { snd('tree'); say(who('木に当たった')); burst(s.x, s.y, s.f, '#4da545', 16, 3, .14, .4); }
  else if (e === 'pin') { snd('pin'); say(who('旗に当たった！'), '', 'gold'); }
  else if (e === 'lip') { snd('lip'); snd('aww'); say('ふちに、けられた'); }
  else if (e === 'water') {
    penal(); if (!turn) { stat.water++; if (!drill) setFlow(flowOn(cfg.me.flow ?? 0, 3)); } snd('water'); if (cup.field?.length) later(400, () => snd('aww')); burst(s.x, SEA, s.f, '#ffffff', 26, 4, .12, 1.8); say(who('池に入った'), '1打足して、手前から');
    const d = [...trailWet].reverse().find(p => surf(p.x, p.f) !== 'water' && !isOB(p.x, p.f) && height(p.x, p.f) > .6 && !inTree(p.x, height(p.x, p.f) + 2, p.f) && !inSolid(p.x, height(p.x, p.f), p.f, 2)) ?? from;
    wait(1700, () => { b = from.lie === 'tee' && hypot(d.x - from.x, d.f - from.f) < 5 ? { x: from.x, f: from.f, y: from.y, tee: true } : { x: d.x, f: d.f, y: height(d.x, d.f), sink: .15 }; next(shots >= PAR + 5); });
  } else if (e === 'ob') { // 1打足して、同じ所から
    penal(); if (!turn) { stat.ob++; if (!drill) setFlow(flowOn(cfg.me.flow ?? 0, 3)); } snd('aww'); say(who('OB'), '1打足して、同じ所から'); if (turn) later(1500, () => talk('oops', 'sad'));
    wait(1900, () => { b = { x: from.x, f: from.f, y: from.y, sink: from.sink, tee: from.lie === 'tee' }; snap = true; next(shots >= PAR + 5); });
  } else if (e === 'cup') {
    const top = height(...pin), lag = turn && fast ? 0 : 620; mode = 'wait'; b = { x: s.x, f: s.f, y: top, in: true }; drop = { t: 0, y: top, from: [s.x, s.f], to: [pin[0] + sin(sw.a + .9) * .1, pin[1] + cos(sw.a + .9) * .1] }; snd('cup'); $('dist').textContent = 'カップイン'; if (kitOf(from.club) > 1) feat(0, 0, 'green');
    const n = shots - PAR, big = tense; later(lag, () => { // 球が底へ落ちるのを見せてから、喜ぶ
    peer.at = drill ? null : placePeer(sw.a, [[3.5, -.75], [3, -1.2], [4.6, -.9]]); const rank = big?.win || shots === 1 ? 0 : n < 0 || big ? 1 : min(4, 2 + n), wear = keyOf(players[turn]);
    show = { kind: moodOf(wear, rank, cup.i), peer: big?.win ? moodOf(peer.key, 3, cup.i) : rank < 2 || (n < 1 && peer.key === 'chichi') ? 'clap' : 'watch', t: 0, x: pin[0] + sin(sw.a) * 2.1 + cos(sw.a) * .75, f: pin[1] + cos(sw.a) * 2.1 - sin(sw.a) * .75, a: sw.a }; if (!turn) navigator.vibrate?.(30); if (n <= 0) { shock(...pin, '#ffe27a'); burst(pin[0], top + .1, pin[1], '#ffc83a', n < 0 ? 40 : 14, 3, .03, 2); burst(pin[0], top + .1, pin[1], '#fff1b0', n < 0 ? 50 : 14, 4, .02, 1.8); } if (n <= 0) snd('good'); { const w = bodyOf(players[turn]); if (!(turn && fast)) later(350, () => voice(w, String(rank))); } if (n < 0 && !turn && cup.field.length) voice('crowd', 'nicein', .5, .9); if (n < 0 || big) snd('cheer'); else if (from.club !== PUTT || dPin(from) > 5) snd('clap'); if (n < 0) later(1300, () => talk(turn ? 'own' : 'good', turn ? 'joy' : 'set')); if (big?.win && !turn) party(); say(who(drill ? '入った！' : shots === 1 ? 'ホールインワン！' : nameOf(n)), drill ? '' : from.club !== PUTT ? '直接、入った！' : '', n < 0 ? 'gold' : ''); }); nearest(0); later(turn ? fast ? 250 : 1800 + lag : 2100 + lag, () => replay(from.club !== PUTT || dPin(from) > 8, () => next(true)));
  } else if (e === 'stop') {
    mode = 'wait'; b = { x: s.x, f: s.f, y: s.y, sink: sinkOf(s) }; if (g === 'sand') buildNest(b); const run = round(hypot(b.x - from.x, b.f - from.f)), d = dPin(); let w = 500; if (from.club === PUTT && d < 1 && dPin(from) > 2) snd('aww');
    if (!turn) { stat.miss = min(stat.miss ?? 99, d); if (g === 'sand') stat.sand++; if (from.shots && /rough|sand/.test(from.lie) && g === 'green' && d < 8) stat.save++; }
    if (!from.shots && !turn && PAR > 3) { cfg.marks[hole9()] = [b.x, b.f]; if ((g === 'fair' || g === 'green') && run > reach0 * .85) day[0]++; }
    const best = cfg.best ?? {}, long = !from.shots && !turn && !drill && PAR > 3 && (g === 'fair' || g === 'green') && run > (best.drive ?? 0), shout = v => v ? '自己ベスト！' : '', newFar = shout(long && best.drive); if (long) best.drive = stat.drive = run;
    if (g === 'fair' || g === 'green') feat(run, d, g);
    const newNear = shout(g === 'green' && nearest(d));
    if (from.club !== PUTT && g === 'green') { say(who(d < 1.5 ? 'ピタリ！' : d < 4 ? 'ナイスオン！' : 'グリーンに乗った'), `あと${d.toFixed(1)}ヤード` + (newNear && '　' + newNear), d < 4 ? 'gold low' : 'low'); // 旗と球のあいだに出す
      if (d < 4) { snd('clap'); if (!turn && cup.field.length) voice('crowd', d < 1.5 ? 'ooh' : 'niceon', .5, .2); if (!turn) day[2]++; const t = turn; later(1300, () => talk(t ? 'own' : 'good', t ? 'joy' : 'set')); } w = 1500; }
    else if (!from.shots) { say(who(run + 'ヤード'), newFar || (g === 'fair' ? 'フェアウェイ' : lieText(g, b.sink)[0]), newFar && 'gold'); w = 1500; }
    else if (drill) { say(`あと${d.toFixed(1)}ヤード`, g === 'fair' ? '' : lieText(g, b.sink)[0]); w = 1300; }
    wait(w, () => replay(from.club !== PUTT && g === 'green' && d < 1.5, () => next(shots >= PAR + 5)));
  }
}
// クラブごとの、いちばんの1打。ドライバーと長いクラブは飛んだ距離、アイアンとウェッジは旗までの残り、パターは入れた長さ
function feat(run, d, g) {
  if (turn || drill) return; const k = kitOf(from.club), was = stat.feat[k], v = k < 2 ? run : k < 4 ? g === 'green' && dPin(from) >= (k < 3 ? 30 : 10) ? round(d * 10) / 10 : null : d ? null : round(dPin(from) * 10) / 10;
  if (v !== null && (was === null || (k === 2 || k === 3 ? v < was : v > was))) stat.feat[k] = v;
}
// 大会で、30ヤードより遠くから寄せた1打の、いちばん近い残り。前の記録を破ったら true
function nearest(d) {
  if (turn || drill || from.club === PUTT || dPin(from) < 30) return false; const best = cfg.best ??= {}, was = best.near; d = round(d * 10) / 10; if (was != null && d >= was) return false;
  best.near = stat.near = d; return was != null;
}
// 上がったか、旗から遠い人が次に打つ
function next(done) {
  if (drill) return drillNext();
  if (done && !b.in && !next.out) { next.out = true; snd('aww'); say(who('ここまで'), `1ホールは、${shots}打まで`); return wait(1900, () => { next(true); next.out = false; }); } // 上限の打数。何も言わずに次のホールへ行かない
  P[turn].done = done; Object.assign(P[turn], { b, shots }); const o = P[1 - turn]; let t = turn;
  if (done && o.done) return holeEnd();
  if (done || (!o.done && (!o.shots || dPin(o.b) > dPin()))) t = 1 - turn;
  if (t !== turn) { swap(t); snap = true; } ready(); keep();
}
const nameOf = n => ({ '-3': 'アルバトロス！', '-2': 'イーグル！', '-1': 'バーディー！', 0: 'パー', 1: 'ボギー', 2: 'ダブルボギー' }[n] ?? `${shots}打`);
const later = (ms, f) => setTimeout(f, ms);

/* ---------- 順位と、勝負の1打 ---------- */
const parOf = k => HOLES[cup.order[k]].par, nameAt = i => i ? i > 1 ? cfg.rivals[i - 2].name : cfg.foe.name : 'あなた', WIN = () => cfg.cut != null ? '予選通過' : cup.field.length ? '優勝' : '勝ち';
const overs = p => cup.card.map((c, k) => c[p] - parOf(k)), ended = () => cup.i < 3 ? null : cfg.cut != null ? missed() : verdict(overs(0), overs(1), cup.field, cup.base);
// 2日目の最後の3ホール。cut は、通るための打数（パーとの差）。順位は、まだ決まらない
function missed() { const r = board(); return { place: placeOf(r, 0), champ: r.find(o => o.i > 1).i, pass: cup.sum[0] <= cfg.cut }; }
// ほかの選手は先の組なので、最後のホールの前に全員が上がっている。cup.open は、いまのホールの途中で届いた分（各選手の、上がったホールの数）
const opened = k => max(cup.i > 1 ? 3 : cup.i, cup.open[k] ?? 0), board = () => ranking([overs(0).slice(0, 3), overs(1).slice(0, 3), ...cup.field.map((f, k) => f.slice(0, opened(k)))], cup.base);
// 前の組の途中経過。成績は初めから決まっていて（cup.field）、2打目からの自分の番に、残りの半分ずつが届く
function news() {
  const e = $('live'); e.className = ''; if (turn || !shots || tense || cup.i > 1 || cfg.cut != null || !cup.field.length) return;
  const mine = b; later($('say').classList.contains('slim') ? 2700 : 600, () => {
    if (b !== mine || mode !== 'aim' || turn || drag) return;
    const left = cup.field.flatMap((f, k) => f.slice(0, cup.i ? 3 : 1).map((over, h) => ({ k, h, over, at: h + Math.random() }))).filter(o => o.h >= opened(o.k)).sort((a, z) => a.at - z.at); if (!left.length) return;
    const top = () => board()[0].i - 2, was = top(), my = cup.sum[0], got = left.slice(0, Math.ceil(left.length / 2)); for (const o of got) cup.open[o.k] = o.h + 1;
    const r = board(), worth = o => abs(o.over) + (o.k === was || o.k === top() ? 2 : 0) + (abs(r.find(p => p.i === o.k + 2).sum - my) < 2 ? 1 : 0), o = got.sort((a, z) => worth(z) - worth(a))[0];
    hud(); const m = document.createElement('small'); m.textContent = `${placeOf(r, 0)}位・${gap(r)}`;
    e.textContent = `${o.k === was ? '首位の' : ''}${nameAt(o.k + 2)}　${noOf(o.h)}番${{ '-2': 'イーグル', '-1': 'バーディー', 0: 'パー', 1: 'ボギー', 2: 'ダブルボギー' }[o.over] ?? 'トリプルボギー'}`; e.append(m); e.className = 'on' + (lie() === 'green' ? ' side' : ''); if (o.over < 0) snd('far');
  });
}
// 首位なら 1、追っていれば -1
const leadNow = () => { const r = board(); return Math.sign(min(...r.filter(o => o.i).map(o => o.sum)) - r.find(o => !o.i).sum); };
const placeOf = (r, i) => { const me = r.find(o => o.i === i).sum; return 1 + r.filter(o => o.sum < me).length; };
function gap(r) { if (cfg.cut != null) { const d = cup.sum[0] - cfg.cut; return `予選通過は${over0(cfg.cut)}まで。${d > 0 ? `あと${d}打、縮めたい` : d ? `あと${-d}打、余裕がある` : 'ちょうど線の上'}`; } const me = r.find(o => !o.i).sum, best = min(...r.filter(o => o.i).map(o => o.sum)); return me < best ? `2位と${best - me}打差` : me > best ? `首位と${me - best}打差` : '首位で並んでいる'; }
// 相手が先に上がった最後のホールで、あと何打で入れれば勝ちか。win が false なら、次で入れて延長戦
function stake() {
  if (cfg.cut != null) { const k = cfg.cut - cup.sum[0] + PAR - shots; return turn || cup.i < 2 || k < 1 ? null : { k, win: true }; }
  const o = P[1 - turn]; if (cup.i < 2 || !o.done) return null;
  const end = k => { const n = [shots + k - PAR, o.shots - PAR]; if (turn) n.reverse(); return verdict([...overs(0), n[0]], [...overs(1), n[1]], cup.field, cup.base); }, r = end(1); if (!r) return { k: 1, win: false };
  if (r.champ !== turn) return null; let k = 1; while (k < 9 && end(k + 1)?.champ === turn) k++; return { k, win: true };
}
let tense = null, beat = 0; // tense：入れれば決まる1打のあいだ
function party() { for (let i = 0; i < 6; i++) later(300 + i * 260, () => burst(pin[0] + (Math.random() - .5) * 5, height(...pin) + 2.4, pin[1] + (Math.random() - .5) * 5, ['#ffd84a', '#ff6f5e', '#7fe3ff', '#ffffff', '#b9f5c4', '#ff9ed2'][i], 26, 3.4, .06, 1.4)); }
function table(v) {
  const r = board(), n = cup.card.length, done = !!v, a = r.findIndex(o => o.i === (v?.champ ?? -1)); if (a > 0) r.unshift(r.splice(a, 1)[0]); // 延長戦で決まったら、勝った人を上に
  const at = r.findIndex(o => !o.i), show = r.filter((o, k) => cfg.cut != null ? abs(k - at) < 3 || o.i === 1 : k < 5 || o.i < 2), cols = cup.field.length && n === 2 ? 3 : min(n, 4); // 延長は、いちばん新しい1ホールだけ
  return `<table><thead><tr>${cup.field.length ? '<th>' : ''}<th><th>${Array.from({ length: cols }, (_, k) => k < 3 ? noOf(k) + '番' : '延長').join('<th>')}<th>合計</thead>${show.map(o => `<tr${o.i ? '' : ' class="me"'}>${cup.field.length ? `<th>${done && cfg.cut == null ? r.indexOf(o) ? max(2, placeOf(r, o.i)) : 1 : placeOf(r, o.i)}` : ''}<th>${nameAt(o.i)}${Array.from({ length: cols }, (_, k) => '<td>' + (o.i < 2 ? cup.card[k > 2 ? n - 1 : k]?.[o.i] ?? '' : k < 3 && o.over[k] !== undefined ? o.over[k] + parOf(k) : '')).join('')}<td><b>${over0(o.i < 2 ? cup.sum[o.i] : o.sum)}</b></tr>`).join('')}</table>`;
}

/* ---------- 相手の言葉 ---------- */
const said = new Set(), faces = {};
function shootFaces() { // 相手の顔を、表情ごとに写しておく
  const vis = scene.children.map(o => o.visible), fog = scene.fog, c = new T.PerspectiveCamera(20, 1, .1, 20), at = v(), n = min(256, W, H), px = n * DPR; scene.children.forEach(o => o.visible = o === man || !!o.isLight); scene.fog = null; man.visible = true;
  man.position.set(0, 60, 0); man.rotation.y = -PI / 2 + .25; sun.target.position.set(0, 60, 0); sun.position.set(6, 72, 9); gl.setClearColor('#cfe6d2', 1); gl.setViewport(0, 0, n, n); dress(cfg.foe);
  for (const k of ['set', 'joy', 'sad']) { react('droop', 0); face(k); man.updateMatrixWorld(true); bone.head.getWorldPosition(at); c.position.set(at.x, at.y + .13, at.z + 1.35); c.lookAt(at.x, at.y + .13, at.z); gl.render(scene, c); const [e, g] = paper(128, 128); g.drawImage(gl.domElement, 0, gl.domElement.height - px, px, px, 0, 0, 128, 128); faces[k] = e; }
  gl.setViewport(0, 0, W, H); scene.fog = fog; scene.children.forEach((o, i) => o.visible = vis[i]);
}
function talk(k, look = 'set') { // 同じ言葉は、1大会に1度だけ。勝負の1打のあいだは黙る
  const t = cfg.talk?.[k]; if (!t || said.has(k) || tense || mode === 'title') return; said.add(k); const e = $('talk'), p = document.createElement('p'); p.textContent = t; e.className = ''; e.replaceChildren(faces[look], p); void e.offsetWidth; e.className = 'on'; if (VOICE[bodyOf(cfg.foe)]?.[t]) voice(bodyOf(cfg.foe), t); else snd('talk');
}
// stat：1ホールで自分に起きたこと。water・sand 入った回数、putt パットの数、save 深い芝や砂から旗のそばに出した数、miss 入らなかった1打の、いちばん近い残り
const fresh = () => ({ n: 0, perf: 0, water: 0, sand: 0, putt: 0, save: 0, ob: 0, used: [0, 0, 0, 0, 0], feat: [null, null, null, null, null] });
let stat = fresh(), day = [0, 0, 0], reach0 = 0; // day：その日の良かったこと（遠くへ飛ばして道に残した・会心・旗のそばに寄せた）
function holeEnd() {
  snap = true; const c = [P[0].shots, P[1].shots]; cup.card.push(c); cup.sum = cup.sum.map((v, i) => v + c[i] - PAR); cup.i++;
  tense = null; $('app').classList.remove('tense'); tell('hole', { card: cup.card, sum: cup.sum, field: cup.field, marks: cfg.marks, gauge, day, flow: cfg.me.flow ?? 0, breath: breathed, ...stat }); stat = fresh(); const d = cup.sum[0] - cup.sum[1];
  const v = ended(); if (v) return cupEnd(v);
  if (cup.i >= 3) cup.order.push(extra(cup.i));
  const r = board(), n = placeOf(r, 0), duel = !cup.field.length || cup.i > 2;
  card(`<h1>${duel ? d ? `${abs(d)}打${d < 0 ? 'リード' : '差を追う'}` : '並んだ' : n < 2 ? '首位' : n + '位'}</h1>${duel ? '' : `<p>${gap(r)}</p>`}${table()}${cfg.task && cup.i < 3 ? `<p>課題　${cfg.task}</p>` : ''}${cup.i === 2 ? lastWords() : ''}<button class="go" id="go">${cup.i >= 3 ? '延長戦へ' : cup.i === 2 ? '最後のホールへ' : '次のホールへ'}</button>`, startHole);
}
// 最後のホールの前。何打で上がればよいかと、その年に選んだこと
function lastWords() {
  if (cfg.cut != null) { const k = cfg.cut - cup.sum[0]; return `<p>${k < -2 ? '線は遠い。それでも、最後まで。' : `最後はパー${parOf(2)}。${parOf(2) + k}打以内なら、3日目へ進める。`}</p>${cfg.memory ? `<p class="mem">${cfg.memory}</p>` : ''}`; }
  let x = 4; const par = parOf(2), first = x => verdict([...overs(0), x], [99, 99, 99], cup.field, cup.base).champ === 0; while (x > 1 - par && !first(x)) x--;
  return `${cup.field.length ? `<p>ほかの選手は、もう上がった。${x > 3 ? `あとは${cfg.foe.name}との勝負。` : x > -3 && first(x) ? `最後はパー${par}。${par + x}打以内なら、あとは${cfg.foe.name}との勝負。` : '首位は遠い。それでも、1つでも上へ。'}</p>` : ''}${cfg.memory ? `<p class="mem">${cfg.memory}</p>` : ''}`;
}
function cupEnd(v) {
  const won = v.pass ?? !v.champ, many = cup.field.length, over = total(overs(0).slice(0, 3)), was = cfg.best?.course; playTune(won ? 'win' : 'lose', true); if (won) snd('cheer');
  card(`<h1${won ? ' class="win"' : ''}>${v.pass != null ? v.pass ? '予選通過' : '予選落ち' : won ? many ? '優勝！' : '勝った！' : many ? v.place + '位' : '負けた'}</h1>${v.pass != null ? `<p>通過は${over0(cfg.cut)}まで</p>` : many && !won ? `<p>優勝は、${nameAt(v.champ)}</p>` : ''}${table(v)}${was != null && over < was ? `<p class="mem">このコースの自己ベスト（前は${over0(was)}）</p>` : ''}${many && v.pass == null && board().filter(o => o.sum === board()[0].sum).length > 1 && cup.i < 4 ? '<p class="mem">同じ打数なら、最後のホールが良い人が上</p>' : ''}<button class="go" id="go">次へ</button>`, () => { $('go').disabled = true; later(120, () => { cup.on = false; run(false); whoosh(0); if (AC) stopTune(); }); tell('done', { ...v, over }); });
}
function card(html, f) { mode = 'title'; $('bar').hidden = $('calm').hidden = true; hint(''); $('say').className = $('live').className = $('talk').className = ''; $('card').hidden = false; $('card').innerHTML = html; if (f) $('go').onclick = () => { snd('tap'); f(); }; }

/* ---------- 文字 ---------- */
function say(a, c = '', cls = '') { const e = $('say'), m = document.createElement('small'); e.className = ''; e.textContent = a; e.style.fontSize = a.length > 8 ? `${floor((W - 24) / a.length)}px` : ''; m.textContent = c; e.append(m); void e.offsetWidth; e.className = 'on ' + cls + (mode === 'fly' ? ' low' : ''); e.foe = turn; e.at = clock; } // 飛んでいる間は、球とカップをかくさないよう下に出す
const hint = t => $('hint').textContent = t;
const HEADS = [ // 木・鉄・パターの頭
  '<path d="M25 1 19 26" stroke="#8a979e" stroke-width="2.6" stroke-linecap="round"/><path d="M20 24c4 2 4 9-1 12-6 3-15 2-17-3-1-5 5-10 18-9Z" fill="#b5322a" stroke="#7c1d18"/><path d="M6 29c3-3 8-4 12-3" stroke="#ffb3a8" stroke-width="1.6" fill="none" stroke-linecap="round"/>',
  '<path d="M26 1 21 27" stroke="#8a979e" stroke-width="2.6" stroke-linecap="round"/><path d="M23 26 21 36C15 39 8 38 4 35 3 31 5 26 9 24Z" fill="#d5dde2" stroke="#71808a"/><path d="M8 29H20M8 32H20" stroke="#8b9aa4" stroke-width="1.2"/>',
  '<path d="M17 1V29" stroke="#8a979e" stroke-width="2.6" stroke-linecap="round"/><rect x="3" y="28" width="28" height="8" rx="3" fill="#55656e" stroke="#33424b"/><path d="M17 29V35" stroke="#fff" stroke-width="2"/>',
];
function hud() {
  const d = dPin(), w = hypot(...wind);
  $('dist').textContent = `あと${d < 20 ? d.toFixed(1) : round(d)}ヤード`;
  $('no').textContent = cup.i < 3 ? noOf(cup.i) : '延'; $('lie').textContent = `パー${PAR}${cfg.skyText ? '・' + cfg.skyText[0] : ''}`;
  $('score').innerHTML = ['あなた', cfg.foe.name].map((n, i) => `<tr${i === turn ? ' class="on"' : ''}><td><i style="background:${[cfg.me, cfg.foe][i].shirt}"></i>${n}<td>${over0(cup.sum[i])}<td>${P[i].done ? '終了' : (i === turn ? shots : P[i].shots) + '打'}</tr>`).join('');
  if (cup.field?.length && (cup.i || cfg.start)) { const r = board(); $('score').innerHTML += `<tr><td colspan="3">${placeOf(r, 0)}位・${gap(r)}</tr>`; }
  { const f = cfg.me.flow ?? 0; if (!drill && FLOW[f]) $('score').innerHTML += `<tr><td colspan="3" class="${f > 0 ? 'up' : 'down'}">${FLOW[f]}</tr>`; $('calm').hidden = drill || breathed || f > -2 || mode !== 'aim' || !!turn; }
  $('wind').innerHTML = `<svg width="64" height="64" viewBox="-32 -32 64 64"><circle r="30" fill="#143726c9" stroke="#ffffffd9" stroke-width="2"/>${[0, 45, 90, 135, 180, 225, 270, 315].map(a => `<path transform="rotate(${a})" d="M0-27V-${a % 90 ? 24 : 21}" stroke="#ffffff80" stroke-width="2"/>`).join('')}<path transform="rotate(${(atan2(...wind) - base) * 180 / PI})" d="M0-19 11 1 4-1V17H-4V-1L-11 1Z" fill="${w > 6 ? '#ff8a5c' : w > 3 ? '#ffcf33' : '#c9f2d2'}" stroke="#143726" stroke-width="1.5" stroke-linejoin="round"/></svg>風 ${w.toFixed(1)}m`;
  $('wind').style.visibility = $('map').style.visibility = club === PUTT ? 'hidden' : '';
  if (drill) { $('no').textContent = min(balls(), drill.length + 1); $('lie').textContent = `${balls()}球の${min(balls(), drill.length + 1)}球目`; $('score').innerHTML = cfg.balls ? `<tr><td>${NAMES[cfg.drill]}<td>＋${round(total(marks) * cfg.unit)}点</tr>` : `<tr><td>ここまでの合計<td>${total(drill).toFixed(1)}</tr>${cfg.best?.drill == null ? '' : `<tr><td>自己ベスト<td>${cfg.best.drill.toFixed(1)}</tr>`}`; }
  lieUI(); if (!turn && mode === 'aim') ultUI(); $('bar').hidden = mode !== 'aim' || !!turn; $('spin').hidden = club === PUTT;
  $('club').innerHTML = `<svg width="34" height="40" viewBox="0 0 34 40" aria-hidden="true">${HEADS[groupOf(club)]}</svg><b>${CLUBS[club].name}</b><span>${club === PUTT ? '引く長さで強さが決まる' : `着地まで${round(reach(club))}ヤード`}</span>`;
  for (const [id, k] of [['prev', -1], ['next', 1]]) { let i = club + k; while (CLUBS[i] && !can(i)) i += k; $(id).disabled = !CLUBS[i]; $(id).onclick = () => { snd('tap'); club = i; hud(); }; }
}
function ultUI() {
  const u = cfg.me.ult, e = $('ult'); e.hidden = !u; if (!u) return; const ok = gauge >= 3 && (club !== PUTT || u.k === 1); if (hot && !ok) hot = null;
  e.disabled = !ok; e.className = hot ? 'on' : ok ? 'ok' : ''; e.innerHTML = `<b>${u.name}</b><span>${hot ? '次の1打で使う' : '●'.repeat(gauge) + '○'.repeat(3 - gauge)}</span>`; e.setAttribute('aria-label', `必殺技 ${u.name}。会心${gauge}回。3回でたまる`);
}
$('calm').onclick = () => { if (mode !== 'aim' || turn || drag) return; breathed = true; setFlow(0); snd('tap'); say('深呼吸', '体が、軽くなった'); hud(); };
$('ult').onclick = () => { snd('tap'); hot = hot ? null : { ...cfg.me, on: cfg.me.ult }; hud(); hint(hot ? ['木を越えて、遠くへ飛ぶ', '風にも坂にも、流されない', '池は水面を跳ね、芝ではぴたりと止まる'][cfg.me.ult.k] : ''); };
const artMark = k => art(cfg.me, k) ? `\n技　${cfg.me.artNames[k]}` : '';
function spinUI() { const i = $('spin').firstElementChild; i.style.left = 50 + side * 32 + '%'; i.style.top = 50 + back * 32 + '%'; }
$('spin').onpointerdown = $('spin').onpointermove = e => {
  if (e.type === 'pointermove' && !e.buttons) return; e.preventDefault();
  const r = $('spin').getBoundingClientRect(); let x = (e.clientX - r.left) / r.width * 2 - 1, y = (e.clientY - r.top) / r.height * 2 - 1; const d = hypot(x, y); if (d > .8) { x *= .8 / d; y *= .8 / d; } if (d < .22) x = y = 0;
  side = x / .8; back = y / .8; spinUI(); hint(d < .22 ? 'まっすぐ' : abs(y) > abs(x) ? y > 0 ? '下を打つ：高く上がって、止まる' + artMark('high') : '上を打つ：低く出て、転がる' + artMark('low') : x > 0 ? '右へ曲がる' : '左へ曲がる');
};

/* ---------- 指 ---------- */
const cv = $('gl');
cv.addEventListener('pointerdown', e => { e.preventDefault(); snd(); if (mode === 'tour') { snap = true; return ready(); } if (reel) return endReel(); if (turn && mode !== 'title') { fast = true; hint(''); return; } if (mode !== 'aim' || (drag && !e.isPrimary)) return; /* 離した知らせが届かずに残った指は、次の指で上書きする */ try { cv.setPointerCapture(e.pointerId); } catch { } drag = { id: e.pointerId, x0: e.clientX, y0: e.clientY, x: e.clientX, y: e.clientY, t0: 0 }; $('live').className = ''; });
cv.addEventListener('pointermove', e => { if (drag?.id !== e.pointerId) return; drag.x = e.clientX; drag.y = e.clientY; if (!drag.t0 && strength() > .04) { drag.t0 = performance.now(); hint(''); $('bar').hidden = true; } });
cv.addEventListener('pointerup', e => { if (drag?.id !== e.pointerId) return; if (drag.t0) release(performance.now()); else drag = null; if (mode === 'aim') hud(); });
cv.addEventListener('pointercancel', () => { drag = null; if (mode === 'aim') hud(); aimG.visible = arc.visible = false; });
cv.addEventListener('contextmenu', e => e.preventDefault());

/* ---------- ねらい ---------- */
let aimEnd = null;
function preview() {
  const p = strength(), a = aimA(), at = arc.geometry.attributes.position, pts = []; aimG.visible = arc.visible = p > .04; if (p <= .04) return aimEnd = null;
  if (club === PUTT) { const d = reach(PUTT) * p; aimEnd = { x: b.x + sin(a) * d, f: b.f + cos(a) * d };
    const read = hot ? 0 : A().read ?? 0; // 曲がる道筋が見える割合。間合いの力で、先まで見える
    if (read) { // 見える所までは細かい点、その先は、そのままの向きへまばらな点
      const t = Object.assign(roll(b, a, d), { smooth: smoothOf(A()) }), put = (x, f) => pts.push(x, height(x, f) + .06, -f), gone = () => hypot(t.x - b.x, t.f - b.f), far = d * min(read, 1.5); let e, n = 0, dir = a; while (!ENDS.includes(e) && n++ < 900 && pts.length < 66 && gone() < far) { const { x, f } = t; e = advance(t, 1 / 60, [999, 999]); if (hypot(t.x - x, t.f - f) > .002) dir = atan2(t.x - x, t.f - f); if (gone() > pts.length / 66 * far) put(t.x, t.f); }
      const rest = read < 1 ? max(0, d - gone()) : 0; for (let i = 1; pts.length < 90; i++) { const u = rest * min(1, i / 8); put(t.x + sin(dir) * u, t.f + cos(dir) * u); } }
    else for (let i = 1; i <= 30; i++) { const x = lerp(b.x, aimEnd.x, i / 30), f = lerp(b.f, aimEnd.f, i / 30); pts.push(x, height(x, f) + .06, -f); } }
  else {
    const t = fire(b, { club, a, p: p / QUALITY[0].k, q: 0, sign: 1, side, back }, { ...A(), wild: 0 }, lie(), [0, 0]); let e, n = 0; while (n++ < 500 && t.air && t.hops < 1 && e !== 'water') { e = advance(t, 1 / 45, [999, 999]); if (e === 'tree') break; if (n % 7 === 0 && pts.length < 90) pts.push(t.x, t.y, -t.f); }
    aimEnd = { x: t.x, f: t.f }; while (pts.length < 90) pts.push(t.x, t.y, -t.f);
  }
  at.array.set(pts); at.needsUpdate = true;
  const h = max(SEA, height(aimEnd.x, aimEnd.f)), D = hypot(aimEnd.x - b.x, aimEnd.f - b.f), k = club === PUTT ? .22 : clamp(D * (.016 + .014 * (hot?.on?.k === 1 ? 0 : (A().wild ?? .5) * kin(A(), 'wild', club) * (gearOf(A(), club).wild ?? 1))), .7, 6); // 輪の大きさは、散らばる広さ
  aimG.position.set(aimEnd.x, h + .08, -aimEnd.f); ring.scale.setScalar(k); beam.visible = club !== PUTT; beam.scale.set(k * .5, clamp(D / 110, .25, 1.4), k * .5); beam.position.y = 13 * beam.scale.y;
  const g = surf(aimEnd.x, aimEnd.f); ring.material.color.set({ water: '#39b6ff', sand: '#ffe08a', rough: '#ffffff', fair: '#ffffff', green: '#ffcf33' }[g]); aimEnd.g = g; aimEnd.d = D;
}

/* ---------- カメラ ---------- */
const FOOT = .95, footUp = a => clamp(height(b.x - cos(a) * FOOT, b.f + sin(a) * FOOT) - b.y, -.2, 1.4); // 打つ人の足もとが、球よりどれだけ高いか（埋まらないように持ち上げる）
function camera(dt) {
  let p, l, q = 6; const a = drag ? aimA() : sw && mode === 'swing' ? sw.a : base, B = (d, up, side = 0, o = b) => V(o.x - sin(a) * d + cos(a) * side, o.y + up, o.f - cos(a) * d - sin(a) * side);
  if (mode === 'title') { const t = performance.now() / 9000; p = V(GREEN.x + sin(t) * 46, 19, GREEN.f - 12 - cos(t) * 46); l = V(GREEN.x, 3, GREEN.f); q = 1.5; if (!cup.on) { p = V(5, height(0, 0) + 5.4, -13); l = V(-22, -2, 170); } }
  else if (mode === 'tour') { // 旗の手前から、曲がり角の上を通って、打つ所まで戻る
    const u = smooth(.8, TOUR - .3, tour), g = height(...pin), a0 = dirOf(...pin), to = PAR > 3 ? HOLE.aim : [pin[0] * .5, pin[1] * .5], a1 = dirOf(...(PAR > 3 ? HOLE.aim : pin)), k = tour * .1 - .3;
    const p0 = V(pin[0] - sin(a0 + k) * 15, g + 5.5, pin[1] - cos(a0 + k) * 15), p1 = V(b.x - sin(a1) * 6.8, b.y + 3, b.f - cos(a1) * 6.8), mid = V(to[0], g + 22 + dPin() * .07, to[1]);
    p = p0.multiplyScalar((1 - u) ** 2).add(mid.multiplyScalar(2 * u * (1 - u))).add(p1.multiplyScalar(u * u)); l = V(pin[0], g + 1.2, pin[1]).lerp(V(b.x + sin(a1) * 110, 1, b.f + cos(a1) * 110), smooth(.55, 1, u)); q = 7;
  } else if (reel) { const c = { x: pin[0], f: pin[1], y: height(...pin) }, i = [sin(reel.a), cos(reel.a)], z = reel.at, w = smooth(60, 4, hypot(z.x - c.x, z.f - c.f)); p = V(c.x + i[0] * 5.4 + i[1] * 2.6, c.y + 1.7, c.f + i[1] * 5.4 - i[0] * 2.6); l = V(lerp(z.x, c.x, .3 + w * .3), lerp(z.y, c.y, .45 + w * .1), lerp(z.f, c.f, .3 + w * .3)); q = 8; }
  else if (mode === 'aim' || mode === 'swing') {
    if (club === PUTT) { const d = dPin(); p = B(3.7 + d * .13, 1.7 + d * .1, -.3); l = B(-max(1.6, d * .62), -.1, -.3); } // 打つ人の顔まで入るように、少し左へ寄せる
    else { const k = strength(), D = aimEnd && drag ? aimEnd.d : reach(club); const near = LIE[lie()] ? (1 - k) * (1 + (b.sink ?? 0) * .7) : 0; p = B(6.8 + k * 1.6 - near, 2.7 + k * 2.4 - near * .42, -.25 - near * .16); const y = aimEnd ? height(aimEnd.x, aimEnd.f) - b.y : -b.y + 2; l = B(-D * .75, y * .75 - .5 - D * (.03 + k * .1)); }
  } else {
    const o = s ?? b, h = max(SEA, height(o.x, o.f)), v = hypot(o.vx ?? 0, o.vf ?? 0), putt = from.club === PUTT, d = dPin(o); cq += dt;
    if (tv?.on && drop) { tv = null; snap = true; } // 直接入ったら、カップの中を見せる
    if (drop && !show) { const c = { x: pin[0], f: pin[1], y: h }; p = B(1.15, 1.6, .3, c); l = B(.02, -.15, 0, c); q = 7; }
    else if (show) { const k = smooth(.9, 2.1, show.t), c = { x: pin[0], f: pin[1], y: h }, z = { x: show.x, f: show.f, y: height(show.x, show.f) }, tall = A().size * 1.9, a = B(3.6, 1.8, .3, c), e = B(3.1, tall * .82, -.25, z), g = B(-2, 1.65, .4, c), i = B(0, tall * .72, .1, z); p = a.lerp(e, k); l = g.lerp(i, k); q = 3.5; } // カップを見せてから、喜ぶ人へ寄る
    else if (putt) { const d0 = dPin(from); p = B(3.7 + d0 * .13, 1.7 + d0 * .1, -.3, from).lerp(B(2.2, 1.35, .3, { ...o, y: h }), smooth(.35, 1.4, cq)); // 振り終わりを見せてから、球を追う
      l = V(lerp(o.x, pin[0], .35), h + .1, lerp(o.f, pin[1], .35)); q = 3; }
    else if (tv && (tv.on || (o.t ?? 0) >= tv.t)) { if (!tv.on) { tv.on = true; snap = true; } p = tv.p.clone(); const to = V(o.x, o.y, o.f).sub(p).normalize(), at = V(pin[0], height(...pin) + 1, pin[1]).sub(p).normalize(); const gapA = max(.01, to.angleTo(at)), half = Math.tan(min(.345, gapA / 2 + .06)); l = p.clone().add(to.lerp(at, min(.5, .28 / gapA)).multiplyScalar(20)); tv.wide = clamp(atan2(half * H / W, 1) * 2 / deg - (W < H ? 58 : 46), 0, 18); q = 9; } // 球と旗を、同じ画面に入れる。離れていれば、画角を広げる
    else {
      const k = smooth(leap > 0 ? .5 : .25, 1.3, cq), fall = o.vy < 0 || !o.air, near = clamp(d / 30, .35, 1), ha = v > 2 ? atan2(o.vx, o.vf) : atan2(pin[0] - o.x, pin[1] - o.f); camera.h = lerp(camera.h ?? ha, camera.h === undefined ? ha : camera.h + atan2(sin(ha - camera.h), cos(ha - camera.h)), min(1, dt * 2));
      const back = lerp(6, fall ? 9 * near + 2 : 15, k), up = fall ? 2.4 + 2.6 * near : 3.4; p = V(o.x - sin(camera.h) * back, max(o.y + up, h + 1.8), o.f - cos(camera.h) * back); l = V(o.x + sin(camera.h) * (fall ? 16 : 2) * k, fall ? max(h, o.y - 3.5) : o.y, o.f + cos(camera.h) * (fall ? 16 : 2) * k); q = lerp(1.2, 5, k);
      if (d < 26 && fall) l.lerp(V(pin[0], height(...pin) + .4, pin[1]), .4);
      if (isOB(o.x, o.f) && !isOB(from.x, from.f)) { p = camera.stay ??= cp.clone(); l = V(o.x, o.y, o.f); } else camera.stay = undefined; // OB の球は追わず、線の内側から見送る（土地の外には絵が無い）
    }
  }
  if (mode !== 'fly') camera.h = undefined; if (snap) { snap = false; dt = 9; }
  const hitting = /aim|swing/.test(mode) && club !== PUTT; const spot = clearing.value;
  if (hitting) spot.set(b.x, -b.f, 1); else if (mode !== 'fly' || hypot(cp.x - spot.x, cp.z - spot.y) > 18) spot.z = 0; // 打ったあとも、カメラがその場を離れるまでは隠しておく（岩が戻って画面をふさがないように）
  if (hitting) { // 砂つぼのふちや土手が球と人をかくすときは、まず近づき、それでもだめなら上がる
    const full = p.clone(), foot = b.y + footUp(a); let best = null;
    for (const k of [1, .84, .7, .6]) {
      const z = full.clone().lerp(V(b.x, b.y + 1.1, b.f), 1 - k), was = z.y; z.y = max(z.y, max(SEA, height(z.x, -z.z)) + .8);
      for (const [c, y] of [[0, b.y + .1], [-FOOT, foot + .1]]) for (let i = 1; i < 21; i++) { const t = i / 21, x = lerp(z.x, b.x + cos(a) * c, t), f = lerp(-z.z, b.f - sin(a) * c, t); z.y = max(z.y, min(b.y + 6, (height(x, f) + .2 - y * t) / (1 - t))); }
      const up = z.y - was; if (!best || up < best[1] - .4) best = [z, up]; if (up < .5) break;
    }
    p = best[0]; const far = hypot(l.x - p.x, l.z - p.z), down = max(atan2(p.y - l.y, far), atan2(p.y - b.y, hypot(b.x - p.x, b.f + p.z)) - .38); l.y = p.y - Math.tan(down) * far; // 球が画面の下へ切れない角度まで、下を向く
  }
  const m = max(SEA, height(p.x, -p.z)) + .8; if (p.y < m) p.y = m;
  cp.lerp(p, 1 - Math.exp(-q * dt)); cl.lerp(l, 1 - Math.exp(-q * 1.3 * dt));
  if (mode === 'fly' && s) { // 高く上がる寄せでも、球を画面の外へ出さない（カメラの向きだけを足す）
    const turnOf = (x, y, z) => [atan2(x - cp.x, z - cp.z), atan2(y - cp.y, hypot(x - cp.x, z - cp.z))], [ya, yp] = turnOf(cl.x, cl.y, cl.z), [ba, bp] = turnOf(s.x, s.y, -s.f), da = atan2(sin(ba - ya), cos(ba - ya)), wide = .19 / max(.2, cos(bp));
    const a = abs(da) > wide ? ba - Math.sign(da) * wide : ya, e = abs(bp - yp) > .4 ? bp - Math.sign(bp - yp) * .4 : yp;
    if (a !== ya || e !== yp) { const D = cl.distanceTo(cp), h = cos(e) * D; cl.set(cp.x + sin(a) * h, cp.y + sin(e) * D, cp.z + cos(a) * h); }
  }
  cam.position.copy(cp); cam.lookAt(cl);
  if (cliff) { const c = cliffAt(cp.x, cp.y, -cp.z); cliff.visible = !c || c.gap > (HOLE.fall ? 1.5 : 5); } // カメラが岩の裏へ回ったら、壁を描かない
  for (const { o, of } of screens) { // 構えている球とのあいだや、カメラの所に来た建物は描かない
    const n = hitting ? 16 : 0; let hide = false; for (let i = 0; i <= n && !hide; i++) { const t = n && i / n, x = lerp(cp.x, b.x, t), y = lerp(cp.y, b.y, t), f = lerp(-cp.z, b.f, t); hide = SOLIDS.some(z => z.of === of && within(z, x, y, f, .8)); } o.visible = !hide;
  }
  if (jolt > .01) { const j = jolt * .07; cam.position.x += sin(clock * 91) * j; cam.position.y += sin(clock * 117) * j; cam.rotation.z += sin(clock * 83) * j * .12; jolt *= .004 ** min(.05, dt); }
  spinKick *= .02 ** dt; const fov = (W < H ? 58 : 46) + (tv?.on ? camera.w = lerp(camera.w ?? 0, tv.wide ?? 0, min(1, dt * 3)) : camera.w = 0) - spinKick * 5 - (camera.t = lerp(camera.t ?? 0, +!!tense, min(1, dt))) * 5; if (abs(cam.fov - fov) > .01) { cam.fov = fov; cam.updateProjectionMatrix(); }
  cam.updateMatrixWorld(); const at = hitting && at2(b.x, b.y, b.f), need = at ? clamp(at[1] + raise - (H - sill - 18), 0, H * .16) : 0; raise = lerp(raise, need, min(1, dt * 5)); if (raise > .3) cam.setViewOffset(W, H, 0, raise, W, H); else if (cam.view?.enabled) { raise = 0; cam.clearViewOffset(); }
  $('hint').classList.toggle('gone', hitting && !turn && (drag ? sill > 160 : clock - since > 7)); $('cad').classList.toggle('gone', !!drag); // 読み終えたころに消えて、球と足もとが見える
}

/* ---------- 毎こま ---------- */
function sync() { const o = reel ? reel.at : mode === 'fly' && s ? s : b, d = cam.position.distanceTo(ball.position), k = clamp(d * .085, 1, 9), h = max(SEA, height(o.x, o.f)); ball.scale.setScalar(k); { const w = mode === 'fly' && s ? s.air || s.putt ? 0 : surf(s.x, s.f) === 'rough' ? deep(s.x, s.f) * .5 : 0 : shots ? b.sink ?? 0 : 0; ball.dip = snap ? w : lerp(ball.dip ?? 0, w, .2); } ball.position.set(o.x, o.y + (.07 - (surf(o.x, o.f) === 'sand' ? .085 : .06) * ball.dip) * k, -o.f); spot.visible = !!(mode === 'fly' && s?.air) || (!!reel && o.y > h + .2); spot.position.set(o.x, h + .05, -o.f); spot.scale.setScalar(.09 * k); { const o = P[1 - turn]; foeBall.visible = mode !== 'title' && o.shots > 0 && !o.done; if (foeBall.visible) { const q = clamp(cam.position.distanceTo(foeBall.position) * .085, 1, 9); foeBall.scale.setScalar(q); foeBall.position.set(o.b.x, o.b.y + (.07 - .085 * (o.b.sink ?? 0)) * q, -o.b.f); } } }
let clock = 0, slow = 0, fine = 2;
function ease(ms) { // 遅いこまが続いたら、細かさと芝の数を1段ずつ落とす
  slow = clamp(slow + (ms > 24 && ms < 200 ? 1 : -1.5), 0, 90); if (slow < 90 || fine < 1.2) return; slow = 0; fine -= .35; turf.geometry.instanceCount = round(turf.geometry.instanceCount * .6); size();
}
function tick(now) {
  let dt = min(.05, max(0, now - last) / 1000); ease(now - last); last = now; clock += dt;
  if (freeze > 0) { freeze -= dt; dt = 0; }
  if (turn && (mode === 'fly' || mode === 'swing')) dt *= fast ? 8 : tense ? 1.3 : 2.2;
  if (leap > 0 && mode === 'fly') { leap -= dt; dt *= .28; } // 会心は、飛び出す所をゆっくり
  if (drop) { drop.t += dt; const m = min(1, drop.t / .12), u = max(0, drop.t - .05), d = .29; b.x = lerp(drop.from[0], drop.to[0], m); b.f = lerp(drop.from[1], drop.to[1], m); b.y = drop.y - .07 - (u < .2 ? d * (u / .2) ** 2 : u < .42 ? d - .06 * (1 - ((u - .31) / .11) ** 2) : u < .56 ? d - .02 * (1 - ((u - .49) / .07) ** 2) : d); }
  if (tense && mode === 'fly' && s.putt && dPin(s) < 2) dt *= .5; // 決まる1打は、穴の手前でゆっくり
  if (mode === 'swing') {
    sw.t += dt; const T = club === PUTT ? .2 : .13; if (sw.t >= T && !sw.done) { sw.done = true; pose(0, club === PUTT); strike(); }
  }
  if (mode === 'tour' && (tour += dt) > TOUR) ready();
  if (reel) runReel(dt);
  if (mode === 'fly') {
    if (s.air && !s.hops) dt *= 1.2; // 本物の滞空は長いので、少しだけ早回し
    const n = max(1, Math.ceil(dt / .008)); for (let i = 0; i < n && mode === 'fly'; i++) { const e = advance(s, dt / n, pin); film.push({ x: s.x, f: s.f, y: s.y, t: film.at(-1).t + dt / n }); if (e) event(e); }
    if (mode === 'fly' && !s.putt) {
      if (s.air && !s.hops) { s.top = max(s.top, s.y - from.y); $('top').textContent = round(s.top); }
      if (!s.air && !s.pulled && s.w > 1 && s.vx * s.hd[0] + s.vf * s.hd[1] < -.5) { s.pulled = true; say(who('バックスピン！')); }
    }
    if (mode === 'fly') { const u = trailWet.at(-1); if (hypot(u.x - s.x, u.f - s.f) > 2.5) trailWet.push({ x: s.x, f: s.f }); }
  }
  // 打つ人
  const golfer = mode !== 'title' && (mode === 'aim' || mode === 'swing' || (sw && clock - (sw.end ??= clock) < 1.6)); if (mode === 'aim' || mode === 'swing') { if (sw && mode === 'aim') sw = null; { const a = sw ? sw.a : aimA(), out = .1 * ball.dip; man.position.set(b.x - sin(a) * .2 - cos(a) * out, b.y + (surf(b.x, b.f) === 'green' ? 0 : footUp(a)), -b.f + cos(a) * .2 - sin(a) * out); man.rotation.y = -a; } if (sw) sw.end = clock; }
  man.visible = golfer || !!show; hold(sw && mode !== 'aim' ? sw.club : club); const putting = (sw && mode !== 'aim' ? sw.club : club) === PUTT;
  if (mode === 'aim' && lift) windUp(dt);
  if (mode === 'aim') pose(lift?.t > 0 ? lift.top * smooth(0, backT(), lift.t) : drag ? (club === PUTT ? .25 + strength() * .5 : strength() * 3.3 * big()) * min(1, strength() * 8) : waggle(), putting, clock, drag || lift?.t > 0 ? 0 : smooth(1.6, 2, clock % 5) * (1 - smooth(3, 3.4, clock % 5)), habit());
  else if (mode === 'swing') pose(sw.top * (1 - (sw.t / (club === PUTT ? .2 : .13)) ** 1.8), putting, 0, 0, habit());
  else if (sw) { const u = min(1, (clock - sw.end) / .28); pose(-(from.club === PUTT ? .5 : 3.4 * big()) * (1 - (1 - u) ** 2.4), putting); }
  flag.children[0].visible = cloth.visible = !show; // 上がったら旗を抜く
  if (show) { show.t += dt; man.position.set(show.x, height(show.x, show.f), -show.f); man.rotation.y = -show.a - PI / 2; react(show.kind, max(0, show.t - .35)); } // カメラが寄るのを待って、動きだす
  peer.visible = !!(peer.on && peer.at && mode !== 'title'); if (peer.visible) { const { x, f, a } = peer.at; peer.position.set(x, height(x, f), -f); peer.rotation.y = -a - PI / 2; movePeer(show ? show.peer : 'watch', show ? max(0, show.t - .35) : clock); }
  if (mode === 'aim' && drag) preview();
  sync(); if (mode === 'fly' || (reel && reel.t < reel.end)) { const p = ball.position.clone(); tailPts.push(p); if (tailPts.length > TAIL) tailPts.shift(); } else if (tailPts.length) tailPts.shift();
  camera(dt || .001); sync(); drawTail(); moveBits(dt); moveWave(dt); halo.visible = mode === 'fly' && !sw.q; if (halo.visible) { halo.position.copy(ball.position); halo.material.color.copy(tailColor); halo.scale.setScalar(ball.scale.x * (.55 + flash * 1.6)); } flash = max(0, flash - dt * (leap > 0 ? 9 : 4));
  grid.visible = (mode === 'aim' || mode === 'swing') && lie() === 'green'; if (grid.visible) moveBeads(clock);
  { waveFlag(clock, min(4, hypot(...wind) * .6)); const y = flag.rotation.y = -atan2(wind[0], wind[1]) + PI / 2; clothT.repeat.x = sin(y) * (cam.position.x - flag.position.x) + cos(y) * (cam.position.z - flag.position.z) < 0 ? -1 : 1; } // 裏から見ても、数字が読める
  { const k = clamp(cam.position.distanceTo(flag.position) * .028, 1, 4.6); flag.children[0].scale.set(k, k, k); flag.children[0].position.y = 1.3 * k; cloth.scale.setScalar(k); cloth.position.set(.58 * k, 2.2 * k, 0); }
  ambience(dt); time.value = clock; mob.value.set(clock < mobTill[0] ? mobUp : 0, +(clock < mobTill[1])); moveTurf(mode === 'fly' && s ? s : b);
  { const o = reel || (mode === 'tour' && tour < TOUR * .6) ? { x: pin[0], f: pin[1], y: height(...pin) } : b; sun.target.position.set(o.x, o.y, -o.f); } sun.position.copy(sun.target.position).add(SUN);
  if (mode === 'aim' && drag) drawMap(b, pin, aimEnd, foe()); else if (mode === 'fly' && s) { drawMap(s, pin, null, foe()); $('dist').textContent = `あと${round(dPin(s))}ヤード`; }
  movePads(); moveSky(clock); post.draw(); overlay(now); if (mode === 'fly' && from.club !== PUTT) whoosh(hypot(s.vx, s.vf, s.vy)); else whoosh(0);
  if (born) { born = false; tell('start'); }
}
const v3 = new T.Vector3(), at2 = (x, y, f) => { v3.set(x, y, -f).project(cam); return v3.z < 1 ? [(v3.x + 1) / 2 * W, (1 - v3.y) / 2 * H] : null; };
function tag(t, x, y, c) { oc.font = '800 15px "Hiragino Maru Gothic ProN","Hiragino Sans","Noto Sans JP",sans-serif'; const w = oc.measureText(t).width + 18; x = clamp(x, w / 2 + 6, W - w / 2 - 6); oc.beginPath(); oc.roundRect(x - w / 2, y - 13, w, 26, 13); oc.moveTo(x - 6, y + 12); oc.lineTo(x, y + 19); oc.lineTo(x + 6, y + 12); oc.fillStyle = c; oc.shadowColor = '#0a1c1288'; oc.shadowBlur = 8; oc.shadowOffsetY = 2; oc.fill(); oc.shadowColor = 'transparent'; oc.fillStyle = '#fff'; oc.textAlign = 'center'; oc.textBaseline = 'middle'; oc.fillText(t, x, y + 1); }
function overlay(now) {
  oc.setTransform(DPR, 0, 0, DPR, 0, 0); oc.clearRect(0, 0, W, H); if (mode === 'title') return;
  if (flash > 0 && from) { const c = at2(from.x, from.y + .1, from.f); if (c) { oc.fillStyle = `rgba(255,236,160,${flash * .7})`; for (let i = 0; i < 22; i++) { const a = i * 2.399, r0 = 60 + (1 - flash) * 210 + i * 7 % 50, r1 = r0 + 90 + i * 37 % 120, w = .012 + i % 3 * .008; oc.beginPath(); oc.moveTo(c[0] + cos(a) * r0, c[1] + sin(a) * r0); oc.lineTo(c[0] + cos(a - w) * r1, c[1] + sin(a - w) * r1); oc.lineTo(c[0] + cos(a + w) * r1, c[1] + sin(a + w) * r1); oc.fill(); } } }
  if (mode === 'aim' && club !== PUTT) { const p = at2(pin[0], height(...pin) + 2.6 * flag.children[0].scale.y, pin[1]); if (p && p[1] > 0) tag(`旗 ${round(dPin())}`, p[0], max((cfg.top ?? 0) + (p[0] < 130 ? 326 : $('live').className || $('say').classList.contains('slim') && clock - $('say').at < 2.6 ? 262 : 170), p[1] - 28), '#e5402f'); }
  { const m = !shots && mode === 'aim' && !turn && cfg.marks[hole9()]; if (m) { const p = at2(m[0], height(...m), m[1]); if (p && p[1] > 90) tag(`前回 ${round(hypot(...m))}`, p[0], p[1], '#2f8f4e'); } }
  if (mode !== 'aim' || !drag?.t0) return;
  if (aimEnd) { const p = at2(aimEnd.x, max(SEA, height(aimEnd.x, aimEnd.f)), aimEnd.f); const T = max(dPin() * .35, dPin() + climb(b, pin)) * 1.17, fits = lagged() && abs(reach(PUTT) * strength() / T - 1) < [0, .13, .07][art(cfg.me, 'lag')]; if (p) tag(fits ? '強さ、ちょうど' : club === PUTT ? `平らなら${reach(PUTT) * strength() < 20 ? (reach(PUTT) * strength()).toFixed(1) : round(reach(PUTT) * strength())}` : `${round(aimEnd.d)}ヤード${{ water: '・池', sand: '・砂' }[aimEnd.g] ?? ''}`, p[0], p[1] + 24, fits ? '#2f8f4e' : '#12324a'); }
  const c = at2(b.x, b.y + .08, b.f); if (!c) return; const t = ringAt(now), R = 34, r = R * max(.5, 3.1 - 2.1 * t / HIT), e = abs(t - HIT) * LOOP, tight = tightK(A(), club, lie(), b.sink, strength(), dPin()) * spotK(A(), club, lie(), b, pin), hot = e < 42 * tight, near = e < 105 * tight;
  // 金の帯は、会心になる幅
  const band = 2 * R * 2.1 / HIT * 42 * tight / LOOP; oc.beginPath(); oc.arc(...c, R, 0, 7); for (const [w, col] of [[band + 5, '#12324a99'], [band, '#ffd21f'], [2, '#fff']]) { oc.lineWidth = w; oc.strokeStyle = col; oc.stroke(); }
  oc.lineWidth = hot ? 11 : 6; oc.strokeStyle = hot ? '#ffd21f' : near ? '#ff8a1f' : '#ff4f3d'; oc.beginPath(); oc.arc(...c, r, 0, 7); oc.stroke(); if (hot) { oc.fillStyle = '#ffd21f66'; oc.fill(); if (!drag.ping) { drag.ping = 1; snd('ring'); } } else drag.ping = 0;
}

/* ---------- 音 ---------- */
const REC = {}; // 録音の音。ページを開いたときに広げておく（最初の1打に間に合わせる）
{ const C = window.OfflineAudioContext || window.webkitOfflineAudioContext, o = C && new C(1, 1, 44100); if (o) for (const [k, d] of Object.entries(SOUND)) o.decodeAudioData(Uint8Array.from(atob(d), c => c.charCodeAt(0)).buffer, a => { REC[k] = a; }, () => { }); }
// v 大きさ、rate 高さ、cut これより高い音を削る（こもらせる）、at 何秒後
function rec(k, v = 1, rate = 1, cut = 0, at = 0) { if (!REC[k]) return; const n = AC.createBufferSource(), g = AC.createGain(); n.buffer = REC[k]; n.playbackRate.value = rate; g.gain.value = v; if (cut) { const p = AC.createBiquadFilter(); p.type = 'lowpass'; p.frequency.value = cut; n.connect(p).connect(g); } else n.connect(g); g.connect(/clap|cheer|aww/.test(k) ? soft() : out()); n.start(AC.currentTime + at); }
let AC, wn, quiet = false; try { quiet = !!localStorage.getItem('quiet'); } catch { }
let AC_out; const out = () => AC_out;
function tone(f, d, v, f2 = f, at = 0, w = 'triangle') { const t = AC.currentTime + at, o = AC.createOscillator(), g = AC.createGain(); o.type = w; o.frequency.setValueAtTime(f, t); o.frequency.exponentialRampToValueAtTime(f2, t + d); g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(.001, t + d); o.connect(g).connect(out()); o.start(t); o.stop(t + d); }
function hiss(d, v, f, q = 1, at = 0) { const t = AC.currentTime + at, B = AC.createBuffer(1, AC.sampleRate * d, AC.sampleRate), a = B.getChannelData(0), n = AC.createBufferSource(), p = AC.createBiquadFilter(), g = AC.createGain(); for (let i = 0; i < a.length; i++) a[i] = (Math.random() * 2 - 1) * (1 - i / a.length) ** 2.5; p.type = 'bandpass'; p.frequency.value = f; p.Q.value = q; g.gain.value = v; n.buffer = B; n.connect(p).connect(g).connect(out()); n.start(t); }
function whoosh(v) { if (!wn) return; wn.g.gain.setTargetAtTime(v ? min(.09, v * .0014) : 0, AC.currentTime, .1); wn.p.frequency.setTargetAtTime(300 + v * 14, AC.currentTime, .1); }
// まわりの音。勝負の1打のあいだは消えて、胸の音だけになる
const AMB = { noon: [.006, 500], dawn: [.006, 500], dusk: [.008, 420], rain: [.06, 2600], wind: [.045, 380], snow: [.012, 420] };
function ambience(dt) {
  if (!wn) return; mixTune(!!tense); const k = cfg.sky ?? 'noon', on = cup.on && !tense; let [g, f] = AMB[k]; if (HOLE.look.edge < 0 && k !== 'rain') g += .014 * (1 + sin(clock * .8));
  wn.a.gain.setTargetAtTime(on ? g : 0, AC.currentTime, .25); wn.q.frequency.setTargetAtTime(f * (k === 'wind' ? 1 + .4 * sin(clock * .7) : 1), AC.currentTime, .3);
  if (tense && (beat -= dt) < 0) { beat = .95; snd('beat'); }
  if (on && (k === 'noon' || k === 'dawn') && Math.random() < dt * (k === 'dawn' ? .6 : .25)) snd('bird');
  if (on && k === 'dusk' && Math.random() < dt * .3) snd('cricket');
}
function wake() { // 音の口を開く
  if (!AC) { AC = new (window.AudioContext || window.webkitAudioContext)(); AC_out = AC.createGain(); AC_out.connect(AC.destination); const B = AC.createBuffer(1, AC.sampleRate * 2, AC.sampleRate), d = B.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; const n = AC.createBufferSource(); n.buffer = B; n.loop = true; wn = { g: AC.createGain(), p: AC.createBiquadFilter(), a: AC.createGain(), q: AC.createBiquadFilter() }; wn.q.type = 'bandpass'; wn.q.Q.value = .5; wn.a.gain.value = 0; n.connect(wn.q).connect(wn.a).connect(out()); wn.p.type = 'bandpass'; wn.p.Q.value = .8; wn.g.gain.value = 0; n.connect(wn.p).connect(wn.g).connect(out()); n.start(); }
  AC_out.gain.value = quiet ? 0 : 1; if (AC.state !== 'running') AC.resume();
}
const stir = up => { mobUp = clock < mobTill[0] ? max(mobUp, up) : up; mobTill[0] = clock + 2.4; mobTill[1] = 0; }; // 見物の人が沸く。up は、その割合
function snd(k, a, c) {
  if (k === 'clap' || k === 'cheer' || (k === 'hit' && !a)) stir(k === 'cheer' ? 1 : .6); else if (k === 'aww') { mobTill[0] = 0; mobTill[1] = clock + 2.2; }
  try {
    wake();
    ({
      beat: () => { tone(62, .13, .5, 44, 0, 'sine'); tone(54, .15, .36, 40, .2, 'sine'); }, talk: () => { tone(520, .05, .07, 620, 0, 'sine'); tone(780, .06, .06, 820, .07, 'sine'); },
      bird: () => { const f = 2600 + Math.random() * 1600; for (let i = 0, n = 2 + Math.random() * 3; i < n; i++) tone(f, .07, .018, f * (1.1 + Math.random() * .25), i * .11, 'sine'); }, cricket: () => { for (let i = 0; i < 7; i++) tone(4300, .035, .012, 4200, i * .06, 'sine'); },
      tap: () => tone(700, .05, .14, 900), ring: () => tone(1500, .04, .05, 1500, 0, 'sine'),
      hit: () => { const w = club < 2, L = from.lie, r = .97 + Math.random() * .06; rec(w ? 'drive' : 'iron', (a > 1 ? .75 : 1) * (.45 + .55 * c), r * [1.03, 1, .9, .78][a], L === 'sand' ? 1500 : a > 2 ? 900 : a > 1 ? 2600 : L === 'rough' ? 4200 : 0); if (L === 'sand') hiss(.22, 1.1, 1300, .5); if (a < 2) { tone(170, .13, .42 * (.4 + .6 * c), 58, 0, 'sine'); { const n = players[turn].lv?.[0] ?? 0; if (n > 2) tone(150 - n * 7, .1 + n * .02, .1 * n, 45, 0, 'sine'); } if (!a) { tone(2637, .5, .15, 2637, .02, 'sine'); tone(3951, .7, .09, 3951, .05, 'sine'); hiss(.5, .35, 5200, .6, .02); if (!turn && L === 'tee') rec('clap', .3, 1, 0, .9); } } else tone(a > 2 ? 150 : 190, .12, .3, 70); },
      ult: () => { [330, 494, 659, 988, 1319].forEach((f, i) => tone(f, .5, .16, f * 1.02, i * .05, 'sawtooth')); hiss(.9, .8, 1800, .5); },
      putt: () => { rec('putt', .5 + .4 * c, a ? .94 : 1.04); if (!a) tone(2637, .35, .07, 2637, .02, 'sine'); }, lip: () => { rec('putt', .7, .8); rec('putt', .35, 1.1, 0, .09); },
      land: () => a === 'sand' ? hiss(.25, .8, 700) : (tone(a === 'green' ? 210 : 150, .1, .4, 70, 0, 'sine'), hiss(.06, .4, 900)), spin: () => hiss(.22, .5, 2400, 3),
      tree: () => { hiss(.35, 1, 1700, .6); tone(260, .09, .4, 120); }, pin: () => { tone(1800, .3, .2, 1760); tone(2700, .2, .1, 2660); }, water: () => { hiss(.7, 1.2, 600, .6); tone(320, .35, .3, 80, 0, 'sine'); },
      cup: () => rec('cup', .85), good: () => [784, 988, 1175, 1568].forEach((f, i) => tone(f, .4, .16, f, i * .09)),
      clap: () => rec('clap', .6 + gate * .08, 1, 0, .15), cheer: () => rec('cheer', .6 + gate * .08), aww: () => rec('aww', .3 + gate * .08, 1, 0, .1), // 人が多いほど大きい
      far: () => rec('cheer', .16, 1, 900), // 前の組の歓声
    })[k]?.();
  } catch { }
}

cv.addEventListener('webglcontextlost', () => tell('fell')); // 絵の記憶を取り上げられたら、アプリに開き直してもらう
function size() { const r = $('app').getBoundingClientRect(); W = r.width || 390; H = r.height || 780; /* 開く前は、大きさが0 */ DPR = min(fine, devicePixelRatio || 1); gl.setPixelRatio(DPR); gl.setSize(W, H, false); post.size(round(W * DPR), round(H * DPR)); over.width = W * DPR; over.height = H * DPR; cam.aspect = W / H; cam.updateProjectionMatrix(); }
new ResizeObserver(size).observe($('app')); size();
if (built) { placeFlag(); hud(); drawMap(b, pin); }
function drawMute() { const e = $('mute'); e.setAttribute('aria-label', quiet ? '音なし' : '音あり'); e.innerHTML = `<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 9v6h4l5 4V5L8 9Z" fill="#fff"/><path d="${quiet ? 'm17 9 5 6m0-6-5 6' : 'M16.5 9a4 4 0 0 1 0 6M19 6.5a8 8 0 0 1 0 11'}"/></svg>`; }
$('mute').onclick = () => { quiet = !quiet; try { localStorage.setItem('quiet', quiet ? 1 : ''); } catch { } drawMute(); snd('tap'); tell('quiet', { on: quiet }); }; drawMute();
if (built) gl.compile(scene, cam); window.golf = { play, prep };
Promise.all(pics).then(() => { if (window.Golf) { $('card').innerHTML = ''; tell('ready'); } else { cfg.card = []; play(cfg); } }); // 絵がそろってから（そろう前にコースを作ると、木の影が四角く焼ける）。アプリの外（ブラウザ）では、そのまま始めて試せる
