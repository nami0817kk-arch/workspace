'use strict';
// 月の練習（cfg.range があるとき）。3球打ち、「もう1球」か「やめる」を選ぶ。打った球のとおりに、能力へ点が入る。
// 進み具合 R は1球ごとにアプリへ送り（range）、抜けて戻ると、その続きから始まる。点を能力に替えるのは、アプリ（life.dart の _feed）
const R_PT = [2, 5, 8, 12], R_MARK = ['外した', 'まずまず', '上手い！', 'お見事！'];
const R_PLACE = { tee: ['1打目', '道の真ん中へ'], far: ['遠くから', '150ヤードほど'], near: ['近くから', '100ヤードまで'], deep: ['芝と砂', '埋まった球'], slope: ['坂', '足元がかたむく'], putt: ['パット', 'だんだん遠く'] };
// 技がひらめく打ち方（鍵は life.dart の wazas）。同じ打ち方を決めた数が足りていて、「もう1球」が会心なら、ひらめく
const R_ART = {
  low: o => o.low, high: o => o.high, easy: o => !o.putt && o.p <= .8, slope: o => o.slope, sand: o => o.lie === 'sand', dig: o => o.lie === 'rough' && o.sink > .5, fringe: o => !o.putt && !o.tee && o.d < 35,
  read: o => o.putt && o.d > 4 && o.d <= 9, lag: o => o.putt && o.d > 9, short: o => o.putt && o.d <= 4, back: o => o.n > 0 && o.prev < 2, last: o => o.n > 3,
};
let R = null, rShot = null;
const rExtra = (r = R) => max(0, r.marks.length - 2); // いま打つ球が、何球目の「もう1球」か
const rMult = (r = R) => 1 + .5 * rExtra(r), rTighter = r => .87 ** max(0, rExtra(r) - 1); // 重ねるほど増え方は大きく、良しとする幅はせまい
const rWindow = () => cfg.range.ease ** cfg.range.tired * .92 ** max(0, R.marks.length - 3);
// 球から、伸びる能力の割合。鍵は life.dart の Part の名前
function rAims(o) {
  const w = {}, add = (k, n) => w[k] = (w[k] ?? 0) + n;
  if (o.putt) { add(o.d > 9 ? 'lag' : o.d > 4 ? 'mid' : 'tap', 1); add('read', .5); if (o.d > 4) add('pace', .5); if (o.climb) add('grade', .6); } else {
    if (o.club === 0) { add('driver', 1); add('tee', .7); } else if (o.club < 3) { add('wood', 1); add('long', .7); } else if (o.club < 4) { add('hybrid', 1); add('long', .7); } else if (o.club < 7) { add('iron', 1); add('pin', .7); } else if (o.club < WEDGE) { add('short', 1); add('near', .7); } else if (o.d < 35) add(o.high ? 'lob' : 'chip', 1); else add('wedge', 1);
    if (o.high) { add('high', .9); add('stop', .4); } if (o.low) add('wind', 1); if (o.curve) add('curve', 1); if (!o.q) add('miss', .4);
    if (o.lie === 'rough') add('rough', 1); if (o.lie === 'sand') add('sand', 1.2); if (o.slope) add('slope', 1); if (o.woods) add('woods', .8);
    if (o.fresh) add('strange', .4); if (o.sky === 'wind') add('wind', .6);
  }
  if (o.sky === 'rain' || o.sky === 'dawn') add('wet', .5); if (o.sky === 'dusk' || o.sky === 'dawn' || o.sky === 'snow') add('cold', .5);
  if (o.n > 2) { add('nerve', .35); add('stamina', .25); if (o.n > 3) add('hold', .35); } if (o.n && o.prev < 2) { add('rally', .35); add('chase', .25); } if (cfg.range.tired > 1) add('tough', .3);
  const all = total(Object.values(w)); return Object.entries(w).map(([k, n]) => [k, n / all]);
}
// 止まった球 t の出来（0 外した 〜 3）
function rGrade(o, t, sunk, wet) {
  if (wet) return 0; if (sunk) return 3; const d = dPin(t), g = surf(t.x, t.f), k0 = rTighter(R);
  if (o.tee) { const full = CLUBS[o.club].d * farK(cfg.me, o.club, 'tee'), a = atan2(...HOLE.aim), run = hypot(t.x, t.f), side = abs(t.x * cos(a) - t.f * sin(a)) / k0; return g === 'sand' || run < full * .55 || side > 24 ? 0 : g === 'rough' || run < full * .75 || side > 14 ? 1 : side < 6 && run > full * .93 ? 3 : 2; }
  if (o.putt) return d <= .7 * k0 ? 2 : d <= 2.1 * k0 ? 1 : 0;
  const k = (o.deep ? o.lie === 'sand' ? 2.3 : 1.8 : o.slope ? 1.35 : 1) * k0, n = o.d; return (n < 40 ? [.15 * n + 4, .07 * n + 2, .028 * n + 1] : [.1 * n + 5, .055 * n + 2.2, .022 * n + 1]).filter(v => d <= v * k).length;
}
// この出来を、進み具合へ入れる。大きく外すと、「もう1球」で増えた分だけが消えて、終わる
function rJudge(r0, o, m) {
  const r = JSON.parse(JSON.stringify(r0)), ex = r.marks.length > 2, mult = rMult(r), got = []; let lost = 0, art = null; r.marks.push(m);
  if (ex && !m) { lost = total(Object.values(r.pot)); r.pot = {}; r.over = true; return { r, got, lost, art }; }
  for (const [k, w] of rAims(o)) { const n = R_PT[m] * cfg.range.unit * mult * w, to = ex ? r.pot : r.sure; to[k] = (to[k] ?? 0) + n; got.push([k, n]); }
  if (m > 1) for (const k in R_ART) if (R_ART[k](o)) r.hits[k] = (r.hits[k] ?? 0) + 1;
  if (ex && !o.q) art = Object.keys(R_ART).filter(k => { const lv = (cfg.range.waza[k] ?? 0) + (r.arts.includes(k) ? 1 : 0); return R_ART[k](o) && lv < 2 && (r.hits[k] ?? 0) >= cfg.range.need[lv]; }).sort((a, c) => (r.hits[a] ?? 0) - (r.hits[c] ?? 0))[0] ?? null;
  if (art) r.arts.push(art); return { r, got, lost, art };
}

/* ---------- 流れ ---------- */
function startRange() {
  R = cfg.range.at ?? { hole: pick(HOLES.flatMap((h, i) => h.par > 3 && !h.ice ? [i] : [])), place: 'near', marks: [], sure: {}, pot: {}, hits: cfg.range.hits, arts: [], over: false };
  cfg.me = { ...cfg.me }; const tight = cfg.me.tight ?? 1; Object.defineProperty(cfg.me, 'tight', { get: () => tight * rWindow(), enumerable: true }); players[0] = cfg.me;
  $('card').hidden = false; $('card').innerHTML = '<p>練習場を用意しています</p>'; tell('making');
  later(40, () => { born = true; cup.order = [R.hole]; setUp(R.hole); drill = R.marks; pin = pick(PINS); placeFlag(); playTune(TUNES[floor(R.hole / 3)]); run(true); rangeOn(); });
}
const pick = a => a[floor(Math.random() * a.length)];
const rangeOn = () => R.over ? rangeEnd() : R.marks.length > 2 ? rangeAsk() : R.marks.length ? rangeBall() : rangeMenu();
function rangeBall() {
  const i = R.marks.length, tee = R.place === 'tee'; $('card').hidden = true; pin = pick(PINS); wind = newWind(sky === 'wind' ? 7 : 4); placeFlag(); b = rangeSpot(R.place, i, pin); shots = tee ? 0 : 1; P = [{ b, shots, done: false }, { b, shots: 0, done: true }]; turn = 0; snap = true; cfg.drill = tee ? 'tee' : 'near'; ready();
  if (rExtra()) hint(`もう1球：決めれば${rMult().toFixed(1)}倍\n外すと、増えた分が消える`); else if (!i && cfg.range.first) hint('画面を下へ引いて、輪が重なったら離す\n右下の球で、高さと曲がりが決まる');
}
// 打った瞬間に、球の中身と、止まる所まで計算した出来を控える。飛んでいる間に抜けても、その1球は打ったことになる
function rangeShot() {
  const L = from.lie, putt = club === PUTT, d = dPin(from), up = putt ? abs(height(...pin) - height(from.x, from.f)) : 0;
  rShot = { club, putt, tee: R.place === 'tee', lie: L, d, p: sw.p, q: sw.q, sink: from.sink ?? 0, low: !putt && sw.back < -.35, high: !putt && sw.back > .35, curve: !putt && abs(sw.side) > .35, slope: !putt && L !== 'tee' && (R.place === 'slope' || hypot(...slope(from.x, from.f)) > .09), deep: L === 'rough' || L === 'sand', woods: !putt && L !== 'tee' && TREES.some(t => hypot(t.x - from.x, t.f - from.f) < 11), climb: up > .25, fresh: cfg.range.fresh.includes(floor(R.hole / 3)), sky, prev: R.marks.at(-1) ?? 1, n: R.marks.length };
  const t = JSON.parse(JSON.stringify(s)), e = settle(t, pin); tell('range', { at: rJudge(R, rShot, rGrade(rShot, t, e === 'cup', e === 'water' || e === 'ob')).r });
}
function rangeNext() {
  const m = rGrade(rShot, b, b.in, shots > (rShot.tee ? 1 : 2)), { r, got, lost, art } = rJudge(R, rShot, m); R = r; drill = R.marks; tell('range', { at: R });
  if (m > 1) snd('clap'); if (r.over) snd('aww');
  say(r.over ? '外した' : R_MARK[m], r.over ? lost ? '増えた分が、消えた' : 'ここまで' : got.sort((a, c) => c[1] - a[1]).slice(0, 2).map(([k, n]) => `${cfg.range.names[k]}＋${rUp(k, n)}`).join('　'), m > 1 ? 'gold' : '');
  later(1500, () => { if (!art) return rangeOn(); snd('cheer'); const two = (cfg.range.waza[art] ?? 0) + R.arts.filter(k => k === art).length > 1; card(`<p class="mem mid">${two ? '技を極めた' : '技がひらめいた'}</p><h1 class="win">${cfg.range.arts[art][0]}</h1><p class="mid">${cfg.range.arts[art][two ? 2 : 1]}</p><button class="go" id="go">つづける</button>`, rangeOn); });
}
function rangeEnd() { run(false); whoosh(0); if (AC) stopTune(); tell('range', { at: R, end: true }); }

/* ---------- 札 ---------- */
const rUp = (k, n) => (n / cfg.range.cost[k]).toFixed(1); // 点を、いまの重さで、能力いくつ分かに直す
const rList = o => Object.entries(o).map(([k, n]) => [k, +rUp(k, n)]).filter(e => e[1] >= .1).sort((a, c) => c[1] - a[1]).slice(0, 5).map(([k, n]) => `<span>${cfg.range.names[k]}<b>＋${n.toFixed(1)}</b></span>`).join('');
const rTired = () => `<p class="row">疲れ<i class="tire">${[0, 1, 2].map(i => `<i class="${cfg.range.tired > i ? 'on' : ''}"></i>`).join('')}</i><small>${R.marks.length < 3 ? '多いほど、輪が合いにくい' : R.marks.length > 3 ? '続けるほど、輪が合いにくい' : 'やめると、疲れが抜ける'}</small></p>`;
const rPlaces = () => `<div class="places">${Object.entries(R_PLACE).map(([k, [n, t]]) => `<button data-p="${k}" class="${R.place === k ? 'on' : ''}"><b>${n}</b><span>${t}</span></button>`).join('')}</div>`;
const rWire = () => $('card').querySelectorAll('[data-p]').forEach(e => e.onclick = () => { snd('tap'); R.place = e.dataset.p; $('card').querySelectorAll('[data-p]').forEach(o => o.classList.toggle('on', o === e)); });
function rangeMenu() {
  card(`<h1>${cfg.range.month}月の練習</h1><p class="mid">${cfg.range.room < 1 ? '伸ばせる量が、いっぱい。技は、ひらめく' : `${cfg.range.sky}。打った球のとおりに、能力が伸びる`}</p>${rTired()}${rPlaces()}<button class="go" id="go">3球打つ</button><button class="go sub" id="quit">もどる</button>`, rangeBall); rWire();
  $('quit').onclick = () => { snd('tap'); run(false); whoosh(0); if (AC) stopTune(); tell('quit'); };
}
function rangeAsk() {
  const some = total(Object.values(R.pot)) > 0;
  card(`<p class="balls">${R.marks.map((m, i) => `<i class="m${m}${i > 2 ? ' ex' : ''}"></i>`).join('')}</p><div class="two"><div><small>入った分</small><div class="got">${rList(R.sure) || 'なし'}</div></div><div class="pot"><small>増えた分${some ? '（まだ）' : ''}</small><div class="got">${rList(R.pot) || 'これから'}</div></div></div>${rTired()}${rPlaces()}<button class="go hotgo" id="go">もう1球　${rMult().toFixed(1)}倍</button><button class="go sub" id="stop">${some ? '増えた分をもらって、やめる' : 'ここでやめる'}</button>`, rangeBall); rWire();
  $('stop').onclick = () => { snd('tap'); rangeEnd(); };
}
function rangeHud() { const n = R.marks.length + 1; $('no').textContent = n; $('lie').textContent = `${cfg.range.month}月・${R_PLACE[R.place][0]}`; $('score').innerHTML = rExtra() ? `<tr class="on"><td>もう1球<td>${rMult().toFixed(1)}倍</tr>` : `<tr><td>はじめの3球<td>${n}/3</tr>`; }

/* ---------- 球を置く ---------- */
function rangeSpot(kind, i, pin) {
  if (kind === 'tee') return { x: 0, f: 0, y: height(0, 0) }; const rnd = Math.random;
  if (kind === 'putt') for (let n = 0, d0 = min(13, 3 + i * 1.6); ; n++) { const a = rnd() * 2 * PI, d = d0 * (n > 300 ? .6 : 1), x = pin[0] + sin(a) * d, f = pin[1] + cos(a) * d; if (n > 600 || surf(x, f) === 'green') return { x, f, y: height(x, f) }; }
  const sand = kind === 'deep' && i % 2 && SANDS.length, want = kind === 'far' ? 140 + i * 6 : kind === 'near' ? 42 + i * 12 : kind === 'slope' ? 75 + i * 9 : 24 + i * 3, sink = kind === 'deep' ? min(.9, .32 + i * (sand ? .07 : .11)) : 0; let best = null, gap = 1e9;
  for (let n = 0; n < 4000; n++) {
    const u = rnd(), w = rnd(), z = sand && SANDS[n % SANDS.length], [x, f] = z ? [z.x + (u * 2 - 1) * z.rx, z.f + (w * 2 - 1) * z.rf] : [lerp(LAND.x0 + 16, LAND.x1 - 16, u), lerp(LAND.f0 + 16, LAND.f1 - 16, w)], g = surf(x, f), d = hypot(x - pin[0], f - pin[1]), tilt = hypot(...slope(x, f));
    if (isOB(x, f) || g !== (sand ? 'sand' : kind === 'deep' ? 'rough' : 'fair') && !(kind === 'slope' && g === 'rough') || TREES.some(t => hypot(t.x - x, t.f - f) < 5) || tilt > .3 || kind === 'slope' && tilt < .09) continue;
    let e = abs(d - want) * (kind === 'deep' ? .5 : 1) + (kind === 'deep' && !sand ? abs(deep(x, f) - sink) * 30 : 0) + (kind === 'slope' ? abs(tilt - .16) * 120 + (g === 'rough' ? 25 : 0) : 0); if (e >= gap) continue;
    for (let k = 1; k < 9; k++) { const u = k * 5 / max(40, d); if (inTree(lerp(x, pin[0], u), height(x, f) + k * 2.4, lerp(f, pin[1], u))) e += 60; }
    if (e < gap) { gap = e; best = { x, f, y: height(x, f), sink }; }
  }
  return best ?? drillSpot('near', i % 3, pin, cfg.me);
}
