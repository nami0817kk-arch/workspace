// 練習場に来た人の3球の勝負・お題を、どれだけ果たせるか。node tool/golf/range_guests.js [回数] [相手の段 0〜5] [腕のミリ秒。省くと3つとも] [duel-near,good-deep のように、測るもの]
// ふつうの腕（100）で五分くらいが目安。頼まれた球（子ども）は、打ち方を自分で選ぶので測らない
const fs = require('fs'), path = require('path'), src = f => fs.readFileSync(path.join(__dirname, '../../assets/golf', f), 'utf8');
new Function('N', 'level', 'sds', 'only', src('phys.js') + `let b, pin, s, sw, from, club, shots, sky = 'noon', cfg; const dPin = (o = b) => hypot(pin[0] - o.x, pin[1] - o.f), $ = () => ({}), run = () => {}, tell = () => {};
` + src('range.js') + `
const open = HOLES.flatMap((h, i) => h.par > 3 && !h.ice ? [i] : []), rnd = Math.random;
for (const sd of sds) for (const [kind, place] of [['duel', 'near'], ['duel', 'tee'], ['duel', 'putt'], ...R_PLACE_KEYS.map(k => ['good', k])].filter(k => !only || only.split(',').includes(k.join('-')))) { let won = 0, even = 0; const mine = [], foes = [];
  for (let n = 0; n < N; n++) { setHole(pick(open)); const me = { ...plain, wild: 1 }; cfg = { me, range: { tired: 0, unit: 1, names: {}, cost: {}, waza: {}, need: [6, 16], fresh: [], hits: {}, guest: { kind, place, need: place === 'deep' ? 3 : 2, level, rolls: [0, 0, 0].map(() => rnd() + rnd() + rnd() - 1.5) } } };
    Object.defineProperty(me, 'tight', { get: () => rWindow(), enumerable: true }); R = { ...rNew(), place };
    for (let i = 0; i < 3; i++) { const tee = place === 'tee', wind = newWind(4); pin = pick(PINS); b = rangeSpot(place, i, pin); shots = tee ? 0 : 1; const o = aiShot(b, tee, pin, wind, me, sd); club = tee ? 0 : o.club; from = { ...b, lie: tee ? 'tee' : surf(b.x, b.f) }; sw = { ...o, side: 0, back: 0 };
      rShot = { ...rKnown(), club, putt: club === PUTT, tee, lie: from.lie, d: dPin(), p: o.p, q: o.q, sink: b.sink ?? 0, slope: place === 'slope', deep: place === 'deep' }; const t = fire(b, sw, me, from.lie, wind), e = settle(t, pin), wet = e === 'water' || e === 'ob', end = rEnd(rShot, t, e === 'cup', wet);
      if (kind === 'duel') { mine.push(tee ? end.run : end.left); foes.push(rFoe(i)); } R = rJudge(R, end, rGrade(rShot, t, e === 'cup', wet)).r; }
    won += R.won; even += R.score[0] === R.score[1]; }
  const mid = a => a.length ? [.25, .5, .75].map(k => a.sort((x, y) => x - y)[floor(a.length * k)].toFixed(1)).join('/') : ''; console.log(String(sd).padStart(4), kind, place.padEnd(6), '勝ち', round(won / N * 100) + '%', '引き分け', round(even / N * 100) + '%', mid(mine), '相手', mid(foes)); }`.replace('R_PLACE_KEYS', 'Object.keys(R_PLACE)'))(+process.argv[2] || 60, +process.argv[3] || 0, process.argv[4] ? [+process.argv[4]] : [60, 100, 160], process.argv[5]);
