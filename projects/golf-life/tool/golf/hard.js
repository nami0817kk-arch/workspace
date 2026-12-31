// 難しいホール（name のあるもの）が、ふつうのホールより何打むずかしいか。ほかの選手の打数に足す hard の元。node tool/golf/hard.js [回数]
const fs = require('fs'), path = require('path'), N = +process.argv[2] || 60, only = process.argv[3]; // 3つ目にホールの番号（base なら、ふつうのホールだけ）。分けて並べて回すと速い
new Function('N', 'only', fs.readFileSync(path.join(__dirname, '../../assets/golf/phys.js'), 'utf8') + `
const A = { pow: 1.13, tight: 1.25, spin: 1.15, read: .5, touch: .3, wild: .45, slip: .9, gear: [{}, {}, {}, {}, {}], lv: [2, 2, 2], wind: 4 };
const one = (i, N) => { let t = 0, wet = 0; setHole(i); for (let j = 0; j < N; j++) { const pin = PINS[j % 3], wind = newWind(4); let b = { x: 0, f: 0, y: height(0, 0) }, n = 0; while (n < PAR + 5) { const o = aiShot(b, !n || b.tee, pin, wind, A, 50), s = fire(b, o, A, n && !b.tee ? surf(b.x, b.f) : 'tee', wind); n++; const e = settle(s, pin); if (e === 'cup') break; if (e === 'ob') { b.tee = n < 2 || b.tee; n++; continue; } if (e === 'water') { n++; wet++; continue; } b = { x: s.x, f: s.f, y: s.y, sink: sinkOf(s) }; } t += n - PAR; } return [t / N, wet / N]; };
const base = { 3: [], 4: [], 5: [] }, hard = []; HOLES.forEach((h, i) => { if (h.name) hard.push(i); else if (i > 14 && i % 2 && (!only || only === 'base')) base[h.par].push(one(i, N / 4)[0]); });
const mean = p => total(base[p]) / base[p].length; if (!only || only === 'base') for (const p of [3, 4, 5]) console.log('ふつうのパー' + p, mean(p).toFixed(2));
for (const i of hard) { if (only && +only !== i) continue; const [v, w] = one(i, N); setHole(i); console.log(i, HOLE.name, 'パー' + PAR, round(hypot(GREEN.x, GREEN.f)) + 'ヤード', '平均', v.toFixed(2), '池', w.toFixed(2), '差', (v - mean(PAR)).toFixed(2), 'いまの hard', HOLE.hard, PINS.every(p => surf(...p) === 'green') ? '' : '旗がグリーンの外', surf(...HOLE.aim)); }
`)(N, only);
