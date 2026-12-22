// ゲームの決まりを自動で遊んで確かめる: node --test tool/core_test.mjs （BAL=1 で勝率も出す）
import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
const C = createRequire(import.meta.url)('../assets/game/core.js');
const seeded = n => () => ((n = (n * 16807) % 2147483647) - 1) / 2147483646;

function play(rng, style) {
  const s = C.newGame('', C.pickOf(rng, Object.keys(C.TYPES)), rng);
  for (s.month = 4; s.month <= 8; s.month++) {
    const main = C.TYPES[s.type].ab, focus = s.fatigue > 55 ? 'rest' : style === 'random' ? C.pickOf(rng, Object.keys(C.AB)) : C.pickOf(rng, ['climb', 'climb', main, 'stam', 'flat']);
    C.train(s, focus, style === 'random' ? C.pickOf(rng, ['low', 'mid', 'high']) : 'mid', rng, s.month === 7 ? 2 : 1);
    C.apply(s, C.pickOf(rng, C.pickOf(rng, C.EVENTS[s.month]).opts).fx);
    const id = C.raceOf(s); if (!id) continue;
    const r = C.startRace(s, id), race = C.RACES[id]; let last = {}, res = {};
    for (const b of [...race.beats, ...(race.final ? [race.final] : [])]) {
      const all = b.opts.filter(o => C.able(s, o)); assert.ok(all.length >= 2, race.name + b.q);
      const want = style === 'support' ? all.filter(o => o.job) : style === 'self' ? all.filter(o => o.disobey || !o.job) : all;
      last = C.pickOf(rng, want.length ? want : all); const p = C.chance(s, r, last, 'mid');
      assert.ok(p > 0 && p < 1); res = C.decide(s, r, last, r.legs > 45 ? 'mid' : 'low', rng);
      if (!last.mode) assert.ok(res.text); assert.ok(r.legs >= 0);
    }
    const f = C.finish(s, r, last, res.ok, rng);
    assert.ok(Number.isInteger(f.me) && f.me >= 1 && f.me <= race.field, JSON.stringify(f));
    if (f.ace) assert.notEqual(f.ace, f.me);
  }
  for (const v of [...Object.values(s.ab), ...Object.values(s.bond), s.fatigue, s.form, s.trust]) assert.ok(v >= 0 && v <= 100);
  return s;
}
const run = (style, n = 1500) => { const a = []; for (let i = 0; i < n; i++) a.push(play(seeded(i * 7919 + 11), style)); return a; };
const rate = (a, f) => a.filter(f).length / a.length;

test('どの遊び方でも最後まで進み、選び方で結果が変わる', () => {
  const R = Object.fromEntries(['support', 'self', 'random'].map(k => [k, run(k)]));
  const q = k => rate(R[k], s => s.qualified), win = (k, i, key) => rate(R[k], s => s.results[i][key] === 1);
  if (process.env.BAL) for (const k in R) console.log(k, '市民20位', rate(R[k], s => s.results[0].good).toFixed(2), '予選通過', q(k).toFixed(2), '予選: 先輩1位', win(k, 1, 'ace').toFixed(2), '自分1位', win(k, 1, 'me').toFixed(2),
    '全国入賞', rate(R[k].filter(s => s.qualified), s => s.results[2].good).toFixed(2), '全国 自分1位', rate(R[k].filter(s => s.qualified), s => s.results[2].me === 1).toFixed(2), '先輩1位', rate(R[k].filter(s => s.qualified), s => s.results[2].ace === 1).toFixed(2), '「お前が行け」', rate(R[k], s => s.trust >= 50 && s.bond.ace >= 40).toFixed(2));
  assert.ok(q('support') > q('self') + .1, '先輩を支えるほうが予選を通りやすい');
  assert.ok(q('support') < .9 && q('self') > .1);
  assert.ok(win('self', 1, 'me') < .3);
});
test('同じ乱数なら同じ結果になる', () => assert.deepEqual(play(seeded(5), 'random'), play(seeded(5), 'random')));
