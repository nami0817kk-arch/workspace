// 試合の難しさを測る。node tool/golf/measure.js [組数] [年齢…]
// 相手の力は lib/game/life.dart の years から読む。左の数字が自分の腕（離す間合いのばらつき、ミリ秒。60が上手い人）、「波」は優勝が続いた数（life.dart の heat。負は逃した続き）
const fs = require('fs'), path = require('path'), N = +process.argv[2] || 30, root = path.join(__dirname, '../..');
const years = [...fs.readFileSync(root + '/lib/game/life.dart', 'utf8').matchAll(/Year\(holes: \[(.*?)\], pow: ([\d.]+), foe: (\d+), sd: (\d+), foePow: ([\d.]+).*?sky: '(\w+)'(?:, field: (-?[\d.]+))?.*?age: (\d+)/g)].map(m => ({ holes: m[1].split(',').map(Number), pow: +m[2], sd: +m[4], foePow: +m[5], sky: m[6], field: m[7] && +m[7], age: +m[8] }));
if (years.length !== 14) throw new Error('lib/game/life.dart の表が読めない: ' + years.length);
const route = JSON.parse(fs.readFileSync(root + '/lib/game/life.dart', 'utf8').match(/const route = (\[.*?\])/)[1]); // 人生で通る年
const ages = process.argv.slice(3).map(Number);
const growth = JSON.parse(fs.readFileSync(root + '/lib/game/life.dart', 'utf8').match(/const growth = (\[.*?\])/)[1].replace(/([\[ ])\./g, '$10.'));
const life = fs.readFileSync(root + '/lib/game/life.dart', 'utf8'), gains = JSON.parse(life.match(/const gains = (\[\[.*?\]\])/)[1]), [sdHeat, fieldHeat] = life.match(/const sdHeat = \[(.*?)\], fieldHeat = \[(.*?)\]/).slice(1).map(v => v.split(',').map(Number));
new Function('N', 'years', 'ages', 'route', 'growth', 'gains', 'sdHeat', 'fieldHeat', fs.readFileSync(root + '/assets/golf/phys.js', 'utf8') + `
HOLES.forEach((h, i) => { setHole(i); const bad = PINS.filter(p => surf(...p) !== 'green'); console.log(i, 'パー' + PAR, '木', TREES.length, 'ねらい', surf(...HOLE.aim), bad.length ? '旗がグリーンの外 ' + JSON.stringify(bad) : ''); });
// 力学の点検。平らな所で宙を飛ぶ距離が表のとおりか、曲がり・風・打つ所の向きが合っているか
{ const carry = (club, side, back, wind) => { const s = launch({ x: 0, y: 0, f: 0 }, 0, club, 1, 1, side, back, wind), c = { ...s, y: 0 }; while (c.y >= 0) { air(c, 1 / 120, c.y); c.x += c.vx / 120; c.y += c.vy / 120; c.f += c.vf / 120; c.top = max(c.top, c.y); } return c; };
  const ok = (v, t) => { if (!v) throw new Error('力学がおかしい: ' + t); };
  for (let i = 0; i < PUTT; i++) { const n = carry(i, 0, 0, [0, 0]); ok(abs(n.f / CLUBS[i].d - 1) < .02, CLUBS[i].name + ' ' + n.f); ok(carry(i, 1, 0, [0, 0]).x > 1, '右へ曲がる'); ok(carry(i, 0, 0, [0, -5]).f < n.f - 2 && carry(i, 0, 0, [0, 5]).f > n.f + 2, '風'); ok(carry(i, 0, 1, [0, 0]).top > n.top && carry(i, 0, -1, [0, 0]).top < n.top, '打つ所'); }
}
const grow = (lv, pow) => ({ lv, pow: pow * (1 + growth[0] * lv[0]), tight: 1 + growth[1] * lv[1], read: growth[2] * lv[1], spin: 1 + growth[3] * lv[2], touch: growth[4] * lv[2] }); // life.dart の match と同じ
// 沈みの散らばり。浮いた・半分・埋まった の回数
const sinks = { rough: [0, 0, 0], sand: [0, 0, 0] }, tally = (g, k) => { if (sinks[g]) sinks[g][k < .34 ? 0 : k < .62 ? 1 : 2]++; };
// me は、必殺技のたまり具合と、その日の良かったことを数える
function hole(h, A, sd, me, last) { setHole(h); const pin = PINS[(Math.random() * 3) | 0], wind = newWind(A.wind); let b = { x: 0, f: 0, y: height(0, 0) }, n = 0;
  while (n < PAR + 5) {
    const first = !n, u = A.ult, on = u && (A.sdFoe ? last && !me.used : me.gauge >= 3) && ripe(u.k, first, b, pin); let a = on ? { ...A, on: u } : A; const o = aiShot(b, first, pin, wind, a, sd);
    if (on) { me.used = true; me.gauge = 0; me.ults++; if (A.sdFoe) o.q = min(o.q, 1); else if (o.q > 1) a = A; } else if (!o.q) me.gauge++; if (!o.q) me.day[1]++;
    const s = fire(b, o, a, first ? 'tee' : surf(b.x, b.f), wind); n++; const e = settle(s, pin); if (e === 'cup') break; if (e === 'water') { n++; continue; }
    const g = surf(s.x, s.f), d = hypot(s.x - pin[0], s.f - pin[1]); if (first && PAR > 3 && (g === 'fair' || g === 'green') && hypot(s.x, s.f) > CLUBS[0].d * farK(A, 0, 'tee') * .85) me.day[0]++; if (o.club !== PUTT && g === 'green' && d < 4) me.day[2]++;
    b = { x: s.x, f: s.f, y: s.y, sink: sinkOf(s) }; tally(g, b.sink); if (g === 'green' && d < .55) { n++; break; } }
  return n - PAR; }
const cup = (y, make, sd) => { const t = [], day = [0, 0, 0]; let ults = 0; for (let i = 0; i < N; i++) { const me = { gauge: 0, ults: 0, day: [0, 0, 0] }, A = make(i); t.push(y.holes.map((h, k) => hole(h, A, sd, me, k === 2))); me.day.forEach((v, k) => day[k] += v / N); ults += me.ults / N; } return { t, day, ults, av: (t.reduce((a, b) => a + total(b), 0) / N).toFixed(1) }; };
const foeUlt = [null, null, 1, 0, 2];
years.forEach((y, i) => {
  if (ages.length ? !ages.includes(y.age) : !route.includes(i)) return; LEAN = .3 + .09 * min(i, 8); setWeather(y.sky); const wind = 2 + .6 * min(i, 8); // lib/game/life.dart の match と同じ
  const foe = heat => cup(y, () => ({ ...plain, wind, pow: y.foePow, sdFoe: 1, ult: foeUlt[y.foe] !== null ? { k: foeUlt[y.foe] } : null }), y.sd * (1 - sdHeat[+(heat < 0)] * heat)), rivals = heat => y.field === undefined ? [] : [0, 1, 2, 3, 4, 5].map(k => ({ s: y.field + .15 * k - fieldHeat[+(heat < 0)] * heat })); // rivalsOf と同じ6人
  const rate = (m, heat = 0) => { const f = foe(heat), others = rivals(heat); let w = 0, duel = 0, near = 0; for (const a of m.t) for (const b of f.t) { const r = playField(others, y.holes), v = verdict(a, b, r); w += v ? !v.champ : .5; duel += v ? v.champ < 2 : 1; const A2 = a[0] + a[1], top = min(b[0] + b[1], ...r.map(o => o[0] + o[1])); near += abs(A2 - top) < 3; } const q = x => round(x / N / N * 100); return q(w) + '%(他が優勝' + (100 - q(duel)) + ' 最後まで接戦' + q(near) + ')'; };
  // 力 k に打ちこんだ人。日々の3つのうち2つが k で、伸びやすさは k が ◎、次が ○、残りが △（最初の大会のあとは全部 ○）。clubs は、優勝でもらったクラブ
  const n = route.filter(q => q < i).length, clubs = [{}, {}, {}]; if (n > 1) clubs[0] = { d: 1.03, wind: .2 }; if (n > 3) clubs[1] = { tough: .8 }; if (n > 5) clubs[2] = { tight: 1.7 };
  const me = (k, gear) => { const lv = [0, 0, 0], up = (p, by) => lv[p] = min(60, lv[p] + by), of = d => (k + d) % 3; route.filter(q => q <= i).forEach((q, n) => { const young = q < 8 ? 0 : 1; up(of([0, 1, 0, 2][n % 4]), 2 - young); if (q < i) { [0, 1, 2].forEach(d => up(of(d), gains[young][n ? d : 1])); up(of(n % 3 === 2 ? 1 : 0), 2 - young); } }); return { ...plain, wind, ...grow(lv.map(v => v / 8), y.pow), ...(gear ? { gear: clubs } : {}), ult: lv[k] >= 28 ? { k, up: lv[k] >= 54 } : null, pts: lv }; };
  let out = y.age + '歳 力' + me(0).pts + ' 相手 ' + foe(0).av; for (const [sd, heat, gear] of i ? [[60, 0, 1], [60, 2, 1], [100, 0, 0], [100, -2, 0], [160, -3, 0]] : [[60, 0, 0], [100, 0, 0], [160, 0, 0]]) { const m = cup(y, n => me(n % 3, gear), sd); out += ' ｜' + sd + (heat ? '波' + heat : '') + ': ' + m.av + ' 優勝' + rate(m, heat); if (sd === 100 && !heat) out += ' 良かったこと ' + m.day.map(v => v.toFixed(1)) + ' 必殺技' + m.ults.toFixed(1); }
  if (i > 4 && !process.env.QUICK) out += ' ｜得意ごと ' + [0, 1, 2].map(k => rate(cup(y, () => me(k), 100))); console.log(out); }); console.log('球の沈み（浮いた・半分・埋まった）', JSON.stringify(sinks));`)(N, years, ages, route, growth, gains, sdHeat, fieldHeat);
