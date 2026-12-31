// OB の線の点検。ティー・ねらい所・旗・砂・道の真ん中が、線の内側にあるか。線が引けているか。外の球が OB になるか
const fs = require('fs'), path = require('path');
new Function(fs.readFileSync(path.join(__dirname, '../../assets/golf/phys.js'), 'utf8') + `
let n = 0; const bad = [];
HOLES.forEach((_, i) => {
  setHole(i); if (!hasOB()) return; n++;
  if ([[0, 0], HOLE.aim, ...PINS, ...SANDS.map(s => [s.x, s.f]), ...road].some(p => isOB(...p))) bad.push(i + '番：内側のはずの所が OB');
  if (obLine().length < 20) bad.push(i + '番：線が短い');
  const s = launch({ x: LAND.x1 - 10, y: 50, f: LAND.f1 / 2 }, PI / 2, 0, 1, 1, 0, 0, [0, 0]); if (settle(s, PINS[0]) !== 'ob') bad.push(i + '番：土地の外へ出ても OB にならない');
});
if (bad.length || n < 100) { console.error(bad.join(' / ') || 'OB のあるホールが少ない', n); throw new Error('OB'); }
console.log('OB のあるホール', n, 'どれもよし');
`)();
