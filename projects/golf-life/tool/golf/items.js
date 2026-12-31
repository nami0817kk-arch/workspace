// 物と持ち味ごとの得を測る。先に dart run tool/golf/items.dart > build/items.json。そのあと node tool/golf/items.js [1つにつき回すラウンド数] [腕（ミリ秒）] [何番目の組か/組の数]
// 出る数字は、付けていないときより3ホールで何打少ないか（＋が得）と、その誤差
const fs = require('fs'), path = require('path'), root = path.join(__dirname, '../..'), src = f => fs.readFileSync(path.join(root, f), 'utf8'), m = src('tool/golf/measure.js'), hole = m.slice(m.indexOf('function hole('), m.indexOf('const av = '));
new Function('cups', 'N', 'sd', 'part', src('assets/golf/phys.js') + `const tally = () => {}, obs = [0, 0]; ${hole}
// 乱数は、ラウンドとホールごとに同じものから始める（比べる相手と、運をそろえる）
const run = list => Array.from({ length: N }, (_, j) => { const c = list[j % list.length]; setTees(c.tees); LEAN = c.lean; setWeather(c.sky); const A = { ...c.me, wind: c.wind }; let was = 0, t = 0;
  c.holes.forEach((h, k) => { let z = (j * 3 + k) * 7919 + 1; Math.random = () => { z = z * 48271 % 2147483647; return z / 2147483647; }; for (let i = 0; i < 5; i++) Math.random(); A.final = k === 2; A.sad = was > 0; A.lead = j % 3 - 1; t += was = hole(h, A, sd, { gauge: c.gauge, ults: 0, day: [0, 0, 0] }); }); return t; });
const base = {}, [at, all] = part.split('/').map(Number);
Object.keys(cups).filter(k => !k.endsWith('なし')).forEach((key, i) => { if (i % all !== at) return; const s = key.split(' ')[0], b = base[s] ??= run(cups[s + ' なし']), d = run(cups[key]).map((v, j) => b[j] - v), av = total(d) / N;
  console.log(key + '\\t' + av.toFixed(2) + '\\t±' + sqrt(total(d.map(v => (v - av) ** 2)) / N / N).toFixed(2)); });`)(JSON.parse(src('build/items.json')), +process.argv[2] || 200, +process.argv[3] || 100, process.argv[4] || '0/1');
