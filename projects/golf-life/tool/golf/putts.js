// パットの読みが必ず終わるか。node tool/golf/putts.js（約20秒）
// 0.52 までは、池へ転がり込む線を試すと止まらず、試合が固まることがあった（火山の2つ目のホールで、2000回に1回ほど）
const fs = require('fs'), path = require('path');
new Function(fs.readFileSync(process.argv[2] ?? path.join(__dirname, '../../assets/golf/phys.js'), 'utf8').replace('function advance(', 'let steps = 0;\nfunction advance(s, dt, pin) { if (++steps > 3e5) throw new Error("終わらない"); return advance1(s, dt, pin); }\nfunction advance1(') + `
let n = 0, bad = 0;
const at = (i, pin, x, f) => { if (surf(x, f) !== 'green') return; steps = 0; n++; try { plan({ x, f, y: height(x, f) }, false, pin, [0, 0], { read: 1 }); } catch (e) { bad++; console.log(i, x.toFixed(1), f.toFixed(1), pin.join(), e.message); } };
setHole(31); for (let x = -22.4; x < -21.4; x += .2) for (let f = 177.4; f < 178.4; f += .2) at(31, PINS.find(p => p[0] === 2 && p[1] === 179.4) ?? PINS[0], x, f);
HOLES.forEach((h, i) => { setHole(i); for (const pin of PINS) for (const r of [8, 20]) { const a = i + r; at(i, pin, pin[0] + r * sin(a), pin[1] + r * cos(a)); } });
console.log(n + 'か所、終わらない ' + bad + 'か所'); if (bad) process.exit(1);`)();
