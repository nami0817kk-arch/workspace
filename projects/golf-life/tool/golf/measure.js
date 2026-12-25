// 試合の難しさを測る。node tool/golf/measure.js [組数]
// 相手の力は lib/game/life.dart の years から読む。左の数字が自分の腕（離す間合いのばらつき、ミリ秒）
const fs = require('fs'), path = require('path'), N = +process.argv[2] || 30, root = path.join(__dirname, '../..');
const years = [...fs.readFileSync(root + '/lib/game/life.dart', 'utf8').matchAll(/Year\(holes: \[(.*?)\], pow: ([\d.]+), foe: (\d+), sd: (\d+), foePow: ([\d.]+)/g)].map(m => ({ holes: m[1].split(',').map(Number), pow: +m[2], sd: +m[4], foePow: +m[5] }));
if (years.length !== 9) throw new Error('lib/game/life.dart の表が読めない: ' + years.length);
new Function('N', 'years', fs.readFileSync(root + '/assets/golf/phys.js', 'utf8') + `
HOLES.forEach((h, i) => { setHole(i); const bad = PINS.filter(p => surf(...p) !== 'green'); console.log(i, 'パー' + PAR, '木', TREES.length, 'ねらい', surf(...HOLE.aim), bad.length ? '旗がグリーンの外 ' + JSON.stringify(bad) : ''); });
function hole(h, A, sd, seen) { setHole(h); const pin = PINS[(Math.random() * 3) | 0], w = Math.random() * 5, t = Math.random() * 6.3, wind = [sin(t) * w, cos(t) * w]; let b = { x: 0, f: 0, y: height(0, 0) }, n = 0;
  while (n < PAR + 5) { const o = aiShot(b, !n, pin, wind, A, sd), s = fire(b, o, A, n ? surf(b.x, b.f) : 'tee', wind); n++; const e = settle(s, pin); if (e === 'cup') break; if (e === 'water') { n++; seen.wet = (seen.wet || 0) + 1; continue; } b = { x: s.x, f: s.f, y: s.y }; if (surf(b.x, b.f) === 'green' && hypot(b.x - pin[0], b.f - pin[1]) < .55) { n++; break; } }
  return n; }
const cup = (y, pow, sd, tight) => { const hs = [], seen = {}, A = { ...plain, pow, tight }; for (let i = 0; i < N; i++) hs.push(y.holes.map(h => hole(h, A, sd, seen))); return { t: hs.map(a => a[0] + a[1] + a[2]), av: [0, 1, 2].map(h => (hs.reduce((a, b) => a + b[h], 0) / N).toFixed(1)).join('/'), wet: seen.wet || 0 }; };
years.forEach((y, i) => { const f = cup(y, y.foePow, y.sd, 1); let out = 10 + i + '歳 相手 ' + f.av + ' 池' + f.wet;
  for (const sd of [60, 100, 160]) { const m = cup(y, y.pow * (1 + .025 * i * .7), sd, 1 + .1 * i * .7); let w = 0; for (const a of m.t) for (const b of f.t) w += a < b ? 1 : a === b ? .5 : 0; out += ' ｜' + sd + ': ' + m.av + ' 勝ち' + round(w / N / N * 100) + '%'; } console.log(out); });`)(N, years);
