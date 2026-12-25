// node --test tool/core_test.mjs　　BAL=1 で、遊び方ごとの成績が出る
import { test } from 'node:test'; import assert from 'node:assert'; import { createRequire } from 'node:module';
const req = createRequire(import.meta.url), C = req('../assets/game/core.js'), T = req('../assets/game/story.js'), R = req('../assets/game/races.js');
const gen = n => { let x = n * 7919 + 1; for (let i = 0; i < 9; i++) x = x * 16807 % 2147483647; return () => ((x = x * 16807 % 2147483647) - 1) / 2147483646; };
/* 考える人の指示：見込み×聞く見込み×得を、残る（相手の様子しだい）と比べる */
function wise(s, r, l) {
  const G = C.groups(r), i = G.findIndex(g => g.us), sg = g => g ? g.names.reduce((a, n) => a + (r.sign[n]?.[0] || 0), 0) : 0, v = o => {
    const p = C.chance(s, r, o) * C.hears(s, r, o); if (o.k === 'final') return p * (o.ok[0] - o.ng[0]); if (o.k === 'stay') return sg(G[i]) - sg(G[i - 1]) + 2;
    return o.k === 'solo' ? p * 12 - 5 : p * (o.to ? G[i].gap - G[i - 1].gap + 4 : 8) - 7; };
  return l.reduce((a, o) => v(o) > v(a) ? o : a);
}
/* 1年を通す。smart=考える人（おまかせ＋札に応える＋見込みの高い指示＋信頼の届く返事） lazy=軽い練習だけ rough=全部でたらめ */
function year(seed, how, spec = 'climb', see = () => {}) {
  const g = gen(seed), s = C.newGame('青木', spec), any = a => a[Math.floor(g() * a.length)];
  for (; s.t < 24; C.next(s)) {
    C.open(s, g); const q = how === 'rough' ? [...C.talkers(s), null] : C.talkers(s).sort((a, b) => (s.talk[b.id] || 0) - (s.talk[a.id] || 0)), w = how === 'rough' ? any(q) : q[0]; if (w) C.talk(s, w.id, any(T.TALK[w.id].steps[s.talk[w.id] || 0].opts)); // 話しかけた子を、続けて最後まで聞く
    const p = how === 'smart' ? (s.t % 3 ? 'mid' : 'high') : how === 'lazy' ? 'low' : any(Object.keys(C.POWER));
    C.train(s, how === 'rough' ? Object.fromEntries(s.team.map(m => [m.id, any(Object.keys(C.MENU))])) : how === 'smart' ? C.answer(s, C.auto(s, p)) : C.auto(s, p), p, g); see(s);
    const id = C.raceAt(s.t, s);
    if (!id) { const e = C.eventOf(s, g); if (e) { const w = o => o.hard ? (C.sure(s, e, o) ? 9 : -9) : 0, l = C.choices(s, e); C.settle(s, e, how === 'smart' ? l.reduce((a, o) => w(o) > w(a) ? o : a) : any(l)); } }
    else {
      const ids = C.riders(s, id).map(m => m.id).sort(() => g() - .5), line = how === 'rough' ? Object.fromEntries(Object.keys(C.SLOT).map((k, i) => [k, ids[i] || null])) : C.lineup(s, id), r = C.start(s, id, line, how === 'rough' ? any(Object.keys(C.TACTIC)) : 'push', g);
      for (const b of r.beats) { C.roll(s, r, g); see(s, r); const l = C.orders(s, r); C.decide(s, r, how === 'smart' ? wise(s, r, l) : any(l), g); }
      C.finish(s, r, g);
    }
    see(s); if (s.t === 9) C.retire(s);
  }
  return s;
}
const N = 400, run = (how, spec) => Array.from({ length: N }, (_, i) => year(i + 1, how, spec)), rate = (l, f) => l.filter(f).length / l.length;
const best = (s, id) => s.results.find(r => r.id === id)?.rank;
if (process.env.BAL) for (const how of ['smart', 'lazy', 'rough']) for (const spec of how === 'smart' ? Object.keys(C.SPEC) : ['climb']) {
  const l = run(how, spec), mean = f => (l.reduce((a, s) => a + f(s), 0) / N).toFixed(1), team = f => mean(s => s.team.reduce((a, m) => a + f(m), 0) / s.team.length);
  console.log(how, spec, '存続', rate(l, s => s.f.keep).toFixed(2), '全国', rate(l, s => s.f.nat).toFixed(2), ['pref', 'rookie', 'spring', 'nat', 'last', 'rec', 'winter'].map(id => { const x = l.filter(s => best(s, id)); return id + ' ' + (x.reduce((a, s) => a + best(s, id), 0) / (x.length || 1)).toFixed(1); }).join(' '), '春優勝', rate(l, s => best(s, 'spring') === 1).toFixed(2),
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
for (const b of r.beats) { C.roll(s, r, g); for (const o of C.orders(s, r)) { assert(C.chance(s, r, o) > 0); assert(C.hears(s, r, o) > 0); } const l = C.orders(s, r); if (l.length) C.decide(s, r, l[0], g); } assert(C.finish(s, r, g).rank >= 1);
  }
});
test('信頼が低いと指示を聞かず、高いとよく聞く', () => { const s = C.newGame('青木', 'climb'), r = C.start(s, 'pref', C.lineup(s, 'pref'), 'push', gen(1)), o = { ...R.FINAL.opts[1], k: 'final' }, m = C.by(s, r.line.ace); m.trust = 5; const a = C.hears(s, r, o); m.trust = 90; assert(C.hears(s, r, o) > a + .3); });
test('大会：集団は全部の学校を1度ずつ含み、追いつけば前の集団に入る', () => {
  let hit = 0; for (let i = 1; i <= 80; i++) {
    const s = C.newGame('青木', 'climb'), g = gen(i), r = C.start(s, i % 2 ? 'pref' : 'nat', C.lineup(s, 'pref'), 'guard', g);
    for (const b of r.beats.slice(0, 3)) {
      C.roll(s, r, g); const G = C.groups(r), me = G.findIndex(x => x.us); assert(G.length <= 5 && G[0].gap === 0); assert.equal(new Set(G.flatMap(x => x.names)).size, r.power.length + 1); G.slice(1).forEach((x, j) => assert(x.gap > G[j].gap));
      const o = C.orders(s, r).find(o => o.k === 'chase'), ahead = me ? G[me - 1].names : null; assert.deepEqual(o.to || null, ahead); const v = C.decide(s, r, o, g);
      if (v.hit) { hit++; const N = C.groups(r).find(x => x.us).names; assert(ahead.every(n => N.includes(n))); assert(v.to <= v.from); }
    }
  } assert(hit > 20, '追いついた回数 ' + hit);
});
test('大会：残れば脚が戻り、引けば引いた人の脚がいちばん減る', () => {
  const run = k => { const s = C.newGame('青木', 'climb'), r = C.start(s, 'pref', C.lineup(s, 'pref'), 'push', gen(4)); C.roll(s, r, gen(5)); for (const x in r.legs) r.legs[x] = 60; C.decide(s, r, C.orders(s, r).find(o => o.k === k), () => 0); return r.legs; };
  assert(Object.values(run('stay')).every(v => v === 65)); const l = run('chase'); assert(l.mt < l.ace && l.ace < 60);
});
test('大会：仲の良さは、隣どうしだけが効く', () => { const s = C.newGame('青木', 'climb'), l = { ace: 'ace', mt: 'iguchi', w1: 'hayase', w2: 'togawa', brk: 'kusunoki' }, a = C.link(s, l); s.bond['ace-hayase'] = 90; assert.equal(C.link(s, l), a); assert(C.link(s, { ...l, mt: 'hayase', w1: 'iguchi' }) !== a); });
test('声かけ：月に1人、3回で終わり、特技か変化が付いて効く。3年生は引退まで5回', () => {
  const s = C.newGame('青木', 'climb'), m = C.by(s, 'ace'), r = C.start(s, 'pref', C.lineup(s, 'pref'), 'push', gen(1)), at = o => C.chance(s, r, { s: 'ace', ab: 'climb', dif: 50, k: 'own' }); r.line = { ace: 'ace' }; r.legs = { ace: 80 };
  assert.equal(C.talkers(s).length, 0); s.t = 1; assert.equal(C.talkers(s).length, 8); assert.equal([0, 1, 2, 3, 4, 5, 6, 7, 8, 9].filter(t => C.talkers({ ...s, t }).length).length, 5);
  const o = T.TALK.ace.steps[2].opts; C.talk(s, 'ace', T.TALK.ace.steps[0].opts[0]); C.talk(s, 'ace', T.TALK.ace.steps[1].opts[0]); assert(!m.got); const a = at(); C.talk(s, 'ace', o.find(x => x.get === 'skill')); assert.equal(m.got, 'skill'); assert(at() > a); assert(!C.talkers(s).includes(m));
  const h = id => C.hears(s, r, { s: 'ace', k: 'final' }), x = h(); m.got = 'heart'; assert(h() > x); m.fatigue = 70; const risk = C.outlook(s, m, 'climb', 'high').risk; m.got = null; assert(C.outlook(s, m, 'climb', 'high').risk > risk);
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
  for (const b of R.BEATS) { assert(C.AB[b.ab] && C.AB[b.solo.ab] && b.stay && b.say.length, b.ti); for (const o of [b.chase, b.solo]) assert(o.ok.includes('{P}') && o.ng && o.cost && o.dif, b.ti); }
  assert(R.FINAL.opts.length === 4); for (const o of R.FINAL.opts) assert(C.SLOT[o.s] && C.AB[o.ab] && o.ok.length === 2 && o.ng.length === 2, o.t);
  for (const id in R.RACES) for (const [n] of R.RACES[id].foes) assert(R.COLOR[n], n);
  for (const m of T.TEAM) { const c = T.CARD[m.id]; for (const k of ['ask', 'spark', 'hurt', 'mood', 'pair']) assert(c[k] && c[k].length <= 16, m.id + ' ' + k); for (const k of ['spark', 'ok', 'care', 'hurt', 'up', 'pair', 'back']) assert(c.done[k], m.id + ' ' + k); }
  for (const m of T.TEAM) { const p = T.PEOPLE[m.id]; assert(p.gift.every(k => C.BASE[k]) && p.likes.every(k => C.MENU[k]) && p.solo.length === 2, m.id); }
});
