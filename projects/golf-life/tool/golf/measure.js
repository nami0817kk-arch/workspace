// 試合の難しさを測る。先に dart run tool/golf/cups.dart 60 > build/cups.json。そのあと node tool/golf/measure.js [組数] [years の番号…]
// 大会の設定は、本物の Life が作ったもの。腕は離す間合いのばらつき（ミリ秒）で、good が上手い人・usual がふつう・new が始めたばかり
const fs = require('fs'), path = require('path'), N = +process.argv[2] || 60, root = path.join(__dirname, '../..'), ages = process.argv.slice(3), CUPS = process.env.CUPS || 'cups'; // CUPS=cups2 なら build/cups2.json（2代目など）を読む
const cups = JSON.parse(fs.readFileSync(root + '/build/' + CUPS + '.json', 'utf8')), HANDS = { good: 60, usual: 100, new: 160 };
// REUSE=1 なら、前に打った3ホールの打数を使い回し、順位と予選の線だけを測り直す（数秒）
const keep = (key, f) => { const p = root + '/build/plays ' + (CUPS === 'cups' ? '' : CUPS + ' ') + key + '.json'; if (process.env.REUSE) return JSON.parse(fs.readFileSync(p, 'utf8')); const v = f(); fs.writeFileSync(p, JSON.stringify(v)); return v; };
new Function('N', 'cups', 'ages', 'HANDS', 'keep', fs.readFileSync(root + '/assets/golf/phys.js', 'utf8') + `
HOLES.forEach((h, i) => { setHole(i); const bad = PINS.filter(p => surf(...p) !== 'green'); console.log(i, 'パー' + PAR, '木', TREES.length, 'ねらい', surf(...HOLE.aim), bad.length ? '旗がグリーンの外 ' + JSON.stringify(bad) : ''); });
// 力学の点検。平らな所で宙を飛ぶ距離が表のとおりか、曲がり・風・打つ所の向きが合っているか
{ const carry = (club, side, back, wind) => { const s = launch({ x: 0, y: 0, f: 0 }, 0, club, 1, 1, side, back, wind), c = { ...s, y: 0 }; while (c.y >= 0) { air(c, 1 / 120, c.y); c.x += c.vx / 120; c.y += c.vy / 120; c.f += c.vf / 120; c.top = max(c.top, c.y); } return c; };
  const ok = (v, t) => { if (!v) throw new Error('力学がおかしい: ' + t); };
  for (let i = 0; i < PUTT; i++) { const n = carry(i, 0, 0, [0, 0]); ok(abs(n.f / CLUBS[i].d - 1) < .02, CLUBS[i].name + ' ' + n.f); ok(carry(i, 1, 0, [0, 0]).x > 1, '右へ曲がる'); ok(carry(i, 0, 0, [0, -5]).f < n.f - 1 && carry(i, 0, 0, [0, 5]).f > n.f + 1, '風'); ok(carry(i, 0, 1, [0, 0]).top > n.top && carry(i, 0, -1, [0, 0]).top < n.top, '打つ所'); }
  for (let i = 0; i < PUTT; i++) { const s = launch({ x: 0, y: 0, f: 0 }, 0, i, 1, 1, 0, 1.5, [0, 0], 'fair', 0, 0, 3); ok(s.w / s.v0 <= CLUBS[i].S * 1.61, '回転が増えすぎる'); } // 0.33 では、力と打つ所が掛け算で増え、50ヤード戻った
}
const obs = [0, 0]; // OB の数（自分・相手）
// 沈みの散らばり。浮いた・半分・埋まった の回数
const sinks = { rough: [0, 0, 0], sand: [0, 0, 0] }, tally = (g, k) => { if (sinks[g]) sinks[g][k < .34 ? 0 : k < .62 ? 1 : 2]++; };
// me は、必殺技のたまり具合と、その日の良かったことを数える
function hole(h, A, sd, me, last) { setHole(h); const pin = PINS[(Math.random() * 3) | 0], wind = newWind(A.wind); let b = { x: 0, f: 0, y: height(0, 0) }, n = 0;
  while (n < PAR + 5) {
    if (!A.sdFoe && (A.flow ??= 0) < -1 && !me.calm) { me.calm = true; A.flow = 0; } const first = !n, tee = first || b.tee, u = A.ult, on = u && (A.sdFoe ? last && !me.used : me.gauge >= 3) && ripe(u.k, first, b, pin); let a = on ? { ...A, on: u } : A; const o = aiShot(b, tee, pin, wind, a, sd);
    if (on) { me.used = true; me.gauge = 0; me.ults++; if (A.sdFoe) o.q = min(o.q, 1); else if (o.q > 1) a = A; } else if (!o.q) me.gauge++; if (!o.q) me.day[1]++; if (!A.sdFoe) A.flow = flowOn(A.flow, o.q);
    const s = fire(b, o, a, tee ? 'tee' : surf(b.x, b.f), wind); n++; const e = settle(s, pin); if (e === 'cup') break; if (e === 'ob') { b.tee = tee; obs[A.sdFoe ? 1 : 0]++; } if (e === 'water' || e === 'ob') { n++; if (!A.sdFoe) A.flow = flowOn(A.flow, 3); continue; }
    const g = surf(s.x, s.f), d = hypot(s.x - pin[0], s.f - pin[1]); if (first && PAR > 3 && (g === 'fair' || g === 'green') && hypot(s.x, s.f) > CLUBS[0].d * farK(A, 0, 'tee') * .85) me.day[0]++; if (o.club !== PUTT && g === 'green' && d < 4) me.day[2]++;
    b = { x: s.x, f: s.f, y: s.y, sink: sinkOf(s) }; tally(g, b.sink); }
  return n - PAR; }
const av = a => (total(a) / a.length).toFixed(1), pct = (a, f) => round(a.filter(f).length / a.length * 100) + '%';
for (const [key, all] of Object.entries(cups)) {
  const [who, year, age] = key.split(' '); if (ages.length && !ages.includes(year)) continue;
  const list = all.slice(0, N), sd = HANDS[who], day = [0, 0, 0]; let ults = 0;
  const play = (c, side) => { setTees(c.tees); LEAN = c.lean; setWeather(c.sky); const me = { gauge: c.gauge, ults: 0, day: [0, 0, 0] }, p = { ...c[side], wind: c.wind, ...(side === 'foe' ? { sdFoe: 1 } : {}) }, r = []; c.holes.forEach((h, k) => { p.final = k === 2; p.sad = r[k - 1] > 0; if (side === 'me' && c.par) p.lead = Math.sign(min(...c.par.slice(1)) - c.par[0] - total(r)); r.push(hole(h, p, side === 'foe' ? p.sd : sd, me, k === 2)); }); if (side === 'me') { me.day.forEach((v, k) => day[k] += v / N); ults += me.ults / N; } return r; };
  const [mine, foes] = keep(key, () => [list.map(c => play(c, 'me')), list.map(c => play(c, 'foe'))]), out = [];
  for (const c of all) for (let i = 0; i < 40; i++) { const m = mine[Math.random() * mine.length | 0], f = foes[Math.random() * foes.length | 0], r = playField(c.rivals, c.holes), base = c.par ?? [];
    if (c.cut != null) out.push({ cut: 1, pass: c.par[0] + total(m) <= c.cut }); else { const v = verdict(m, f, r, base) ?? { champ: +(Math.random() < .5), place: 1 }; out.push({ ...v, gap: base.length ? base[0] - min(...base.slice(1)) : 0 }); } }
  const last = out.filter(o => !o.cut), cut = out.filter(o => o.cut), gaps = last.map(o => o.gap).sort((a, b) => a - b), q = k => gaps[floor(gaps.length * k)];
  console.log(age + '歳 ' + who + '\t優勝' + pct(out, o => o.champ === 0) + ' 相手が優勝' + pct(out, o => o.champ === 1) + ' 5位まで' + pct(out, o => o.place < 6) + ' 首位との差（前の3ホールまで）' + [q(.1), q(.5), q(.9)] + ' 予選の勝負' + pct(out, o => o.cut) + (cut.length ? '（通過' + pct(cut, o => o.pass) + '）' : '') + ' 3ホール 自分' + av(mine.map(total)) + ' 相手' + av(foes.map(total)) + ' 力' + av(all.map(c => total(c.pts) / 3 + 36)) + ' 良かったこと' + day.map(v => v.toFixed(1)) + ' 必殺技' + ults.toFixed(1) + (all[0].lately ? ' 賞金' + av(all.map(c => c.lately)) + '位 権利' + pct(all, c => c.seat) : ''));
}
console.log('OB（自分・相手）', obs.join(' '), '球の沈み（浮いた・半分・埋まった）', JSON.stringify(sinks));`)(N, cups, ages, HANDS, keep);
