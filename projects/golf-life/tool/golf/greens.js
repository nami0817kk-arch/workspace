// 起伏の点検。全部のホール×旗3つ×空もようで、旗のまわりが急すぎないか、球が必ず止まるか、すすめどおりに打てば入るか、2打目から旗が丘に隠れないかを見る
// node tool/golf/greens.js   （1分ほど。だめな所があれば、その行を出して失敗で終わる）
const fs = require('fs'), path = require('path');
new Function(fs.readFileSync(path.join(__dirname, '../../assets/golf/phys.js'), 'utf8') + `;
const kinds = Array(KINDS).fill(0), bad = []; let n = 0, sunk = 0, worst = 0;
for (const sky of ['noon', 'snow', 'rain']) { setWeather(sky); for (let i = 0; i < HOLES.length; i++) { setHole(i); if (sky === 'noon') kinds[WAVE.kind]++;
  for (const [j, pin] of PINS.entries()) {
    const g = hypot(...slope(...pin)); worst = max(worst, g); if (g > .09) bad.push('旗のまわりが急 ' + [i, j, g.toFixed(3)]);
    for (let k = 0; k < 2; k++) {
      const d = 5 + k * 5, a = i + j * 2 + k * 3, b = { x: pin[0] - d * sin(a), f: pin[1] - d * cos(a) }; if (rad(GREEN, b.x, b.f) > .92 || surf(b.x, b.f) !== 'green') continue; b.y = height(b.x, b.f);
      const p = plan(b, false, pin, { x: 0, f: 0 }, {}); n++; sunk += p.score < .1;
      const s = roll(b, p.a + .05, p.reach * 1.2); let t = 0; while (!['stop', 'cup'].includes(advance(s, 1 / 60, pin)) && t < 40) t += 1 / 60; if (t >= 40) bad.push('球が止まらない ' + [sky, i, j]);
    }
  } } }
let spots = 0, hid = 0;
for (let i = 0; i < HOLES.length; i++) { setHole(i); if (PAR > 3) for (const pin of PINS) for (const p of road) {
  const d = hypot(pin[0] - p[0], pin[1] - p[1]), y0 = height(...p) + 2.3, y1 = height(...pin) + 2.4; if (d < 60 || d > 230 || surf(...p) !== 'fair') continue; spots++;
  for (let k = 2; k < d - 3; k += 2) if (height(lerp(p[0], pin[0], k / d), lerp(p[1], pin[1], k / d)) > lerp(y0, y1, (k + 4) / (d + 4))) { hid++; break; }
} }
console.log('2打目から旗が隠れる', (hid / spots * 100).toFixed(1) + '%'); if (hid / spots > .04) bad.push('旗が丘に隠れすぎる');
console.log('起伏の種類ごとの数', kinds.join(' '), '／旗のまわりの傾き 最大', worst.toFixed(3), '／すすめどおりで入る', (sunk / n * 100).toFixed(1) + '%');
if (sunk / n < .95) bad.push('すすめどおりに打っても入らない'); if (bad.length) { console.log(bad.join('\\n')); process.exit(1); }
`)();
