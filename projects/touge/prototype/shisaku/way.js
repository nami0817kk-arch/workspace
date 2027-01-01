// 大会の道。真横から見た景色を、遠い順に重ねて流す。後ろの絵 #way（空・山・道ばた・道・ほかの学校）と、手前の絵 #near（草・雨・光）
// 部員5人は間に置く #pack（ui.js）。start(look) の look() が毎コマの様子を返す（null なら描かない）
(function (root) {
  'use strict';
  const NAMES = ['paddy', 'paddy_a', 'river', 'alps', 'town', 'crowd0', 'crowd1', 'grass', 'cedar0', 'cedar1', 'bush', 'oak', 'oak_a', 'oak_s', ...[0, 1, 2, 3, 4, 5].flatMap(i => ['u', 'l', 'u_m', 'l_m'].map(k => 'foe' + i + k))], P = {};
  const rnd = k => { const x = Math.sin(k * 127.1 + 11.7) * 43758.5453; return x - Math.floor(x); }, mix = (a, b, x) => a + (b - a) * x;
  const INK = '#14181c'; let ROAD = 92, LANE = 38; // 道の幅と、部員の車輪の高さ（下から）。絵が縦に広いほど道も広げる
  const KIND = { // far=遠くの絵 at=絵のどこを道の上端に合わせるか rail=ガードレール bank=土手の高さ
    paddy: { far: 'paddy', bank: 12, pole: 1, tree: ['oak', 520, .34, .62] }, river: { far: 'river', bank: 20, rail: 1, tree: ['oak', 330, .42, .7] },
    forest: { far: 'alps', bank: 26, rail: 1, wood: 1 }, town: { far: 'river', bank: 0, town: 1, pole: 1, crowd: 3 }, down: { far: 'alps', bank: 10, rail: 1, turn: 1 }, last: { far: 'alps', bank: 58, crowd: 1, flag: 1 },
  };
  let g, f, W = 0, H = 0, D = 1, cam = 0, v = 0, ang = 0, flash = 0, kind = '', T = 0, look, dye = {}, at = {}, busy = false;
  const load = () => Promise.all(NAMES.map(n => new Promise(ok => { const i = new Image(); i.onload = () => { P[n] = i; ok(); }; i.onerror = () => { console.error('絵が無い: ' + n); ok(); }; i.src = 'w_' + n + '.webp'; })));
  /* ジャージを学校の色に塗る。file:// では絵の点を読めないので、重ね方だけで塗る */
  function jersey(n, color, i, pose) {
    if (dye[n + pose]) return dye[n + pose]; const a = P['foe' + i % 6 + pose], m = P['foe' + i % 6 + pose + '_m']; if (!a || !m) return null;
    const c = document.createElement('canvas'), q = document.createElement('canvas'); c.width = q.width = a.width; c.height = q.height = a.height; const x = c.getContext('2d'), y = q.getContext('2d');
    y.drawImage(m, 0, 0); y.globalCompositeOperation = 'source-in'; y.fillStyle = color; y.fillRect(0, 0, q.width, q.height); x.drawImage(a, 0, 0); x.globalCompositeOperation = 'multiply'; x.drawImage(q, 0, 0); x.globalCompositeOperation = 'source-atop'; x.fillStyle = '#a9cbe03d'; x.fillRect(0, 0, c.width, c.height); return dye[n + pose] = c;
  }
  /* 手前に立つ人の影。1色に塗りつぶした絵 */
  function shade(n) { if (dye[n]) return dye[n]; const i = P[n]; if (!i) return null; const c = document.createElement('canvas'), x = c.getContext('2d'); c.width = i.width; c.height = i.height; x.drawImage(i, 0, 0); x.globalCompositeOperation = 'source-in'; x.fillStyle = '#10202c'; x.fillRect(0, 0, c.width, c.height); return dye[n] = c; }
  const put = (c, n, x, y, h) => { const i = P[n]; if (i) c.drawImage(i, x, y - h, i.width * h / i.height, h); };
  /* 同じ間かくで並ぶもの。fn(番号, x) */
  function each(gap, speed, wide, fn) { const o = cam * speed; for (let k = Math.floor((o - wide) / gap); k * gap < o + W + 90; k++) fn(k, k * gap - o + rnd(k) * gap * .35); }
  function far(K, s, R) {
    const autumn = s.season === 'autumn', n = K.far === 'paddy' && autumn ? 'paddy_a' : K.far, i = P[n]; if (!i) return;
    const h = (K.wood ? R * .86 : R) + 14, w = i.width * h / i.height, k = h / i.height, field = n.startsWith('paddy') ? 455 : n === 'river' ? 462 : 1e9;
    const strip = (sy, sh, o) => { for (let x = -(o % w); x < W; x += w) g.drawImage(i, 0, sy, i.width, sh, x, sy * k, w + .6, sh * k + .6); };
    strip(0, Math.min(field, i.height), cam * .018); for (let y = field; y < i.height; y += 7) strip(y, Math.min(7, i.height - y), cam * (.018 + (y - field) / (i.height - field) * .30)); // 田んぼと川は、近いほど速く
    if (K.wood) { const a = g.createLinearGradient(0, h - 90, 0, h); a.addColorStop(0, '#1d4a4000'); a.addColorStop(1, '#1d4a40'); g.fillStyle = a; g.fillRect(0, h - 90, W, 91); g.fillStyle = '#1d4a40'; g.fillRect(0, h, W, H); }
  }
  function side(K, s, R) {
    const oak = { autumn: 'oak_a', spring: 'oak_s' }[s.season] || 'oak', b = R - K.bank;
    if (K.wood) { g.globalAlpha = .75; each(74, .30, 200, (k, x) => put(g, 'cedar' + (k & 1), x, b + 6, R * (.50 + rnd(k + 9) * .16))); g.globalAlpha = 1; g.fillStyle = '#a8d4cc4d'; g.fillRect(-80, -80, W + 160, R + 80); each(128, .58, 300, (k, x) => put(g, k % 4 === 2 && s.season !== 'summer' ? oak : 'cedar' + (k & 1), x, b + 10, R * (.72 + rnd(k + 5) * .26))); }
    if (K.tree) each(K.tree[1], .55, 260, (k, x) => put(g, oak, x, b + 8, R * mix(K.tree[2], K.tree[3], rnd(k + 3))));
    if (K.town) { const i = P.town, h = Math.min(R * .66, 210), w = i ? i.width * h / i.height : 1, o = cam * .62; if (i) for (let k = Math.floor(o / w) - 1, x = k * w - o; x < W + 80; x += w, k++) { g.save(); g.translate(x, 0); if (k & 1) { g.translate(w, 0); g.scale(-1, 1); } g.drawImage(i, -.5, R - 12 - h, w + 1, h); g.restore(); } /* 1枚おきに左右を返して、端をつなげる */ g.fillStyle = '#c3bfb8'; g.fillRect(-80, R - 13, W + 160, 13); g.fillStyle = INK; g.fillRect(-80, R - 14, W + 160, 2); }
    if (K.bank) { g.fillStyle = K.far === 'paddy' && s.season === 'autumn' ? '#8d8a3a' : '#4d8a3d'; g.fillRect(-80, b, W + 160, K.bank + 2); g.fillStyle = '#2f6630'; each(9, .92, 20, (k, x) => { const h = 4 + rnd(k) * 9; g.beginPath(); g.moveTo(x, b + 2); g.lineTo(x + 3, b - h); g.lineTo(x + 6, b + 2); g.fill(); }); if (!K.crowd) each(300, .9, 120, (k, x) => put(g, 'bush', x, R + 2, 44 + rnd(k) * 26)); }
    if (K.pole) { const top = Math.max(14, R * .24), o = cam * .8, gap = 380; g.lineWidth = 1.4; g.strokeStyle = '#22303acc'; for (let k = Math.floor((o - gap) / gap); k * gap < o + W + gap; k++) { const x = k * gap - o; for (const y of [6, 16]) { g.beginPath(); g.moveTo(x, top + y); g.quadraticCurveTo(x + gap / 2, top + y + 26, x + gap, top + y); g.stroke(); } g.fillStyle = '#8b8f92'; g.fillRect(x - 3.5, top, 7, R - top); g.fillStyle = '#5e6468'; g.fillRect(x + 1, top, 2.5, R - top); g.fillStyle = INK; g.fillRect(x - 17, top + 4, 34, 3); g.fillRect(x - 13, top + 14, 26, 3); } }
    if (K.turn) each(430, .92, 60, (k, x) => { g.fillStyle = '#5e6468'; g.fillRect(x + 13, R - 62, 4, 62); g.fillStyle = INK; g.fillRect(x - 2, R - 92, 34, 38); g.fillStyle = '#ffd23c'; g.fillRect(x, R - 90, 30, 34); g.strokeStyle = INK; g.lineWidth = 5; g.beginPath(); g.moveTo(x + 10, R - 83); g.lineTo(x + 20, R - 73); g.lineTo(x + 10, R - 63); g.stroke(); });
    if (K.flag) each(150, .84, 40, (k, x) => { const y = R - 128 - rnd(k) * 14; g.fillStyle = '#e9edf0'; g.fillRect(x, y, 3, R - y); g.fillStyle = ['#ff8a1e', '#13a67c', '#d8332f', '#2453b5', '#f2c230'][(k % 5 + 5) % 5]; g.strokeStyle = INK; g.lineWidth = 2; g.beginPath(); g.moveTo(x + 3, y + 2); for (let i = 0; i <= 6; i++) g.lineTo(x + 3 - i * 6, y + 2 + Math.sin(T * 9 + k + i * .9) * i * .7); for (let i = 6; i >= 0; i--) g.lineTo(x + 3 - i * 6, y + 26 + Math.sin(T * 9 + k + i * .9) * i * .7); g.closePath(); g.fill(); g.stroke(); });
    if (K.crowd) for (const [z, y, h, sp, q] of [[0, R - 34, 84, .80, 9], [1, R + 1, 104, .88, 5]]) { if (!z && !K.flag) continue; const o = cam * sp; for (let k = Math.floor(o / 150) - 2; k * 150 < o + W + 90; k++) { // 後ろの列と、前の列
      if (K.crowd > 1 && (Math.floor(k / K.crowd) & 1)) continue; put(g, 'crowd' + (k + z & 1), k * 150 - o + rnd(k + z * 40) * 24, y - Math.abs(Math.sin(T * q + k * 1.7)) * 4, h + rnd(k + z) * 8); } if (!z) { g.fillStyle = '#1f3f5a66'; g.fillRect(-80, R - 125, W + 160, 90); } }
    if (K.crowd) { const o = cam * .9, C = ['#13a67c', '#ffffff', '#ff8a1e', '#ffffff', '#2453b5', '#ffffff']; for (let k = Math.floor(o / 86) - 1; k * 86 < o + W + 90; k++) { const x = k * 86 - o; if (!K.flag && (Math.floor(k / 4) & 1)) continue; g.fillStyle = INK; g.fillRect(x, R - 27, 87, 29); g.fillStyle = C[(k % 6 + 6) % 6]; g.fillRect(x + 2, R - 25, 82, 23); g.fillStyle = '#0002'; g.fillRect(x + 2, R - 8, 82, 6); } } // 観客との仕切り
    if (K.rail) { const o = cam * .95, y = R - 25; g.fillStyle = INK; for (let x = -(o % 104) - 104; x < W + 90; x += 104) { g.fillRect(x, y, 11, 27); g.fillStyle = '#aeb6bc'; g.fillRect(x + 2, y, 7, 25); g.fillStyle = INK; } g.fillRect(-80, y - 5, W + 160, 18); const a = g.createLinearGradient(0, y - 3, 0, y + 11); a.addColorStop(0, '#fff'); a.addColorStop(.42, '#dfe5e9'); a.addColorStop(.5, '#9aa5ad'); a.addColorStop(.62, '#f2f5f7'); a.addColorStop(1, '#b6c0c7'); g.fillStyle = a; g.fillRect(-80, y - 3, W + 160, 14); }
    if (K.flag && s.left < 3.4) { const x = W * .36 + (s.left - 1) * 700, y = R - 128; if (x < W + 150 && x > -150) { g.fillStyle = INK; g.fillRect(x - 58, y, 8, 128); g.fillRect(x + 50, y, 8, 128); g.fillRect(x - 70, y - 2, 140, 48); g.fillStyle = '#d8332f'; g.fillRect(x - 67, y + 1, 134, 42); g.fillStyle = '#fff'; g.font = '900 26px sans-serif'; g.textAlign = 'center'; g.fillText('残り1km', x, y + 32); } }
  }
  const edge = () => Math.max(3, LANE * .26); // 手前の路肩の高さ
  function road(K, s, R) {
    const wet = s.env === 'rain', a = g.createLinearGradient(0, R, 0, H); a.addColorStop(0, wet ? '#59636e' : '#8b9198'); a.addColorStop(1, wet ? '#39424d' : '#666c74'); g.fillStyle = a; g.fillRect(-80, R, W + 160, H - R + 120); g.fillStyle = INK; g.fillRect(-80, R - 1, W + 160, 3);
    const deep = y => mix(.95, 1.35, (y - R) / ROAD); // 手前ほど速い
    for (let j = 0; j < 13; j++) { const y = R + 8 + j * ROAD / 10.5; g.fillStyle = j % 3 ? '#0000001c' : '#ffffff1f'; const L = 10 + v * .05; each(120 + j * 13, deep(y), 200, (k, x) => { if (rnd(k * 3 + j) < .7) g.fillRect(x + rnd(k + j * 7) * 60, y, L * (.4 + rnd(k + j)), 1.6); }); }
    if (s.sand) { g.fillStyle = '#d9bd8399'; each(310, 1.05, 260, (k, x) => { g.beginPath(); g.ellipse(x + 90, R + 24 + rnd(k) * (ROAD - 46), 90 + rnd(k + 2) * 50, 7 + rnd(k + 1) * 8, 0, 0, 7); g.fill(); }); }
    if (K.wood) { g.fillStyle = '#10243026'; each(170, 1, 260, (k, x) => { g.beginPath(); g.ellipse(x + 60, R + 26 + rnd(k) * (ROAD - 52), 70 + rnd(k + 1) * 50, 12 + rnd(k + 2) * 12, 0, 0, 7); g.fill(); }); }
    if (wet) each(230, 1.05, 200, (k, x) => { g.fillStyle = '#b9d3e555'; g.beginPath(); g.ellipse(x + 70, R + 22 + rnd(k) * (ROAD - 36), 48 + rnd(k + 1) * 40, 4 + rnd(k + 4) * 4, 0, 0, 7); g.fill(); });
    g.fillStyle = '#f4f6f7'; g.fillRect(-80, R + 8, W + 160, 4); g.fillStyle = '#f4f6f7cc'; const o = cam * deep(H - LANE), y = H - LANE - ROAD * .17; for (let x = -(o % 190) - 190; x < W + 90; x += 190) { g.beginPath(); g.moveTo(x, y); g.lineTo(x + 92, y); g.lineTo(x + 88, y + 5); g.lineTo(x - 5, y + 5); g.fill(); } g.fillStyle = '#f4f6f7'; g.fillRect(-80, H - edge() - 9, W + 160, 5); // 真ん中の線と、手前の線
  }
  const tag = (t, x, y) => { g.font = '900 12px sans-serif'; g.textAlign = 'center'; const w = g.measureText(t).width + 12; g.fillStyle = INK; g.fillRect(x - w / 2, y - 18, w, 18); g.beginPath(); g.moveTo(x - 4, y - 1); g.lineTo(x + 4, y - 1); g.lineTo(x, y + 5); g.fill(); g.fillStyle = '#fff'; g.fillText(t, x, y - 4.5); };
  /* 近くを走る、ほかの学校。秒の差を横の位置にする。離れた学校は、画面の外へ出ていく */
  function foes(s, dt) {
    const l = [s.top, ...Object.keys(s.pos).filter(n => n !== s.us && n !== s.top)].filter(n => n in s.pos).slice(0, 12), pose = s.ab === 'climb' ? 'u' : 'l', y = H - LANE - ROAD * .28, h = Math.min(document.getElementById('pack').clientHeight * .78, 112);
    l.forEach((n, i) => { const d = s.pos[n] - s.pos[s.us], to = s.alone ? (d > 0 ? W + 160 : -160) : W * (.10 + .84 * ((i * 7) % 12) / 11) + (Math.abs(d) < 7 ? d * 7 : d * 24); at[n] = at[n] === undefined ? to : at[n] + (to - at[n]) * Math.min(1, dt * 1.7); });
    l.map((n, i) => [n, i, (i * 5) % 3]).sort((a, b) => a[2] - b[2]).forEach(([n, i, z]) => {
      const x = at[n] + Math.sin(T * .9 + i * 2) * 5, b = y + z * 6 - 6; if (x < -h || x > W + h) return; const c = jersey(n, s.color[n], i, pose); if (!c) return;
      g.fillStyle = '#0a141e44'; g.beginPath(); g.ellipse(x, b - 1, h * .42, 4, 0, 0, 7); g.fill(); g.save(); g.translate(x, 0); g.scale(-1, 1); g.drawImage(c, (Math.floor(T * 11 + i * 3.7) % 10) * 200, 0, 200, 200, -h / 2, b - h * .965 + Math.sin(T * 12 + i) * .8, h, h); g.restore(); if (n === s.top && !s.dark) tag(n, x, b - h * 1.12);
    });
  }
  function front(K, s) {
    f.clearRect(0, 0, W, H); const tint = { rain: '#24405e2c', sunset: '#ff7a1e30', fog: '#e8eef21c' }[s.env];
    f.save(); f.translate(W / 2, H - LANE); f.rotate(ang); f.translate(-W / 2, LANE - H);
    { const e = edge(), y = H - e; f.fillStyle = K.town ? '#a9a59d' : '#3f7a35'; f.fillRect(-80, y, W + 160, 90); f.fillStyle = INK; f.fillRect(-80, y - 1, W + 160, 1.6);
      if (!K.town) each(62, 1.5, 120, (k, x) => put(f, 'grass', x, y + 17 + rnd(k + 2) * 6, 22 + rnd(k) * 17)); }
    if (K.crowd) each(760, 1.9, 420, (k, x) => { const i = shade('crowd' + (k & 1)), h = Math.min(92, LANE * 2.1); if (i) f.drawImage(i, x, H - h * .52 - Math.abs(Math.sin(T * 6 + k)) * 5, i.width * h / i.height * 1.15, h * 1.15); });
    f.restore();
    if (tint) { f.fillStyle = tint; f.fillRect(0, 0, W, H); }
    if (s.env === 'fog') for (let k = 0; k < 4; k++) { const x = (k * 240 - cam * .3 - T * 12) % (W + 500), X = x < -250 ? x + W + 500 : x, y = H * (.3 + k * .14), a = f.createRadialGradient(X, y, 0, X, y, 210); a.addColorStop(0, '#f4f7f978'); a.addColorStop(1, '#f4f7f900'); f.fillStyle = a; f.fillRect(X - 210, y - 210, 420, 420); }
    if (s.env === 'rain') { f.strokeStyle = '#eaf4ff99'; f.lineWidth = 1.2; f.beginPath(); for (let k = 0; k < 80; k++) { const p = (T * (1.7 + rnd(k)) + rnd(k + 50)) % 1, x = rnd(k + 9) * (W + 160) - p * 90, y = p * (H + 60) - 30; f.moveTo(x, y); f.lineTo(x - 6 - v * .012, y + 24); } f.stroke(); f.fillStyle = '#ffffffaa'; for (let k = 0; k < 22; k++) { const p = (T * 3 + rnd(k)) % 1; f.fillRect(rnd(k + Math.floor(T * 3 + rnd(k)) * 7) * W, H - rnd(k + 3) * ROAD, 5 * p, 1.5); } }
    const q = Math.min(1.25, Math.max(0, (v - 330) / 330)); if (q > .02) { for (let k = 0; k < 11; k++) { const p = (T * (1.6 + rnd(k)) + rnd(k * 3)) % 1, L = 90 + rnd(k + 4) * 190; f.fillStyle = `rgba(255,255,255,${.75 * q})`; f.fillRect(W + 200 - p * (W + 520), 96 + rnd(k + Math.floor(T * (1.6 + rnd(k)) + rnd(k * 3))) * (H - 120), L, k % 3 ? .8 : 1.6); } }
    if (s.wind) { f.strokeStyle = '#ffffffb0'; f.lineWidth = 2; for (let k = 0; k < 5; k++) { const p = (T * .55 + rnd(k)) % 1, x = W + 60 - p * (W + 240), y = 110 + rnd(k + 2) * (H - 190); f.beginPath(); f.moveTo(x + 90, y); f.bezierCurveTo(x + 50, y - 9, x + 30, y + 8, x, y); f.arc(x, y - 6, 6, 1.5, 5.2); f.stroke(); } }
  }
  /* 冬は景色の色を抜いて白く。走る人には掛けない */
  function chill() {
    g.save(); for (const [op, c] of [['saturation', '#808080a0'], ['source-over', '#eaf2f84d']]) { g.globalCompositeOperation = op; g.fillStyle = c; g.fillRect(-W, -H, W * 3, H * 3); } g.restore();
  }
  /* 区間の変わり目は、前の景色の上を斜めの線が走り、通ったあとから新しい景色になる。部員の絵は隠さない */
  const old = document.createElement('canvas');
  function sweep() {
    const p = 1 - flash, k = H * .28, x = -k - 46 + p * p * (W + k + 92), cut = (a, b) => { g.beginPath(); g.moveTo(a + k, 0); g.lineTo(b + k, 0); g.lineTo(b, H); g.lineTo(a, H); g.closePath(); };
    g.save(); cut(x, W * 3); g.clip(); g.drawImage(old, 0, 0, W, H); g.restore(); for (const [d, w, c] of [[-46, 26, '#ff8a1e'], [-20, 20, '#fff'], [0, 7, INK]]) { g.fillStyle = c; cut(x + d, x + d + w); g.fill(); }
  }
  function frame(dt) {
    const s = look(); if (!s) return; const a = document.getElementById('way'), b = document.getElementById('near'), w = a.clientWidth, h = a.clientHeight; if (!w || !h) return; const d = Math.min(2, devicePixelRatio || 1);
    if (w !== W || h !== H || d !== D || a.width !== Math.round(w * d)) { W = w; H = h; D = d; for (const c of [a, b]) { c.width = Math.round(w * d); c.height = Math.round(h * d); } } g = a.getContext('2d'); f = b.getContext('2d'); g.setTransform(D, 0, 0, D, 0, 0); f.setTransform(D, 0, 0, D, 0, 0);
    if (s.id !== kind) { if (kind && a.width) { flash = 1; old.width = a.width; old.height = a.height; old.getContext('2d').drawImage(a, 0, 0); } kind = s.id; } if (s.race !== at.race) { at = { race: s.race }; dye = {}; } flash = Math.max(0, flash - dt * 1.9); T += dt;
    v += ((s.run ? { go: 820, save: 470 }[s.act] || 640 : 230) * ({ climb: .68, tech: 1.3 }[s.ab] || 1) - v) * Math.min(1, dt * 3); cam += v * dt; ang += (({ climb: -.105, tech: .105 }[s.ab] || 0) - ang) * Math.min(1, dt * 4);
    { const x = Math.max(0, Math.min(1, (H - 300) / 160)); const q = Math.max(0, Math.min(1, (300 - H) / 110)); ROAD = 92 + x * 46 - q * 34; LANE = 38 + x * 34 - q * 24; } const K = KIND[s.kind], R = Math.max(24, H - ROAD); /* 画面が低くて0以下になると、背景の幅が0になり、並べる所が終わらない */ far(K, s, R); if (s.env === 'rain' || s.env === 'fog') { g.fillStyle = s.env === 'rain' ? '#7d8e9ca0' : '#dfe6eab0'; g.fillRect(0, 0, W, H); }
    g.save(); g.translate(W / 2, H - LANE); g.rotate(ang); g.translate(-W / 2, LANE - H); side(K, s, R); road(K, s, R); if (s.season === 'winter') chill(); const { race, ...x } = at; at = x; foes(s, dt); at.race = race; g.restore(); if (flash > 0) sweep(); front(K, s); const e = document.getElementById('pack').style; e.transform = `rotate(${ang}rad)`; e.bottom = LANE - 8 + 'px';
  }
  let last = 0; const loop = t => { const dt = Math.min(.05, (t - last) / 1000 || 0); last = t; try { frame(dt); } catch (e) { if (!busy) console.error(e); busy = true; } requestAnimationFrame(loop); };
  root.Way = { start(fn) { look = fn; load().then(() => requestAnimationFrame(loop)); }, frame };
})(window);
