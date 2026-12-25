// node --test tool/core_test.mjs　　BAL=1 で、遊び方ごとの成績が出る
import { test } from 'node:test'; import assert from 'node:assert'; import { createRequire } from 'node:module';
const req = createRequire(import.meta.url), C = req('../assets/game/core.js'), T = req('../assets/game/story.js'), R = req('../assets/game/races.js');
const gen = n => { let x = n * 7919 + 1; for (let i = 0; i < 9; i++) x = x * 16807 % 2147483647; return () => ((x = x * 16807 % 2147483647) - 1) / 2147483646; };
/* 1年を通す。smart=考える人（おまかせ＋札に応える＋見込みの高い指示＋信頼の届く返事） lazy=軽い練習だけ rough=全部でたらめ */
function year(seed, how, spec = 'climb', see = () => {}) {
  const g = gen(seed), s = C.newGame('青木', spec), any = a => a[Math.floor(g() * a.length)];
  for (; s.t < 24; C.next(s)) {
    C.open(s, g); const p = how === 'smart' ? (s.t % 3 ? 'mid' : 'high') : how === 'lazy' ? 'low' : any(Object.keys(C.POWER));
    C.train(s, how === 'rough' ? Object.fromEntries(s.team.map(m => [m.id, any(Object.keys(C.MENU))])) : how === 'smart' ? C.answer(s, C.auto(s, p)) : C.auto(s, p), p, g); see(s);
    const id = C.raceAt(s.t, s);
    if (!id) { const e = C.eventOf(s, g); if (e) { const w = o => o.hard ? (C.sure(s, e, o) ? 9 : -9) : 0, l = C.choices(s, e); C.settle(s, e, how === 'smart' ? l.reduce((a, o) => w(o) > w(a) ? o : a) : any(l)); } }
    else {
      const ids = C.riders(s, id).map(m => m.id).sort(() => g() - .5), line = how === 'rough' ? Object.fromEntries(Object.keys(C.SLOT).map((k, i) => [k, ids[i] || null])) : C.lineup(s, id), r = C.start(s, id, line, how === 'rough' ? any(Object.keys(C.TACTIC)) : 'push', g);
      for (const b of r.beats) { const l = C.opts(r, b), v = o => C.chance(s, r, o, b.final) * C.hears(s, r, o) * (o.ok[0] - o.ng[0]) + o.ng[0]; if (l.length) C.decide(s, r, how === 'smart' ? l.reduce((a, o) => v(o) > v(a) ? o : a) : any(l), g, b.final); }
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
    for (const b of r.beats) { const l = C.opts(r, b); assert(l.every(o => r.line[o.s])); if (l.length) C.decide(s, r, l[0], g, b.final); } assert(C.finish(s, r, g).rank >= 1);
  }
});
test('信頼が低いと指示を聞かず、高いとよく聞く', () => { const s = C.newGame('青木', 'climb'), r = C.start(s, 'pref', C.lineup(s, 'pref'), 'push', gen(1)), o = R.FINAL.opts[1], m = C.by(s, r.line.ace); m.trust = 5; const a = C.hears(s, r, o); m.trust = 90; assert(C.hears(s, r, o) > a + .3); });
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
  for (const b of [...R.BEATS, R.FINAL]) { assert(b.opts.length >= 3 && new Set(b.opts.map(o => o.ab)).size > 1, b.ti); for (const o of b.opts) assert(C.SLOT[o.s] && C.AB[o.ab] && o.ok.length === 2 && o.ng.length === 2, b.ti); }
  for (const m of T.TEAM) { const c = T.CARD[m.id]; for (const k of ['ask', 'spark', 'hurt', 'mood', 'pair']) assert(c[k] && c[k].length <= 16, m.id + ' ' + k); for (const k of ['spark', 'ok', 'care', 'hurt', 'up', 'pair', 'back']) assert(c.done[k], m.id + ' ' + k); }
  for (const m of T.TEAM) { const p = T.PEOPLE[m.id]; assert(p.gift.every(k => C.BASE[k]) && p.likes.every(k => C.MENU[k]) && p.solo.length === 2, m.id); }
});
