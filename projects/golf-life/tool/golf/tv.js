// 旗の側のカメラ（phys.js の tvPlace）の点検。全ホールの旗3つへ、130ヤードほどから打って、切り替わる割合と、計算の長さと、カメラの場所を見る
const fs = require('fs'), path = require('path');
new Function(fs.readFileSync(path.join(__dirname, '../../assets/golf/phys.js'), 'utf8') + `
let n = 0, on = 0, slow = 0; const none = [], bad = [], A = plain;
HOLES.forEach((_, i) => {
  setHole(i); let hit = 0;
  for (const pin of PINS) {
    const f = max(8, pin[1] - 130), x = PAR > 3 ? roadX(f) : 0, b = { x, f, y: height(x, f), sink: 0 }, o = aiShot(b, false, pin, [0, 0], A, 0), s = fire(b, { ...o, q: 0, sign: 1 }, A, 'fair', [0, 0]), was = JSON.stringify(s), t0 = performance.now(), tv = tvPlace(s, b, pin);
    slow = max(slow, performance.now() - t0); n++; if (JSON.stringify(s) !== was) bad.push(i + '番：球が動いてしまう');
    if (!tv) continue; on++; hit++; const [X, Y, F] = tv.at; if (Y < max(SEA, height(X, F)) + 1 || hypot(X - pin[0], F - pin[1]) > 20 || !(tv.t > 0)) bad.push(i + '番：カメラの場所');
  }
  if (!hit) none.push(i);
});
console.log('切り替わる', on, '/', n, '　1つも無いホール', none.join(' ') || 'なし', '　いちばん長い計算', slow.toFixed(1) + 'ミリ秒');
if (bad.length || on < n * .6) { console.error(bad.join(' / ')); throw new Error('旗の側のカメラ'); }
`)();
