// node --test tool/core_test.mjs　　BAL=1 で、遊び方ごとの成績が出る（HOW=smart,climb,tip　OFF=crew　N=100 で、1つずつ）
import { test as T0 } from 'node:test'; import { readFileSync } from 'node:fs'; import assert from 'node:assert'; import { createRequire } from 'node:module';
/* PART=0/4 で、4つに分けたうちの1つだけ走らせる（CI は4つを並べる） */
const [PT, PN] = (process.env.PART || '0/1').split('/').map(Number); let nth = 0; const test = (t, f) => { if (nth++ % PN === PT) T0(t, f); };
const req = createRequire(import.meta.url), C = req('../assets/game/core.js'), T = req('../assets/game/folk.js'), R = req('../assets/game/races.js');
const gen = n => { let x = n * 7919 + 1; for (let i = 0; i < 9; i++) x = x * 16807 % 2147483647; return () => ((x = x * 16807 % 2147483647) - 1) / 2147483646; };
/* 指示の出し方。wise=考える人（守る人を付け、横風は3人で引き、にらみ合いで放し、終わりの登りで引いてからエースを放つ） tip=ぜんぶ森下にまかせる wait・pull=ずっと休む・ずっと引く send=1人ずつ、いつも飛び出させる rough=でたらめ */
const Q = C.Q, any = (a, g) => a[Math.floor(g() * a.length)];
/* 必殺を使うところ。考える人は、効く場面まで待つ */
const good = (r, x) => ({ summit: r.i > 3, gale: r.i > 3, line: r.i > 1, chase: Q.left(r) < 14, engine: Q.zone(r).ab === 'climb', cruise: r.i > 2, late: r.i > 4, calm: Q.rivals(r).filter(n => r.sch[n].act !== 'sit').length > 2, shield: Q.late(r).includes(r.ace), wall: Q.zone(r).ab === 'climb', cry: Q.late(r).length > 1, phoenix: true, sight: true, baton: true, mirage: true })[x.id];
function wise(s, r) {
  const M = r.men, z = Q.zone(r), l = Q.left(r), a = M[r.ace], t = r.km * 4, free = Q.inn(r).filter(k => k !== r.ace && M[k].legs > 15), top = (ab, n, l = free) => [...l].sort((x, y) => r.A(y, ab, 'pull') + M[y].legs * .4 - r.A(x, ab, 'pull') - M[x].legs * .4).slice(0, n), all = Object.keys(M);
  if (r.fin) { if (l < 2) C.order(s, r, top(r.end === 'climb' ? 'climb' : 'flat', 3, all.filter(k => k !== r.fin.who && M[k].legs > 3 && Math.abs(M[k].x - M[r.fin.who].x) < 4)), 'pull'); return; } if (t % 2) return;
  if (off === 'renkei') return; if (z.wind && !r.plays.fan) { C.order(s, r, top('flat', 4), 'pull'); return; }
  if (z.stare && !r.plays.sly) { C.order(s, r, top('flat', 1), 'go'); return; }
  if (z.ab === 'climb' && l < 13 && !r.plays.launch && a.x === 0 && a.legs > 30 && off !== 'renkei') { if (r.hot > 2) C.order(s, r, [r.ace], 'go'); else C.order(s, r, top('climb', 3), 'pull'); return; }
  if (l < 17 && l > 13 && !r.plays.bait && !all.some(k => M[k].x > 0)) { C.order(s, r, top('flat', 1, free.filter(k => r.slot[k] !== 'lead')), 'go'); return; }
  if (off === 'crew') C.order(s, r, all, 'rest'); else C.order(s, r, all.filter(k => M[k].mine && M[k].x <= 0), 'auto');
}
const HOW = { wise, tip() {}, wait(s, r) { C.order(s, r, Object.keys(r.men), 'rest'); }, pull(s, r) { C.order(s, r, Object.keys(r.men).filter(k => k !== r.ace), 'pull'); }, send(s, r) { if (!Object.values(r.men).some(m => m.x > 0)) C.order(s, r, Q.inn(r).filter(k => k !== r.ace).slice(0, 1), 'go'); }, rough(s, r, g) { if (g() < .1) { const k = any(Object.keys(r.men), g), o = any(['pull', 'go', 'guard', 'rest', 'auto', 'ace'], g); o === 'ace' ? Q.setAce(r, k) : C.order(s, r, [k], o); } } };
function ride(s, r, how, g, see = () => {}) {
  while (!r.over) {
    see(s, r); HOW[how](s, r, g); if (off !== 'own' && how !== 'tip') for (const x of Q.spells(r)) if (how === 'rough' ? g() < .02 : good(r, x)) { Q.cast(r, x.who); break; }
    if (r.i === r.beats.length && !r.fin) { const b = off !== 'own' && Q.bolts(r)[0]; Q.decide(r, how === 'rough' ? { who: any(Object.keys(r.men).filter(k => !r.men[k].out), g) || r.ace, kick: any(['far', 'mid', 'near'], g) } : how !== 'tip' && b ? { who: b, kick: 'bolt' } : undefined); }
    if (off === 'train' && Q.left(r) < 1.3) for (const k in r.men) if (r.men[k].order === 'pull') C.order(s, r, [k], 'rest'); C.tick(s, r);
  }
  return r.feed;
}
/* 1年を通す。smart=考える人（おまかせ＋札に応える＋見込みの高い指示＋信頼の届く返事） lazy=軽い練習だけ rough=全部でたらめ */
const ASKS = []; // 起きた話ごとに、選ばせたか
function year(seed, how, spec = 'climb', see = () => {}, race = how === 'smart' ? 'wise' : 'rough', g = gen(seed), s = C.newGame('青木', spec, g)) {
  const any = a => a[Math.floor(g() * a.length)];
  while (s.t < 24) {
    if (!s.set) {
      for (const x of C.seniors(s)) { const l = C.careers(s, x, g); C.hire(s, x, how === 'smart' ? l[0] : any(l)); }
      if (s.t === C.SCOUT && s.sent !== s.y) { const l = C.scouts(s, g), n = C.calls(s), best = c => s.team.reduce((a, m) => C.comes(s, c, m) > C.comes(s, c, a) ? m : a), v = l.map((c, i) => [i, best(c), c]); if (how === 'smart') v.sort((a, b) => C.comes(s, b[2], b[1]) * (6 + b[2].q * 5) - C.comes(s, a[2], a[1]) * (6 + a[2].q * 5)); C.invite(s, off === 'scout' ? [] : v.slice(0, n).map(([i, m]) => [i, m.id]), g); }
      const f = C.funds(s); if (f) C.buy(s, how === 'smart' ? (off === 'tool' ? [] : C.sale(s).slice(0, f)) : [...C.sale(s)].sort(() => g() - .5).slice(0, f)); C.open(s, g); if (how === 'smart' && off !== 'duo') { const e = C.lineup(s, s.t < 10 ? 'pref' : 'rookie').ace, l = s.team.filter(m => m.id !== e && !m.hurt && C.bond(s, e, m.id) < 70); s.pair = e && l.length ? [e, l.reduce((a, m) => C.bond(s, e, m.id) > C.bond(s, e, a.id) ? m : a).id] : null; }
      const near = [0, 1].some(i => C.raceAt(s.t + i, s) && C.raceAt(s.t + i, s) !== 'last'), p = how === 'smart' ? (off === 'power' ? 'mid' : near ? 'low' : 'high') : how === 'lazy' ? 'low' : any(Object.keys(C.POWER));
      C.assign(s, how === 'rough' ? Object.fromEntries(s.team.map(m => [m.id, any(Object.keys(C.MENU))])) : how === 'smart' ? C.answer(s, C.auto(s, p)) : C.auto(s, p), p); see(s);
    }
    C.deal(s, g); C.play(s, how === 'smart' && off !== 'card' ? C.autoCard(s) : Math.floor(g() * s.hand.length) + (off === 'card' || g() < .5 ? 0 : 10)); C.run(s, g); C.fate(s, g); for (const m of s.team) for (const k in m.base) assert(m.base[k] >= 0, m.id + k + m.base[k]); // 力が壊れていない（NaN もここで止まる）
   
    if (s.day.who) assert(T.PEOPLE[s.day.who] && C.stopOf(s, g).lines.every(Boolean)); if (s.day.d === 'drill' || s.day.pro) { const l = C.drills(s, g, s.day.pro), o = how === 'smart' ? l.reduce((a, x) => x.p > a.p ? x : a, l[0]) : any(l); if (o) { C.drill(s, o, g); } }
    else { const e = C.stopOf(s, g); if (e) { ASKS.push(C.asks(e)); C.settle(s, e, C.asks(e) ? any(e.opts) : C.flow(s, e, g)); } }
    const c = C.worry(s, g); if (c) { if (how === 'rough' && g() < .5) C.tend(s, c.id, false); else C.sitOut(s, c.id); } see(s); if (!C.due(s)) continue;
    const id = C.raceAt(s.t, s);
    if (C.campAt(s) && off !== 'camp') { const p = []; while (p.length < 3) { const l = C.campHand(s, p, g), tired = s.team.reduce((a, m) => a + m.fatigue, 0) / s.team.length > 62, c = how === 'smart' ? l[tired ? 3 : 0] : any(l); C.campDay(s, c); p.push(c.k); } C.campOver(s, p); }
    if (!id) { const e = C.eventOf(s, g); if (e) { const w = o => o.hard ? (C.sure(s, e, o) ? 9 : -9) : 0, l = C.choices(s, e); ASKS.push(C.asks(e)); C.settle(s, e, !C.asks(e) ? C.flow(s, e, g) : how === 'smart' ? l.reduce((a, o) => w(o) > w(a) ? o : a) : any(l)); } }
    else {
      const ids = C.riders(s, id).map(m => m.id).sort(() => g() - .5), line = how === 'rough' ? Object.fromEntries(Object.keys(C.SLOT).map((k, i) => [k, ids[i] || null])) : C.lineup(s, id), pre = C.survey(s, id, g), seen = pre.beats.filter((b, i) => pre.known[i]), hit = k => seen.filter(b => C.GEAR[k].ab.includes(b.ab)).length + (C.GEAR[k].ab.includes(C.course(s, id).end) ? 2.1 : 0), G = Object.keys(C.GEAR), r = C.start(s, id, line, g, pre, how === 'rough' || off === 'gear' ? any(G) : G.reduce((a, k) => hit(k) > hit(a) ? k : a));
      ride(s, r, race, g, see); C.finish(s, r, g);
    }
    see(s); if (s.t === 9) { C.retire(s); }
    C.next(s);
  }
  return s;
}
/* 何年も続ける。返すのは年ごとの結果 */
function years(seed, how, n, see) {
  const g = gen(seed); let s = C.newGame('青木', 'climb', g); const out = [];
  for (let i = 0; i < n; i++) { year(seed, how, 'climb', see, undefined, g, s); for (const h of s.hall.slice(-1)) { const r = C.hillRun(s, h, C.hillPlan(s, h), g); (s.hill ??= []).push(r.n); } const l = C.grads(s), to = [...s.team]; for (const id of l) if (to.length) C.give(s, id, to.shift().id); const o = { ...s.f, spring: best(s, 'spring'), pref: best(s, 'pref'), rookie: best(s, 'rookie'), all: s.team.reduce((a, m) => a + C.overall(m), 0) / s.team.length, fame: s.fame, n: s.team.length }; out.push({ ...o, ...C.close(s) }); s = C.load(JSON.parse(JSON.stringify(s))); C.nextYear(s, g); }
  return [out, s];
}
/* 工夫を1つずつやめたときの成績を測る（BAL=1）。card=日程の札 power=練習の強さ duo=2人組 own=必殺 gear=機材 */
let off = '';
test('選ばせるのは特別な出来事だけ：ほかは監督がした事の文で、失敗する手は選ばない', () => {
  const s = C.newGame('青木', 'climb', gen(2)), g = gen(4), l = [...T.MAIN, ...T.SMALL, ...T.YEARLY, ...T.STOPS, ...Object.entries(T.TALK).flatMap(([id, k]) => k.steps.map((x, n) => ({ ...x, id: 't-' + id + n, who: id })))].filter(e => e.opts && !C.asks(e));
  for (const e of l) { for (const o of e.opts) assert(/^「[^」]*」$/.test(o.t) || o.t.endsWith('。'), o.t); for (let i = 0; i < 9; i++) assert(C.sure(s, e, C.flow(s, e, g)), e.id); }
  const n = ASKS.length; for (let i = 1; i < 41; i++) year(i, 'smart'); const x = ASKS.slice(n), c = x.filter(Boolean).length / 40; assert(c > 4 && c < 14 && c < x.length / 80, c + ' / ' + x.length / 40);
});
const N = +process.env.N || 200, memo = {}, run = (how, spec, race) => memo[[off, how, spec, race]] ??= Array.from({ length: N }, (_, i) => year(i + 1, how, spec, undefined, race)), rate = (l, f) => l.filter(f).length / l.length;
const best = (s, id) => s.results.find(r => r.id === id)?.rank;
test('卒業生・合宿・分かれ道・記録板', () => {
  const g = gen(3), s = C.newGame('x', 'climb'), T2 = globalThis.T || T;
  // 分かれ道：川の道（+10）を選ぶと、その3日が道になる
  s.p = 0; s.t = 2; s.drillAt = []; s.road = { 2: ['', '', ''], 3: ['', '', ''] }; s.host = { 2: [], 3: [] }; s.fork = { 2: [{ d: ['rain', 'rain', 'rain'], h: [] }, { d: ['bath', 'gift', 'camp'], h: [] }] }; s.hand = [{ n: 2, k: 'climb' }];
  C.play(s, 10); assert(s.day.d === 'gift' && s.road[2][2] === 'camp' && !s.fork[2]);
  // 合宿：同じ練習を重ねるとコツ、ばらばらなら仲だけ
  assert.equal(C.campEnd(s, ['climb', 'climb']).ids.length, 1); assert.equal(C.campEnd(s, ['climb', 'climb', 'climb']).ids.length, 2); assert(C.campEnd(s, ['climb', 'flat', 'read']).all);
  // 仕事：1つ目は本人の希望。希望の道なら2年目で一人前
  const x = { id: 'iguchi', why: '引退', t: 9, y: 1 }; s.left.push(x); const l = C.careers(s, x, g); assert(l[0] === x.wish && new Set(l).size === 3 && l.every(k => T2.JOB[k])); C.hire(s, x, x.wish); s.y = 2; const a = C.jobLv(s, x); s.y = 3; assert(a === 1 && C.jobLv(s, x) === 2);
  // 記録板：すすめの並びは、並び順のままより見込みが高い
  const h = { y: 1, five: s.team.slice(0, 5).map(m => ({ id: m.id, ab: Object.fromEntries(Object.keys(C.AB).map(k => [k, C.ab(m, k)])) })) }, sum = line => C.holders(h).reduce((p, x, i) => p + C.beatOdds(s, x, line[i]), 0);
  assert(new Set(C.holders(h).map(x => x.id)).size === 5 && sum(C.hillPlan(s, h)) >= sum(s.team.slice(0, 5).map(m => m.id)));
});

if (process.env.BAL && !process.env.HOW) for (off of (process.env.OFF ?? ',card,power,duo,gear,own,tool,crew,train,renkei').split(',')) { const l = run('smart'), mean = id => { const x = l.filter(s => best(s, id)); return (x.reduce((a, s) => a + best(s, id), 0) / x.length).toFixed(1); }; console.log('やめる：' + (off || 'なし'), '存続', rate(l, s => s.f.keep).toFixed(2), '全国', rate(l, s => s.f.nat).toFixed(2), 'pref', mean('pref'), 'rookie', mean('rookie'), 'spring', mean('spring')); } off = '';
if (process.env.BAL && process.env.OFF === undefined) for (const [how, spec, race] of [...Object.keys(C.SPEC).map(k => ['smart', k]), ...['tip', 'wait', 'pull', 'send', 'rough'].map(x => ['smart', 'climb', x]), ['lazy', 'climb'], ['rough', 'climb']].filter(x => !process.env.HOW || process.env.HOW === x.join())) {
  const l = run(how, spec, race), mean = f => (l.reduce((a, s) => a + f(s), 0) / N).toFixed(1), team = f => mean(s => s.team.reduce((a, m) => a + f(m), 0) / s.team.length);
  console.log(how, spec, race || '', '存続', rate(l, s => s.f.keep).toFixed(2), '全国', rate(l, s => s.f.nat).toFixed(2), ['pref', 'rookie', 'spring', 'nat', 'last', 'rec', 'winter'].map(id => { const x = l.filter(s => best(s, id)); return id + ' ' + (x.reduce((a, s) => a + best(s, id), 0) / (x.length || 1)).toFixed(1); }).join(' '), '春優勝', rate(l, s => best(s, 'spring') === 1).toFixed(2),
    '総合', team(C.overall), '信頼', team(m => m.trust), '気持ち', team(m => m.mood), '人数', mean(s => s.team.length));
}
if (process.env.BAL) process.exit();
test('考えて導けば部は残り、でたらめだと残りにくい', () => {
  const a = rate(run('smart'), s => s.f.keep), b = rate(run('rough'), s => s.f.keep); assert(a > .75 && a < .995, '考える ' + a); assert(b < .3, 'でたらめ ' + b);
});
test('1年目の全国行きと春の優勝は、上手な人にも難しい', () => { const l = run('smart'), n = rate(l, s => s.f.nat), w = rate(l, s => best(s, 'spring') === 1); assert(n > .2 && n < .65, '全国 ' + n); assert(w > .02 && w < .35, '優勝 ' + w); });
test('個人練習は2か月目がいちばん伸び、3か月目から鈍る。休むと元に戻る', () => {
  const s = C.newGame('青木', 'climb'), m = s.team[0], all = k => Object.fromEntries(s.team.map(x => [x.id, k])), sum = () => Object.values(C.outlook(s, m, 'flat', 'mid').gain).reduce((a, b) => a + b, 0), say = () => { m.base = { ...b0 }; m.mood = 50; m.fatigue = 10; return sum(); }, b0 = { ...m.base };
  const a = say(), next = k => { C.assign(s, all(k), 'mid'); s.set = 0; return say(); }, b = next('flat'), c = next('flat'); assert(Math.abs(b / a - 1.3) < .01 && Math.abs(c / a - .8) < .01, [b / a, c / a].join()); assert.equal(next('rest'), a);
});
test('大会のあと：7つの区間が残り、部の大会ではいつも相手のエースの学校がいちばん強い。宿題は次の部の大会まで続き、できると気持ちが上がる', () => {
  let ability = 0, way = 0, n = 0; for (let i = 1; i <= 80; i++) for (const id of ['pref', 'rookie', 'spring']) {
    const [s, r, g] = race(i, id); s.t = { pref: 5, rookie: 13, spring: 22 }[id]; assert.equal(Object.entries(r.power).reduce((a, x) => x[1].p > a[1].p ? x : a)[1].name, '北稜'); if (id !== 'pref') s.team = s.team.filter(m => m.grade < 3 || Object.values(r.line).includes(m.id)); ride(s, r, i % 2 ? 'wise' : 'rough', g); const o = C.finish(s, r, g), h = o.hw;
    assert.equal(o.segs.length, 7); for (const x of o.segs) assert(Number.isFinite(x.lack) && Number.isFinite(x.v) && Number.isFinite(x.foe)); assert(['deaf', 'tired', 'weak'].includes(C.reason(C.worst(o)))); assert.equal(o.lack > 0, !o.good, o.lack + '秒 ' + o.rank + '位');
    if (id === 'spring') { assert.equal(h, null); continue; } const m = C.by(s, h.id); n++; assert(h.race !== 'rookie' || m.grade < 3); assert(C.ab(m, h.ab) < h.to * 10 && R.TASK[h.k].t(h) && !h.done[0]);
    s.t++; m.base[h.ab] = Math.min(100, m.base[h.ab] + 12); const mood = s.team[0].mood = 40; s.p = 1; s.day = { n: 1, k: 'flat', d: '' }; const t = C.run(s, g); assert(t.home && h.done[0]); assert(s.team[0].mood > mood); ability++; assert(!C.run(s, g).home);
  } assert(ability === n && n > 100);
});
test('学校：評判が上がるほど部費で買える道具が増え、道具は2段まで。効き目は説明の通り', () => {
  const s = C.newGame('青木', 'read'), m = s.team[1], sum = () => Object.values(C.outlook(s, m, 'flat', 'mid').gain).reduce((a, b) => a + b, 0); s.t = 5; assert.equal(C.funds(s), 0); s.t = 6; assert.equal(C.funds(s), 1); s.fame = 25; assert.equal(C.funds(s), 2); s.fame = 60; assert.equal(C.funds(s), 3);
  const a = sum(), t0 = C.outlook(s, m, 'flat', 'high').after, p0 = C.survey(s, 'pref', gen(5)).known.filter(Boolean).length; C.buy(s, ['wheel', 'bed', 'cam']); assert.equal(C.funds(s), 0); assert(Math.abs(sum() / a - 1.05) < .001); assert(C.outlook(s, m, 'flat', 'high').after < t0); assert.equal(C.survey(s, 'pref', gen(5)).known.filter(Boolean).length, p0 + 1);
  s.day = { d: 'rain' }; const w = C.dayRate(s, 'climb'), i = C.dayRate(s, 'tech'); s.tool.roller = 2; assert(w < 1 && C.dayRate(s, 'climb') === 1 && C.dayRate(s, 'tech') === i); s.day = null; s.tool = { wheel: 2, bed: 2, cam: 2, roller: 1 }; s.t = 14; assert.equal(C.funds(s), 1);
});
test('下見した区間は脚が減りにくい。テスト前は、テストのある月だけ。けがの人は走る話に出ない', () => {
  const s = C.newGame('青木', 'read'), cost = (pre, how) => { const r = C.start(s, 'pref', C.lineup(s, 'pref'), gen(3), pre); return Q.cost(r, r.ace, how); }, n = p => p.walk.filter(Boolean).length, look = () => C.survey(s, 'pref', gen(5));
  const p0 = look(); assert.equal(n(p0), 0); s.tool.cam = 2; assert.equal(n(look()), 2); assert.equal(n(C.survey(s, 'rec', gen(5))), 0); s.f.scout = 1; const p1 = look(); assert.equal(n(p1), 6); assert(Math.abs(cost(p1, 'rest') / cost(p0, 'rest') - .8) < .001); assert.equal(cost(p1, 'pull'), cost(p0, 'pull'));
  for (let i = 1; i <= 40; i++) { const g = gen(i), x = C.newGame('青木', 'read', g); x.y = 2; for (let t = 0; t < 24; t += 2) { x.t = t; x.p = 0; C.deal(x, g); if ([4, 8, 1].includes(C.month(t))) assert(![x.road[t], x.road[t + 1], ...Object.values(x.fork).flat().map(l => l.d)].flat().includes('exam')); x.fork = {}; } }
  const x = C.newGame('青木', 'read'); x.t = 7; C.by(x, 'ashida').hurt = 2; for (let i = 0; i < 300; i++) { const e = C.eventOf(x, gen(i + 1)); assert(![].concat(e?.need || []).includes('ashida'), e?.id); }
});
test('監督の得意分野で、有利不利が大きくない', () => { const l = Object.keys(C.SPEC).map(k => rate(run('smart', k), s => s.f.keep)); assert(Math.max(...l) - Math.min(...l) < .15, l.join()); });
test('数字が壊れない。人数が足りなくても走れる', () => {
  for (const how of ['smart', 'rough']) for (let i = 1; i <= 200; i++) year(i, how, 'read', s => { for (const m of s.team) for (const v of [m.trust, m.mood, m.fatigue, m.hurt, ...Object.values(m.base)]) assert(Number.isFinite(v) && v >= 0 && v <= 100, m.id + ' ' + v); });
  for (const team of [['kijima', 'ashida'], ['kijima'], 0]) {
    const s = C.newGame('青木', 'climb'), g = gen(3); s.t = 22; if (team) s.team = s.team.filter(m => team.includes(m.id)); else for (const m of s.team) m.hurt = 2; const r = C.start(s, 'spring', C.lineup(s, 'spring'), g);
    ride(s, r, 'wise', g); assert(C.finish(s, r, g).rank >= 1);
  }
});
const race = (i, id = 'pref', bench) => { const s = C.newGame('青木', 'climb', gen(i)), g = gen(i); for (const m of s.team) for (const k in m.base) m.base[k] = Math.min(m.cap[k], m.base[k] + 14); /* 4月から6月までに伸びるぶん */ const line = C.lineup(s, id); if (bench) line.cap = null; return [s, C.start(s, id, line, g), g]; }; // bench=1人を控えにする（1年目は部員がちょうど8人）
test('信頼が低いと指示を聞かず、高いとよく聞く', () => { const [s, r] = race(1), m = C.by(s, r.line.ace); m.trust = 5; const a = C.hears(s, r, m.id); m.trust = 90; assert(C.hears(s, r, m.id) > a + .12); });
test('集団のレース：最後まで走れて数字が壊れず、順位は1〜学校の数に収まる。主役は6校で、性格がみな違う', () => {
  for (const how of ['wise', 'rough', 'wait', 'pull', 'send']) for (let i = 1; i <= 100; i++) for (const id of ['pref', 'nat']) { const [s, r, g] = race(i, id); assert.equal(new Set(Object.values(r.sch).map(q => q.style)).size, 6);
    ride(s, r, how, g, () => { for (const k in r.men) assert(Number.isFinite(r.men[k].x) && r.men[k].legs >= 0 && r.men[k].legs <= 100, k); for (const n in r.sch) assert(Number.isFinite(r.sch[n].x) && r.sch[n].legs >= 0, n); }); assert(r.out.rank >= 1 && r.out.rank <= r.power.length + 1 && r.out.order[r.out.rank - 1][0] === C.US); assert.equal(new Set(r.out.order.map(x => x[0])).size, r.power.length + 1); }
});
test('集団のレース：考えて選ぶ人が、いつも同じ指示やでたらめより上に入る', () => {
  const l = Object.fromEntries(['wise', 'wait', 'pull', 'send', 'rough'].map(k => { const t = run('smart', 'climb', k); return [k, t.reduce((a, s) => a + (best(s, 'rookie') || 12) + (best(s, 'spring') || 12), 0) / t.length]; // 1年目の県予選は、必ずだれかが目覚めて差が出にくいので数えない
 })); for (const k in l) if (k !== 'wise') assert(l[k] > l.wise + .4, JSON.stringify(l));
});
test('集団のレース：相手も脚を使う。逃げた学校がつかまり、遅れた部員が戻ってくる', () => {
  let got = 0, back = 0, fell = 0; for (let i = 1; i <= 200; i++) { const [s, r, g] = race(i), log = ride(s, r, 'wise', g); got += log.some(e => e.k === 'got'); back += log.some(e => e.k === 'back'); fell += Object.values(r.work).some(w => w.fell); assert(Object.values(r.sch).some(q => q.legs < 60)); } assert(got > 40, 'つかまえた ' + got); assert(fell > 40 && back > 13, '遅れた ' + fell + ' 戻った ' + back);
});
test('集団のレース：読みがいちばん高い部員が伝え、言った学校は必ずその通りに動く', () => {
  let n = 0; for (let i = 1; i <= 150; i++) { const [s, r, g] = race(i), wait = []; if (i % 2) for (const m of s.team) m.base.read = 95; while (!r.over) { const f = r.feed.length, tops = [Q.reader(r).k], z = r.z0; C.tick(s, r); tops.push(Q.reader(r).k);
    for (const e of r.feed.slice(f)) if (e.k === 'read') { assert(r.woke.length || z !== r.i || tops.includes(e.who), e.who + ' ' + tops); const m = /^「(.+?)が、(速く引く|飛び出す)準備/.exec(e.t); if (m) wait.push({ n: m[1], act: m[2] === '飛び出す' ? 'go' : 'pull', t: r.km }); }
    for (const w of [...wait]) { const q = r.sch[w.n]; if (q.act === w.act || q.x < 0) { wait.splice(wait.indexOf(w), 1); n++; } else assert(r.km - w.t < 3.5 || r.over, w.n + 'が、動かない'); } } } assert(n > 60, '知らせた ' + n);
});
test('集団のレース：指示の札に出す脚の減りは、実際と合う', () => {
  let a = 0, b = 0, bad = 0, n = 0; for (let i = 1; i <= 100; i++) { const [s, r, g] = race(i); while (!r.over) { const f = r.feed.length, z = r.i, was = Object.fromEntries(Object.keys(r.men).map(k => [k, [Q.cost(r, k), r.men[k].legs, r.men[k].order, r.men[k].x]])); HOW.rough(s, r, g); for (const k in was) was[k][2] === r.men[k].order || delete was[k]; C.tick(s, r); if (r.feed.length > f || r.i !== z) continue;
    for (const k in was) { const [c, l, o, x] = was[k], m = r.men[k]; if (m.order !== o || Math.sign(m.x) !== Math.sign(x) || m.legs < 1 || m.legs > 99.5 || m.out) continue; a += c; b += (l - m.legs) / Q.STEP; n++; bad += Math.abs(c - (l - m.legs) / Q.STEP) > .8; } } } assert(n > 5000); assert(Math.abs(a / b - 1) < .06, 'ずれ ' + a / b); assert(bad / n < .1, '大きいずれ ' + bad / n);
});
/* ab の道だけにして、6校をおとなしくさせた大会 */
const calm = (i, pick, id) => { const [s, r, g] = race(i, id), b = R.BEATS.find(pick); r.beats = r.beats.map(() => ({ ...b, hap: '' })); for (const n in r.sch) r.sch[n].style = 'sit'; s.f.woke = 1; r.woke = ['x']; for (const k in r.men) r.men[k].legs = 80; return [s, r, g]; }, go = (s, r, km) => { for (let i = 0; i < km / Q.STEP; i++) C.tick(s, r); }, by = ab => b => b.ab === ab && !b.wind && !b.stare && !b.rough;
test('集団のレース：引いた人の脚がいちばん減る。合う機材が効く', () => {
  const [s, r] = calm(4, by('climb')), k = r.line.w1; r.gear = 'aero'; const a = r.A(k, 'climb', 'pull'); r.gear = 'light'; assert(r.A(k, 'climb', 'pull') > a); Q.order(r, Object.keys(r.men), 'rest'); Q.order(r, [k], 'pull'); go(s, r, 2); const l = Object.values(r.work).filter(w => w.id !== k && w.id !== r.ace); assert(r.work[k].spent > l.reduce((a, w) => a + w.spent, 0) / l.length * 1.5);
});
test('指示：変えるまで続く。休む・まかせるは必ず届き、聞くかは区間ごとに決まる。エースは途中で替えられる', () => {
  const [s, r] = calm(2, by('flat')), a = r.line.w1, b = r.line.w2; C.by(s, a).trust = 100; Q.order(r, [a], 'pull'); go(s, r, 3); assert(r.men[a].order === 'pull' && r.men[a].mine); Q.order(r, [a], 'auto'); assert(!r.men[a].mine); Q.order(r, [r.ace], 'guard'); assert.notEqual(r.men[r.ace].order, 'guard');
  let no = 0; for (let i = 1; i <= 80; i++) { const [s, r] = race(i); C.by(s, b).trust = 5; go(s, r, .25); const d = C.order(s, r, [b], 'pull'); no += d.length; assert.deepEqual(C.order(s, r, [b], 'pull'), d); assert.equal(!!r.men[b].mine, !d.length); assert.equal(C.order(s, r, [b], 'rest').length, 0); assert.equal(r.men[b].order, 'rest'); } assert(no > 5 && no < 70, '聞かない ' + no); Q.setAce(r, b); assert.equal(r.ace, b);
});
const days = (i, f) => { const s = C.newGame('青木', 'read', gen(i)), g = gen(i); while (s.t < 24) { if (!s.set) { C.open(s, g); C.assign(s, C.auto(s), 'mid'); } C.deal(s, g); f(s, g); if (C.due(s)) C.next(s); } return s; };
test('日程の札：1か月は6日。大会の日と月の終わりは通り過ぎない。手札の枚数は評判で決まる', () => {
  for (let i = 1; i <= 60; i++) { const race = []; days(i, s => { const m = s.t >> 1, p = s.p, c = s.hand[0]; assert(s.hand.length === C.hands(s) && s.road[s.t].length === 3 && new Set(s.hand.map(c => c.n)).size > 1); const at = C.land(s, c), d = C.play(s, 0); assert(s.p === at.to && d.d === at.d && d.k === c.k && d.n === s.p - p && d.n >= 1 && d.n <= c.n && s.p <= 6 && s.hand.length === C.hands(s) - 1 && s.t >> 1 === m); if (C.due(s) && C.raceAt(s.t, s)) { race.push(s.t); assert(at.race && s.p % 3 === 0); } }); assert.deepEqual(race, [3, 5, 8, 13, 16, 22]); }
});
test('練習：個人練習とチーム練習が、進んだ日数ぶん効く。チーム練習は休んでいる人に効かない。日のことで伸びが変わる', () => {
  const go = (menu, day, f = () => {}) => { const s = C.newGame('青木', 'read'), m = s.team[1], b = { ...m.base }; f(m); m.menu = menu; s.p = 1; s.day = { n: 1, k: 'tech', d: '', ...day }; C.run(s, gen(1)); return Object.fromEntries(Object.keys(b).map(k => [k, m.base[k] - b[k]])); };
  const a = go('sprint', {}); assert(a.sprint > 0 && a.tech > 0); const b = go('sprint', { n: 3 }); assert(Math.abs(b.sprint / a.sprint - 3) < .15); for (const v of Object.values(go('rest', {}))) assert.equal(v, 0); for (const v of Object.values(go('sprint', {}, m => { m.off = 1; }))) assert.equal(v, 0);
  assert(go('sprint', { d: 'coach' }).tech > a.tech * 1.5 && go('sprint', { d: 'coach' }).sprint === a.sprint); assert(go('sprint', { d: 'rain' }).tech > a.tech && go('sprint', { d: 'rain' }).sprint < a.sprint);
});
test('練習の強さ：軽めは疲れが抜け、追い込むと数か月で痛めかける所まで疲れる', () => { const at = p => { const s = C.newGame('青木', 'read'), m = s.team[0]; for (let i = 0; i < 4; i++) m.fatigue = C.outlook(s, m, 'stam', p).after; return [m.fatigue, C.outlook(s, m, 'stam', p).risk]; }; const [a, , ] = at('low'), [b, y] = at('mid'), [c, z] = at('high'); assert(a < 30 && b < 58 && c > 60, [a, b, c].join()); assert(y === 0 && z > .02); });
test('月の途中：痛めかけた子は、休ませれば治る。2回見逃すとけがをする', () => {
  const at = () => { const s = C.newGame('青木', 'read'); s.p = 2; s.team[0].ache = 1; return [s, C.worry(s, () => .99)]; }; let [s, c] = at(); assert.equal(c.type, 'hurt'); C.sitOut(s, c.id); assert(C.work(s.team[0]) === 'rest' && !s.cards.length && !C.worry(s, () => .99) && s.team[0].menu !== 'rest');
  [s, c] = at(); assert(!C.tend(s, c.id, false).hurt); c = C.worry(s, () => .99); assert.equal(c.n, 2); assert(C.tend(s, c.id, false).hurt); assert.equal(s.team[0].hurt, 2); s.p = 6; assert.equal(C.worry(s, () => .99), null);
});
test('2人組：同じ練習をすると仲がぐっと深まり、45を越えた回は合わせ技が主役になる', () => {
  const s = C.newGame('青木', 'read'), g = gen(2), all = k => Object.fromEntries(s.team.map(m => [m.id, k])); s.pair = ['ace', 'kusunoki']; s.bond['ace-kusunoki'] = 40; const p = C.together(s, { ...all('flat'), ace: 'climb' }, 'ace'); assert.equal(p.kusunoki, 'climb'); assert(C.paired(s, p));
  C.assign(s, p, 'low'); s.p = 3; s.day = { n: 3, k: 'read', d: '' }; const o = C.run(s, g); assert(s.bond['ace-kusunoki'] >= 50); assert(o.star.type === 'duo' && o.star.with === 'kusunoki'); C.retire(s); assert.equal(s.pair, null);
});
test('工夫を1つでもやめると、育成は力の伸びが、試合は順位が落ちる', () => { // 育成の工夫は、順位では偶然に埋もれて測れない
  const up = () => { const l = run('smart'); return l.reduce((a, s) => a + s.team.reduce((x, m) => x + C.overall(m), 0) / s.team.length, 0) / l.length; }, u = up(); for (off of ['card', 'power', 'duo', 'tool']) { const b = up(); assert(b < u - .1, off + ' ' + u + ' ' + b); } off = '';
});
const rk = o => memo['rk' + o] ??= (() => { off = o; const l = Array.from({ length: N * 2 }, (_, i) => year(i + 1, 'smart')); off = ''; return ['pref', 'rookie', 'spring'].reduce((a, id) => { const x = l.filter(s => best(s, id)); return a + x.reduce((p, s) => p + best(s, id), 0) / x.length; }, 0); })();
for (const o of ['gear', 'own', 'crew', 'train', 'renkei']) test('試合の工夫をやめると、順位が落ちる：' + o, () => { const a = rk(''), b = rk(o); assert(b > a, o + ' ' + a + ' ' + b); });
test('大会：仲の良さは、隣どうしだけが効く', () => { const s = C.newGame('青木', 'climb'), l = { ace: 'ace', mt: 'iguchi', w1: 'hayase', w2: 'togawa', brk: 'kusunoki' }, a = C.link(s, l); s.bond['ace-hayase'] = 90; assert.equal(C.link(s, l), a); assert(C.link(s, { ...l, mt: 'hayase', w1: 'iguchi' }) !== a); });
test('8人の話：信頼が上がると止まった日に話しかけてきて、3回で終わり、選び方で特性が付いて効く', () => {
  const s = C.newGame('青木', 'climb'), m = C.by(s, 'iguchi'), o = T.TALK.iguchi.steps.map(x => x.opts); for (const x of s.team) x.trust = 20; s.t = 1; for (const x of s.team) s.talk[x.id] = 1; delete s.talk.iguchi; assert.deepEqual(C.talkers(s), [m]); // 1回目はだれでも。2回目からは信頼が要る
  s.day = { d: 'none' }; s.p = 1; const e = C.stopOf(s, () => 0); assert(e.who === 'iguchi' && e.talk === 0 && e.opts.length === 2); C.settle(s, e, e.opts[0]); assert.equal(s.talk.iguchi, 1); assert.equal(C.talkers(s).length, 0); // 半月に1人だけ
  s.t = 2; m.trust = 20; assert.equal(C.talkers(s).length, 0); m.trust = 60; C.talk(s, 'iguchi', o[1][0]); s.t = 3; const k = T.TALK.iguchi.get.skill; assert(!C.has(m, k)); const got = C.talk(s, 'iguchi', o[2].find(x => x.get === 'skill')); assert(got.done && got.k === k && C.has(m, k) && m.got === 'skill'); s.t = 4; assert(!C.talkers(s).includes(m));
});
test('特性：それぞれが、決まった場面でだけ効く。金は青より強く、赤は効き目が下がる', () => {
  const [s, r] = race(3), m = C.by(s, Object.keys(r.men)[0]), at = (tr, a, how) => { m.tr = tr; return r.A(m.id, a, how); }; r.i = 3; r.env = 'clear';
  assert(at(['climb'], 'climb', 'pull') > at([], 'climb', 'pull')); assert.equal(at(['climb'], 'flat', 'pull'), at([], 'flat', 'pull')); r.env = 'rain'; assert(at(['rain'], 'flat', 'pull') > at([], 'flat', 'pull')); r.env = 'clear'; assert.equal(at(['rain'], 'flat', 'pull'), at([], 'flat', 'pull'));
  for (const k in K.GOLD) assert(K.BLUE[K.GOLD[k].of], k); for (const k in K.RED) assert(K.BLUE[K.RED[k].of], k); assert.deepEqual(['BLUE', 'GOLD', 'RED'].map(k => Object.keys(K[k]).length), [24, 12, 10]); for (const k in C.K.TRAIT) assert(C.K.TRAIT[k].n && C.K.TRAIT[k].t, k);
});
test('コツ：2人組と町の卒業生からは、その人が持っていた特性だけをつかむ', () => {
  const s = C.newGame('青木', 'read'), g = gen(3); for (const m of s.team) m.tr = []; s.team = s.team.filter(m => m.id !== 'ace'); s.left.push({ id: 'ace', why: '引退', y: 1, t: 9, tr: ['peak'] }); s.y = 2; s.p = 1; s.day = { n: 1, k: 'tech', d: 'coach', who: 'ace' }; const o = C.run(s, g); assert(o.tip.k === 'climb' && o.tip.met && C.by(s, o.tip.id).grade === 1 && C.by(s, o.tip.id).kn.climb === 1);
  s.day = { n: 1, k: 'tech', d: '' }; s.pair = ['iguchi', 'ashida']; C.by(s, 'iguchi').tr = ['wind']; C.assign(s, C.together(s, C.auto(s), 'iguchi'), 'mid'); s.p = 6; const p = C.run(s, g); assert(p.tip.id === 'ashida' && p.tip.k === 'wind' && p.tip.from === 'iguchi');
});
test('短いレース：記録会と町内ロードも指示が出せて、3区間で終わる。コツは前で動いた人だけ、目覚めは部の大会だけ', () => {
  let tips = 0; for (const id of ['rec', 'last']) for (let i = 1; i < 40; i++) { const s = C.newGame('青木', 'climb'), g = gen(i); const r = C.start(s, id, C.lineup(s, id), g); assert.equal(r.beats.length, 3); ride(s, r, 'wise', g); const o = C.finish(s, r, g); assert(!r.woke.length && !Object.keys(s.vs).length && !s.hw); assert.equal(o.order.length, 12); assert(o.tips.every(t => t.id === o.ace || o.work.find(w => w.id === t.id).acts.length)); tips += o.tips.length; }
  assert(tips > 40);
});
test('壁：力は上限で止まり、決まった走りをすると1人1回だけ上限が上がる', () => {
  let n = 0; for (let i = 1; i <= 60; i++) { const [s, r, g] = race(i); for (const m of s.team) for (const k in m.base) { assert(m.base[k] <= m.cap[k]); m.base[k] = m.cap[k]; } const cap = Object.fromEntries(s.team.map(m => [m.id, { ...m.cap }])); ride(s, r, 'wise', g); C.finish(s, r, g); for (const m of s.team) { const up = Object.keys(m.cap).filter(k => m.cap[k] > cap[m.id][k]); assert(up.length <= 1); assert.equal(up[0] || null, m.broke); n += up.length; } } assert(n > 60, n);
});
test('卒業の日：引退まで残った3年生だけが来て、渡した後輩の力が伸びる', () => {
  const s = C.newGame('青木', 'climb'); s.left.push({ id: 'iguchi', why: '退部', t: 6 }); s.team = s.team.filter(m => m.id !== 'iguchi'); C.retire(s); assert.deepEqual(C.grads(s), ['ace']);
  const m = C.by(s, 'kijima'), b = { ...m.base }; C.give(s, 'ace', 'kijima'); assert(Object.keys(b).some(k => m.base[k] > b[k])); assert.equal(m.tr.join(), T.PEOPLE.kijima.tr.join());
});
test('同じ練習で仲が深まり、休むと疲れが抜ける', () => { const s = C.newGame('青木', 'climb'), b = C.bond(s, 'hayase', 'togawa'); C.by(s, 'ace').fatigue = 60; C.assign(s, { hayase: 'tech', togawa: 'tech', ace: 'rest' }, 'mid'); s.p = 3; s.day = { n: 3, k: 'read', d: '' }; C.run(s, gen(2)); assert(C.bond(s, 'hayase', 'togawa') > b); assert(C.by(s, 'ace').fatigue < 40); });
test('札：毎回1〜2人。良い札は消え、悪い札は2回続けて見逃すとけが・退部の話になる', () => {
  for (let i = 1; i <= 60; i++) year(i, 'rough', 'climb', s => { assert(s.cards.length <= 2); for (const c of s.cards) assert(C.by(s, c.id)); });
  for (let i = 1; i <= 200; i++) { const s = C.newGame('青木', 'climb'); C.open(s, gen(i)); assert(s.cards.length >= 1 && s.cards.length <= 2); const p = C.answer(s, C.auto(s)); if (s.cards.length < 2) assert(C.answers(s, s.cards[0], p)); }
  const s = C.newGame('青木', 'climb'), g = gen(5), work = Object.fromEntries(s.team.map(m => [m.id, 'read'])), t = (w = work) => { C.assign(s, w, 'low'); s.p = 1; s.day = { n: 1, k: 'read', d: '' }; return C.run(s, g); };
  s.cards = [{ id: 'togawa', type: 'hurt', n: 1 }, { id: 'ashida', type: 'ask', k: 'sprint', n: 1 }]; assert.equal(t().star?.type === 'hurt', false); assert.deepEqual(s.cards, [{ id: 'togawa', type: 'hurt', n: 2 }]);
  const v = t(); assert.equal(v.star.type, 'hurt'); assert.equal(v.star.id, 'togawa'); assert.equal(s.cards.length, 0); assert.equal(C.by(s, 'togawa').hurt, 2);
  s.cards = [{ id: 'kijima', type: 'mood', n: 2 }]; t({ ...work, kijima: 'tech' }); assert(C.low(s).id === 'kijima');
});
const K = C.K;
test('必殺：16個。1人に2つの候補があり、どちらになるかは練習で決まる。目覚め方も全員にある', () => {
  assert.equal(Object.keys(K.SPELL).length, 16); for (const k in K.SPELL) { const D = K.SPELL[k]; assert(D.n && D.y && D.t && D.w && D.say && D.do.every(a => C.AB[a]) && D.t.length < 25, k); } for (const k in K.MAY) assert(K.MAY[k].length === 2 && K.MAY[k].every(x => K.SPELL[x]) && K.WAKE[k], k); assert.equal(new Set(T.TEAM.flatMap(m => K.MAY[m.id])).size, 16);
  const s = C.newGame('青木', 'climb'), m = C.by(s, 'togawa'); m.did = { tech: 9 }; assert.equal(C.nextSpell(s, m), 'line'); m.did = { stam: 9, climb: 9 }; assert.equal(C.nextSpell(s, m), 'chase');
});
test('必殺：初めての大きな大会で必ず1人（三枝が走っていれば三枝）が目覚める。1つの大会に1人まで', () => {
  for (let i = 1; i <= 150; i++) for (const how of ['smart', 'rough']) { let hit = 0, n = 0; year(i, how, 'read', (s, r) => { const k = s.team.filter(m => m.style).length; if (r) { if (r.i === 0) n = k; assert(k <= n + 1); } if (s.t === 5 && !hit && s.results.some(x => x.id === 'pref')) { hit = 1; const w = s.team.filter(m => m.style); assert(w.length === 1 && (w[0].id === 'ace' || !s.results.find(x => x.id === 'pref').five?.includes('ace')), i + how); } }); assert(hit); }
});
test('必殺：1つの大会で合わせて3回、1人1回。16個とも、使うと説明どおりになる', () => {
  const at = (id, ab, f = () => {}) => { const [s, r] = calm(9, by(ab)), w = r.line.w1; go(s, r, 1); C.by(s, w).style = id; f(r, w); assert(Q.spells(r).some(x => x.who === w && x.id === id), id); const left = r.left; Q.cast(r, w); assert(r.left === left - 1 && !Q.spells(r).some(x => x.who === w) && r.feed.at(-1).k === 'spell'); return [s, r, w, r.men[w]]; }, back = (r, w) => { r.men[w].x = -20; }, mate = r => { r.men[r.line.w2].x = -20; }, away = (r, x) => { r.sch.東岬.x = x; r.sch.東岬.act = 'go'; };
  assert.equal(Q.MAX, 3); let [s, r, w, m] = at('summit', 'climb'); assert(m.x > 1 && r.sch.東岬.legs < 100); const F = r => r.A(r.line.ace, 'flat', 'wait');
  [s, r, w, m] = at('cry', 'flat', mate); assert(r.on.cry.n === 7); [s, r, w, m] = at('wall', 'climb'); { const l = { ...r.men[r.line.w2] }.legs; go(s, r, 1); assert(r.men[r.line.w2].legs === l && m.legs < l); }
  [s, r, w, m] = at('calm', 'flat', r => { r.sch.港南.act = 'pull'; r.sch.港南.for = 40; }); { const l = r.sch.港南.legs, o = r.sch.北稜.legs; Q.order(r, [w], 'pull'); assert.equal(m.order, 'rest'); go(s, r, 1); assert(l - r.sch.港南.legs > (o - r.sch.北稜.legs) * 2); }
  [s, r, w, m] = at('gale', 'flat', back); assert(m.x > 9 && m.weak === r.i + 1); [s, r, w, m] = at('line', 'tech', (r, w) => { back(r, w); away(r, 15); }); assert(m.x >= 15); [s, r, w, m] = at('chase', 'flat', r => away(r, 40)); assert(r.sch.東岬.x === 0 && m.legs <= 10);
  [s, r, w, m] = at('shield', 'flat', mate); assert(r.men[r.line.w2].x === 0 && m.x < 0); [s, r, w, m] = at('engine', 'flat'); Q.order(r, [w], 'rest'); go(s, r, 1); assert.equal(m.order, 'pull'); [s, r, w, m] = at('sight', 'flat'); assert(Q.reader(r).lv === 3 && m.blind); [s, r, w, m] = at('baton', 'flat', r => { r.sch.東岬.next = 'go'; r.sch.東岬.wait = 9; }); assert(!r.sch.東岬.next && r.marked);
  [s, r, w, m] = at('phoenix', 'flat', back); assert.equal(m.x, 0); [s, r, w, m] = at('late', 'flat', (r, w) => { r.men[w].legs = 5; }); { const i = r.i; while (r.i === i) C.tick(s, r); assert.equal(m.legs, 0); } [s, r, w, m] = at('cruise', 'flat'); { const i = r.i; while (r.i < i + 2) { C.tick(s, r); if (r.i < i + 2) assert(m.x >= 8); } assert.equal(m.x, 0); } { let ok = 0; for (let i = 0; i < 20; i++) { const [, r, , m] = at('mirage', 'flat', r => { for (let j = 0; j < i * 7; j++) r.g(); }), a = Object.values(r.sch).filter(q => q.legs < 75).length; ok += a > 1; assert(a > 1 || m.legs < 60); } assert(ok > 8 && ok < 20, '見破られる時もある ' + ok); }
  { const [s, r] = calm(9, by('flat')), w = r.line.w1; C.by(s, w).style = 'bolt'; Q.order(r, [w], 'rest'); go(s, r, 35); r.men[w].x = 0; r.men[w].out = 0; r.men[w].legs = 60; assert(Q.bolts(r).includes(w)); Q.decide(r, { who: w, kick: 'bolt' }); go(s, r, 5); assert(r.over && r.used[w]); }
});
test('大会で走ると、練習1回より大きく伸びる。控えは、次の練習がよく伸びる', () => {
  let n = 0, t = 0; for (let i = 1; i <= 60; i++) { const [s, r, g] = race(i, 'pref', 1), b = Object.fromEntries(s.team.map(m => [m.id, C.overall(m) * 7])); ride(s, r, 'wise', g); const o = C.finish(s, r, g), rode = o.line, out = s.team.find(m => !rode.includes(m.id)); for (const id of rode) n += C.overall(C.by(s, id)) * 7 - b[id]; assert(out.eager);
    const x = C.outlook(s, out, 'climb', 'mid').gain.climb; out.eager = 0; const y = C.outlook(s, out, 'climb', 'mid').gain; assert(x > y.climb * 1.3); t += Object.values(y).reduce((a, v) => a + v, 0); } assert(n / 300 > t / 60 * 1.5, n / 300 + ' ' + t / 60);
});
test('特訓：1年に3〜4回、3人が別々のコツに挑む。できればコツ2つ、失敗でも1つ。3つで特性になる', () => {
  for (let i = 1; i <= 40; i++) { const n = days(i, s => C.play(s, 0)).road.flat().filter(d => d === 'drill').length; assert(n >= 3 && n <= 4, n); }
  const s = C.newGame('青木', 'read'); for (const m of s.team) m.tr = []; const l = C.drills(s, gen(2)); assert.equal(l.length, 3); assert.equal(new Set(l.map(o => o.k)).size, 3); assert.equal(new Set(l.map(o => o.id)).size, 3); const o = l[0], m = C.by(s, o.id), b = C.overall(m);
  assert(!C.drill(s, { ...o, p: 0 }, () => .5).ok && m.kn[o.k] === 1 && C.overall(m) > b && !m.hurt); const d = C.drill(s, { ...o, p: 1 }, () => .5); assert(d.ok && d.tip.done && C.has(m, o.k) && !m.kn[o.k]);
  const G = C.goldOf, k = Object.keys(K.GOLD).find(k => K.GOLD[k].way === 'stack'), u = K.GOLD[k].of; m.tr = [u]; C.tip(s, m.id, u, 2); assert(!G(m)); C.tip(s, m.id, u, 1); assert(G(m) === k && !m.tr.includes(u) && C.owns(m, u)); assert.equal(C.tip(s, m.id, u, 1), null);
});
test('赤い特性：1人1つ・ペアの青を持つ人には付かない。特訓で必ず消え、3回結果を出すと青に変わる', () => {
  let red = 0, turned = 0; for (let i = 1; i <= 100; i++) { const s = year(i, 'rough', 'climb', s => s.team.forEach(m => { const r = m.tr.filter(k => K.RED[k]); assert(r.length <= 1 && m.tr.filter(k => K.GOLD[k]).length <= 1 && new Set(m.tr).size === m.tr.length); assert(!r.length || !C.owns(m, K.RED[r[0]].of), m.tr.join()); })); red += s.log.filter(e => e.x.includes('赤い特性')).length; } assert(red > 20, '赤 ' + red);
  const s = C.newGame('青木', 'read'), m = s.team[0]; m.tr = ['xover']; assert(C.drill(s, { id: m.id, cure: 'xover', p: 1 }, () => .5).ok && !m.tr.length); m.tr = [Object.keys(K.RED).find(k => K.RED[k].hide)]; m.fatigue = 50; assert(C.shown(m) < 40);
  for (let i = 1; i <= 70; i++) { const [s, r, g] = race(i); for (const m of s.team) { m.tr = ['xclimb']; m.over = 2; } ride(s, r, 'wise', g); const o = C.finish(s, r, g); if (o.turned) { turned++; assert(C.has(C.by(s, o.turned.id), 'climb') && !C.redOf(C.by(s, o.turned.id))); } } assert(turned > 10, '変わった ' + turned);
});
test('大会のひと言：前の大会と練習を思い出し、8人ぶんの言葉がそろっている', () => {
  const [s, r, g] = race(5, 'pref', 1); ride(s, r, 'wise', g); C.finish(s, r, g); const off = s.team.find(m => !Object.values(r.line).includes(m.id)); assert.deepEqual(C.recall(r, off, 'climb'), ['bench']);
  const m = C.by(s, r.line.ace); m.sat = 0; m.fell = 1; assert.deepEqual(C.recall(r, m, 'climb'), ['gone']); m.fell = 0; m.tr = ['climb']; assert.equal(C.recall(r, m, 'climb')[0], 'knack'); m.tr = []; m.did = { climb: 12 }; assert.equal(C.recall(r, m, 'climb')[0], 'did'); m.did = {}; assert.equal(C.recall(r, m, 'climb'), null);
  for (const p of T.TEAM) { const l = T.RIDE[p.id]; assert.equal(Object.keys(l).length, 8); for (const k in l) assert(/^「.+」$/.test(l[k]) && l[k].includes('{k}') === (k === 'knack' || k === 'did'), p.id + k); }
});
test('文章：人の名前と印が合っている', () => {
  const ids = new Set(Object.keys(T.PEOPLE)), team = new Set(T.TEAM.map(m => m.id)), seen = new Set(), okId = (e, id) => assert(id === '*' || team.has(id), e.id + ' ' + id);
  for (const e of [...T.MAIN, ...T.SMALL, { ...T.QUIT, id: 'quit', who: 'ace' }]) {
    assert(!seen.has(e.id) && ids.has(e.who), e.id); seen.add(e.id);
    for (const o of e.opts) {
      if (o.hard) assert(o.ng, e.id); if (o.only) okId(e, o.only);
      for (const v of [o, o.ng].filter(Boolean)) {
        assert(v.r, e.id); const fx = v.fx || {}; for (const k of ['t', 'm', 'f', 'x', 'hurt']) for (const id in fx[k] || {}) okId(e, id);
        for (const p in fx.b || {}) p.split('-').forEach(id => okId(e, id)); for (const d of Object.values(fx.x || {})) for (const k in d) assert(C.AB[k], k);
      }
    }
  }
  for (const m of T.TEAM) {
    const k = T.TALK[m.id], done = k.steps[2].opts.map(o => o.get).sort(); assert(k.steps.length === 3 && k.photo, m.id); assert.deepEqual(done, ['heart', 'skill']); assert(K.BLUE[k.get.skill] && K.BLUE[k.get.heart] && k.get.skill !== k.get.heart, m.id); assert(m.grade > 2 ? T.GRAD[m.id] : T.GIVEN[m.id], m.id);
    k.steps.forEach((e, i) => { assert(e.lines.length && e.opts.length === 2, m.id); for (const o of e.opts) { assert(o.t && o.r && (i === 2 || !o.get), m.id); for (const f of ['t', 'm', 'x']) for (const id in o.fx[f] || {}) assert.equal(id, m.id); for (const d of Object.values(o.fx.x || {})) for (const b in d) assert(C.AB[b], b); } });
  }
  for (const b of R.BEATS) assert(C.AB[b.ab] && b.say.length === 1, b.ti); for (const env of ['clear', 'rain']) for (const at of [0, 1, 2, 3]) assert(R.BEATS.filter(b => b.at.includes(at) && (!b.env || b.env === env)).length >= (at < 1 ? 2 : 1), at);
  for (const id in R.RACES) for (const [n] of R.RACES[id].foes) assert(R.COLOR[n], n);
  for (const m of T.TEAM) { const c = T.CARD[m.id]; for (const k of ['ask', 'drill', 'hurt', 'mood', 'pair']) assert(c[k] && c[k].length <= 16, m.id + ' ' + k); for (const k of ['drill', 'ok', 'care', 'hurt', 'up', 'pair', 'back']) assert(c.done[k], m.id + ' ' + k); }
  for (const m of T.TEAM) { const p = T.PEOPLE[m.id]; assert(K.SAY[m.id].length === 2); assert(p.gift.every(k => C.AB[k]) && p.likes.every(k => C.MENU[k]) && p.solo.length === 2, m.id); }
});
test('止まった日の話：40話あり、だれと何が動くかが正しく、選んだことが後で返る', () => {
  const ids = new Set(T.TEAM.map(m => m.id)), say = /^(?:@(?:smile|sad|fire) ?)?[~!]?[^@~!]/, all = [...T.STOPS, ...Object.entries(T.ECHO).flatMap(([who, v]) => v.flat().map(e => ({ ...e, who })))];
  assert.equal(T.STOPS.length, 40); assert.equal(new Set(T.STOPS.map(e => e.id)).size, 40); for (const k in C.DAY) if (!['drill', 'spark', 'dare', 'crash', 'fight', 'flu'].includes(k)) /* spark から後ろは、話のかわりに運命 fate() が起きる */ assert(T.STOPS.filter(e => e.d === k).length >= 4, k);
  for (const e of all) {
    const need = [e.need || []].flat(); assert(ids.has(e.who) && need.every(k => ids.has(k)), e.id); if (e.d !== undefined) assert(need.includes(e.who), e.id);
    for (const t of [...e.lines, ...(e.opts || []).map(o => o.r)]) assert(say.test(t) && t.length < 56, t);
    for (const o of e.opts || [e]) { const x = o.fx || {}; for (const k of ['t', 'm', 'f', 'x']) for (const id in x[k] || {}) assert(need.includes(id) || k === 'x', e.id + id); for (const p in x.b || {}) for (const id of p.split('-')) assert(need.includes(id), e.id + p); for (const id in x.x || {}) for (const k in x.x[id]) assert(k in C.AB, e.id + k); }
  }
  for (const id in T.TALK) for (const n of [0, 1]) assert.equal(T.ECHO[id][n].length, T.TALK[id].steps[n].opts.length, id + n);
  const s = C.newGame('青木', 'climb', gen(5)), g = gen(9); s.day = { d: 'none' }; s.p = 1; for (const m of s.team) { m.trust = 20; s.talk[m.id] = 1; } s.talk.hayase = 0; C.talk(s, 'hayase', T.TALK.hayase.steps[0].opts[1]); assert.equal(C.stopOf(s, g), null); s.t = 2;
  const e = C.stopOf(s, g); assert.equal(e.id, 'e-hayase0'); assert.deepEqual(e.lines, T.ECHO.hayase[0][1].lines); C.settle(s, e, e); assert.equal(C.stopOf(s, g), null);
});
/* ---------- 2年目から ---------- */
test('年度の変わり目：人数・学年・重なり・残すものと消すもの', () => {
  for (let i = 1; i <= 12; i++) years(i, i % 2 ? 'smart' : 'rough', 9, s => {
    if (s.t || s.y < 2) return; const f = s.team.map(m => s.folk[m.id]).filter(Boolean); let uniq = l => assert.equal(new Set(l).size, l.length, l.join());
    assert(s.team.length >= 6 && s.team.length <= 15, s.team.length); { const n = s.team.filter(m => m.grade === 1).length; assert(n >= 3 && n <= 5, n); } const uq = uniq; uniq = l => l.length > 9 || s.y > 2 ? assert(Math.max(...l.map(x => l.filter(y => y === x).length)) <= 2, l.join()) : uq(l); assert(s.team.every(m => m.grade < 4 && T.PEOPLE[m.id] && T.TALK[m.id])); assert(C.by(s, s.capt)); { const all = Object.values(s.folk).map(x => x.face); if (all.length <= T.FACES.length - 5) uq(all); uq(s.team.flatMap(m => s.folk[m.id]?.face || [])); } /* 残り5つ（12月の候補の数）になるまで重ならない。部の中では、いつも重ならない */ uniq(f.map(x => x.nat)); uq(s.team.map(m => T.PEOPLE[m.id].call)); assert.equal(s.results.length, 0); assert(s.tool);
  });
});
test('新入生集め：12月に1年1度。呼べる人数を守り、同じ走りの先輩と行くと来やすく、すごい子ほど来にくい', () => {
  const s = C.newGame('青木', 'climb', gen(3)); C.scouts(s, gen(4)); assert.equal(s.cand.length, 5); assert(C.calls(s) >= 2 && C.calls(s) <= 3); for (const k in T.TYPE) { const l = T.TYPE[k].see; assert(l.length === 3 && l.every(g => g.length === 3) && new Set(l.flat()).size === 9, k); }
  const c = { ...s.cand[0], type: s.team[0].aim, q: 0 }, o = s.team.find(m => m.aim !== s.team[0].aim); assert(C.comes(s, c, s.team[0]) > C.comes(s, c, { ...s.team[0], aim: o.aim })); assert(C.comes(s, { ...c, q: 2 }, s.team[0]) < C.comes(s, c, s.team[0])); C.invite(s, [[0, s.team[0].id]], gen(5)); assert.equal(s.sent, s.y); assert.equal(s.asked.length, 1);
});
test('章：目標に届くと進み、届かなければ同じ目標のまま。部員は終わりにならない', () => {
  const s = C.newGame('青木', 'climb', gen(3)); s.results = [{ id: 'pref', rank: 9, t: 5 }, { id: 'spring', rank: 8, t: 22 }]; assert.equal(C.close(s).ok, false); assert.equal(s.ch, 0); s.f.keep = 1; assert.equal(C.close(s).ok, true); assert.equal(s.ch, 1);
});
test('新入生の言葉：性格9つ×走り5つの全部がそろい、名前の印が残らない', () => {
  assert.equal(Object.keys(T.NATURE).length, 9); let n = 0;
  for (const nat in T.NATURE) for (const type in T.TYPE) T.TYPE[type].tr.forEach((_, tr) => { const id = 'q' + n++; T.enroll({ [id]: { call: '泉', name: '泉 蒼', nat, type, tr, face: 'n1' } }, K.SAY); const all = [T.PEOPLE, T.CARD, T.RIDE, T.HUM, T.GIVEN, T.GRAD, K.SAY, T.TALK].map(x => { assert(x[id], nat); const v = JSON.stringify(x[id]); delete x[id]; return v; }).join(''); assert(!all.includes('{P}') && !all.includes('undefined')); assert.equal((all.match(/"(ask|drill|hurt|mood|pair|ok|care|up|back|save|keep|go|knack|gone|bench|did|one)":/g) || []).length >= 20, true); });
  for (const m of C.newGame('青木', 'climb').team) for (const k of m.grade > 2 ? ['GRAD'] : ['GRAD', 'GIVEN']) assert(T[k][m.id], k + m.id); for (const m of C.newGame('青木', 'climb').team) assert(T.PEOPLE[m.id].visit, m.id);
});
test('何年も続けた成績：2年目は目標に半分ほど届き、日本一は3年目より前に取りにくい。でたらめは県の壁を越えない', () => {
  const N = 100, Y = Array.from({ length: N }, (_, i) => years(i + 1, 'smart', 4)[0]), r = (y, f) => Y.filter(l => f(l[y])).length / N, Z = Array.from({ length: 20 }, (_, i) => years(i + 1, 'rough', 4)[0]);
  assert(r(1, x => x.ok) > .4 && r(1, x => x.ok) < .85, r(1, x => x.ok)); assert(r(1, x => x.top) < .45, r(1, x => x.top)); assert(r(3, x => x.keep) > .75, r(3, x => x.keep)); assert(Z.filter(l => l[3].keep).length < 11);
});

test('毎年かわる大会：コースと相手のエース', () => {
  const key = (id, y, t) => R.aceOf(id, y, t).id; assert.equal(key('pref', 1, 5), 'kiryu'); assert.equal(key('spring', 1, 22), key('pref', 2, 5)); assert.notEqual(key('rookie', 2, 13), 'kiryu'); assert.equal(R.aceOf('pref', 2, 5).grade, 3); assert.equal(R.aceOf('pref', 6, 5).key, 'kai');
  const ids = new Map(); for (let y = 1; y <= 30; y++) for (const [id, t] of [['pref', 5], ['nat', 8], ['rookie', 13], ['spring', 22]]) { const F = R.aceOf(id, y, t); assert(F.grade <= (t > 9 ? 2 : 3) && R.SCHOOL[F.school] && R.HUE[F.school] && F.win.length === 2 && F.lose.length === 2 && F.bye.length === 2, F.id); if (id === 'rookie') ids.set(F.id, (ids.get(F.id) || 0) + 1); } for (const n of [...ids.values()].slice(1, -1)) assert.equal(n, 2);
  const s = C.newGame('青木', 'climb', gen(3)), g = gen(8); assert.equal(C.course(s, 'pref').foe.key, 'kiryu'); assert.equal(C.course(s, 'pref').fit, R.RACES.pref.fit);
  for (let i = 0; i < 300; i++) { const old = s.ways; C.scouts(s, g); s.ways = s.plan; const l = Object.values(s.ways); for (const id in s.ways) { assert.notEqual(s.ways[id], old[id]); const D = C.course(s, id), pre = C.survey(s, id, g); assert(D.at && D.text && R.FINAL[D.end]); assert.equal(pre.beats[5].end, D.end); assert.equal(pre.power.reduce((a, f) => f.p > a.p ? f : a).name, D.foe.school); } for (const w of l) assert(l.filter(x => x === w).length < 3); }
  s.ways.pref = 'sprint'; const r = C.start(s, 'pref', C.lineup(s, 'pref'), g); ride(s, r, 'wise', g); const o = C.finish(s, r, g), v = s.vs.kiryu; assert.equal(r.segs.at(-1).ab, 'sprint'); assert.equal(v.w + v.l, 1); assert.equal(o.won, v.w === 1);
});

test('大会のあとのひと言は全員3つ、合宿の様子は2つずつある', () => {
  for (const x of [...Object.values(T.PEOPLE).filter(x => x.gift), ...Object.values(T.NATURE)]) for (const k of ['win', 'lose']) assert.equal(new Set(x[k]).size, 3);
  for (const c of Object.values(T.CAMP)) for (const k of [...Object.keys(C.AB), 'rest']) assert.equal(new Set(c[k]).size, 2, k);
  assert.equal(T.BENCH.length, 3);
});

test('毎年また起きる小さな話は、だれがいる年でも全員に効き、毎年どれかが出る', () => {
  const l = T.SMALL.filter(e => !e.need); for (const e of l) for (const o of e.opts) for (const k of ['t', 'm', 'f', 'x', 'b']) assert(!o.fx[k], e.id);
  for (let y = 1; y < 9; y++) assert.equal(l.filter(e => e.if({ y, t: 10, team: Array(9).fill({ fatigue: 60, hurt: 1 }), results: [{ good: 1 }] })).length, 4, y);
  const s = C.newGame('青木', 'climb', () => .5); s.t = 10; for (const x of s.team) x.fatigue = 60; C.settle(s, T.SMALL.find(e => e.id === 'tired2'), T.SMALL.find(e => e.id === 'tired2').opts[0]); assert(s.team.every(x => x.fatigue === 46));
});

test('アシスト：守る人がいるほどエースの脚が残り、1人あたりは交代するほど軽い', () => {
  for (const ab of ['flat', 'climb']) { const left = [], each = []; for (let c = 0; c < 4; c++) { let e = 0, h = 0; for (let i = 1; i <= 30; i++) { const [s, r] = calm(i, by(ab)), l = Object.keys(r.men).filter(k => k !== r.ace).slice(0, c); Q.order(r, Object.keys(r.men), 'rest'); Q.order(r, l, 'guard'); go(s, r, 3); assert(Q.guards(r).length <= c); e += r.men[r.ace].legs; } for (let i = 1; i <= 30; i++) { const [, r] = calm(i, by(ab)), l = Object.keys(r.men).slice(0, c + 1); Q.order(r, l, 'pull'); h += Q.cost(r, l[0]); } left.push(e / 30); each.push(h / 30); }
    assert(left[1] > left[0] + 1 && left[2] > left[1] && left[3] > left[2], ab + ' ' + left); assert(each[1] >= each[2] && each[0] > each[2] && each[2] > each[3], ab + ' ' + each); }
});
test('隊列：うちが2人以上で集団にいる間は、登りでも、脚が残っていれば遅れない。限界をこえると脚が早く減る', () => {
  for (let i = 1; i <= 60; i++) { const [s, r] = calm(i, by('climb')); let was = Q.inn(r); while (r.km < 30) { C.tick(s, r); if (was.filter(k => r.men[k].legs).length > 1) for (const k of was) assert(r.men[k].x >= 0 || !r.men[k].legs, i + k); was = Q.inn(r); } }
  const [s, r] = calm(1, by('climb')), k = r.line.w1; go(s, r, 1); r.pace = 1; const a = Q.cost(r, k, 'rest'); r.pace = 6; assert(Q.limit(r, k) < Q.speed(r) && Q.cost(r, k, 'rest') > a);
});
test('追う：遅れた人は、追うと、休むより早く集団に近づく。代わりに脚を使う', () => {
  const end = o => { const [s, r] = calm(1, b => b.ab === 'flat'), k = r.line.w1; go(s, r, 1); Object.assign(r.men[k], { x: -12, legs: 80 }); Q.order(r, [k], o); go(s, r, 2); return r.men[k]; }, a = end('pull'), b = end('rest'); assert(a.x > b.x + 4 && a.legs < b.legs, a.x + ' ' + b.x);
});
test('札の数字：選ぶ前に見せた伸び・成功の見込みのまま、使った時も決まる', () => {
  let n = 0, p = 0, hit = 0; for (let i = 1; i <= 150; i++) { const g = gen(i), s = C.newGame('青木', 'climb', g); while (s.t < 4) { if (!s.set) { C.open(s, g); C.assign(s, C.auto(s, 'mid'), 'mid'); } C.deal(s, g); const k = Math.floor(g() * s.hand.length), z = C.peek(s, s.hand[k]); C.play(s, k); for (const x of ['up', 'big', 'p', 'late']) assert.equal(s.day[x], z[x]); C.run(s, g); const f = C.fate(s, g); if (f?.d === 'dare') { n++; p += z.p; hit += f.ok; } if (C.due(s)) C.next(s); } }
  assert(n > 60 && Math.abs(hit - p) / n < .15, n + ' ' + p + ' ' + hit);
});
test('引く前の予告：限界と出た学校は、次の1歩で遅れる（自分で引き始めた時と、集団がゆるんだ時だけ別）', () => {
  let n = 0; for (let i = 1; i <= 60; i++) { const [s, r] = race(i); while (r.km < 34) { if (Q.zone(r).ab === 'climb') for (const x of Q.rivals(r).slice(0, 2)) r.sch[x].legs = Math.min(r.sch[x].legs, 45); const l = Q.inn(r).filter(k => k !== r.ace).slice(0, 2), d = l.length > 1 ? Q.ifDrop(r, Q.ifPull(r, l)) : []; if (d.length) { Q.order(r, l, 'pull'); C.tick(s, r); if (l.every(k => r.men[k].order === 'pull')) for (const x of d) { n++; assert(r.sch[x].x < 0 || ['pull', 'chase', 'go'].includes(r.sch[x].act) || Q.limitN(r, x) >= Q.speed(r), i + x); } break; } C.tick(s, r); } } assert(n > 5, n);
});
test('相手の速さと限界：登りで遅れた学校は、画面の限界が集団の速さを下回っていた。前との差が広がる間は、集団より速い', () => {
  let n = 0; for (let i = 1; i <= 60; i++) { const [s, r] = race(i); while (r.km < 34) {
    const was = Q.rivals(r).map(k => [k, r.sch[k].x]), z = r.i; C.tick(s, r); if (r.i !== z) continue; for (const [k, x] of was) { const q = r.sch[k]; if (x === 0 && q.x === -1 && q.legs) { n++; assert(Q.limitN(r, k) < Q.speed(r) + .05, i + k); } if (x > 0 && q.x > x) assert(Q.speed(r, k) > Q.speed(r)); }
  } } assert(n > 5, n);
});
test('引く人は、自分たちが作った速さでは遅れない。遅れるのは、脚が尽きた時と、ほかの学校が引いている時だけ', () => {
  let n = 0; for (let i = 1; i <= 150; i++) { const [s, r, g] = race(i); let was = []; ride(s, r, 'pull', g, (s, r) => {
    for (const k of was) if (r.men[k].order === 'pull' && r.men[k].legs > 0 && r.men[k].x === -1) { n++; assert(Q.rivals(r).some(x => ['pull', 'chase'].includes(r.sch[x].act)), k + ' ' + r.km); }
    was = Object.keys(r.men).filter(k => r.men[k].order === 'pull' && r.men[k].x === 0);
  }); } assert(n > 5, n);
});
test('指示と逆のことが起きない：仲間が前へ出たら引くのをやめ、エースも置いていかない。効き目の無い指示は出せない', () => {
  const [s, r] = calm(1, b => b.ab === 'flat'), l = Object.keys(r.men).filter(k => k !== r.ace); go(s, r, 2); Q.order(r, l.slice(0, 2), 'pull'); Q.order(r, [l[2]], 'go'); go(s, r, .5);
  assert(r.men[l[2]].x > 0 && l.slice(0, 2).every(k => r.men[k].order !== 'pull')); assert(r.feed.some(e => /逃がすために/.test(e.t))); Q.order(r, [l[0]], 'pull'); go(s, r, .5); assert.equal(r.men[l[0]].order, 'pull'); // もう一度出せば、引く
  const [s2, r2] = calm(2, b => b.ab === 'flat'); go(s2, r2, 2); Q.order(r2, l.slice(0, 2), 'pull'); r2.men[r2.ace].x = -8; go(s2, r2, .5); assert(l.slice(0, 2).every(k => r2.men[k].order !== 'pull'));
  r2.men[l[3]].x = -9; r2.men[l[3]].order = 'rest'; Q.order(r2, [l[3]], 'go'); assert.equal(r2.men[l[3]].order, 'rest'); assert(Q.cant(r2, l[3], 'go') && Q.cant(r2, r2.ace, 'guard')); r2.men[r2.ace].x = 9; assert(Q.cant(r2, l[0], 'guard')); assert.equal(Q.cant(r2, l[0], 'pull'), '');
});
test('上限に届いた力は、おまかせも「大会まで続ける」も選ばない。続けすぎにもしない', () => {
  const s = C.newGame('青木', 'read'), m = s.team[1], l = C.AIM[m.aim].plan, k = C.auto(s, 'mid')[m.id]; assert(!C.full(m, k)); m.base[k] = m.cap[k]; assert(C.full(m, k)); const k2 = C.auto(s, 'mid')[m.id]; assert(k2 !== k && l.includes(k2));
  m.menu = k; assert.notEqual(C.same(s)[m.id], k); for (const x of l) m.base[x] = m.cap[x]; const k3 = C.auto(s, 'mid')[m.id]; assert(k3 !== 'rest' && !C.full(m, k3));
  const o = s.team[2]; o.menu = o.last = C.AIM[o.aim].plan.find(x => x !== C.auto(s, s.power)[o.id]); s.set = 0; o.row = 1; assert.equal(C.same(s)[o.id], o.menu); o.row = 2; assert.notEqual(C.same(s)[o.id], o.menu);
});
test('相手の守り：引くほど1人ずつ減って、いなくなると知らせる', () => {
  const f = how => { let men = 0, bare = 0; for (let i = 1; i <= 60; i++) { const [s, r, g] = race(i), q = Object.values(r.sch); assert(q.every(x => x.men === 3)); const log = ride(s, r, how, g); for (const e of log) if (/守る人がいない/.test(e.t)) { bare++; assert.equal(r.sch[e.who].men, 0); } men += q.reduce((a, x) => a + x.men, 0) / q.length; } return [men / 60, bare / 60]; }, v = f('wise'); assert(v[0] < 2.9 && v[1] > .1, v.join()); const men = how => { let n = 0; for (let i = 1; i <= 30; i++) { const [s, r] = calm(i, by('flat')), l = Object.keys(r.men).filter(k => k !== r.ace).slice(0, 4); Q.order(r, Object.keys(r.men), 'rest'); Q.order(r, l, how); go(s, r, 25); n += Object.values(r.sch).reduce((a, q) => a + q.men, 0); } return n / 30; }, a = men('rest'), b = men('pull'); assert(b < a - 1, a + ' ' + b);
});
test('森下のひと言とおすすめ：文に抜けが無く、いつも選べる人を指す。起きた事の文に抜けが無い', () => {
  const kinds = new Set(); for (let i = 1; i <= 120; i++) { const heard = {}, [s, r, g] = race(i, ['pref', 'rookie', 'spring', 'rec'][i % 4]), log = ride(s, r, i % 2 ? 'wise' : 'rough', g, (s, r) => { const h = Q.hint(r), a = Q.advise(r); assert(/^(「.+」)?$/.test(h) && !/undefined|NaN|null/.test(h), h); if (h) { const k = r.i + h, p = heard[k]; assert(p === undefined || r.km - p >= 4, h); heard[k] = r.km; kinds.add(h); } if (/1人で前に/.test(h)) assert.equal(Object.values(r.men).filter(m => !m.out && m.x > 0).length, 1); assert(r.men[a.who] && Q.KICK[a.kick]); if (/遅れています/.test(h)) assert(r.men[r.ace].x < 0); if (/横風/.test(h)) assert(Q.zone(r).wind); }); for (const e of log) assert(!/undefined|NaN|null/.test(e.t), e.t); } assert(kinds.size > 30);
});
test('布陣：選んだエースのまま、残りは役目に合う人が入る。要る力の重さは1になる', () => {
  const s = C.newGame('青木', 'climb'); for (const m of s.team) { const l = C.lineup(s, 'pref', m.id), v = Object.values(l); assert.equal(l.ace, m.id); assert.equal(new Set(v).size, 8); } for (const k in C.SLOT) assert(Math.abs(Object.values(C.needs(s, 'pref', k)).reduce((a, x) => a + x, 0) - 1) < .001); assert(C.GEAR[C.bestGear(s, 'pref', C.survey(s, 'pref', gen(1)))]);
});
/* 力のついた春の大会での、平均の順位 */
const MARCH = []; /* 1年を本当に育てた、3月の部 */ const spring = (how, plan = '', n = 160) => { let sum = 0; for (let i = 1; i <= n; i++) { if (!MARCH[i]) year(i, 'smart', 'climb', s => { if (s.t === 22 && !s.race) MARCH[i] ??= JSON.stringify(s); }); const g = gen(i), s = C.load(JSON.parse(MARCH[i])); const r = C.start(s, 'spring', C.lineup(s, 'spring'), g, undefined, 'light', plan); ride(s, r, how, g); sum += r.out.rank; } return sum / n; };
test('まかせきり：3つの作戦とも、でたらめより上で、考える人より下', () => { const w = spring('wise'), b = spring('rough'); for (const p of ['', ...Object.keys(Q.PLAN)]) { const v = spring('tip', p); if (process.env.SEE) console.log(p, w, v, b); assert(v > w + .3 && v < b - .3, [p, w, v, b].join(' ')); } });
test('連携：形になった時に決まる。6種類とも起きて、書いてあるとおりに効く', () => {
  const n = {}; for (let i = 1; i <= 200; i++) { const [s, r, g] = race(i, ['pref', 'rookie', 'spring'][i % 3]); ride(s, r, i % 2 ? 'wise' : 'rough', g); for (const k in r.plays) n[k] = (n[k] || 0) + 1; } for (const k of ['launch', 'sly', 'join', 'bait', 'duo', 'fan']) assert(n[k] > (k === 'launch' ? 0 : 8), k + JSON.stringify(n));
  const pull = (r, m) => Object.keys(r.men).filter(k => k !== r.ace && k !== m).slice(0, 3); let a = 0, b = 0; for (let i = 1; i <= 30; i++) for (const lit of [1, 0]) { const [s, r] = calm(i, by('climb')), k = r.line.w2; Q.order(r, Object.keys(r.men), 'rest'); if (lit) Q.order(r, pull(r, k), 'pull'); go(s, r, 1); if (r.men[k].x < 0) r.men[k].x = 0; Q.order(r, Object.keys(r.men), 'rest'); if (lit) Q.order(r, pull(r, k), 'pull'); Q.order(r, [k], 'go'); go(s, r, .25); assert.equal(!!r.plays.launch, !!lit); if (lit) a += r.men[k].x; else b += r.men[k].x; } assert(a > b + 15, '発射は、遠くへ出る ' + a + ' ' + b);
  { const [s, r] = calm(3, b => b.stare), k = r.line.brk || r.line.w1; Q.order(r, [k], 'go'); go(s, r, 1); assert(r.plays.sly && Object.values(r.sch).every(q => q.act !== 'chase')); } { let cut = 0; for (let i = 1; i <= 20; i++) { const [s, r] = calm(i, b => b.wind); Q.order(r, pull(r), 'pull'); go(s, r, 3); if (r.plays.fan) { cut++; assert(Object.values(r.sch).some(q => q.x < 0)); } } assert(cut > 10, '斜めの列 ' + cut); }
});
test('ゴール前：前で引く人が多いほど上に入る。3人まで。最後の引き役は多く渡せる', () => {
  const f = n => { let sum = 0; for (let i = 1; i <= 120; i++) { const [s, r] = race(i); s.f.woke = 1; r.woke = ['x']; while (r.i < r.beats.length) C.tick(s, r); for (const k in r.men) Object.assign(r.men[k], { x: 0, legs: 60, out: 0 }); const l = Object.keys(r.men).filter(k => k !== r.ace); Q.decide(r, { who: r.ace, kick: 'near' }); while (Q.left(r) > 1) C.tick(s, r); for (const k in r.men) Object.assign(r.men[k], { x: 0, legs: 40, out: 0, mine: true, order: l.slice(0, n).includes(k) ? 'pull' : 'rest' }); while (!r.over) C.tick(s, r); assert(r.train.length === Math.min(3, n) && r.train.every(k => r.work[k].gave === r.fin.who)); sum += r.out.rank; } return sum / 120; }, v = [0, 2, 4].map(f); assert(v[0] > v[1] + .3 && v[1] > v[2], v.join());
});
test('6校の狙いは、どれか1つだけが強すぎたり、いつも後ろだったりしない', () => {
  const o = {}, fin = C.finish; C.finish = (s, r, g) => { const x = fin(s, r, g); if (s.y > 1 && r.id !== 'nat') x.order.forEach((n, i) => { if (R.SCHOOL[n]) (o[R.SCHOOL[n]] ??= []).push(i + 1); }); return x; };
  try { for (let i = 1; i <= 25; i++) years(i, 'smart', 3); } finally { C.finish = fin; }
  if (process.env.SEE) console.log(Object.keys(o).map(k => k + ' ' + (o[k].reduce((x, y) => x + y, 0) / o[k].length).toFixed(1)).join(' '));
  for (const k in R.STYLE) { const a = o[k].reduce((x, y) => x + y, 0) / o[k].length; assert(a > 2.8 && a < 6, k + ' ' + a); }
});
test('パンクと水切れは本当に起きる。守る人がいれば助けられ、いなければ遅れるか脚が減る', () => {
  for (const k of ['wheel', 'water']) { let y = 0, n = 0; for (let i = 1; i <= 30; i++) for (const help of [1, 0]) { const [s, r] = calm(i, by('flat')), a = r.ace; r.beats = r.beats.map(() => ({ ...R.BEATS.find(b => b.hap === k), ab: 'flat' })); r.beats[1] = r.beats[2] = { ...r.beats[1], hap: '' }; Q.order(r, Object.keys(r.men), 'rest'); C.tick(s, r); assert.equal(r.men[a].x < 0, k === 'wheel'); if (help) Q.order(r, Object.keys(r.men).filter(x => x !== a).slice(0, 3), 'guard'); go(s, r, k === 'wheel' ? 1.5 : 3); const v = k === 'wheel' ? r.men[a].x : r.men[a].legs; if (help) y += v; else n += v; if (k === 'water') assert.equal(r.log.some(l => /水を届けた/.test(l[1])), !!help); } assert(y > n + 30, k + ' ' + y / 30 + ' ' + n / 30); }
});
test('つまり：後ろで休んでいる人だけが遭う。エースは、守る人が代わりになる', () => {
  let hit = 0; for (let i = 1; i <= 80; i++) { const [s, r] = calm(i, b => b.rough), f = r.line.w1; Q.order(r, Object.keys(r.men), 'pull'); Q.order(r, [r.ace], 'rest'); Q.order(r, [f], 'guard'); while (r.i < 1) { const n = r.feed.length; C.tick(s, r); for (const e of r.feed.slice(n)) if (/つまりに/.test(e.t)) { hit++; assert.equal(e.who, f); } } } assert(hit > 20, hit);
});
test('前で逃げていた人が先に着いたら、そのことが記録に残る', () => {
  let n = 0; for (let i = 1; i <= 100; i++) { const [s, r] = race(i), a = r.line.w1, b = r.line.w2; while (Q.left(r) > 1) C.tick(s, r); Object.assign(r.men[a], { x: 12, legs: 60, out: 0, order: 'go', mine: true }); Object.assign(r.men[b], { x: 0, out: 0, legs: 30 }); Q.decide(r, { who: b, kick: 'near' }); while (!r.over) C.tick(s, r); assert(r.work[b].duel); if (r.held) { n++; assert(r.held === b && r.work[r.hero].held && r.log.some(l => l[1].includes('先に来た'))); } else assert.equal(r.hero, b); } assert(n > 50, n);
});
test('大会の画面に出す特性の印は、その場面で効くものだけ', () => {
  const [s, r] = race(1), id = Object.values(r.line).find(Boolean), m = C.by(s, id); m.tr = ['climb', 'dash', 'voice'];
  assert.deepEqual(r.fx(id, 'climb', 'wait'), ['climb']); assert.deepEqual(r.fx(id, 'flat', 'send'), ['dash']); assert.deepEqual(r.fx(id, 'flat', 'wait'), []);
});
test('ゴールの時に見えている順番が、そのまま順位になる', () => {
  for (let i = 1; i <= 200; i++) { const [s, r, g] = race(i, ['pref', 'rookie', 'spring', 'rec'][i % 4]); ride(s, r, i % 3 ? 'wise' : 'rough', g); assert.equal(r.out.rank, Q.place(r)); }
});
test('3Dのゴール：始まりから終わりまで、結果と同じ順位で走る（抜かれて負けた・抜いて勝った、に見せない）', () => {
  const src = readFileSync(new URL('./race3d/main.js', import.meta.url), 'utf8'), a = src.indexOf('const K = (...a)'), script = new Function('COLOR', src.slice(a, src.indexOf('async function make(')) + '; return script;')({}), keys = (l, t) => { if (t <= l[0][0]) return l[0][1]; for (let i = 1; i < l.length; i++) if (t < l[i][0]) return l[i - 1][1] + (l[i][1] - l[i - 1][1]) * ease((t - l[i - 1][0]) / (l[i][0] - l[i - 1][0])); return l.at(-1)[1]; }, ease = x => { x = Math.min(1, Math.max(0, x)); return x * x * (3 - 2 * x); };
  for (let rank = 1; rank <= 12; rank++) for (const sprint of [true, false]) for (const mate of ['togawa', '']) for (const [gap, gapB] of [[.3, .3], [2, 6], [9, .5], [30, 30]]) { const D = script({ gap, gapB, type: 'self', field: 80, rank, from: rank, sprint, mate, mateName: 'b', meName: 'a', rivalName: 'c', aceName: '' }); for (let t = 0; t <= D.end; t += .05) { const x = keys(D.act[0][0], t), n = D.rank ? D.rank[0] : 1 + [D.act[1], ...Object.values(D.ext || {})].filter(o => keys(o[0], t) > x + .02).length; assert.equal(n, rank, rank + '位 ' + sprint + ' ' + t.toFixed(2) + '秒 ' + n); } assert(!D.rank || D.rank[1] === rank); const E = D.end, me = keys(D.act[0][0], E), near = Math.min(...[D.act[1], ...Object.values(D.ext || {})].map(o => keys(o[0], E) - me).filter(x => rank === 1 ? x < 0 : x > 0).map(Math.abs)); if (rank < 11) assert(gap < 2 ? near < 4 : near >= 16, rank + '位 ' + gap + '秒なのに ' + near + 'm'); if (rank === 3) assert(D.win !== 1); // 2着の人は両手を上げない
  }
});
