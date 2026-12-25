// node --test tool/core_test.mjs　　BAL=1 で、遊び方ごとの成績が出る
import { test } from 'node:test'; import assert from 'node:assert'; import { createRequire } from 'node:module';
const req = createRequire(import.meta.url), C = req('../assets/game/core.js'), T = req('../assets/game/story.js'), R = req('../assets/game/races.js');
const gen = n => { let x = n * 7919 + 1; for (let i = 0; i < 9; i++) x = x * 16807 % 2147483647; return () => ((x = x * 16807 % 2147483647) - 1) / 2147483646; };
/* 指示の選び方。wise=見込みの表を見て、差と脚の残りの両方で選ぶ（エースの脚は重く見る） read=得意な人に引かせ、相手がゆるめば攻め、速ければ守る。ほかは、いつも同じ走り方 */
const any = (a, g) => a[Math.floor(g() * a.length)], least = (l, f) => l.reduce((a, x) => f(x) < f(a) ? x : a);
function choose(s, r, how, g) {
  const l = C.alive(r), W = k => k === 'ace' ? .6 : .12, all = l.flatMap(k => Object.keys(C.HOW).map(h => [k, h])), men = l.length > 1 ? l.filter(k => k !== 'ace') : l; if (how === 'rough') return any(all, g);
  if (how === 'wise') return least(all, ([k, h]) => { const p = C.look(s, r, k, h), x = C.hears(s, r, k, h); return Math.max(-15, C.gap(r) + p.d) - Object.entries(p.legs).reduce((a, [q, v]) => a + v * W(q), 0) + (1 - x) * 8; });
  const h = how === 'read' ? (r.sign < 0 ? 'go' : r.sign > 0 ? 'save' : 'keep') : how; return [least(men, k => C.look(s, r, k, h).d), h];
}
function ride(s, r, how, g, see = () => {}) {
  while (r.i < r.beats.length) { C.enter(r, g); see(s, r); if (r.voice && off !== 'voice' && (how === 'rough' ? g() < .2 : r.i === 4)) C.shout(r); if (C.alive(r).length) C.pull(s, r, ...choose(s, r, how, g), g); else C.alone(r, g); }
  const l = [null, ...C.alive(r).filter(k => k !== 'ace')].flatMap(m => [[m, false], [m, true]]), [m, e] = how === 'rough' || !(r.legs.ace > 0) ? any(l, g) : least(l, ([m, e]) => C.lookEnd(s, r, m, e).d); C.shoot(s, r, m, e, g);
}
/* 1年を通す。smart=考える人（おまかせ＋札に応える＋見込みの高い指示＋信頼の届く返事） lazy=軽い練習だけ rough=全部でたらめ */
function year(seed, how, spec = 'climb', see = () => {}, race = how === 'smart' ? 'wise' : 'rough') {
  const g = gen(seed), s = C.newGame('青木', spec), any = a => a[Math.floor(g() * a.length)];
  for (; s.t < 24; C.next(s)) {
    C.open(s, g); const q = how === 'rough' ? [...C.talkers(s), null] : C.talkers(s).sort((a, b) => (s.talk[b.id] || 0) - (s.talk[a.id] || 0)), w = how === 'rough' ? any(q) : q[0]; if (w) C.talk(s, w.id, any(T.TALK[w.id].steps[s.talk[w.id] || 0].opts)); // 話しかけた子を、続けて最後まで聞く
    C.play(s, how === 'smart' && off !== 'card' ? C.autoCard(s) : Math.floor(g() * 4)); if (how === 'smart' && off !== 'duo') { const e = C.lineup(s, s.t < 10 ? 'pref' : 'rookie').ace, l = s.team.filter(m => m.id !== e && !m.hurt && C.bond(s, e, m.id) < 70); s.pair = e && l.length ? [e, l.reduce((a, m) => C.bond(s, e, m.id) > C.bond(s, e, a.id) ? m : a).id] : null; }
    const p = how === 'smart' ? (s.t % 3 ? 'mid' : 'high') : how === 'lazy' ? 'low' : any(Object.keys(C.POWER));
    C.train(s, how === 'rough' ? Object.fromEntries(s.team.map(m => [m.id, any(Object.keys(C.MENU))])) : how === 'smart' ? C.answer(s, C.auto(s, p)) : C.auto(s, p), p, g); see(s);
    const id = C.raceAt(s.t, s);
    if (!id) { const e = C.eventOf(s, g); if (e) { const w = o => o.hard ? (C.sure(s, e, o) ? 9 : -9) : 0, l = C.choices(s, e); C.settle(s, e, how === 'smart' ? l.reduce((a, o) => w(o) > w(a) ? o : a) : any(l)); } }
    else {
      const ids = C.riders(s, id).map(m => m.id).sort(() => g() - .5), line = how === 'rough' ? Object.fromEntries(Object.keys(C.SLOT).map((k, i) => [k, ids[i] || null])) : C.lineup(s, id), pre = C.survey(s, id, g), seen = pre.beats.filter((b, i) => pre.known[i]), hit = k => seen.filter(b => C.GEAR[k].ab.includes(b.ab)).length + (k === 'aero' ? .1 : 0), G = Object.keys(C.GEAR), r = C.start(s, id, line, how === 'rough' ? any(Object.keys(C.TACTIC)) : 'push', g, pre, how === 'rough' || off === 'gear' ? any(G) : G.reduce((a, k) => hit(k) > hit(a) ? k : a));
      if (r.C.big) ride(s, r, race, g, see); C.finish(s, r, g);
    }
    see(s); if (s.t === 9) { const young = s.team.filter(m => m.grade < 3); if (how === 'smart' && off !== 'heir') s.team.filter(m => m.grade > 2).forEach((m, i) => { const o = young.sort((a, b) => C.ab(b, 'climb') - C.ab(a, 'climb'))[i]; if (o) C.inherit(s, m.id, o.id); }); C.retire(s); }
  }
  return s;
}
/* 工夫を1つずつやめたときの成績を測る（BAL=1）。card=日程の札 duo=2人組 voice=監督の声 gear=機材 heir=受け継ぎ */
let off = '';
const N = 400, run = (how, spec, race) => Array.from({ length: N }, (_, i) => year(i + 1, how, spec, undefined, race)), rate = (l, f) => l.filter(f).length / l.length;
const best = (s, id) => s.results.find(r => r.id === id)?.rank;
if (process.env.BAL) for (off of ['', 'card', 'duo', 'voice', 'gear', 'heir']) { const l = run('smart'), mean = id => { const x = l.filter(s => best(s, id)); return (x.reduce((a, s) => a + best(s, id), 0) / x.length).toFixed(1); }; console.log('やめる：' + (off || 'なし'), '存続', rate(l, s => s.f.keep).toFixed(2), '全国', rate(l, s => s.f.nat).toFixed(2), 'pref', mean('pref'), 'rookie', mean('rookie'), 'spring', mean('spring')); } off = '';
if (process.env.BAL) for (const [how, spec, race] of [...Object.keys(C.SPEC).map(k => ['smart', k]), ...['read', 'keep', 'go', 'save', 'rough'].map(x => ['smart', 'climb', x]), ['lazy', 'climb'], ['rough', 'climb']]) {
  const l = run(how, spec, race), mean = f => (l.reduce((a, s) => a + f(s), 0) / N).toFixed(1), team = f => mean(s => s.team.reduce((a, m) => a + f(m), 0) / s.team.length);
  console.log(how, spec, race || '', '存続', rate(l, s => s.f.keep).toFixed(2), '全国', rate(l, s => s.f.nat).toFixed(2), ['pref', 'rookie', 'spring', 'nat', 'last', 'rec', 'winter'].map(id => { const x = l.filter(s => best(s, id)); return id + ' ' + (x.reduce((a, s) => a + best(s, id), 0) / (x.length || 1)).toFixed(1); }).join(' '), '春優勝', rate(l, s => best(s, 'spring') === 1).toFixed(2),
    '総合', team(C.overall), '信頼', team(m => m.trust), '気持ち', team(m => m.mood), '人数', mean(s => s.team.length));
}
test('考えて導けば部は残り、でたらめだと残りにくい', () => {
  const a = rate(run('smart'), s => s.f.keep), b = rate(run('rough'), s => s.f.keep); assert(a > .75 && a < .97, '考える ' + a); assert(b < .3, 'でたらめ ' + b);
});
test('1年目の全国行きと春の優勝は、上手な人にも難しい', () => { const l = run('smart'), n = rate(l, s => s.f.nat), w = rate(l, s => best(s, 'spring') === 1); assert(n > .2 && n < .65, '全国 ' + n); assert(w > .02 && w < .35, '優勝 ' + w); });
test('監督の得意分野で、有利不利が大きくない', () => { const l = Object.keys(C.SPEC).map(k => rate(run('smart', k), s => s.f.keep)); assert(Math.max(...l) - Math.min(...l) < .15, l.join()); });
test('数字が壊れない。人数が足りなくても走れる', () => {
  for (const how of ['smart', 'rough']) for (let i = 1; i <= 200; i++) year(i, how, 'read', s => { for (const m of s.team) for (const v of [m.trust, m.mood, m.fatigue, m.hurt, ...Object.values(m.base)]) assert(Number.isFinite(v) && v >= 0 && v <= 100, m.id + ' ' + v); });
  for (const team of [['kijima', 'ashida'], []]) {
    const s = C.newGame('青木', 'climb'), g = gen(3); s.t = 22; s.team = s.team.filter(m => team.includes(m.id)); const r = C.start(s, 'spring', C.lineup(s, 'spring'), 'guard', g);
    ride(s, r, 'wise', g); assert(C.finish(s, r, g).rank >= 1);
  }
});
const race = (i, id = 'pref', tac = 'guard') => { const s = C.newGame('青木', 'climb'), g = gen(i); return [s, C.start(s, id, C.lineup(s, id), tac, g), g]; };
test('信頼が低いと指示を聞かず、高いとよく聞く', () => { const [s, r] = race(1), m = C.by(s, r.line.ace); m.trust = 5; const a = C.hears(s, r, 'ace', 'go'); m.trust = 90; assert(C.hears(s, r, 'ace', 'go') > a + .3); });
test('大会：脚は見込みの通りに減り、差は見込みの±5秒に収まる。集団は全部の学校を1度ずつ含む', () => {
  let off = 0; for (let i = 1; i <= 200; i++) {
    const [s, r, g] = race(i, i % 2 ? 'pref' : 'nat'); while (r.i < r.beats.length && C.alive(r).length) {
      C.enter(r, g); const G = C.groups(r); assert(G.length <= 5 && G[0].gap === 0); assert.equal(new Set(G.flatMap(x => x.names)).size, r.power.length + 1);
      const [k, h] = choose(s, r, 'rough', g), p = { save: C.look(s, r, k, 'save'), keep: C.look(s, r, k, 'keep'), go: C.look(s, r, k, 'go') }, w = C.gap(r), v = C.pull(s, r, k, h, g), q = p[v.how]; assert.equal(v.heard, v.how === h);
      for (const x in q.legs) assert.equal(r.legs[x], q.legs[x]); assert.equal(v.d, C.gap(r) - w); if (C.gap(r) > -15) assert(Math.abs(v.d - q.d) <= 6, v.d + ' ' + q.d); if (v.last) assert(r.legs[k] === 0); if (!v.heard) off++;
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
test('日程の札：数字の日に止まり、その日のことが起きる。札の練習はよく伸び、手札はいつも4枚', () => {
  for (let i = 1; i <= 60; i++) { const s = C.newGame('青木', 'read'), g = gen(i); for (; s.t < 24; C.next(s)) { C.open(s, g); assert(s.hand.length === 4 && s.road[s.t].length === 3 && new Set(s.hand.map(c => c.n)).size > 1); const c = s.hand[0], d = C.play(s, 0); assert(d.k === c.k && d.d === s.road[s.t][c.n - 1] && s.hand.length === 3); assert(d.d === 'rain' || d.d === 'exam' || C.dayRate(s, c.k) >= 1.3); } }
  const s = C.newGame('青木', 'read'), m = s.team[0], tech = () => C.outlook(s, m, 'tech', 'mid').gain.tech, climb = () => C.outlook(s, m, 'climb', 'mid').gain.power, a = tech(), b = climb(); s.day = { n: 1, k: 'sprint', d: 'rain' }; assert(tech() > a && climb() < b); s.day = null;
});
test('2人組：同じ練習をすると仲がぐっと深まり、45を越えた回は合わせ技が主役になる', () => {
  const s = C.newGame('青木', 'read'), g = gen(2), all = k => Object.fromEntries(s.team.map(m => [m.id, k])); s.pair = ['ace', 'kusunoki']; s.bond['ace-kusunoki'] = 40; const p = C.together(s, { ...all('flat'), ace: 'climb' }, 'ace'); assert.equal(p.kusunoki, 'climb'); assert(C.paired(s, p));
  const o = C.train(s, p, 'low', g); assert(s.bond['ace-kusunoki'] >= 50); assert(o.star.type === 'duo' && o.star.with === 'kusunoki'); C.retire(s); assert.equal(s.pair, null);
});
test('監督の声は1度だけ。必ず届き、脚が戻る。機材は合う区間で効く。受け継いだ技は力になる', () => {
  const [s, r, g] = race(5); for (const k in r.legs) r.legs[k] = 50; C.by(s, r.line.w1).trust = 0; C.shout(r); assert(r.legs.w1 === 58 && C.hears(s, r, 'w1', 'go') === 1); C.shout(r); assert.equal(r.legs.w1, 58); C.pull(s, r, 'w1', 'save', g); assert(C.hears(s, r, 'w1', 'go') < 1);
  r.beats[r.i] = R.BEATS.find(b => b.ab === 'climb'); r.gear = 'aero'; const a = C.look(s, r, 'mt', 'keep'); r.gear = 'light'; const b = C.look(s, r, 'mt', 'keep'); assert(b.d < a.d && b.legs.mt > a.legs.mt);
  r.gear = 'aero'; r.line.brk = 'kijima'; r.legs.brk = 90; const x = C.look(s, r, 'brk', 'keep').d; C.inherit(s, 'ace', 'kijima'); assert.equal(C.look(s, r, 'brk', 'keep').d, x); r.line.ace = 'kijima'; r.legs.ace = 60; const y = C.lookEnd(s, r, null, false).d; C.by(s, 'kijima').heir = null; assert(y < C.lookEnd(s, r, null, false).d);
});
test('工夫を1つでもやめると、成績が落ちる', () => { const rk = () => { const l = run('smart'); return ['pref', 'rookie', 'spring'].reduce((a, id) => { const x = l.filter(s => best(s, id)); return a + x.reduce((p, s) => p + best(s, id), 0) / x.length; }, 0); }, a = rk(); for (off of ['card', 'duo', 'voice', 'gear', 'heir']) { const b = rk(); assert(b > a, off + ' ' + a + ' ' + b); } off = ''; });
test('大会：仲の良さは、隣どうしだけが効く', () => { const s = C.newGame('青木', 'climb'), l = { ace: 'ace', mt: 'iguchi', w1: 'hayase', w2: 'togawa', brk: 'kusunoki' }, a = C.link(s, l); s.bond['ace-hayase'] = 90; assert.equal(C.link(s, l), a); assert(C.link(s, { ...l, mt: 'hayase', w1: 'iguchi' }) !== a); });
test('声かけ：月に1人、3回で終わり、特技か変化が付いて効く。3年生は引退まで5回', () => {
  const s = C.newGame('青木', 'climb'), m = C.by(s, 'ace'), r = C.start(s, 'pref', C.lineup(s, 'pref'), 'push', gen(1)), at = () => -C.look(s, r, 'ace', 'keep').d - C.lookEnd(s, r, null, false).d; r.line = { ace: 'ace' }; r.legs = { ace: 80 }; r.beats[0] = R.BEATS.find(b => b.ab === 'climb');
  assert.equal(C.talkers(s).length, 0); s.t = 1; assert.equal(C.talkers(s).length, 8); assert.equal([0, 1, 2, 3, 4, 5, 6, 7, 8, 9].filter(t => C.talkers({ ...s, t }).length).length, 5);
  const o = T.TALK.ace.steps[2].opts; C.talk(s, 'ace', T.TALK.ace.steps[0].opts[0]); C.talk(s, 'ace', T.TALK.ace.steps[1].opts[0]); assert(!m.got); const a = at(); C.talk(s, 'ace', o.find(x => x.get === 'skill')); assert.equal(m.got, 'skill'); assert(at() > a); assert(!C.talkers(s).includes(m));
  const h = () => C.hears(s, r, 'ace', 'go'), x = h(); m.got = 'heart'; assert(h() > x); m.fatigue = 70; const risk = C.outlook(s, m, 'climb', 'high').risk; m.got = null; assert(C.outlook(s, m, 'climb', 'high').risk > risk);
});
test('卒業の日：引退まで残った3年生だけが来て、渡した後輩の力が伸びる', () => {
  const s = C.newGame('青木', 'climb'); s.left.push({ id: 'iguchi', why: '退部', t: 6 }); s.team = s.team.filter(m => m.id !== 'iguchi'); C.retire(s); assert.deepEqual(C.grads(s), ['ace']);
  const m = C.by(s, 'kijima'), b = { ...m.base }; C.give(s, 'ace', 'kijima'); assert(m.base.power > b.power && m.base.mind > b.mind);
});
test('同じ練習で仲が深まり、休むと疲れが抜ける', () => { const s = C.newGame('青木', 'climb'), b = C.bond(s, 'hayase', 'togawa'); C.by(s, 'ace').fatigue = 60; C.train(s, { hayase: 'tech', togawa: 'tech', ace: 'rest' }, 'mid', gen(2)); assert(C.bond(s, 'hayase', 'togawa') > b); assert(C.by(s, 'ace').fatigue < 40); });
test('札：毎回1〜2人。良い札は消え、悪い札は2回続けて見逃すとけが・退部の話になる', () => {
  for (let i = 1; i <= 60; i++) year(i, 'rough', 'climb', s => { assert(s.cards.length <= 2); for (const c of s.cards) assert(C.by(s, c.id)); });
  for (let i = 1; i <= 200; i++) { const s = C.newGame('青木', 'climb'); C.open(s, gen(i)); assert(s.cards.length >= 1 && s.cards.length <= 2); const p = C.answer(s, C.auto(s)); if (s.cards.length < 2) assert(C.answers(s, s.cards[0], p)); }
  const s = C.newGame('青木', 'climb'), g = gen(5), work = Object.fromEntries(s.team.map(m => [m.id, 'read'])), t = () => C.train(s, work, 'low', g);
  s.cards = [{ id: 'togawa', type: 'hurt', n: 1 }, { id: 'ashida', type: 'ask', k: 'sprint', n: 1 }]; assert.equal(t().hurt.length, 0); assert.deepEqual(s.cards, [{ id: 'togawa', type: 'hurt', n: 2 }]);
  const v = t(); assert.deepEqual(v.hurt, ['togawa']); assert.equal(v.star.type, 'hurt'); assert.equal(s.cards.length, 0); assert.equal(C.by(s, 'togawa').hurt, 2);
  s.cards = [{ id: 'kijima', type: 'mood', n: 2 }]; C.train(s, { ...work, kijima: 'tech' }, 'low', g); assert(C.low(s).id === 'kijima');
});
test('札：つかみかけに応えると、力が大きく伸びて主役になる', () => {
  const s = C.newGame('青木', 'read'), b = C.by(s, 'kijima').base.power; s.cards = [{ id: 'kijima', type: 'spark', k: 'climb', n: 1 }];
  const v = C.train(s, { kijima: 'climb' }, 'high', () => 0); assert(C.by(s, 'kijima').base.power > b + 4); assert.equal(v.star.type, 'spark'); assert(v.star.to > v.star.from); assert.equal(s.cards.length, 0);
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
  for (const m of T.TEAM) { const c = T.CARD[m.id]; for (const k of ['ask', 'spark', 'hurt', 'mood', 'pair']) assert(c[k] && c[k].length <= 16, m.id + ' ' + k); for (const k of ['spark', 'ok', 'care', 'hurt', 'up', 'pair', 'back']) assert(c.done[k], m.id + ' ' + k); }
  for (const m of T.TEAM) { const p = T.PEOPLE[m.id]; assert(p.gift.every(k => C.BASE[k]) && p.likes.every(k => C.MENU[k]) && p.solo.length === 2, m.id); }
});
