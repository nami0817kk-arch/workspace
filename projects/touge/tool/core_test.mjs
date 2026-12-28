// node --test tool/core_test.mjs　　BAL=1 で、遊び方ごとの成績が出る
import { test } from 'node:test'; import assert from 'node:assert'; import { createRequire } from 'node:module';
const req = createRequire(import.meta.url), C = req('../assets/game/core.js'), T = req('../assets/game/folk.js'), R = req('../assets/game/races.js');
const gen = n => { let x = n * 7919 + 1; for (let i = 0; i < 9; i++) x = x * 16807 % 2147483647; return () => ((x = x * 16807 % 2147483647) - 1) / 2147483646; };
/* 指示の選び方。wise=見込みの表を見て、差と脚の残りの両方で選ぶ（エースの脚は重く見る） read=得意な人に引かせ、相手がゆるめば攻め、速ければ守る。ほかは、いつも同じ走り方 */
const any = (a, g) => a[Math.floor(g() * a.length)], least = (l, f) => l.reduce((a, x) => f(x) < f(a) ? x : a);
/* 走っている間の「行け！」の腕前。hit=すきを突ける割合 */
let hit = .55; const tap = g => { const x = g(); return x < hit ? 'just' : hit < 0 ? 'none' : x < hit + (1 - hit) * .4 ? 'early' : x < hit + (1 - hit) * .7 ? 'late' : 'none'; };
function choose(s, r, how, g) {
  if (r.chain) return [r.chain, 'chain']; const l = C.alive(r), W = k => k === 'ace' ? .6 : .12, own = off === 'own' ? [] : C.pullers(s, r).filter(k => C.canOwn(s, r, k)).flatMap(k => { const t = C.targets(s, r, k); return t.length ? t.map(x => [k, 'own:' + x]) : [[k, 'own']]; }), all = [...l.flatMap(k => Object.keys(C.HOW).map(h => [k, h])), ...own], men = l.length > 1 ? l.filter(k => k !== 'ace') : l; if (how === 'rough') return any(all, g);
  if (how === 'wise') return least(all, ([k, h]) => { const p = C.look(s, r, k, h), x = C.hears(s, r, k, h); return Math.max(-15, C.gap(r) + p.d) - Object.entries(p.legs).reduce((a, [q, v]) => a + v * W(q), 0) + (1 - x) * 8; });
  const h = how === 'read' ? (r.sign < 0 ? 'go' : r.sign > 0 ? 'save' : 'keep') : how; return [least(men, k => C.look(s, r, k, h).d), h];
}
function ride(s, r, how, g, see = () => {}) {
  while (r.i < r.beats.length) { C.enter(r, g); see(s, r); if (r.voice && off !== 'voice' && (how === 'rough' ? g() < .2 : r.i === 4)) C.shout(r); if (C.pullers(s, r).length) { const [k, h] = choose(s, r, how, g); C.pull(s, r, k, h, g); C.strike(r, k, tap(g)); } else C.alone(r, g); }
  const l = [null, ...C.alive(r).filter(k => k !== 'ace')].flatMap(m => [[m, false], [m, true]]), [m, e] = how === 'rough' || !(r.legs.ace > 0) ? any(l, g) : least(l, ([m, e]) => C.lookEnd(s, r, m, e).d); C.shoot(s, r, m, e, g); if (r.end.id) C.strike(r, 'ace', tap(g));
}
/* 1年を通す。smart=考える人（おまかせ＋札に応える＋見込みの高い指示＋信頼の届く返事） lazy=軽い練習だけ rough=全部でたらめ */
function year(seed, how, spec = 'climb', see = () => {}, race = how === 'smart' ? 'wise' : 'rough', g = gen(seed), s = C.newGame('青木', spec, g)) {
  const any = a => a[Math.floor(g() * a.length)];
  const chat = () => { const q = how === 'rough' ? [...C.talkers(s), null] : C.talkers(s).sort((a, b) => (s.talk[b.id] || 0) - (s.talk[a.id] || 0)), w = how === 'rough' ? any(q) : q[0]; if (w) C.talk(s, w.id, any(T.TALK[w.id].steps[s.talk[w.id] || 0].opts)); }; // 話しかけた子を、続けて最後まで聞く
  while (s.t < 24) {
    if (!s.set) {
      for (const x of C.seniors(s)) { const l = C.careers(s, x, g); C.hire(s, x, how === 'smart' ? l[0] : any(l)); }
      if (s.t === C.SCOUT && s.sent !== s.y) { const l = C.scouts(s, g), n = C.calls(s), best = c => s.team.reduce((a, m) => C.comes(s, c, m) > C.comes(s, c, a) ? m : a), v = l.map((c, i) => [i, best(c), c]); if (how === 'smart') v.sort((a, b) => C.comes(s, b[2], b[1]) * (6 + b[2].q * 5) - C.comes(s, a[2], a[1]) * (6 + a[2].q * 5)); C.invite(s, off === 'scout' ? [] : v.slice(0, n).map(([i, m]) => [i, m.id]), g); }
      const f = C.funds(s); if (f) C.buy(s, how === 'smart' ? (off === 'tool' ? [] : C.sale(s).slice(0, f)) : [...C.sale(s)].sort(() => g() - .5).slice(0, f)); C.open(s, g); if (how === 'smart' && off !== 'duo') { const e = C.lineup(s, s.t < 10 ? 'pref' : 'rookie').ace, l = s.team.filter(m => m.id !== e && !m.hurt && C.bond(s, e, m.id) < 70); s.pair = e && l.length ? [e, l.reduce((a, m) => C.bond(s, e, m.id) > C.bond(s, e, a.id) ? m : a).id] : null; }
      const near = [0, 1].some(i => C.raceAt(s.t + i, s) && C.raceAt(s.t + i, s) !== 'last'), p = how === 'smart' ? (off === 'power' ? 'mid' : near ? 'low' : 'high') : how === 'lazy' ? 'low' : any(Object.keys(C.POWER));
      C.assign(s, how === 'rough' ? Object.fromEntries(s.team.map(m => [m.id, any(Object.keys(C.MENU))])) : how === 'smart' ? C.answer(s, C.auto(s, p)) : C.auto(s, p), p); see(s);
    }
    C.deal(s, g); C.play(s, how === 'smart' && off !== 'card' ? C.autoCard(s) : Math.floor(g() * s.hand.length) + (off === 'card' || g() < .5 ? 0 : 10)); C.run(s, g);
    if (s.day.who) assert(T.PEOPLE[s.day.who] && C.stopOf(s, g).lines.every(Boolean)); if (s.day.d === 'drill' || s.day.pro) { const l = C.drills(s, g, s.day.pro), o = how === 'smart' ? l.reduce((a, x) => x.p > a.p ? x : a, l[0]) : any(l); if (o) { const v = C.drill(s, o, g); if (v.full && how === 'smart') C.learn(s, o.id, o.k, C.by(s, o.id).knacks[0]); } }
    else { const e = C.stopOf(s, g); if (e) C.settle(s, e, e.opts ? any(e.opts) : e); }
    const c = C.worry(s, g); if (c) { if (how === 'rough' && g() < .5) C.tend(s, c.id, false); else C.sitOut(s, c.id); } see(s); if (!C.due(s)) continue;
    const id = C.raceAt(s.t, s);
    if (C.campAt(s) && off !== 'camp') { const p = []; while (p.length < 3) { const l = C.campHand(s, p, g), tired = s.team.reduce((a, m) => a + m.fatigue, 0) / s.team.length > 62, c = how === 'smart' ? l[tired ? 3 : 0] : any(l); C.campDay(s, c); p.push(c.k); } C.campOver(s, p); }
    if (!id) { const e = C.eventOf(s, g); if (e) { const w = o => o.hard ? (C.sure(s, e, o) ? 9 : -9) : 0, l = C.choices(s, e); C.settle(s, e, how === 'smart' ? l.reduce((a, o) => w(o) > w(a) ? o : a) : any(l)); } }
    else {
      const ids = C.riders(s, id).map(m => m.id).sort(() => g() - .5), line = how === 'rough' ? Object.fromEntries(Object.keys(C.SLOT).map((k, i) => [k, ids[i] || null])) : C.lineup(s, id), pre = C.survey(s, id, g), seen = pre.beats.filter((b, i) => pre.known[i]), hit = k => seen.filter(b => C.GEAR[k].ab.includes(b.ab)).length + (k === 'aero' ? .1 : 0), G = Object.keys(C.GEAR), r = C.start(s, id, line, g, pre, how === 'rough' || off === 'gear' ? any(G) : G.reduce((a, k) => hit(k) > hit(a) ? k : a));
      if (r.C.big) ride(s, r, race, g, see); C.finish(s, r, g);
    }
    see(s); if (s.t === 9) { const young = s.team.filter(m => m.grade < 3); if (how === 'smart' && off !== 'heir') s.team.filter(m => m.grade > 2).forEach((m, i) => { const o = young.sort((a, b) => C.ab(b, 'climb') - C.ab(a, 'climb'))[i]; if (o) C.inherit(s, m.id, o.id); }); C.retire(s); }
    C.next(s); if (s.t % 2) chat();
  }
  return s;
}
/* 何年も続ける。返すのは年ごとの結果 */
function years(seed, how, n, see) {
  const g = gen(seed); let s = C.newGame('青木', 'climb', g); const out = [];
  for (let i = 0; i < n; i++) { year(seed, how, 'climb', see, undefined, g, s); for (const h of s.hall.slice(-1)) { const r = C.hillRun(s, h, C.hillPlan(s, h), g); (s.hill ??= []).push(r.n); } const l = C.grads(s), to = [...s.team]; for (const id of l) if (to.length) C.give(s, id, to.shift().id); const o = { ...s.f, spring: best(s, 'spring'), pref: best(s, 'pref'), rookie: best(s, 'rookie'), all: s.team.reduce((a, m) => a + C.overall(m), 0) / s.team.length, fame: s.fame, n: s.team.length }; out.push({ ...o, ...C.close(s) }); s = C.load(JSON.parse(JSON.stringify(s))); C.nextYear(s, g); }
  return [out, s];
}
/* 工夫を1つずつやめたときの成績を測る（BAL=1）。card=日程の札 power=練習の強さ duo=2人組 voice=監督の声 gear=機材 heir=受け継ぎ */
let off = '';
const N = 400, run = (how, spec, race) => Array.from({ length: N }, (_, i) => year(i + 1, how, spec, undefined, race)), rate = (l, f) => l.filter(f).length / l.length;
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

if (process.env.BAL) for (off of ['', 'card', 'power', 'duo', 'voice', 'gear', 'heir', 'own', 'tool']) { const l = run('smart'), mean = id => { const x = l.filter(s => best(s, id)); return (x.reduce((a, s) => a + best(s, id), 0) / x.length).toFixed(1); }; console.log('やめる：' + (off || 'なし'), '存続', rate(l, s => s.f.keep).toFixed(2), '全国', rate(l, s => s.f.nat).toFixed(2), 'pref', mean('pref'), 'rookie', mean('rookie'), 'spring', mean('spring')); } off = '';
if (process.env.BAL) { for (hit of [-1, .3, .55, .8, 1]) { const l = run('smart'); console.log('行け！', hit < 0 ? '押さない' : hit, '存続', rate(l, s => s.f.keep).toFixed(2), '全国', rate(l, s => s.f.nat).toFixed(2), '春優勝', rate(l, s => best(s, 'spring') === 1).toFixed(2)); } hit = .55; }
if (process.env.BAL) for (const [how, spec, race] of [...Object.keys(C.SPEC).map(k => ['smart', k]), ...['read', 'keep', 'go', 'save', 'rough'].map(x => ['smart', 'climb', x]), ['lazy', 'climb'], ['rough', 'climb']]) {
  const l = run(how, spec, race), mean = f => (l.reduce((a, s) => a + f(s), 0) / N).toFixed(1), team = f => mean(s => s.team.reduce((a, m) => a + f(m), 0) / s.team.length);
  console.log(how, spec, race || '', '存続', rate(l, s => s.f.keep).toFixed(2), '全国', rate(l, s => s.f.nat).toFixed(2), ['pref', 'rookie', 'spring', 'nat', 'last', 'rec', 'winter'].map(id => { const x = l.filter(s => best(s, id)); return id + ' ' + (x.reduce((a, s) => a + best(s, id), 0) / (x.length || 1)).toFixed(1); }).join(' '), '春優勝', rate(l, s => best(s, 'spring') === 1).toFixed(2),
    '総合', team(C.overall), '信頼', team(m => m.trust), '気持ち', team(m => m.mood), '人数', mean(s => s.team.length));
}
test('考えて導けば部は残り、でたらめだと残りにくい', () => {
  const a = rate(run('smart'), s => s.f.keep), b = rate(run('rough'), s => s.f.keep); assert(a > .75 && a < .97, '考える ' + a); assert(b < .3, 'でたらめ ' + b);
});
test('1年目の全国行きと春の優勝は、上手な人にも難しい', () => { const l = run('smart'), n = rate(l, s => s.f.nat), w = rate(l, s => best(s, 'spring') === 1); assert(n > .2 && n < .65, '全国 ' + n); assert(w > .02 && w < .35, '優勝 ' + w); });
test('個人練習は2か月目がいちばん伸び、3か月目から鈍る。休むと元に戻る', () => {
  const s = C.newGame('青木', 'climb'), m = s.team[0], all = k => Object.fromEntries(s.team.map(x => [x.id, k])), sum = () => Object.values(C.outlook(s, m, 'flat', 'mid').gain).reduce((a, b) => a + b, 0), say = () => { m.base = { ...b0 }; m.mood = 50; m.fatigue = 10; return sum(); }, b0 = { ...m.base };
  const a = say(), next = k => { C.assign(s, all(k), 'mid'); s.set = 0; return say(); }, b = next('flat'), c = next('flat'); assert(Math.abs(b / a - 1.3) < .01 && Math.abs(c / a - .8) < .01, [b / a, c / a].join()); assert.equal(next('rest'), a);
});
test('大会のあと：7つの区間の差が残り、部の大会ではいつも相手のエースの学校がいちばん強い。宿題は次の部の大会まで続き、できると気持ちが上がる', () => {
  let ability = 0, way = 0, n = 0; for (let i = 1; i <= 80; i++) for (const id of ['pref', 'rookie', 'spring']) {
    const [s, r, g] = race(i, id); s.t = { pref: 5, rookie: 13, spring: 22 }[id]; assert.equal(r.top.name, '北稜'); if (id !== 'pref') s.team = s.team.filter(m => m.grade < 3 || Object.values(r.line).includes(m.id)); ride(s, r, i % 2 ? 'wise' : 'rough', g); const o = C.finish(s, r, g), h = o.hw;
    assert.equal(o.segs.length, 7); for (const x of o.segs) assert(Number.isFinite(x.d)); assert(['none', 'empty', 'deaf', 'tired', 'rush', 'early', 'late', 'weak'].includes(C.reason(C.worst(o)))); assert.equal(o.lack > 0, !o.good, o.lack + '秒 ' + o.rank + '位');
    if (id === 'spring') { assert.equal(h, null); continue; } const m = C.by(s, h.id); n++; assert(h.race !== 'rookie' || m.grade < 3); assert(C.ab(m, h.ab) < h.to * 10 && R.TASK[h.k].t(h) && !h.done[0]);
    s.t++; for (const b of C.MIX[h.ab]) m.base[b] = Math.min(100, m.base[b] + 12); const mood = s.team[0].mood = 40; s.p = 1; s.day = { n: 1, k: 'flat', d: '' }; const t = C.run(s, g); assert(t.home && h.done[0]); assert(s.team[0].mood > mood); ability++; assert(!C.run(s, g).home);
  } assert(ability === n && n > 100);
});
test('学校：評判が上がるほど部費で買える道具が増え、道具は2段まで。効き目は説明の通り', () => {
  const s = C.newGame('青木', 'read'), m = s.team[1], sum = () => Object.values(C.outlook(s, m, 'flat', 'mid').gain).reduce((a, b) => a + b, 0); s.t = 5; assert.equal(C.funds(s), 0); s.t = 6; assert.equal(C.funds(s), 1); s.fame = 25; assert.equal(C.funds(s), 2); s.fame = 60; assert.equal(C.funds(s), 3);
  const a = sum(), t0 = C.outlook(s, m, 'flat', 'high').after, p0 = C.survey(s, 'pref', gen(5)).known.filter(Boolean).length; C.buy(s, ['wheel', 'bed', 'cam']); assert.equal(C.funds(s), 0); assert(Math.abs(sum() / a - 1.05) < .001); assert(C.outlook(s, m, 'flat', 'high').after < t0); assert.equal(C.survey(s, 'pref', gen(5)).known.filter(Boolean).length, p0 + 1);
  s.day = { d: 'rain' }; const w = C.dayRate(s, 'climb'), i = C.dayRate(s, 'tech'); s.tool.roller = 2; assert(w < 1 && C.dayRate(s, 'climb') === 1 && C.dayRate(s, 'tech') === i); s.day = null; s.tool = { wheel: 2, bed: 2, cam: 2, roller: 1 }; s.t = 14; assert.equal(C.funds(s), 1);
});
test('監督の得意分野で、有利不利が大きくない', () => { const l = Object.keys(C.SPEC).map(k => rate(run('smart', k), s => s.f.keep)); assert(Math.max(...l) - Math.min(...l) < .15, l.join()); });
test('数字が壊れない。人数が足りなくても走れる', () => {
  for (const how of ['smart', 'rough']) for (let i = 1; i <= 200; i++) year(i, how, 'read', s => { for (const m of s.team) for (const v of [m.trust, m.mood, m.fatigue, m.hurt, ...Object.values(m.base)]) assert(Number.isFinite(v) && v >= 0 && v <= 100, m.id + ' ' + v); });
  for (const team of [['kijima', 'ashida'], []]) {
    const s = C.newGame('青木', 'climb'), g = gen(3); s.t = 22; s.team = s.team.filter(m => team.includes(m.id)); const r = C.start(s, 'spring', C.lineup(s, 'spring'), g);
    ride(s, r, 'wise', g); assert(C.finish(s, r, g).rank >= 1);
  }
});
const race = (i, id = 'pref') => { const s = C.newGame('青木', 'climb'), g = gen(i); return [s, C.start(s, id, C.lineup(s, id), g), g]; };
test('信頼が低いと指示を聞かず、高いとよく聞く', () => { const [s, r] = race(1), m = C.by(s, r.line.ace); m.trust = 5; const a = C.hears(s, r, 'ace', 'go'); m.trust = 90; assert(C.hears(s, r, 'ace', 'go') > a + .3); });
test('大会：脚は見込みの通りに減り、差は見込みの±5秒に収まる。集団は全部の学校を1度ずつ含む', () => {
  let off = 0; for (let i = 1; i <= 200; i++) {
    const [s, r, g] = race(i, i % 2 ? 'pref' : 'nat'); while (r.i < r.beats.length && C.alive(r).length) {
      C.enter(r, g); const G = C.groups(r); assert(G.length <= 5 && G[0].gap === 0); assert.equal(new Set(G.flatMap(x => x.names)).size, r.power.length + 1);
      const [k, h] = choose(s, r, 'rough', g), p = { save: C.look(s, r, k, 'save'), keep: C.look(s, r, k, 'keep'), go: C.look(s, r, k, 'go') }, w = C.gap(r), v = C.pull(s, r, k, h, g), q = p[v.how]; assert.equal(v.heard, v.how === h);
      if (v.wake) { for (const x in q.legs) assert(r.legs[x] >= q.legs[x]); assert(v.d <= q.d + 1); continue; } for (const x in q.legs) assert.equal(r.legs[x], q.legs[x]); assert.equal(v.d, C.gap(r) - w); if (C.gap(r) > -15) assert(Math.abs(v.d - q.d) <= 6, v.d + ' ' + q.d); if (v.last) assert(r.legs[k] === 0); if (!v.heard) off++;
    }
  } assert(off > 50, '聞かなかった回数 ' + off);
});
test('大会：引いた人の脚がいちばん減る。相手がゆるむ時の攻めは大きく効き、速い時は効かない。役割どおりなら減りにくい', () => {
  const [s, r] = race(4); for (const k in r.legs) r.legs[k] = 90; const p = C.look(s, r, 'w1', 'keep'); assert(p.legs.w1 < p.legs.ace && p.legs.ace < 90);
  const gain = n => { r.sign = n; return C.look(s, r, 'w1', 'keep').d - C.look(s, r, 'w1', 'go').d; }; assert(gain(-1) > gain(0) + 5 && gain(0) > gain(1) + 4); r.sign = 0;
  r.beats[0] = R.BEATS.find(b => b.ab === 'climb'); assert(C.look(s, r, 'mt', 'keep').legs.mt > C.look(s, r, 'w1', 'keep').legs.w1); assert(C.look(s, r, 'brk', 'go').legs.brk > C.look(s, r, 'w1', 'go').legs.w1);
});
test('大会：指示の選び方で差がつく。先を読む人がいちばん強く、守るだけ・攻めるだけでは勝てない', () => {
  const l = Object.fromEntries(['wise', 'read', 'keep', 'go', 'save', 'rough'].map(k => [k, rate(run('smart', 'climb', k), s => s.f.keep)])); for (const k of ['keep', 'go', 'save', 'rough']) assert(l.wise > l[k] + .05 && l.read > l[k], JSON.stringify(l));
});
test('大会：前を引かなかった人は水を運び、仲がいい2人は最後に合わせ技が使える', () => {
  const [s, r, g] = race(7); r.i = 3; r.legs.ace = 40; r.work.w1.segs.push('x'); const w = C.enter(r, g); assert(w && w.id !== r.line.w1 && w.to === r.line.ace); assert.equal(r.legs.ace, 52);
  s.bond['ace-kusunoki'] = 20; r.line = { ace: 'ace', w1: 'kusunoki' }; r.legs = { ace: 60, w1: 60 }; const a = C.lookEnd(s, r, 'w1', false).d; assert(!C.duo(s, r, 'w1')); s.bond['ace-kusunoki'] = 60; assert(C.duo(s, r, 'w1') && C.lookEnd(s, r, 'w1', false).d < a - 4); assert(C.lookEnd(s, r, null, false).d > a);
});
const days = (i, f) => { const s = C.newGame('青木', 'read', gen(i)), g = gen(i); while (s.t < 24) { if (!s.set) { C.open(s, g); C.assign(s, C.auto(s), 'mid'); } C.deal(s, g); f(s, g); if (C.due(s)) C.next(s); } return s; };
test('日程の札：1か月は6日。大会の日と月の終わりは通り過ぎない。手札の枚数は評判で決まる', () => {
  for (let i = 1; i <= 60; i++) { const race = []; days(i, s => { const m = s.t >> 1, p = s.p, c = s.hand[0]; assert(s.hand.length === C.hands(s) && s.road[s.t].length === 3 && new Set(s.hand.map(c => c.n)).size > 1); const at = C.land(s, c), d = C.play(s, 0); assert(s.p === at.to && d.d === at.d && d.k === c.k && d.n === s.p - p && d.n >= 1 && d.n <= c.n && s.p <= 6 && s.hand.length === C.hands(s) - 1 && s.t >> 1 === m); if (C.due(s) && C.raceAt(s.t, s)) { race.push(s.t); assert(at.race && s.p % 3 === 0); } }); assert.deepEqual(race, [3, 5, 8, 13, 16, 22]); }
});
test('練習：個人練習とチーム練習が、進んだ日数ぶん効く。チーム練習は休んでいる人に効かない。日のことで伸びが変わる', () => {
  const go = (menu, day, f = () => {}) => { const s = C.newGame('青木', 'read'), m = s.team[1], b = { ...m.base }; f(m); m.menu = menu; s.p = 1; s.day = { n: 1, k: 'tech', d: '', ...day }; C.run(s, gen(1)); return Object.fromEntries(Object.keys(b).map(k => [k, m.base[k] - b[k]])); };
  const a = go('sprint', {}); assert(a.speed > 0 && a.tech > 0 && a.speed > a.tech * .8); const b = go('sprint', { n: 3 }); assert(Math.abs(b.speed / a.speed - 3) < .15); for (const v of Object.values(go('rest', {}))) assert.equal(v, 0); for (const v of Object.values(go('sprint', {}, m => { m.off = 1; }))) assert.equal(v, 0);
  assert(go('sprint', { d: 'coach' }).tech > a.tech * 1.5 && go('sprint', { d: 'coach' }).speed === a.speed); assert(go('sprint', { d: 'rain' }).tech > a.tech && go('sprint', { d: 'rain' }).speed < a.speed);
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
test('監督の声は1度だけ。必ず届き、脚が戻る。機材は合う区間で効く。受け継いだ技は力になる', () => {
  const [s, r, g] = race(5); for (const k in r.legs) r.legs[k] = 50; C.by(s, r.line.w1).trust = 0; C.shout(r); assert(r.legs.w1 === 58 && C.hears(s, r, 'w1', 'go') === 1); C.shout(r); assert.equal(r.legs.w1, 58); C.pull(s, r, 'w1', 'save', g); assert(C.hears(s, r, 'w1', 'go') < 1);
  r.beats[r.i] = R.BEATS.find(b => b.ab === 'climb'); r.gear = 'aero'; const a = C.look(s, r, 'mt', 'keep'); r.gear = 'light'; const b = C.look(s, r, 'mt', 'keep'); assert(b.d < a.d && b.legs.mt > a.legs.mt);
  r.gear = 'aero'; r.line.brk = 'kijima'; r.legs.brk = 90; const x = C.look(s, r, 'brk', 'keep').d; C.inherit(s, 'ace', 'kijima'); assert.equal(C.look(s, r, 'brk', 'keep').d, x); r.line.ace = 'kijima'; r.legs.ace = 60; const y = C.lookEnd(s, r, null, false).d; C.by(s, 'kijima').heir = null; assert(y < C.lookEnd(s, r, null, false).d);
});
test('工夫を1つでもやめると、成績が落ちる', () => { const rk = () => { const l = run('smart'); return ['pref', 'rookie', 'spring'].reduce((a, id) => { const x = l.filter(s => best(s, id)); return a + x.reduce((p, s) => p + best(s, id), 0) / x.length; }, 0); }, a = rk(); for (off of ['card', 'power', 'duo', 'voice', 'gear', 'heir', 'own', 'tool']) { const b = rk(); assert(b > a, off + ' ' + a + ' ' + b); } off = ''; });
test('大会：仲の良さは、隣どうしだけが効く', () => { const s = C.newGame('青木', 'climb'), l = { ace: 'ace', mt: 'iguchi', w1: 'hayase', w2: 'togawa', brk: 'kusunoki' }, a = C.link(s, l); s.bond['ace-hayase'] = 90; assert.equal(C.link(s, l), a); assert(C.link(s, { ...l, mt: 'hayase', w1: 'iguchi' }) !== a); });
test('声かけ：月に1人、3回で終わり、特技か変化が付いて効く。3年生は引退まで5回', () => {
  const s = C.newGame('青木', 'climb'), m = C.by(s, 'ace'), r = C.start(s, 'pref', C.lineup(s, 'pref'), gen(1)), at = () => -C.look(s, r, 'ace', 'keep').d - C.lookEnd(s, r, null, false).d; r.line = { ace: 'ace' }; r.legs = { ace: 80 }; r.beats[0] = R.BEATS.find(b => b.ab === 'climb');
  assert.equal(C.talkers(s).length, 0); s.t = 1; assert.equal(C.talkers(s).length, 8); assert.equal([0, 1, 2, 3, 4, 5, 6, 7, 8, 9].filter(t => C.talkers({ ...s, t }).length).length, 5);
  const o = T.TALK.ace.steps[2].opts; C.talk(s, 'ace', T.TALK.ace.steps[0].opts[0]); C.talk(s, 'ace', T.TALK.ace.steps[1].opts[0]); assert(!m.got); const a = at(); C.talk(s, 'ace', o.find(x => x.get === 'skill')); assert.equal(m.got, 'skill'); assert(at() > a); assert(!C.talkers(s).includes(m));
  const h = () => C.hears(s, r, 'ace', 'go'), x = h(); m.got = 'heart'; assert(h() > x); m.fatigue = 70; const risk = C.outlook(s, m, 'climb', 'high').risk; m.got = null; assert(C.outlook(s, m, 'climb', 'high').risk > risk);
});
test('卒業の日：引退まで残った3年生だけが来て、渡した後輩の力が伸びる', () => {
  const s = C.newGame('青木', 'climb'); s.left.push({ id: 'iguchi', why: '退部', t: 6 }); s.team = s.team.filter(m => m.id !== 'iguchi'); C.retire(s); assert.deepEqual(C.grads(s), ['ace']);
  const m = C.by(s, 'kijima'), b = { ...m.base }; C.give(s, 'ace', 'kijima'); assert(m.base.power > b.power && m.base.mind > b.mind);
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
/* 1つの走り方を、春の県選手権（6区間）のいちばん合う場面で使ったときの得。「攻める」と比べた秒＋脚を、全部の場面の平均と最大で見る */
function worth(id, star) {
  const all = []; for (let i = 1; i <= 160; i++) {
    const s = C.newGame('青木', 'climb'), g = gen(i), r = C.start(s, 'pref', C.lineup(s, 'pref'), g), m = C.by(s, r.line.mt); m.style = id; m.known = 1; m.grade = star; m.trust = 40; s.bond[[m.id, r.line.w1].sort().join('-')] = 60; let top = -99;
    while (r.i < 6) { C.enter(r, g); if (id === 'shield' || id === 'phoenix') { if (r.i > 3) r.legs[id === 'shield' ? 'w2' : 'mt'] = 0; } const e = id === 'phoenix' && !r.legs.mt ? null : C.look(s, r, 'mt', 'keep'), v = p => -p.d + Object.entries(p.legs).reduce((a, [k, x]) => a + x * (k === 'ace' ? .5 : .2), 0) + (p.e?.chain ? 14 : 0) + (p.e?.echo || 0) * .9 + (p.e?.ease ? 5 : 0);
      if (C.canOwn(s, r, 'mt')) { const t = C.targets(s, r, 'mt').includes('ace') ? 'own:ace' : 'own', p = C.look(s, r, 'mt', t); top = Math.max(top, e ? v(p) - v(e) : v(p) - v({ d: 25, legs: { ...r.legs } })); } for (const k in r.legs) r.legs[k] = Math.max(25, r.legs[k] - 9); r.work.mt.spent += 9; r.pos[C.US] = -r.i * 6; r.i++; }
    all.push(top); } return all.reduce((a, b) => a + b, 0) / all.length;
}
if (process.env.BAL) { const l = Object.keys(K.STYLE).filter(k => !K.STYLE[k].end).map(k => [k, worth(k, 1), worth(k, 2), worth(k, 3)]).sort((a, b) => b[2] - a[2]); console.log(l.map(x => x[0] + ' ' + x.slice(1).map(v => v.toFixed(0)).join('/')).join('\n')); }
test('走り方：30種。まれは5つ。どれも使いどきには得で、1つだけが強すぎない。★が多いほど強い', () => {
  const l = Object.keys(K.STYLE); assert.equal(l.length, 30); assert.equal(l.filter(k => K.STYLE[k].rare).length, 5); assert.equal(new Set(l.map(k => K.STYLE[k].n)).size, 30);
  for (const k of l) { const D = K.STYLE[k]; assert(D.n && D.y && D.t && D.w && D.on && (D.f || D.last), k); if (D.end) continue; const a = worth(k, 1), b = worth(k, 3); assert(a > 3 && b >= a - .5 && b < 62, k + ' ' + a + ' ' + b); }
});
test('走り方：配り方は毎回変わり、重ならない。まれは1周に平均1人。初めての大きな大会で必ず1人が目覚める', () => {
  let rare = 0; const seen = new Set(); for (let i = 1; i <= 300; i++) { const l = C.newGame('青木', 'read', gen(i)).team.map(m => m.style); assert.equal(new Set(l).size, 8); l.forEach(k => { seen.add(k); if (K.STYLE[k].rare) rare++; }); } assert.equal(seen.size, 30); assert(rare > 200 && rare < 420, rare);
  for (let i = 1; i <= 150; i++) for (const how of ['smart', 'rough']) { let hit = 0; year(i, how, 'read', s => { if (s.t === 5 && s.results.some(r => r.id === 'pref')) { hit = 1; assert(s.team.some(m => m.known), i + how); } }); assert(hit); }
});
test('走り方：1大会に1人1度だけ。信頼が高いと★が1つ増え、効き目も増える', () => {
  const [s, r, g] = race(3), m = C.by(s, r.line.w1); m.style = 'king'; m.known = 1; m.trust = 40; const a = C.look(s, r, 'w1', 'own'), st = C.stars(m); assert(a.d < C.look(s, r, 'w1', 'keep').d - 10); m.trust = 75; assert.equal(C.stars(m), Math.min(3, st + 1)); if (st < 3) assert(C.look(s, r, 'w1', 'own').d < a.d);
  s.f.woke = 1; r.loud = 1; const v = C.pull(s, r, 'w1', 'own', g); assert(v.own && !C.canOwn(s, r, 'w1')); assert(C.alive(r).length === 5 ? !C.pullers(s, r).some(k => C.canOwn(s, r, k)) : 1);
});
test('走り方：相手を選ぶ技・2区間の技・離れた人を戻す技・次の様子が見える技', () => {
  const at = style => { const [s, r, g] = race(9), m = C.by(s, r.line.w1); m.style = style; m.known = 1; s.f.woke = 1; r.loud = 1; for (const k in r.legs) r.legs[k] = 60; return [s, r, g]; };
  let [s, r, g] = at('drop'); assert.equal(C.targets(s, r, 'w1').length, 4); C.pull(s, r, 'w1', 'own:ace', g); assert(r.legs.ace > 75);
  [s, r, g] = at('drive'); C.pull(s, r, 'w1', 'own', g); assert.equal(r.chain, 'w1'); C.enter(r, g); const v = C.pull(s, r, r.chain, 'chain', g); assert(v.last && r.legs.w1 === 0 && !r.chain);
  [s, r, g] = at('shield'); assert(!C.canOwn(s, r, 'w1')); r.legs.w2 = 0; C.pull(s, r, 'w1', 'own:w2', g); assert(r.legs.w2 > 30 && r.legs.w1 === 0);
  [s, r, g] = at('sight'); C.pull(s, r, 'w1', 'own', g); const f = [...r.fore]; assert.equal(f.length, 2); C.enter(r, g); assert.equal(r.sign, f[0]);
  [s, r, g] = at('phoenix'); assert(!C.canOwn(s, r, 'w1')); r.legs.w1 = 0; assert(C.pullers(s, r).includes('w1')); C.pull(s, r, 'w1', 'own', g); assert(r.legs.w1 === 0 && !C.pullers(s, r).includes('w1'));
  [s, r, g] = at('bolt'); r.line.ace = r.line.w1; const e = C.lookEnd(s, r, null, false).d; C.by(s, r.line.ace).known = 0; assert(e < C.lookEnd(s, r, null, false).d - 8);
});
test('大会で走ると、練習1回より大きく伸びる。控えは、次の練習がよく伸びる', () => {
  let n = 0, t = 0; for (let i = 1; i <= 60; i++) { const [s, r, g] = race(i), b = Object.fromEntries(s.team.map(m => [m.id, C.overall(m) * 6])); ride(s, r, 'wise', g); const o = C.finish(s, r, g), rode = o.line, out = s.team.find(m => !rode.includes(m.id)); for (const id of rode) n += C.overall(C.by(s, id)) * 6 - b[id]; assert(out.eager);
    const x = C.outlook(s, out, 'climb', 'mid').gain.power; out.eager = 0; const y = C.outlook(s, out, 'climb', 'mid').gain; assert(x > y.power * 1.3); t += Object.values(y).reduce((a, v) => a + v, 0); } assert(n / 300 > t / 60 * 1.5, n / 300 + ' ' + t / 60);
});
test('特訓：1年に3〜4回、3人が別々のコツに挑む。失敗すると次は覚えやすい。4つ目は忘れてから', () => {
  for (let i = 1; i <= 40; i++) { const n = days(i, s => C.play(s, 0)).road.flat().filter(d => d === 'drill').length; assert(n >= 3 && n <= 4, n); }
  const s = C.newGame('青木', 'read'), l = C.drills(s, gen(2)); assert.equal(l.length, 3); assert.equal(new Set(l.map(o => o.k)).size, 3); assert.equal(new Set(l.map(o => o.id)).size, 3); const o = l[0], m = C.by(s, o.id), b = C.overall(m); assert(!C.drill(s, { ...o, p: 0 }, () => .5).ok && m.miss[o.k] === 1 && C.overall(m) > b && !m.hurt); assert(C.drill(s, { ...o, p: 1 }, () => .5).ok && m.knacks[0] === o.k);
  m.knacks = ['foot', 'wind', 'wet']; assert(!C.learn(s, m.id, 'dash')); assert(C.learn(s, m.id, 'dash', 'foot') && m.knacks.join() === 'wind,wet,dash');
});
test('くせ：1人1つ・部で2つまで。力の数字は下げず、特訓で直るか、3回結果を出すと持ち味に変わる', () => {
  let n = 0, k = 0; for (let i = 1; i <= 200; i++) { const s = year(i, 'rough', 'climb', s => assert(s.team.filter(m => m.habit).length <= 2)); n += s.team.filter(m => m.habit || m.perk).length; k += s.team.reduce((a, m) => a + m.knacks.length, 0); } assert(n > 20, 'くせ ' + n); assert(k > 100, 'コツ ' + k);
  const s = C.newGame('青木', 'read'), m = s.team[0]; m.habit = 'over'; assert(C.drill(s, { id: m.id, cure: 'over', p: 1 }, () => .5).ok && !m.habit); m.habit = 'hide'; m.fatigue = 50; assert(C.shown(m) < 40);
});
test('大会の動き：抜いた・追いついた・行かれた学校を、まちがえずに拾う', () => {
  const g = (...l) => l.map(names => ({ names, us: names.includes(C.US) })), v = C.shift(g(['a'], ['b', C.US, 'c'], ['d']), g(['b'], [C.US, 'a'], ['c', 'd'])); assert.deepEqual(v, { past: [], met: ['a'], shed: ['c'], lost: ['b'], came: [] });
  assert.deepEqual(C.shift(g(['a'], [C.US], ['d']), g([C.US, 'd'], ['a'])), { past: ['a'], met: [], shed: [], lost: [], came: ['d'] });
});
test('大会のひと言：前の大会と練習を思い出し、8人ぶんの言葉がそろっている', () => {
  const [s, r, g] = race(5); ride(s, r, 'wise', g); C.finish(s, r, g); const off = s.team.find(m => !Object.values(r.line).includes(m.id)); assert.deepEqual(C.recall(r, off, 'climb'), ['bench']);
  const m = C.by(s, r.line.ace); m.sat = 0; m.fell = 1; assert.deepEqual(C.recall(r, m, 'climb'), ['gone']); m.fell = 0; m.knacks = ['foot']; assert.equal(C.recall(r, m, 'climb')[0], 'knack'); m.knacks = []; m.did = { climb: 12 }; assert.equal(C.recall(r, m, 'climb')[0], 'did'); m.did = {}; assert.equal(C.recall(r, m, 'climb'), null);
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
        for (const p in fx.b || {}) p.split('-').forEach(id => okId(e, id)); for (const d of Object.values(fx.x || {})) for (const k in d) assert(C.BASE[k], k);
      }
    }
  }
  for (const m of T.TEAM) {
    const k = T.TALK[m.id], done = k.steps[2].opts.map(o => o.get).sort(); assert(k.hook.length === 3 && k.steps.length === 3 && k.photo && k.hook.every(h => h.length <= 18), m.id); assert.deepEqual(done, ['heart', 'skill']); assert(k.get.skill.on && k.get.skill.add && k.get.heart.hear, m.id); assert(m.grade > 2 ? T.GRAD[m.id] : T.GIVEN[m.id], m.id);
    k.steps.forEach((e, i) => { assert(e.lines.length && e.opts.length === 2, m.id); for (const o of e.opts) { assert(o.t && o.r && (i === 2 || !o.get), m.id); for (const f of ['t', 'm', 'x']) for (const id in o.fx[f] || {}) assert.equal(id, m.id); for (const d of Object.values(o.fx.x || {})) for (const b in d) assert(C.BASE[b], b); } });
  }
  for (const b of R.BEATS) assert(C.AB[b.ab] && b.ok.includes('{P}') && b.ng && b.stay && b.say.length === 1, b.ti); for (const env of ['clear', 'rain']) for (const at of [0, 1, 2, 3]) assert(R.BEATS.filter(b => b.at.includes(at) && (!b.env || b.env === env)).length >= (at < 1 ? 2 : 1), at);
  for (const id in R.RACES) for (const [n] of R.RACES[id].foes) assert(R.COLOR[n], n);
  for (const m of T.TEAM) { const c = T.CARD[m.id]; for (const k of ['ask', 'drill', 'hurt', 'mood', 'pair']) assert(c[k] && c[k].length <= 16, m.id + ' ' + k); for (const k of ['drill', 'ok', 'care', 'hurt', 'up', 'pair', 'back']) assert(c.done[k], m.id + ' ' + k); }
  for (const m of T.TEAM) { const p = T.PEOPLE[m.id]; assert(K.SAY[m.id].length === 2); assert(p.gift.every(k => C.BASE[k]) && p.likes.every(k => C.MENU[k]) && p.solo.length === 2, m.id); }
});
test('仕掛け：すきを突くと縮み、早すぎ・遅すぎは損。押さなくても、ほとんど損をしない', () => {
  const [s, r, g] = race(9); C.pull(s, r, 'w1', 'keep', g); const x = h => C.struck(r, 'w1', h), was = r.pos[C.US], leg = r.legs.w1; assert(x('just').d < 0 && x('early').d > x('none').d && x('late').d > x('none').d && x('none').d <= 1); assert.equal(r.pos[C.US], was);
  const y = C.strike(r, 'w1', 'early'); assert(r.pos[C.US] < was && r.legs.w1 < leg && r.legs.w1 > 0 && y.rank === C.rank(r) && y.gap === C.gap(r)); r.legs.w1 = 0; assert.equal(C.strike(r, 'w1', 'just').legs, 0);
});

test('止まった日の話：40話あり、だれと何が動くかが正しく、選んだことが後で返る', () => {
  const ids = new Set(T.TEAM.map(m => m.id)), say = /^(?:@(?:smile|sad|fire) ?)?[~!]?[^@~!]/, all = [...T.STOPS, ...Object.entries(T.ECHO).flatMap(([who, v]) => v.flat().map(e => ({ ...e, who })))];
  assert.equal(T.STOPS.length, 40); assert.equal(new Set(T.STOPS.map(e => e.id)).size, 40); for (const k in C.DAY) if (k !== 'drill') assert(T.STOPS.filter(e => e.d === k).length >= 4, k);
  for (const e of all) {
    const need = [e.need || []].flat(); assert(ids.has(e.who) && need.every(k => ids.has(k)), e.id); if (e.d !== undefined) assert(need.includes(e.who), e.id);
    for (const t of [...e.lines, ...(e.opts || []).map(o => o.r)]) assert(say.test(t) && t.length < 56, t);
    for (const o of e.opts || [e]) { const x = o.fx || {}; for (const k of ['t', 'm', 'f', 'x']) for (const id in x[k] || {}) assert(need.includes(id) || k === 'x', e.id + id); for (const p in x.b || {}) for (const id of p.split('-')) assert(need.includes(id), e.id + p); for (const id in x.x || {}) for (const k in x.x[id]) assert(k in C.BASE, e.id + k); }
  }
  for (const id in T.TALK) for (const n of [0, 1]) assert.equal(T.ECHO[id][n].length, T.TALK[id].steps[n].opts.length, id + n);
  const s = C.newGame('青木', 'climb', gen(5)), g = gen(9); s.day = { d: 'none' }; s.p = 1; C.talk(s, 'hayase', T.TALK.hayase.steps[0].opts[1]); assert.equal(C.stopOf(s, g), null); s.t = 2;
  const e = C.stopOf(s, g); assert.equal(e.id, 'e-hayase0'); assert.deepEqual(e.lines, T.ECHO.hayase[0][1].lines); C.settle(s, e, e); assert.equal(C.stopOf(s, g), null);
});
/* ---------- 2年目から ---------- */
test('年度の変わり目：人数・学年・重なり・残すものと消すもの', () => {
  for (let i = 1; i <= 12; i++) years(i, i % 2 ? 'smart' : 'rough', 5, s => {
    if (s.t || s.y < 2) return; const f = s.team.map(m => s.folk[m.id]).filter(Boolean), uniq = l => assert.equal(new Set(l).size, l.length, l.join());
    assert.equal(s.team.length, C.FULL); assert(s.team.some(m => m.grade === 1)); assert(s.team.every(m => m.grade < 4 && T.PEOPLE[m.id] && T.TALK[m.id])); assert(C.by(s, s.capt)); uniq(f.map(x => x.face)); uniq(f.map(x => x.nat)); uniq(s.team.map(m => T.PEOPLE[m.id].call)); assert.equal(s.results.length, 0); assert(s.tool);
  });
});
test('新入生集め：12月に1年1度。呼べる人数を守り、同じ走りの先輩と行くと来やすく、すごい子ほど来にくい', () => {
  const s = C.newGame('青木', 'climb', gen(3)); C.scouts(s, gen(4)); assert.equal(s.cand.length, 5); assert(C.calls(s) >= 2 && C.calls(s) <= 3);
  const c = { ...s.cand[0], type: s.team[0].aim, q: 0 }, o = s.team.find(m => m.aim !== s.team[0].aim); assert(C.comes(s, c, s.team[0]) > C.comes(s, c, { ...s.team[0], aim: o.aim })); assert(C.comes(s, { ...c, q: 2 }, s.team[0]) < C.comes(s, c, s.team[0])); C.invite(s, [[0, s.team[0].id]], gen(5)); assert.equal(s.sent, s.y); assert.equal(s.asked.length, 1);
});
test('章：目標に届くと進み、届かなければ同じ目標のまま。部員は終わりにならない', () => {
  const s = C.newGame('青木', 'climb', gen(3)); s.results = [{ id: 'pref', rank: 9, t: 5 }, { id: 'spring', rank: 8, t: 22 }]; assert.equal(C.close(s).ok, false); assert.equal(s.ch, 0); s.f.keep = 1; assert.equal(C.close(s).ok, true); assert.equal(s.ch, 1);
});
test('新入生の言葉：性格9つ×走り5つの全部がそろい、名前の印が残らない', () => {
  assert.equal(Object.keys(T.NATURE).length, 9); let n = 0;
  for (const nat in T.NATURE) for (const type in T.TYPE) T.TYPE[type].trait.forEach((_, tr) => { const id = 'q' + n++; T.enroll({ [id]: { call: '泉', name: '泉 蒼', nat, type, tr, face: 'n1' } }, K.SAY); const all = [T.PEOPLE, T.CARD, T.RIDE, T.HUM, T.HEIR, T.GIVEN, T.LEGACY, T.GRAD, K.SAY, T.TALK].map(x => { assert(x[id], nat); const v = JSON.stringify(x[id]); delete x[id]; return v; }).join(''); assert(!all.includes('{P}') && !all.includes('undefined')); assert.equal((all.match(/"(ask|drill|hurt|mood|pair|ok|care|up|back|save|keep|go|knack|gone|bench|did|one)":/g) || []).length >= 20, true); });
  for (const m of C.newGame('青木', 'climb').team) for (const k of m.grade > 2 ? ['LEGACY', 'GRAD'] : ['LEGACY', 'GRAD', 'GIVEN', 'HEIR']) assert(T[k][m.id], k + m.id); for (const m of C.newGame('青木', 'climb').team) assert(T.PEOPLE[m.id].visit, m.id);
});
test('何年も続けた成績：2年目は目標に半分ほど届き、日本一は3年目より前に取りにくい。でたらめは県の壁を越えない', () => {
  const N = 40, Y = Array.from({ length: N }, (_, i) => years(i + 1, 'smart', 4)[0]), r = (y, f) => Y.filter(l => f(l[y])).length / N, Z = Array.from({ length: 20 }, (_, i) => years(i + 1, 'rough', 4)[0]);
  assert(r(1, x => x.ok) > .4 && r(1, x => x.ok) < .85, r(1, x => x.ok)); assert(r(1, x => x.top) < .45, r(1, x => x.top)); assert(r(3, x => x.keep) > .75, r(3, x => x.keep)); assert(Z.filter(l => l[3].keep).length < 6);
});

test('毎年かわる大会：コースと相手のエース', () => {
  const key = (id, y, t) => R.aceOf(id, y, t).id; assert.equal(key('pref', 1, 5), 'kiryu'); assert.equal(key('spring', 1, 22), key('pref', 2, 5)); assert.notEqual(key('rookie', 2, 13), 'kiryu'); assert.equal(R.aceOf('pref', 2, 5).grade, 3); assert.equal(R.aceOf('pref', 6, 5).key, 'kai');
  const ids = new Map(); for (let y = 1; y <= 30; y++) for (const [id, t] of [['pref', 5], ['nat', 8], ['rookie', 13], ['spring', 22]]) { const F = R.aceOf(id, y, t); assert(F.grade <= (t > 9 ? 2 : 3) && R.LEAN[F.school] && R.HUE[F.school] && F.win.length === 2 && F.lose.length === 2 && F.bye.length === 2, F.id); if (id === 'rookie') ids.set(F.id, (ids.get(F.id) || 0) + 1); } for (const n of [...ids.values()].slice(1, -1)) assert.equal(n, 2);
  const s = C.newGame('青木', 'climb', gen(3)), g = gen(8); assert.equal(C.course(s, 'pref').foe.key, 'kiryu'); assert.equal(C.course(s, 'pref').fit, R.RACES.pref.fit);
  for (let i = 0; i < 300; i++) { const old = s.ways; C.scouts(s, g); s.ways = s.plan; const l = Object.values(s.ways); for (const id in s.ways) { assert.notEqual(s.ways[id], old[id]); const D = C.course(s, id), pre = C.survey(s, id, g); assert(D.at && D.text && R.FINAL[D.end]); assert.equal(pre.beats[5].end, D.end); assert.equal(pre.power.reduce((a, f) => f.p > a.p ? f : a).name, D.foe.school); } for (const w of l) assert(l.filter(x => x === w).length < 3); }
  s.ways.pref = 'sprint'; const r = C.start(s, 'pref', C.lineup(s, 'pref'), g); while (r.i < r.beats.length) { C.enter(r, g); C.pull(s, r, C.pullers(s, r)[0], 'keep', g); if (!C.pullers(s, r).length) break; } C.shoot(s, r, null, false, g); assert.equal(r.segs.at(-1).ab, 'sprint'); const o = C.finish(s, r, g), v = s.vs.kiryu; assert.equal(v.w + v.l, 1); assert.equal(o.won, v.w === 1);
});
