// ゲームの決まりを自動で遊んで確かめる: node --test tool/core_test.mjs （BAL=1 で勝率も出す）
import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { existsSync } from 'node:fs';
const need = createRequire(import.meta.url), C = need('../assets/game/core.js'), K = need('../assets/game/career.js');
const seeded = n => () => ((n = (n * 16807) % 2147483647) - 1) / 2147483646;
const pick = C.pickOf, menus = Object.keys(C.MENU), sum = a => a.reduce((x, y) => x + y, 0);

/* 練習の選び方。smart=見込みと疲れを見て選ぶ light=軽い練習だけ random=でたらめ rest=休むだけ */
function choose(s, rng, how) {
  if (how === 'rest') return ['rest', 'low'];
  if (how === 'random') return rng() < 1 / 7 ? ['rest', 'low'] : [pick(rng, menus), pick(rng, ['low', 'mid', 'high'])];
  if (how === 'light') return s.fatigue > 60 ? ['rest', 'low'] : [pick(rng, menus), 'low'];
  if (how === 'aim' && s.aim) {   // 冬の目標だけを狙う
    const a = s.aim, c = a.base ? C.price(s, a.base) : 0, all = menus.flatMap(m => (a.count === 'high' ? ['high'] : ['low', 'mid', 'high']).map(p => { const v = C.outlook(s, m, p); return [m, p, a.count === 'high' ? -v.risk : a.count ? v.who.length * 10 - v.risk * 30 : sum(v.pt.map((q, i) => c[i] ? q / c[i] : 0)) * (1 - v.risk)]; }));
    if (!(s.fatigue > 78)) return all.sort((x, y) => y[2] - x[2])[0]; return ['rest', 'low'];
  }
  const soon = (s.half === 1 || s.pro) && C.raceOf(s), all = menus.flatMap(m => (soon ? ['low', 'mid'] : ['low', 'mid', 'high']).map(p => { const v = C.outlook(s, m, p); const w = Object.values(s.pt).map(q => 1.25 / (1 + q / 70)); return [m, p, sum(v.pt.map((q, i) => q * w[i])) * (1 - v.risk * 1.3) - (v.after - s.fatigue) * .42]; }));
  const best = all.sort((a, b) => b[2] - a[2])[0]; return best[2] < 13 || soon && s.fatigue > 45 ? ['rest', 'low'] : best;
}
/* レースの選び方: support=支える self=自分だけ勝ちに行く random=でたらめ */
const STYLES = { support: ['smart', 'support'], self: ['smart', 'self'], light: ['light', 'support'], random: ['random', 'random'], rest: ['rest', 'support'], aim: ['aim', 'support'] };
function play(rng, style, plan = 'plain') {
  const [how, ride] = STYLES[style], s = C.newGame('', pick(rng, Object.keys(C.TYPES)), rng, plan); s.roles = []; s.seen = { omen: 0, dnf: 0, skill: 0, read: [], beats: [], final: [] }; s.wins = { bet: 0, hit: 0, arcs: 0, rest: 0, hurt: 0 };
  const talk = (e, who) => {
    const q = style === 'random' ? pick(rng, e.opts) : e.opts.find(o => o.bet && C.odds(s, o) >= .5) || e.opts.find(o => !o.bet) || e.opts[0], o = style === 'random' || q.bet ? q : pick(rng, e.opts.filter(o => !o.bet)), r = { ...C.settle(s, o, rng), then: o.then };
    assert.ok(r.r); if (r.ok !== undefined) { s.wins.bet++; s.wins.hit += r.ok; } C.meet(s, who, e.ti);
    if (r.then) talk(r.then, r.then.who);
  };
  for (;;) {
    if (!s.half && s.month === 12) { s.aimed = pick(rng, [0, 1, 2]); s.aim = C.aims(s)[s.aimed]; }
    C.gather(s, rng); const list = C.inviteList(s); if (how === 'smart' && list.length) C.invite(s, list.sort((a, b) => C.bondOf(s, b) - C.bondOf(s, a))[0]);
    const [m, p] = choose(s, rng, how), t = C.train(s, m, p, rng); s.wins.rest += t.rest; s.wins.hurt += t.hurt;
    let told = false;
    if (!s.half) { const c = C.planEvent(s), e = c && c.only ? null : C.mainEvent(s, rng); if (c) { talk(c, c.who); if (c.cut) s.f.cut = true; } if (e) talk(e, e.who); told = !!(c || e); }
    if (s.half && s.month === 1) { const v = C.closeAim(s); s.wins['aim' + s.year] = [s.aimed, v.ok]; told = true; }
    const tl = told ? null : C.taleOf(s); if (tl) { C.twist(s, tl, pick(rng, ['a', 'b'])); told = true; }
    if (!told) { const k = C.arcOf(s, t.who, rng); if (k) { talk(C.nextArc(s, k), k); C.closeArc(s, k); s.wins.arcs++; } else { const b = C.betOf(s, rng); if (b) talk(b, b.who); } }
    if (how === 'aim' && s.aim && s.aim.base) while (s.base[s.aim.base] < s.aim.to && C.buy(s, 'ab', s.aim.base)); else C.autoBuy(s);
    if (s.half) { const id = C.raceOf(s); if (id) race(s, id, rng, ride); C.unlock(s); }
    for (const v of [...Object.values(s.base), ...Object.values(s.ab), ...Object.values(s.bond), s.fatigue, s.form, s.trust]) assert.ok(v >= 0 && v <= 100, 'range ' + v);
    for (const v of Object.values(s.pt)) assert.ok(Number.isInteger(v) && v >= 0, 'pt ' + v);
    C.nextHalf(s);
    if (s.year === 3 && s.month === 9) return s;
  }
}
function race(s, id, rng, style, short) {
  const r = C.startRace(s, id, rng, short), R = C.RACES[id]; let last = {}, res = {};
  if (r.role) s.roles.push(s.year + r.role);
  for (let b; (b = C.nextBeat(s, r));) {
    const all = b.opts.filter(o => C.able(s, r, o)); assert.ok(all.length >= 2, R.name + b.q + r.role); const place = C.placeOf(s, r); assert.ok(place >= 1 && place <= R.field);
    if (b.final) s.seen.final.push(place); if (b.omen) s.seen.omen++;
    if (all[0].tac || all[0].plan || b.omen) { const o = style === 'random' ? pick(rng, all) : all[0].tac ? all.reduce((a, o) => o.v > a.v ? o : a) : b.omen ? all[0] : rng() < .7 ? all.find(o => o.plan === r.plan) : pick(rng, all); const q = C.decide(s, r, o, 'low', rng); assert.ok(q.text); if (o.plan) s.seen.read.push(r.mark); continue; }
    const want = r.role === 'ace' ? all.filter(o => o.mode !== 'lead') : style === 'support' ? all.filter(o => o.job) : style === 'self' ? all.filter(o => o.disobey || !o.job) : all;
    const use = want.length ? want : all;
    last = style === 'random' ? pick(rng, use) : use.reduce((a, o) => C.chance(s, r, o, 'mid') + rng() * .4 > C.chance(s, r, a, 'mid') + rng() * .4 ? o : a);
    const p = C.chance(s, r, last, 'mid'); assert.ok(p > 0 && p < 1);
    s.seen.beats.push(b.q); if (last.skill) s.seen.skill++;
    res = C.decide(s, r, last, r.legs > 45 ? 'mid' : 'low', rng);
    if (!last.mode) assert.ok(res.text); assert.ok(r.legs >= 0 && !(r.team < 0));
  }
  const f = C.finish(s, r, last, res.ok, rng);
  const v = C.review(r, f); if (r.role !== 'sub' && r.trace.length) { assert.ok(v.key && v.why, R.name); if (v.why === 'lack') assert.ok(v.key.need > v.key.have, R.name + JSON.stringify(v.key)); s.seen.why = [...s.seen.why || [], v.why]; }
  if (f.dnf) { s.seen.dnf++; assert.equal(f.me, undefined); }
  assert.ok(f.me === undefined || Number.isInteger(f.me) && f.me >= 1 && f.me <= R.field, JSON.stringify(f));
  if (f.ace) assert.notEqual(f.ace, f.me);
}
/* 卒業してから引退まで。how は練習、ride はレースの選び方 */
function career(s, path, rng, style, stop = 41) {
  const [how, ride] = STYLES[style], any = a => pick(rng, a); s.pro = null; K.begin(s, path, rng); s.track = []; s.dice = { heal: 0, back: 0, goal: [0, 0], deals: 0, low: 0, none: 0 };
  const talk = e => { const o = style === 'random' ? any(e.opts) : e.opts.find(o => o.bet && C.odds(s, o) >= .55) || any(e.opts.filter(o => !o.bet)); assert.ok(C.settle(s, o, rng).r); };
  for (let end = false; !end;) {
    const P = s.pro;
    if (P.q === 0) { K.winter(s); K.open(s); const peaks = any(K.PEAKS); K.schedule(s, peaks, [], rng); K.setGoal(s, how === 'smart' ? +(rng() < .5) : any([0, 1])); K.spend(s, how === 'smart' ? ['massage', 'coach', 'camp', 'food'].filter(() => rng() < .7) : []); }
    K.open(s); C.gather(s, rng); const l = C.inviteList(s); if (how === 'smart' && l.length) C.invite(s, l[0]);
    const [m, p] = choose(s, rng, how), t = C.train(s, m, p, rng); C.autoBuy(s);
    if (t.hurt) { const heal = how !== 'random' && P.scar > 0 || rng() < .5; if (heal) s.dice.heal++; else s.dice.back++; if (K.mend(s, heal, rng).over) end = true; }
    if (K.low(s)) { s.dice.low++; s.mind += 20; }
    const f = K.fate(s) || K.event(s, rng); if (f && f.opts) talk(f); C.autoBuy(s);
    if (P.race) { race(s, P.race, rng, ride, P.short); const o = s.results.at(-1); assert.ok(o.pro); K.gainFrom(s, o); if (o.dnf && rng() < .5) K.mend(s, true, rng); }
    for (const v of [...Object.values(s.base), ...Object.values(s.ab), ...Object.values(s.bond), s.fatigue, s.form, s.trust, s.mind]) assert.ok(v >= 0 && v <= 100, 'range ' + v); assert.ok(s.money >= 0 && Number.isInteger(s.money), 'money ' + s.money);
    if (P.q === 3) {
      s.track.push([s.year, power(s), C.overall(s), P.tier, P.role, P.scar]); const lv = P.goal.lv, g = K.judge(s); if (g.ok) s.dice.goal[lv]++;
      if (s.year >= stop) break;
      if (K.yearEnd(s)) { P.agent = any([0, 1, 2]); const list = K.market(s, rng); s.dice.deals++; let d = list[0]; if (d) for (let i = 0; i < 3 && d; i++) { const q = K.asks(s, d); if (rng() < .3) break; const pr = K.askOdds(s, d, q[0]); assert.ok(pr > 0 && pr < 1); if (K.haggle(s, d, any(q), rng).lost) d = null; } if (!d) { s.dice.none++; if (s.year >= 33) break; d = K.small(s); } K.join(s, d); }
      if (s.year >= 33 && rng() < .25) break;
    }
    K.next(s);
  }
  s.pro.q = 3; K.open(s); s.pro.race = 'bye'; s.pro.peak = true; race(s, 'bye', rng, ride); s.life = K.life(s); s.titled = K.titleOf(s); assert.ok(K.voices(s).length >= 2 && K.voices(s).every(v => v.line)); return s;
}
const run = (style, n = 600, plan) => { const a = []; for (let i = 0; i < n; i++) a.push(play(seeded(i * 7919 + 11), style, plan)); return a; };
const rate = (a, f) => a.length ? a.filter(f).length / a.length : 0, mean = (a, f) => sum(a.map(f)) / a.length;
const power = s => sum(Object.values(s.ab)) / 6, res = (s, id) => s.results.find(o => o.id === id);
function report(name, a) {
  const avg = f => mean(a, f).toFixed(1), pc = f => Math.round(rate(a, f) * 100);
  console.log(`\n[${name}] 能力 ${avg(power)} 最高 ${avg(s => Math.max(...Object.values(s.ab)))} 特技 ${avg(s => s.own.length)}（金${avg(s => s.own.filter(i => s.gold.includes(i)).length)}） 癖 ${avg(s => s.bad.length)} 信頼 ${avg(s => s.trust)} 支えた点 ${avg(s => s.support)} 余り ${avg(s => sum(Object.values(s.pt)))}`);
  console.log(` 休み ${avg(s => s.wins.rest)} けが ${avg(s => s.wins.hurt)} 賭け ${avg(s => s.wins.bet)}（当たり ${avg(s => s.wins.hit)}） 人の話 ${avg(s => s.wins.arcs)} 最後まで ${avg(s => Object.keys(s.arc).filter(k => s.arc[k] >= C.ARC[k].length).length)}人`);
  console.log(' 短いレース% ' + ['may', 'rookie', 'spring1', 'region2', 'city', 'spring2', 'region3'].map(i => pc(s => (res(s, i) || {}).good)).join(' '));
  console.log(` 不運 ${avg(s => s.seen.omen)}回 棄権 ${mean(a, s => s.seen.dnf).toFixed(2)}回 特技の選択 ${avg(s => s.seen.skill)}回 読み当たり ${pc(s => s.seen.read.filter(x => x > 0).length * 2 > s.seen.read.length)}% 最後の前の順位 ${avg(s => sum(s.seen.final) / (s.seen.final.length || 1))} 場面の種類 ${avg(s => new Set(s.seen.beats).size)}`);
  for (const y of [1, 2, 3]) { const n = y > 1 ? y : '', nat = a.filter(s => res(s, 'nat' + n)), q = f => Math.round(rate(nat, s => f(res(s, 'nat' + n))) * 100);
    console.log(` ${y}年 県予選: エース${pc(s => s.roles.includes(y + 'ace'))}% 補欠${pc(s => s.roles.includes(y + 'sub'))}% 通過${pc(s => res(s, 'pref' + n).good)}% | 全国: 入賞${q(o => o.good)}% 自分1位${q(o => o.me === 1)}% 仲間1位${q(o => o.ace === 1)}%`); }
  const why = a.flatMap(s => s.seen.why), cnt = {}; why.forEach(w => { cnt[w] = (cnt[w] || 0) + 1; }); console.log(' 振り返り% ' + Object.entries(cnt).map(([k, n]) => k + Math.round(n / why.length * 100)).join(' ') + ' | 冬の目標の達成% ' + [1, 2].map(y => [0, 1, 2].map(i => { const l = a.map(s => s.wins['aim' + y]).filter(x => x[0] === i); return Math.round(l.filter(x => x[1]).length / l.length * 100); }).join('/')).join(' ') + ` | 特性の話 ${avg(s => Object.keys(s.twist).length)}`);
  console.log(` 進路: 欧州${pc(s => C.offers(s).europe)}% 国内プロ${pc(s => C.offers(s).pro)}% 三枝がプロ${pc(s => s.f.ace === 'pro')}%`);
}

test('どの遊び方でも3年間進み、選び方で結果が変わる', () => {
  const R = Object.fromEntries(['support', 'self', 'light', 'random'].map(k => [k, run(k)])), q = k => rate(R[k], s => res(s, 'pref').good);
  if (process.env.BAL) { for (const k in R) report(k, R[k]); for (const p of ['few', 'strong', 'close', 'nocoach']) report('support / ' + p, run('support', 300, p)); }
  const v = k => mean(R[k], power);
  assert.ok(Math.abs(v('support') - 60) < 3, '考えて鍛えると60くらい ' + v('support')); assert.ok(Math.abs(v('random') - 50) < 3, 'でたらめだと50くらい ' + v('random')); assert.ok(Math.abs(v('light') - 45) < 3, '軽い練習だけだと45くらい ' + v('light'));
  assert.ok(q('support') > q('self') + .1, '1年は先輩を支えるほうが予選を通りやすい'); assert.ok(q('support') < .9 && q('self') > .08);
  const europe = k => rate(R[k], s => C.offers(s).europe);
  assert.ok(europe('support') > europe('light') + .2 && europe('support') < .75, '鍛えたほうが欧州に近い ' + europe('support'));
  const skills = mean(R.support, s => s.own.length); assert.ok(skills > 4 && skills < 10, '特技の数 ' + skills);
  const all = [...Object.values(R).flat(), ...run('rest', 60)];
  for (const r of ['1ace', '2ace', '3ace', '3sub']) assert.ok(all.some(s => s.roles.includes(r)), r + ' になる人がいる');
  for (const id in C.SKILLS) if (!C.SKILLS[id].pro) assert.ok(all.some(s => s.open.includes(id)), 'だれも覚えられない特技 ' + id);
});
test('部の事情が変わっても最後まで進み、廃部の話では遠征が消えることがある', () => {
  for (const p in C.CASES) for (const st of ['support', 'random']) run(st, 40, p);
  const a = run('random', 80, 'close'); assert.ok(a.some(s => s.f.cut && !res(s, 'city') && !res(s, 'spring2'))); assert.ok(a.some(s => !s.f.cut && res(s, 'city')));
});
test('冬の目標は、狙えば半分以上届き、何もしなければほとんど届かない', () => {
  const pct = (a, y, i) => { const l = a.map(s => s.wins['aim' + y]).filter(x => x[0] === i); return l.filter(x => x[1]).length / l.length; }, a = run('aim', 300), b = run('light', 200);
  for (const y of [1, 2]) for (const i of [0, 1, 2]) { if (process.env.BAL) console.log('冬の目標', y, i, Math.round(pct(a, y, i) * 100) + '%'); assert.ok(pct(a, y, i) > .4 && pct(a, y, i) < .97, y + '年 ' + i + ' ' + pct(a, y, i)); assert.ok(pct(b, y, i) < .3); }
});
test('同じ乱数なら同じ結果になる', () => assert.deepEqual(play(seeded(5), 'random'), play(seeded(5), 'random')));
test('経験点が足りないものは買えず、買うとちょうど減る', () => {
  const s = C.newGame('', 'climb', seeded(3)); assert.equal(C.buy(s, 'ab', 'power'), false); assert.equal(C.buy(s, 'skill', 'last'), false);
  s.pt = { leg: 200, body: 200, head: 200 }; assert.equal(C.buy(s, 'skill', 'last'), false, '教わっていない特技は買えない');
  C.teach(s, 'hayase'); const c = C.skillCost(s, 'last'); assert.ok(C.buy(s, 'skill', 'last')); assert.equal(s.pt.leg, 200 - c[0]); assert.equal(C.buy(s, 'skill', 'last'), false, '2回は買えない');
});
test('無くした特技に使った経験点は、前の版の保存を読むときに返る', () => {
  const s = C.newGame('', 'climb', seeded(4)); s.own = ['slope', 'spin']; s.pt = { leg: 1, body: 2, head: 3 }; C.upgrade(s); assert.deepEqual(s.own, ['spin']); assert.deepEqual(s.pt, { leg: 51, body: 16, head: 3 }); C.upgrade(s); assert.equal(s.pt.leg, 51);
  for (const id in C.SKILLS) assert.ok(C.KINDS[C.SKILLS[id].kind], id);
});
test('場面の強さは育てた力2つの平均で、前の版の保存からも近い値で引き継ぐ', () => {
  const s = C.newGame('', 'climb', seeded(6)), a = s.ab.flat; s.pt = { leg: 99, body: 99, head: 99 }; C.buy(s, 'ab', 'speed'); assert.equal(s.ab.flat, a + .5);
  const old = { climb: 71, flat: 55, sprint: 48, stam: 66, tech: 52, read: 58 }, p = C.newGame('', 'climb', seeded(7));
  Object.assign(p, { ab: { ...old }, start: { climb: 34, flat: 28, sprint: 27, stam: 30, tech: 25, read: 29 }, talent: ['climb', 'read'], known: ['read'], gift: 'clutch' }); delete p.base; delete p.trait; delete p.found;
  C.upgrade(p); for (const k in old) assert.ok(Math.abs(p.ab[k] - old[k]) < 4, k + p.ab[k]); assert.equal(p.trait.ride, 'clutch'); assert.deepEqual(p.known, ['judge']); assert.deepEqual(p.found, ['body', 'ride']);
});
test('特性は3種類から1つずつ。どれも人に付き、遊ぶうちに分かる', () => {
  const a = run('support', 150), has = new Set(a.flatMap(s => Object.values(s.trait))); for (const id in C.TRAITS) { assert.ok(has.has(id), id); assert.ok(C.TRAITS[id].slot === 'body' || C.TRAITS[id].say, id); }
  assert.ok(rate(a, s => s.found.length === 3) > .95);
  if (process.env.BAL) { const all = run('support', 1500); for (const id in C.TRAITS) { const b = all.filter(s => Object.values(s.trait).includes(id)); console.log(C.TRAITS[id].name, b.length, '能力', mean(b, power).toFixed(1), '全国3位以内', Math.round(rate(b, s => C.offers(s).europe) * 100) + '%'); } }
});
test('文章のもれ: 人の絵・札の置き換え・選んだ結果がそろっている', () => {
  const files = n => existsSync(new URL('../assets/game/' + n + '.jpg', import.meta.url));
  for (const k in C.PEOPLE) assert.ok(files(k), k);
  const cases = Object.values(C.CASES).flatMap(c => Object.values(c.ev).flat()), events = [...Object.values(C.MAIN).flat(), ...Object.values(C.ARC).flat(), ...C.BETS, ...cases].flatMap(function f(e) { return [e, ...e.opts.filter(o => o.then).flatMap(o => f(o.then))]; });
  for (const id in C.TRAITS) { const e = C.TALE[id], T = C.TRAITS[id]; assert.ok(files('bg_' + e.bg) && (!e.who || C.PEOPLE[e.who]) && e.opts.map(o => o.w).join('') === 'ab' && T.a[1] && T.b[1], id); for (const k of ['race', 'win', 'lose', 'month']) assert.ok(C.REACT[id][k], id + k); }
  const s = C.newGame('', 'climb', seeded(1)), keys = new Set([...Object.keys(s.ab), ...Object.keys(s.bond), ...Object.keys(C.PT), 'trust', 'fatigue', 'form', 'knee']);
  for (const e of events) {
    assert.ok(files('bg_' + e.bg), e.ti + e.bg); assert.ok(e.ti && e.lines.length && e.opts.length >= 2); if (e.who) assert.ok(C.PEOPLE[e.who], e.ti);
    for (const o of e.opts) for (const x of o.bet ? [o.win, o.lose] : [o]) { assert.ok(x.r && x.fx, e.ti); for (const k in x.fx) assert.ok(keys.has(k), e.ti + k); if (x.teach) assert.ok(C.skillOf(x.teach)); if (x.bad) assert.ok(C.BAD[x.bad]); }
  }
  const known = /\{(?!me\}|A\}|R\}|C\}|N\})[^}"]*\}/;
  const lines = v => typeof v === 'string' ? [v] : v && typeof v === 'object' ? Object.values(v).flatMap(lines) : [];
  for (const t of [...events, ...Object.values(C.RACES), ...Object.values(C.TALE), ...Object.values(C.REACT), ...Object.values(C.WINTER)].flatMap(lines)) assert.ok(!known.test(t), t);
});

/* 卒業後 */
const PATHS = ['univ', 'pro', 'europe'], live = (style, n, stop) => { const a = []; for (let i = 0; i < n; i++) { const g = seeded(i * 7919 + 11), s = play(g, style); a.push(career(s, PATHS[i % 3], g, style, stop)); } return a; };
function tell(name, a) {
  const pc = f => Math.round(rate(a, f) * 100), at = (s, y) => s.track.find(t => t[0] === y), avg = f => mean(a, f).toFixed(1); console.log(`\n[卒業後 ${name}] 引退 ${avg(s => s.year)}歳`);
  for (const p of ['univ', 'home', 'young']) { const l = a.filter(s => s.track[0][3] === p); console.log(' ' + p + ' ' + [18, 20, 22, 25, 28, 31, 34, 37].map(y => { const q = l.map(s => at(s, y)).filter(Boolean); if (!q.length) return ''; const n = {}; q.forEach(t => { n[t[3]] = (n[t[3]] || 0) + 1; }); return `${y}:${mean(q, t => t[1]).toFixed(0)}/${mean(q, t => t[2]).toFixed(0)}(${Object.entries(n).map(([k, v]) => k + Math.round(v / q.length * 100)).join(' ')} ace${Math.round(rate(q, t => t[4] === 'ace') * 100)} sub${Math.round(rate(q, t => t[4] === 'sub') * 100)})`; }).join(' ')); }
  const big = a.flatMap(s => s.results.filter(o => o.pro)), by = {}; big.forEach(o => { const k = o.id + (o.short ? '短' : ''), x = by[k] = by[k] || [0, 0, 0, 0, 0]; x[0]++; x[1] += o.me === 1; x[2] += o.mode === 'lead' && o.ace === 1; x[3] += o.good; x[4] += !!o.dnf; });
  console.log(' 大会 ' + Object.entries(by).map(([k, x]) => `${k} ${x[0]}回 勝${Math.round(x[1] / x[0] * 100)} 送${Math.round(x[2] / x[0] * 100)} 達${Math.round(x[3] / x[0] * 100)}`).join(' | '));
  console.log(` 優勝 ${avg(s => s.life.wins)} 送り出し優勝 ${avg(s => s.life.lead)} 3大ツール優勝あり ${pc(s => s.life.tours)}% 世界選手権 ${pc(s => s.life.palm.sekai)}% 区間 ${avg(s => s.life.stages)} 支えた ${avg(s => s.support)} 名声 ${avg(s => s.pro.fame)} お金 ${avg(s => s.money)} 古傷 ${avg(s => s.pro.scar)} 治す ${avg(s => s.dice.heal)} 目標 ${avg(s => s.dice.goal[0])}/${avg(s => s.dice.goal[1])} 声なし ${avg(s => s.dice.none)} 心が重い ${avg(s => s.dice.low)} 特技 ${avg(s => s.own.length)}`);
  const n = {}; a.forEach(s => { n[s.titled.name] = (n[s.titled.name] || 0) + 1; }); console.log(' 呼び名 ' + Object.entries(n).sort((x, y) => y[1] - x[1]).map(([k, v]) => k + Math.round(v / a.length * 100)).join(' '));
}
test('卒業後も、どの道・どの遊び方でも引退まで進む', () => {
  const R = Object.fromEntries(['support', 'self', 'light', 'random'].map(k => [k, live(k, 150)])); if (process.env.BAL) for (const k in R) tell(k, R[k]);
  const all = Object.values(R).flat(), at = (k, y) => mean(R[k].filter(s => s.track.some(t => t[0] === y)), s => s.track.find(t => t[0] === y)[1]), tour = k => rate(R[k], s => s.life.tours), win = k => { const l = R[k].flatMap(s => s.results.filter(o => o.pro && C.RACES[o.id].lvl === 4)); return l.filter(o => o.me === 1).length / l.length; };
  assert.ok(Math.abs(at('support', 30) - 78) < 4, '考えて鍛えると、全盛期は78くらい ' + at('support', 30)); assert.ok(Math.abs(at('random', 30) - 69) < 4, 'でたらめだと69くらい ' + at('random', 30));
  assert.ok(win('support') > .12 && win('support') < .35, '大レースの勝率 ' + win('support')); assert.ok(tour('random') > .03 && tour('random') < .35, 'でたらめでも、まれに3大ツールを勝つ ' + tour('random'));
  assert.ok(mean(all, s => s.life.lead) > 1); assert.ok(all.some(s => s.pro.scar) && all.some(s => s.dice.none) && all.some(s => s.dice.low));
  const names = new Set(all.map(s => s.titled.id)); assert.ok(names.size >= 15, '呼び名の種類 ' + names.size);
  for (const k of ['soma', 'victor', 'matteo', 'boss']) assert.ok(all.some(s => s.open.includes(C.skillOf(k))), k + ' の特技');
  for (const [k, f] of Object.entries(K.T.FATE)) for (const w in f) if (!['soma', 'victor', 'boss'].includes(k)) assert.ok(all.some(s => s.fate[k] === w), k + ' が ' + w + ' になる人がいる');
});
test('けがで選手生活が終わるのは、古傷を抱えたまま早く戻りつづけたときだけ', () => {
  const s = C.newGame('', 'climb', seeded(9)); K.begin(s, 'pro', seeded(9)); for (let i = 0; i < 50; i++) assert.ok(!K.mend(s, true, seeded(i + 1)).over); assert.equal(s.pro.scar, 0);
  let n = 0; for (; !K.mend(s, false, seeded(n * 31 + 7)).over; n++) assert.ok(n < 99); assert.equal(s.pro.scar, 5);
});
test('お金は足りる分だけ使え、交渉は断られ続けると流れる', () => {
  const g = seeded(12), s = play(g, 'support'); K.begin(s, 'pro', g); K.open(s); s.money = 500; K.spend(s, ['coach', 'house', 'home']); assert.equal(s.money, 0); assert.deepEqual(s.pro.boost, ['coach']); assert.equal(s.pro.house, false);
  s.pro.agent = 0; let lost = 0; for (let i = 0; i < 200; i++) { const d = K.market(s, g)[0]; for (let j = 0; j < 3; j++) if (K.haggle(s, d, 'pay', g).lost) { lost++; break; } } assert.ok(lost > 5 && lost < 150, '流れた回数 ' + lost);
});
test('2周目は、前の人生から受けつぐ', () => {
  const g = seeded(21), a = career(play(g, 'random'), 'pro', g, 'random'); a.pro.gift = 2; const o = JSON.parse(JSON.stringify(K.legacy(a)));
  const ob = K.inherit(C.newGame('', 'climb', seeded(3)), 'ob', o), kid = K.inherit(C.newGame('', 'climb', seeded(3)), 'kid', o); assert.ok(ob.pt.leg >= 64 && ob.pt.body >= 64); assert.equal(kid.trait.body, o.body); assert.ok(kid.talent.includes(o.talent) && kid.known.includes(o.talent));
  const up = s => { const t = s.trust; C.trusted(s, 5); return s.trust - t; }; kid.trust = ob.trust; assert.ok(up(kid) > up(ob)); kid.month = 5; assert.ok(K.heirEvent(kid)); kid.half = 1; assert.equal(K.heirEvent(kid), null);
});
test('卒業後の文章のもれ', () => {
  const file = n => existsSync(new URL('../assets/game/' + n, import.meta.url)), Q = need('../assets/game/prorace.js'), s = C.newGame('', 'climb', seeded(1)); K.begin(s, 'europe', seeded(1));
  const keys = new Set([...Object.keys(s.ab), ...Object.keys(s.bond), ...Object.keys(C.PT), 'trust', 'fatigue', 'form', 'mind', 'money']);
  const all = [...K.T.EVENTS, K.T.CHILD, ...Object.values(K.T.HEIR).flatMap(h => Object.values(h.ev))]; assert.equal(new Set(K.T.EVENTS.map(e => e.ti)).size, K.T.EVENTS.length);
  for (const e of all) { assert.ok(file('bg_' + e.bg + '.jpg'), e.ti + e.bg); assert.ok(!e.who || C.PEOPLE[e.who], e.ti); assert.ok(e.opts.length >= 2); for (const o of e.opts) for (const x of o.bet ? [o.win, o.lose] : [o]) { assert.ok(x.r, e.ti); for (const k in x.fx) assert.ok(keys.has(k), e.ti + k); if (x.teach) assert.ok(C.skillOf(x.teach), e.ti); if (o.bet) assert.ok(o.bet.ab in s.ab, e.ti); } }
  for (const [k, R] of Object.entries(Q.RACES)) { assert.ok(file('bg_' + R.bg + '.jpg') && C.PEOPLE[R.foe] && R.w >= 0 && R.climb && R.final, k); }
  for (const t in K.TIER) for (const k of [K.TIER[t].captain]) assert.ok(K.T.LEAD[k], k); for (const k of ['hayase', 'asahina', 'rival']) assert.ok(K.T.LEAD[k]);
  const lines = v => typeof v === 'string' ? [v] : v && typeof v === 'object' ? Object.values(v).flatMap(lines) : [], known = /\{(?!me\}|A\}|R\}|C\}|N\}|OB\}|TITLE\})[^}"]*\}/;
  for (const t of [...all, ...Object.values(Q.RACES), ...Q.POOL, Q.TOUR, K.T.FATE, K.T.LEAD].flatMap(lines)) assert.ok(!known.test(t), t);
});
