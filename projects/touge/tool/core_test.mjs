// ゲームの決まりを自動で遊んで確かめる: node --test tool/core_test.mjs （BAL=1 で勝率も出す）
import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { existsSync } from 'node:fs';
const C = createRequire(import.meta.url)('../assets/game/core.js');
const seeded = n => () => ((n = (n * 16807) % 2147483647) - 1) / 2147483646;

/* 遊び方: support=支える self=自分だけ勝ちに行く ace=鍛えてエースを狙う lazy=軽い練習だけ random=でたらめ rest=休むだけ */
function play(rng, style) {
  const s = C.newGame('', C.pickOf(rng, Object.keys(C.TYPES)), rng), main = C.TYPES[s.type].ab; s.roles = [];
  for (;;) {
    const focus = s.fatigue > 55 || style === 'rest' ? 'rest' : style === 'random' ? C.pickOf(rng, Object.keys(C.AB)) : C.pickOf(rng, style === 'ace' ? [main, main, main, 'climb', 'stam', 'read'] : ['climb', 'climb', main, 'stam', 'flat', 'tech', 'read']);
    C.train(s, focus, style === 'random' ? C.pickOf(rng, ['low', 'mid', 'high']) : style === 'lazy' ? 'low' : 'mid', rng, s.month === 7 ? 2 : 1);
    const e = C.mainEvent(s, rng); if (e) { C.apply(s, C.pickOf(rng, e.opts).fx); C.meet(s, e.who, e.ti); }
    if (C.isFree(s)) { const c = C.company(s, rng); assert.ok(c.length); const k = c[0]; C.apply(s, C.pickOf(rng, C.nextArc(s, k).opts).fx); s.arc[k] = (s.arc[k] || 0) + 1; }
    const id = C.raceOf(s); if (id) race(s, id, rng, style);
    for (const v of [...Object.values(s.ab), ...Object.values(s.bond), s.fatigue, s.form, s.trust]) assert.ok(v >= 0 && v <= 100, 'range ' + v);
    if (s.year === 3 && s.month === 9) break;
    C.nextMonth(s);
  }
  return s;
}
function race(s, id, rng, style) {
  const r = C.startRace(s, id, rng), R = C.RACES[id]; let last = {}, res = {};
  if (r.role) s.roles.push(s.year + r.role);
  for (const b of [...C.beatsOf(r), ...(C.finalOf(r) ? [C.finalOf(r)] : [])]) {
    const all = b.opts.filter(o => C.able(s, r, o)); assert.ok(all.length >= 2, R.name + b.q + r.role);
    const want = r.role === 'ace' ? all.filter(o => o.mode !== 'lead') : style === 'support' ? all.filter(o => o.job) : style === 'self' ? all.filter(o => o.disobey || !o.job) : all;
    const use = want.length ? want : all;
    last = style === 'random' ? C.pickOf(rng, use) : use.reduce((a, o) => C.chance(s, r, o, 'mid') + rng() * .4 > C.chance(s, r, a, 'mid') + rng() * .4 ? o : a);
    const p = C.chance(s, r, last, 'mid'); assert.ok(p > 0 && p < 1);
    res = C.decide(s, r, last, r.legs > 45 ? 'mid' : 'low', rng);
    if (!last.mode) assert.ok(res.text); assert.ok(r.legs >= 0 && !(r.team < 0));
  }
  const f = C.finish(s, r, last, res.ok, rng);
  assert.ok(f.me === undefined || Number.isInteger(f.me) && f.me >= 1 && f.me <= R.field, JSON.stringify(f));
  if (f.ace) assert.notEqual(f.ace, f.me);
}
const run = (style, n = 800) => { const a = []; for (let i = 0; i < n; i++) a.push(play(seeded(i * 7919 + 11), style)); return a; };
const rate = (a, f) => a.length ? a.filter(f).length / a.length : 0;

test('どの遊び方でも3年間進み、選び方で結果が変わる', () => {
  const R = Object.fromEntries(['support', 'self', 'ace', 'lazy', 'random'].map(k => [k, run(k)]));
  const res = (s, id) => s.results.find(o => o.id === id), q = (k, n = '') => rate(R[k], s => res(s, 'pref' + n).good);
  if (process.env.BAL) for (const k in R) {
    const a = R[k], avg = f => (a.reduce((x, s) => x + f(s), 0) / a.length).toFixed(1), pc = f => Math.round(rate(a, f) * 100);
    console.log(`\n[${k}] 能力の平均 ${avg(s => Object.values(s.ab).reduce((x, y) => x + y) / 6)} 最高 ${avg(s => Math.max(...Object.values(s.ab)))} 信頼 ${avg(s => s.trust)} 支えた点 ${avg(s => s.support)}`);
    console.log(' 短いレースで目標達成% ' + ['may', 'rookie', 'spring1', 'region2', 'city', 'spring2', 'region3'].map(i => pc(s => res(s, i).good)).join(' '));
    for (const y of [1, 2, 3]) { const n = y > 1 ? y : '', nat = a.filter(s => res(s, 'nat' + n));
      console.log(` ${y}年 県予選: エース${pc(s => s.roles.includes(y + 'ace'))}% 補欠${pc(s => s.roles.includes(y + 'sub'))}% 通過${pc(s => res(s, 'pref' + n).good)}% | 全国: 入賞${Math.round(rate(nat, s => res(s, 'nat' + n).good) * 100)}% 自分1位${Math.round(rate(nat, s => res(s, 'nat' + n).me === 1) * 100)}% 仲間1位${Math.round(rate(nat, s => res(s, 'nat' + n).ace === 1) * 100)}%`); }
    console.log(` 進路: 欧州${pc(s => C.offers(s).europe)}% 国内プロ${pc(s => C.offers(s).pro)}% 三枝がプロ${pc(s => s.f.ace === 'pro')}% 話を最後まで進めた人数${avg(s => Object.keys(s.arc).filter(k => s.arc[k] >= C.ARC[k].length).length)}`);
  }
  assert.ok(q('support') > q('self') + .1, '1年は先輩を支えるほうが予選を通りやすい');
  assert.ok(q('support') < .9 && q('self') > .1);
  const europe = k => rate(R[k], s => C.offers(s).europe);
  assert.ok(europe('ace') > europe('lazy') + .2, '鍛えたほうが欧州に近い');
  assert.ok(europe('ace') < .7 && europe('ace') > .15, '欧州は狭いが届く');
  for (const r of ['1ace', '2ace', '3ace', '3sub']) assert.ok([...Object.values(R).flat(), ...run('rest', 60)].some(s => s.roles.includes(r)), r + ' になる人がいる');
});
test('同じ乱数なら同じ結果になる', () => assert.deepEqual(play(seeded(5), 'random'), play(seeded(5), 'random')));
test('文章のもれ: 人の絵・札の置き換え・選んだ結果がそろっている', () => {
  const files = n => existsSync(new URL('../assets/game/' + n + '.jpg', import.meta.url));
  for (const k in C.PEOPLE) assert.ok(files(k), k);
  const events = [...Object.values(C.MAIN).flat(), ...Object.values(C.ARC).flat()];
  for (const e of events) { assert.ok(files('bg_' + e.bg), e.ti + e.bg); assert.ok(e.ti && e.lines.length && e.opts.length >= 2); for (const o of e.opts) assert.ok(o.r && o.fx, e.ti); }
  const known = /\{(?!me\}|A\}|R\}|C\})[^}"]*\}/;
  const lines = v => typeof v === 'string' ? [v] : v && typeof v === 'object' ? Object.values(v).flatMap(lines) : [];
  for (const t of [...events, ...Object.values(C.RACES)].flatMap(lines)) assert.ok(!known.test(t), t);
});
