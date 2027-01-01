// 特性ごとに、練習1か月で入る点と、合った打ち方を決めた数を測る。node tool/golf/range_traits.js [月の数] [腕のミリ秒] [分担 0/6] [目覚めたあとなら up] [伸びの増え方]
// 特性に合う場所と打ち方で、「もう1球」を0〜4球まで試し、いちばん良い回し方の値を、同じ場所・同じ乱数の、特性なしと比べる（1.00 が同じ）。高い球・低い球・曲げた球は、印だけ付けて同じ出来とみなす
const fs = require('fs'), path = require('path'), src = f => fs.readFileSync(path.join(__dirname, '../../assets/golf', f), 'utf8'), [n, sd, part, up, rate] = process.argv.slice(2);
new Function('N', 'sd', 'part', 'up', 'rate', src('phys.js') + `let b, pin, s, sw, from, club, shots, sky = 'noon', cfg; const dPin = (o = b) => hypot(pin[0] - o.x, pin[1] - o.f), $ = () => ({}), run = () => {}, tell = () => {};
` + src('range.js') + `
let seed = 1; Math.random = () => { seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const open = HOLES.flatMap((h, i) => h.par > 3 && !h.ice ? [i] : []), SKIES = ['noon', 'rain', 'wind', 'noon', 'dusk', 'dawn'], any = ['near', 'putt'], base = {};
const HOW = { none: any, spring: ['tee'], swing: ['tee'], ruler: ['tee'], hawk: ['far', 'near'], sky: ['near+high', 'far+high'], bend: ['near+curve', 'far+curve'], calm: ['putt'], thread: ['near'], finger: ['deep'], nail: ['putt'], bell: ['putt'], voice: ['putt'], green: ['putt'], hill: ['slope'], mud: ['deep'], wild: ['deep', 'slope'], wrist: ['deep'], wind: ['near+low', 'far+low'], trip: ['swap'], battle: ['tee', 'putt'], craft: ['near', 'swap'] };
const [at, of] = part.split('/').map(Number);
const go = (id, way) => { const out = [],  [p0, mark] = way.split('+'), sums = Array.from({ length: 5 }, () => 0), fits = [0, 0, 0, 0, 0];
    for (let m = 0; m < N; m++) { seed = m * 7919 + 1;
      sky = SKIES[m % 6]; setHole(pick(open)); const me = { ...plain, wild: 1 }; cfg = { me, range: { unit: 1, tired: m % 3 ? 0 : 1, names: {}, cost: {}, waza: {}, need: [1e9, 1e9], fresh: [], hits: {}, traits: id === 'none' ? [] : [{ id, up, rate }] } }; Object.defineProperty(me, 'tight', { get: () => rWindow(), enumerable: true });
      R = { ...rNew(), hole: 0, place: p0 === 'swap' ? 'near' : p0 }; const all = o => total(Object.values(o)), took = o => o.fits[id] ?? 0;
      for (let i = 0; i < 7; i++) { seed = m * 7919 + i * 101 + 5; if (p0 === 'swap') R.place = ['near', 'putt'][i % 2];
        if (!R.over) { const tee = R.place === 'tee', t0 = R_TRAIT[id]?.near, wind = newWind(sky === 'wind' ? 7 : 4); pin = pick(PINS); b = rangeSpot(R.place, i, pin, i > 2 && t0 ? t0[up ? 1 : 0] : 1); shots = tee ? 0 : 1; club = tee ? 0 : R.place === 'putt' ? PUTT : 8; const o = aiShot(b, tee, pin, wind, me, sd); club = o.club;
          from = { ...b, lie: tee ? 'tee' : surf(b.x, b.f) }; sw = { ...o, side: 0, back: 0 }; const d = dPin(), putt = club === PUTT; rShot = { ...rKnown(), club, putt, tee, lie: from.lie, d, p: o.p, q: o.q, sink: b.sink ?? 0, slope: R.place === 'slope', deep: R.place === 'deep', climb: putt && abs(height(...pin) - height(b.x, b.f)) > .25, other: R.clubs.length > 0 && !R.clubs.includes(club), ...(mark ? { [mark]: true } : {}) };
          const t = fire(b, sw, me, from.lie, wind), e = settle(t, pin); R = rJudge(R, rShot, rGrade(rShot, t, e === 'cup', e === 'water' || e === 'ob')).r; }
        if (i > 1) { const k = i === 2 && R_TRAIT[id]?.calm ? R_TRAIT[id].calm[up ? 1 : 0] : 1; sums[i - 2] += all(R.sure) * k + all(R.pot); fits[i - 2] += took(R); } } }
    sums.forEach((v, i) => out.push([v / N, fits[i] / N, i])); return { best: [...out].sort((a, c) => c[0] - a[0])[0], three: out[0][0] }; };
for (const [no, id] of Object.keys(R_TRAIT).entries()) { if (no % of !== at) continue; const all = (HOW[id] ?? any).map(way => { const p = way.split('+')[0], z = base[p] ??= go('none', p), g = go(id, way); return [g.best[0] / z.best[0], g.best[1], g.three / z.three, way, g.best[2]]; }).sort((a, c) => c[0] - a[0]);
  console.log(id.padEnd(7), all.map(([k, f, t, way, e]) => way + ' ' + k.toFixed(2) + '倍（3球なら' + t.toFixed(2) + '）決めた数' + f.toFixed(1) + ' もう' + e + '球').join('｜')); }`)(+n || 24, +sd || 100, part || '0/1', up === 'up', +rate || .4);
