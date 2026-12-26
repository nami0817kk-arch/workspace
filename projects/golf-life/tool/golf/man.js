'use strict';
// 打つ人の形を作って assets/golf/man.js に書き出す。3つを順に動かす：
//   node tool/golf/man.js --fine build/man ／ blender -b -P tool/golf/man.py -- build/man ／ node tool/golf/man.js --pack build/man
// 形は「面からの距離」の式で書き、なめらかにつないで網目にする。顔の前が +x、上が +y、旗の側（左手）が -z。
const fs = require('fs'), path = require('path');
const { min, max, abs, hypot, sin, cos, sqrt, exp, PI, round, floor, ceil } = Math;
const clamp = (v, a, b) => max(a, min(b, v));

/* ---------- 形の部品 ---------- */
const ell = (c, r, rz = 0, rx = 0) => { const s = sin(rz), k = cos(rz), sx = sin(rx), kx = cos(rx); return (x, y, z) => { x -= c[0]; y -= c[1]; z -= c[2]; [x, y] = [x * k + y * s, -x * s + y * k]; [y, z] = [y * kx + z * sx, -y * sx + z * kx]; const a = hypot(x / r[0], y / r[1], z / r[2]), b = hypot(x / r[0] ** 2, y / r[1] ** 2, z / r[2] ** 2); return a < 1e-6 ? -min(...r) : a * (a - 1) / b; }; };
const cone = (a, b, ra, rb, fz = 1) => (x, y, z) => { const p = [x - a[0], y - a[1], (z - a[2])], d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], t = clamp((p[0] * d[0] + p[1] * d[1] + p[2] * d[2]) / (d[0] ** 2 + d[1] ** 2 + d[2] ** 2), 0, 1); return hypot(p[0] - d[0] * t, p[1] - d[1] * t, (p[2] - d[2] * t) * fz) - (ra + (rb - ra) * t); };
const ring = (c, R, r, tilt = 0, sx = 1, h = 1) => { const s = sin(tilt), k = cos(tilt); return (x, y, z) => { x -= c[0]; y -= c[1]; z -= c[2]; [x, y] = [x * k + y * s, -x * s + y * k]; return hypot(hypot(x / sx, z) - R, y / h) - r; }; };
const sm = k => (...f) => (x, y, z) => { let d = f[0](x, y, z); for (let i = 1; i < f.length; i++) { const e = f[i](x, y, z), h = max(k - abs(d - e), 0) / k; d = min(d, e) - h * h * k * .25; } return d; };
const uni = (...f) => (x, y, z) => { let d = 1e9; for (const g of f) d = min(d, g(x, y, z)); return d; };
const cut = (f, g, k = .008) => (x, y, z) => { const a = f(x, y, z), b = g(x, y, z), h = max(k - abs(a - b), 0) / k; return max(a, b) + h * h * k * .25; };
const plane = (p, n) => { const l = hypot(...n); return (x, y, z) => ((x - p[0]) * n[0] + (y - p[1]) * n[1] + (z - p[2]) * n[2]) / l; }; // n の側を切り落とす
const not = f => (x, y, z) => -f(x, y, z);
const lp = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);

/* ---------- 骨。[名前, もと, さき] ---------- */
const J = { pel: [0, .9, 0], waist: [0, 1.0, 0], chest: [0, 1.13, 0], neck: [-.005, 1.36, 0], head: [0, 1.44, 0], top: [0, 1.8, 0] };
for (const [n, s] of [['L', -1], ['R', 1]]) Object.assign(J, { ['sh' + n]: [0, 1.29, .165 * s], ['el' + n]: [0, 1.09, .325 * s], ['wr' + n]: [0, .9, .475 * s], ['ha' + n]: [0, .84, .52 * s], ['hi' + n]: [0, .87, .09 * s], ['kn' + n]: [.012, .47, .1 * s], ['an' + n]: [0, .09, .105 * s], ['to' + n]: [.15, .03, .115 * s] });
const BONES = [['pelvis', 'pel', 'waist'], ['chest', 'chest', 'neck'], ['head', 'head', 'top'], ...['L', 'R'].flatMap(s => [['arm' + s, 'sh' + s, 'el' + s], ['fore' + s, 'el' + s, 'wr' + s], ['hand' + s, 'wr' + s, 'ha' + s], ['thigh' + s, 'hi' + s, 'kn' + s], ['shin' + s, 'kn' + s, 'an' + s], ['foot' + s, 'an' + s, 'to' + s]])];
const BI = Object.fromEntries(BONES.map((b, i) => [b[0], i]));

const both = f => uni(f('L', -1), f('R', 1));
/* ---------- 体 ---------- */
const skull = ell([-.012, 1.63, 0], [.2, .19, .183]);
const head = sm(.03)(sm(.09)(skull, ell([.03, 1.535, 0], [.15, .115, .135]), ell([.06, 1.49, 0], [.095, .06, .075])),
  ell([.193, 1.553, 0], [.02, .017, .017]), ...[-1, 1].map(s => ell([.115, 1.53, .075 * s], [.06, .05, .05])));
const ear = s => cut(ell([-.005, 1.565, .176 * s], [.035, .05, .02], .15, .25 * s), not(ell([.008, 1.565, .198 * s], [.018, .03, .013])), .01);
const neck = cone([-.02, 1.3, 0], [-.008, 1.46, 0], .066, .058);
const arm = (n, s) => sm(.03)(cone(lp(J['sh' + n], J['el' + n], .55), J['el' + n], .044, .042), cone(J['el' + n], lp(J['el' + n], J['wr' + n], .35), .043, .044), cone(lp(J['el' + n], J['wr' + n], .35), J['wr' + n], .044, .03));
// 握った手。指4本と親指
const fist = (n, s, g = 0) => { const w = J['wr' + n], h = J['ha' + n], d = [0, (h[1] - w[1]) / .075, (h[2] - w[2]) / .075], at = (k, x, q) => [x, w[1] + d[1] * k + d[2] * q * s, w[2] + d[2] * k - d[1] * q * s]; const fing = []; for (let i = 0; i < 4; i++) { const k = .034 + i * .0225; fing.push(sm(.008)(cone(at(k, .012, .036), at(k, .044, .012), .0135 + g, .0135 + g), cone(at(k, .044, .012), at(k, .034, -.022), .0135 + g, .012 + g))); } return sm(.012)(ell(at(.052, .002, .004), [.034 + g, .052 + g, .034 + g], 0, 0), cone(w, at(.03, 0, 0), .031 + g, .034 + g), sm(.004)(...fing), cone(at(.02, .02, -.018), at(.062, .05, -.02), .015 + g, .012 + g)); };
const legs = both((n, s) => sm(.012)(cone(J['hi' + n], J['kn' + n], .074, .049), cone(J['kn' + n], lp(J['kn' + n], J['an' + n], .35), .049, .049), cone(lp(J['kn' + n], J['an' + n], .35), J['an' + n], .049, .032)));

/* ---------- 服 ---------- */
const pantsBase = sm(.03)(ell([0, .9, 0], [.118, .105, .137]), ell([-.045, .87, 0], [.085, .08, .115]), ...['L', 'R'].map((n, i) => cone(J['hi' + n], J['kn' + n], .088, .067)), ...['L', 'R'].map(n => cone(J['kn' + n], [J['an' + n][0] - .006, .07, J['an' + n][2]], .067, .06)));
const fold = (y, x, z) => .0035 * sin(y * 62 + x * 21 + z * 13) * exp(-(((y - 1.0) / .09) ** 2)); // 腰まわりのしわ
const torso0 = sm(.09)(ell([0, 1.2, 0], [.115, .16, .165]), ell([.006, 1.02, 0], [.108, .14, .138]), cone([0, 1.285, -.12], [0, 1.285, .12], .066, .066), cone([-.012, 1.3, 0], [-.01, 1.37, 0], .078, .066));
const torso = (x, y, z) => torso0(x, y, z) + fold(y, x, z);
const hem = cone([0, 1.02, 0], [0, .87, 0], .134, .15, .9);
const sleeve = (n, s) => { const a = J['sh' + n], b = J['el' + n], e = lp(a, b, .74), d = [0, b[1] - a[1], b[2] - a[2]]; return cut(cut(cone(lp(a, b, -.05), lp(a, b, .95), .071, .083), plane(e, d)), not(cut(cone(lp(a, b, .3), lp(a, b, 1), .062, .076), plane(lp(a, b, .6), d.map(v => -v))))); };
const shirt = (() => { const body = cut(sm(.03)(torso, hem, (x, y, z) => pantsBase(x, y, z) - .013 + max(0, y - .96) * 2), plane([0, .89, 0], [0, -1, 0])), f = cut(sm(.035)(body, sleeve('L'), sleeve('R')), not(cone([-.005, 1.34, 0], [.0, 1.5, 0], .068, .085))); return cut(f, plane([0, 1.385, 0], [-.25, 1, 0])); })();
// えり・そで口・前立ての飾り（白）
const collar = cut(cut(cone([-.012, 1.345, 0], [.002, 1.43, 0], .086, .082), not(cone([-.012, 1.32, 0], [.004, 1.46, 0], .074, .072))), uni(plane([0, 1.405, 0], [-.3, 1, 0]), plane([0, 1.342, 0], [.42, -1, 0])));
const collarV = cut(collar, not(cone([.1, 1.42, 0], [.1, 1.33, 0], .03, .006)));
const band = (n) => { const a = J['sh' + n], b = J['el' + n], d = [0, b[1] - a[1], b[2] - a[2]], m = lp(a, b, .69); return cut(cut(cut(cone(lp(a, b, -.05), lp(a, b, .95), .0745, .0865), plane(lp(a, b, .755), d)), plane(lp(a, b, .665), d.map(v => -v))), not(cone(lp(a, b, .4), lp(a, b, 1), .056, .064))); };
const buttons = uni(...[1.335, 1.295, 1.255].map((y, i) => ell([.092 + i * .013, y, 0], [.012, .008, .008])));
const trim = uni(collarV, band('L'), band('R'), buttons);
const pants = (() => { const f = (x, y, z) => pantsBase(x, y, z) + .003 * sin(y * 85 + x * 30) * (exp(-(((y - .47) / .06) ** 2)) + exp(-(((y - .13) / .05) ** 2))) + .0025 * exp(-((z / .004) ** 2)) * (x > 0 && y > .8 ? 1 : 0); return cut(cut(f, plane([0, .945, 0], [0, 1, 0])), plane([0, .062, 0], [0, -1, 0])); })();
const shoeOf = (n, up) => { const a = J['an' + n], z = a[2]; const f = sm(.04)(ell([.105, .042, z + (z > 0 ? .006 : -.006)], [.095, .045, .053]), ell([-.012, .05, z], [.07, .055, .046]), cone([-.005, .06, z], [-.005, .1, z], .046, .043)); return up ? cut(f, plane([0, .024, 0], [0, -1, 0])) : cut(cut((x, y, q) => f(x, max(y, .03), q) - .006, plane([0, .026, 0], [0, 1, 0])), plane([0, 0, 0], [0, -1, 0])); };
const shoes = both(n => shoeOf(n, true));
const laces = n => uni(...[0, 1, 2].map(i => cone([.045 + i * .022, .093 - i * .0085, J['an' + n][2] - .02], [.045 + i * .022, .093 - i * .0085, J['an' + n][2] + .02], .0045, .0045)));
const soles = uni(both(n => shoeOf(n, false)), both(laces));
const socks = both(n => cut(cut(cone([0, .3, J['an' + n][2]], J['an' + n], .056, .042), plane([0, .19, 0], [0, 1, 0])), plane([0, .07, 0], [0, -1, 0])));
// 短いスカート。ひだは角度で波打たせる
const skirt = (() => { const f = (x, y, z) => { const t = clamp((.935 - y) / .245, 0, 1), a = Math.atan2(z, x), R = .126 + .122 * t + .009 * t * sin(a * 16); return (hypot(x / .95, z / 1.08) - R) * .8; }; return cut(cut(cut(f, plane([0, .985, 0], [0, 1, 0])), plane([0, .685, 0], [0, -1, 0])), (x, y, z) => y < .82 ? -(f(x, y, z) + .026) : -1); })();

/* ---------- 髪・帽子 ---------- */
const capShell = ell([-.012, 1.655, 0], [.222, .195, .205]), capLine = plane([0, 1.665, 0], [.1, -1, 0]);
const cap = (() => { const crown = cut(cut(capShell, capLine, .012), not(ell([-.012, 1.65, 0], [.205, .178, .188]))), seam = (x, y, z) => { const a = Math.atan2(z, x + .012), k = abs(sin(a * 3)); return crown(x, y, z) + .0022 * exp(-((k / .17) ** 2)) * (y > 1.69 ? 1 : 0); };
  const bill = (x, y, z) => { const u = hypot((x - .165) / .165, z / .16), yy = 1.69 - .16 * (x - .15) - z * z * 1.6 - .25 * max(0, x - .15) ** 2; return max((u - 1) * .15, abs(y - yy) - .0115, .11 - x); };
  return uni(seam, (x, y, z) => max(bill(x, y, z), -ell([-.012, 1.65, 0], [.2, .175, .185])(x, y, z)), ell([-.012, 1.85, 0], [.018, .01, .018])); })();
const rnd = (() => { let s = 11; return () => (s = (s * 16807) % 2147483647) / 2147483647; })();
const hairBase = cut(cut(ell([-.018, 1.625, 0], [.21, .2, .197]), (x, y, z) => min(x - .055 + abs(y - 1.6) * .1, 1.665 - y) , .02), plane([0, 1.49, 0], [.25, -1, 0]));
const locks = (list) => list.map(([a, b, c, r]) => sm(.02)(cone(a, b, r, r * .82), cone(b, c, r * .82, .003)));
const boyLocks = (() => { const l = []; for (let i = 0; i < 13; i++) { const q = -1.12 + i / 12 * 2.24, X = -cos(q), Z = sin(q), j = (rnd() - .5) * .03; l.push([[X * .175 - .015, 1.6, Z * .17], [X * .188 - .015, 1.53 + j, Z * .178], [X * .172 - .02, 1.455 + j + abs(q) * .02, Z * .165 + (rnd() - .5) * .03], .034]); }
  for (const s of [-1, 1]) l.push([[.06, 1.63, .168 * s], [.075, 1.6, .172 * s], [.07, 1.545, .165 * s], .022]); // もみあげ
  for (let i = 0; i < 6; i++) { const z = -.11 + i * .044; l.push([[.125, 1.675, z], [.174 - z * z * 2, 1.655, z + .006], [.186 - z * z * 3, 1.628 + (i % 2) * .012, z + .022], .021]); } return l; })();
const girlLocks = (() => { const l = []; for (const s of [-1, 1]) l.push([[.055, 1.635, .165 * s], [.085, 1.58, .175 * s], [.07, 1.45, .155 * s], .026], [[.02, 1.62, .18 * s], [.03, 1.55, .186 * s], [.02, 1.47, .172 * s], .022]);
  for (let i = 0; i < 7; i++) { const z = -.12 + i * .04; l.push([[.125, 1.675, z], [.174 - z * z * 2, 1.655, z], [.186 - z * z * 3, 1.612 + abs(z) * .1, z - .012], .021]); }
  for (let i = 0; i < 9; i++) { const q = -1.1 + i / 8 * 2.2; l.push([[-cos(q) * .17 - .02, 1.6, sin(q) * .16], [-cos(q) * .19 - .02, 1.57, sin(q) * .165], [-.2, 1.61, sin(q) * .05], .028]); } return l; })();
const hairB = cut(sm(.012)(hairBase, ...locks(boyLocks)), not(uni(...[-1, 1].map(s => ell([.0, 1.555, .2 * s], [.045, .06, .06])))), .015); // 耳を出す
const tail = sm(.02)(cone([-.2, 1.615, 0], [-.27, 1.63, 0], .03, .045), cone([-.27, 1.63, 0], [-.325, 1.55, 0], .046, .056), cone([-.325, 1.55, 0], [-.335, 1.42, 0], .056, .046), cone([-.335, 1.42, 0], [-.29, 1.27, .01], .045, .004), cone([-.32, 1.45, .03], [-.31, 1.3, .045], .032, .004), cone([-.32, 1.45, -.03], [-.33, 1.31, -.03], .032, .004));
const hairG = sm(.012)(hairBase, ...locks(girlLocks), tail);
const tie = ring([-.222, 1.62, 0], .036, .012, PI / 2 - .2);

/* ---------- 網目にする ---------- */
function mesh(f, lo, hi, h) {
  const n = lo.map((v, i) => ceil((hi[i] - v) / h) + 1), [X, Y, Z] = n, D = new Float32Array(X * Y * Z), I = (i, j, k) => (i * Y + j) * Z + k;
  for (let i = 0; i < X; i++) for (let j = 0; j < Y; j++) for (let k = 0; k < Z; k++) D[I(i, j, k)] = f(lo[0] + i * h, lo[1] + j * h, lo[2] + k * h);
  const id = new Int32Array(X * Y * Z).fill(-1), P = [], T = [];
  for (let i = 0; i < X - 1; i++) for (let j = 0; j < Y - 1; j++) for (let k = 0; k < Z - 1; k++) {
    const v = [0, 1, 2, 3, 4, 5, 6, 7].map(c => D[I(i + (c & 1), j + (c >> 1 & 1), k + (c >> 2))]), s = v.filter(d => d < 0).length; if (!s || s === 8) continue;
    let q = [0, 0, 0], m = 0; for (let a = 0; a < 8; a++) for (const e of [1, 2, 4]) { const b = a | e; if (b === a || (v[a] < 0) === (v[b] < 0)) continue; const t = v[a] / (v[a] - v[b]), g = [a & 1, a >> 1 & 1, a >> 2], d = [e & 1, e >> 1 & 1, e >> 2]; q = q.map((w, u) => w + g[u] + d[u] * t); m++; }
    let p = q.map((w, u) => lo[u] + ([i, j, k][u] + w / m) * h);
    id[I(i, j, k)] = P.length; P.push(p);
  }
  for (let i = 1; i < X - 1; i++) for (let j = 1; j < Y - 1; j++) for (let k = 1; k < Z - 1; k++) {
    const a = D[I(i, j, k)] < 0; for (const [e, u, w] of [[[1, 0, 0], [0, 1, 0], [0, 0, 1]], [[0, 1, 0], [0, 0, 1], [1, 0, 0]], [[0, 0, 1], [1, 0, 0], [0, 1, 0]]]) {
      const b = D[I(i + e[0], j + e[1], k + e[2])] < 0; if (a === b) continue;
      const g = (p, q) => id[I(i - u[0] * p - w[0] * q, j - u[1] * p - w[1] * q, k - u[2] * p - w[2] * q)], c = [g(1, 1), g(0, 1), g(0, 0), g(1, 0)]; if (!a) c.reverse(); T.push(c[0], c[1], c[2], c[0], c[2], c[3]);
    }
  }
  const e = h * .35, N = P.map(p => { const g = [0, 1, 2].map(u => { const a = [...p], b = [...p]; a[u] += e; b[u] -= e; return f(...a) - f(...b); }), l = hypot(...g) || 1; return g.map(v => v / l); });
  return { P, N, T };
}
// 骨の重み。いちばん近い2本
const segD = (p, a, b) => { const d = b.map((v, i) => v - a[i]), q = p.map((v, i) => v - a[i]), t = clamp((q[0] * d[0] + q[1] * d[1] + q[2] * d[2]) / (d[0] ** 2 + d[1] ** 2 + d[2] ** 2), 0, 1); return hypot(...q.map((v, i) => v - d[i] * t)); };
function weigh(p, use, k = 7) { const w = use.map(n => { const b = BONES[BI[n]]; return [BI[n], 1 / (segD(p, J[b[1]], J[b[2]]) + .012) ** k]; }).sort((a, b) => b[1] - a[1]), a = w[0], b = w[1] ?? [a[0], 0]; return [a[0], b[0], a[1] / (a[1] + b[1])]; }
const side = p => p[2] < 0 ? 'L' : 'R';
const body = p => { const s = side(p), z = abs(p[2]); { const t = clamp((z - .125) / .1, 0, 1) * clamp((.13 - segD(p, J['sh' + s], J['el' + s])) / .03, 0, 1), q = t * t * (3 - 2 * t); if (q > .01) return q > .5 ? [BI['arm' + s], BI.chest, q] : [BI.chest, BI['arm' + s], 1 - q]; } const t = clamp((p[1] - .96) / .19, 0, 1), q = t * t * (3 - 2 * t); return q > .5 ? [BI.chest, BI.pelvis, q] : [BI.pelvis, BI.chest, 1 - q]; };
const one = n => () => [BI[n], BI[n], 1];

const allB = uni(head, neck, shirt, pants, shoes, cap, hairB, both(arm), both(fist)), allG = uni(head, neck, shirt, skirt, legs, shoes, cap, hairG, both(arm), both(fist));
// 名前, 式, 範囲, 目の細かさ, 重み, 影を拾う相手
const bx = [-.45, -.02, -.62], BX = [.45, 1.95, .62], box = (x0, y0, z0, x1, y1, z1) => [[x0, y0, z0], [x1, y1, z1]];
const PARTS = [
  ['face', head, box(-.24, 1.4, -.22, .24, 1.86, .22), .0128, one('head'), allB],
  ['skin', uni(neck, both((n, s) => ear(s)), both(arm), fist('R', 1)), box(-.12, .74, -.55, .12, 1.64, .64), .0104, p => p[1] > 1.45 || (abs(p[2]) < .1) ? weigh(p, ['head', 'chest'], 3) : weigh(p, ['arm', 'fore', 'hand'].map(n => n + side(p))), allB],
  ['glove', fist('L', -1, .0022), box(-.09, .74, -.64, .1, .97, -.42), .0092, one('handL'), allB],
  ['shirt', shirt, box(-.24, .86, -.36, .24, 1.45, .36), .0146, body, allB],
  ['trim', trim, box(-.14, 1.0, -.36, .16, 1.47, .36), .008, p => abs(p[2]) > .15 ? [BI['arm' + side(p)], BI.chest, 1] : [BI.chest, BI.chest, 1], allB],
  ['pants', pants, box(-.18, .04, -.22, .18, 1.01, .22), .0152, p => { const t = clamp((p[1] - .8) / .12, 0, 1), s = side(p); return t >= 1 ? [BI.pelvis, BI.pelvis, 1] : t > 0 ? [BI.pelvis, BI['thigh' + s], t] : weigh(p, ['thigh' + s, 'shin' + s]); }, allB],
  ['legs', legs, box(-.12, .04, -.22, .12, 1.0, .22), .0159, p => weigh(p, ['thigh' + side(p), 'shin' + side(p)]), allG],
  ['skirt', skirt, box(-.3, .66, -.32, .3, 1.01, .32), .0134, p => { const t = clamp((.93 - p[1]) / .3, 0, 1) * .75; return [BI.pelvis, BI['thigh' + side(p)], 1 - t * clamp(abs(p[2]) / .05, 0, 1)]; }, allG],
  ['socks', socks, box(-.08, .05, -.18, .08, .21, .18), .0134, p => weigh(p, ['shin' + side(p), 'foot' + side(p)]), allG],
  ['shoes', shoes, box(-.11, -.01, -.2, .23, .16, .2), .0116, p => weigh(p, ['foot' + side(p)]), allB],
  ['soles', soles, box(-.12, -.02, -.21, .24, .13, .21), .0092, p => weigh(p, ['foot' + side(p)]), allB],
  ['hairB', hairB, box(-.26, 1.4, -.24, .24, 1.86, .24), .0128, one('head'), allB],
  ['hairG', hairG, box(-.42, 1.22, -.24, .24, 1.86, .24), .0128, one('head'), allG],
  ['tie', tie, box(-.28, 1.55, -.07, -.17, 1.69, .07), .0085, one('head'), allG],
  ['cap', cap, box(-.26, 1.6, -.24, .36, 1.88, .24), .0104, one('head'), allB],
];
// 1回目（--fine 出力先）は細かい網目を書き出し、man.py（Blender）が滑らかにして面を減らす。2回目（--pack 出力先）で重みと陰を付けて1つにまとめる
const [mode, dir] = process.argv.slice(2);
if (mode === '--fine') { for (const [name, f, [lo, hi], h] of PARTS) { const { P, T } = mesh(f, lo, hi, h * .56), l = P.map(p => 'v ' + p.map(v => v.toFixed(5)).join(' ')); for (let i = 0; i < T.length; i += 3) l.push(`f ${T[i] + 1} ${T[i + 1] + 1} ${T[i + 2] + 1}`); fs.writeFileSync(path.join(dir, name + '.obj'), l.join('\n')); console.log(name, P.length); } process.exit(); }
const readFine = name => { const P = [], N = [], T = []; for (const l of fs.readFileSync(path.join(dir, name + '.txt'), 'utf8').split('\n')) { const w = l.split(' '), n = w.slice(1).map(Number); if (w[0] === 'v') { P.push(n.slice(0, 3)); N.push(n.slice(3)); } else if (w[0] === 'f') T.push(...n); } return { P, N, T }; };
const out = { joints: J, bones: BONES, parts: {} }; let total = 0, tris = 0;
for (const [name, f, [lo, hi], h, w, all] of PARTS) {
  const { P, N, T } = readFine(name), n = P.length; total += n; tris += T.length / 3; if (n > 65535) throw Error(name);
  const buf = Buffer.alloc(n * 13 + T.length * 2);
  P.forEach((p, i) => {
    let ao = 1; for (const [d, k] of [[.012, 9], [.03, 6], [.06, 3], [.1, 1.6]]) ao -= max(0, d - all(p[0] + N[i][0] * d, p[1] + N[i][1] * d, p[2] + N[i][2] * d)) * k; // くぼみを暗く
    const [a, b, k] = w(p); p.forEach((v, u) => buf.writeInt16LE(round(v * 16000), i * 6 + u * 2)); N[i].forEach((v, u) => buf.writeInt8(round(v * 127), n * 6 + i * 3 + u));
    buf[n * 9 + i] = round(clamp(ao, .3, 1) * 255); buf[n * 10 + i * 3] = a; buf[n * 10 + i * 3 + 1] = b; buf[n * 10 + i * 3 + 2] = round(k * 255);
  });
  T.forEach((v, i) => buf.writeUInt16LE(v, n * 13 + i * 2)); out.parts[name] = [n, T.length, buf.toString('base64')]; console.log(name, n, T.length / 3);
}
const file = path.join(__dirname, '../../assets/golf/man.js'); fs.writeFileSync(file, `'use strict';\n// tool/golf/man.js が作る。手で直さない\nconst MAN = ${JSON.stringify(out)};\n`); console.log('計', total, '点', tris, '面', round(fs.statSync(file).size / 1024), 'KB');
