// 力ごとの得を測る。node tool/golf/powers.js [1ホールあたりの回数]。伸ばした回数ごとに、力を伸ばさないときより3ホールで何打少ないか
const fs = require('fs'), path = require('path'), root = path.join(__dirname, '../..'), src = f => fs.readFileSync(root + f, 'utf8');
const m = src('/tool/golf/measure.js'), hole = m.slice(m.indexOf('function hole('), m.indexOf('const cup = ')), years = [...src('/lib/game/life.dart').matchAll(/Year\(holes: \[(.*?)\], pow: ([\d.]+).*?sky: '(\w+)'.*?age: (\d+)/g)].map(y => ({ age: +y[4], holes: y[1].split(',').map(Number), pow: +y[2], sky: y[3] }));
const growth = JSON.parse(src('/lib/game/life.dart').match(/const growth = (\[.*?\])/)[1].replace(/([\[ ])\./g, '$10.')), ages = process.argv.slice(3).map(Number);
new Function('N', 'years', 'growth', 'ages', src('/assets/golf/phys.js') + `
const tally = () => {}; ${m.match(/const grow = .*/)[0]}
${hole}
for (const i of ages.length ? ages.map(a => years.findIndex(y => y.age === a)) : [6, 8, 11]) { const y = years[i]; LEAN = .3 + .09 * min(i, 8); setWeather(y.sky); const wind = 2 + .6 * min(i, 8);
  const av = (k, n) => { let t = 0; const lv = [0, 0, 0]; lv[k] = n; const A = { ...plain, ...grow(lv, y.pow), wind }; for (let j = 0; j < N; j++) for (const h of y.holes) t += hole(h, A, 100, { gauge: 0, ults: 0, day: [0, 0, 0] }); return t / N; };
  const base = av(0, 0); console.log(y.age + '歳 そのまま ' + base.toFixed(2) + ' ｜' + ['飛距離', '間合い', '回転'].map((p, k) => p + ' ' + [2, 4, 7].map(n => n + '回 ' + (av(k, n) - base).toFixed(2)).join(' ')).join(' ｜')); }`)(+process.argv[2] || 300, years, growth, ages);
