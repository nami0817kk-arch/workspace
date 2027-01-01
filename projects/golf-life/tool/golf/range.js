// 月の練習で、何球目がどれだけ決まるかを測る。node tool/golf/range.js [1つにつき回す月の数] [疲れ 0〜3] [腕のミリ秒。省くと3つとも]
// 出る数字は、腕（ミリ秒）と場所ごとに、球の番号ごとの 出来の平均（点）と、外した割合（％）。腕の差は、cups.dart の打ち手（range.dart）の数字の元
const fs = require('fs'), path = require('path'), src = f => fs.readFileSync(path.join(__dirname, '../../assets/golf', f), 'utf8');
new Function("N", "tired", "sds", src('phys.js') + `let b, pin, s, sw, from, club, shots, sky = 'noon', cfg; const dPin = (o = b) => hypot(pin[0] - o.x, pin[1] - o.f), $ = () => ({}), run = () => {}, tell = () => {};
` + src('range.js') + `
const open = HOLES.flatMap((h, i) => h.par > 3 && !h.ice ? [i] : []);
for (const sd of sds) for (const place in R_PLACE) { const row = Array.from({ length: 9 }, () => [0, 0, 0]);
  for (let n = 0; n < N; n++) {
    setHole(pick(open)); const me = { ...plain, wild: 1 }, tight = 1; cfg = { me, range: { unit: 1, tired, ease: .94, names: {}, cost: {}, waza: {}, need: [6, 16], fresh: [] } }; Object.defineProperty(me, 'tight', { get: () => tight * rWindow(), enumerable: true });
    R = { hole: 0, place, marks: [], sure: {}, pot: {}, hits: {}, arts: [], over: false };
    while (!R.over && R.marks.length < 9) { const i = R.marks.length, tee = place === 'tee', wind = newWind(4); pin = pick(PINS); b = rangeSpot(place, i, pin); shots = tee ? 0 : 1; const o = aiShot(b, tee, pin, wind, me, sd); club = o.club;
      from = { ...b, lie: tee ? 'tee' : surf(b.x, b.f) }; sw = { ...o, side: 0, back: 0 }; rShot = { club, putt: club === PUTT, tee, lie: from.lie, d: dPin(), p: o.p, q: o.q, sink: b.sink ?? 0, slope: place === 'slope', deep: place === 'deep', sky, prev: R.marks.at(-1) ?? 1, n: i };
      const t = fire(b, sw, me, from.lie, wind), e = settle(t, pin), m = rGrade(rShot, t, e === 'cup', e === 'water' || e === 'ob'), c = row[i]; c[0]++; c[1] += R_PT[m]; c[2] += !m; R = rJudge(R, rShot, m).r; } }
  console.log(String(sd).padStart(4), place.padEnd(6), row.map(([n, p, x]) => (p / n).toFixed(1).padStart(4) + '(' + String(round(x / n * 100)).padStart(2) + '%)').join(' ')); }`)(+process.argv[2] || 30, +process.argv[3] || 0, process.argv[4] ? [+process.argv[4]] : [60, 100, 160]);
