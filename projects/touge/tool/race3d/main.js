// 勝負どころの3D。画面側（ui.js）からは window.Scene3D だけを使う。
//   const scene = await Scene3D.make(canvas, 重ねる絵の canvas)
//   await scene.play({ type, env: 'clear' | 'rain' | 'fog' | 'high' | 'sunset', ok, from, to, rank, field, me, withAce, ace: 'ace' | 'hayase' | …, rival: 'kiryu' | 'kurosawa', rivalName, aceName, meName, senior, say, cut, hud, se })
//   大会で走っている間の抜き合いは scene.chase()（chase.js）
//   type 途中: rise 前へ上がる / hold 集団の中で耐える / crack ちぎれかける / wind エースの前で風を受ける / follow 相手の仕掛けを追う（from が後ろなら集団の中から）
//        最後: self 自分で走る（rank と from で、仕掛ける・追い抜く・入賞争い・集団・1人 に分かれる。sprint なら直線勝負） / lead エースを送り出す（rank はエースの順位）
//        流す: cruise 主人公(hero)のすぐ後ろにエース(ace)と mate。near=まわりの他校の人数(0〜5) foe=相手のエースも映る。止めるまで続く（scene.cruise で使う）
//   from=場面の前の順位 to=あとの順位 rank=最後の順位
// 時刻 t は秒。スローのあいだは t もゆっくり進む。
import * as THREE from 'three';
import { V, clamp, ease, mix, keys } from './look.js';
import { Rider, loadKit } from './rider.js';
import { makeChase } from './chase.js';
import { makeWorld, PLACE as SPOTS, P, heading, grade, TRACK } from './world.js';

/* ---------- 人 ---------- */
const GREEN = { kind: 0, main: 0x1f9a82, sub: 0xffffff, dark: 0x0f4c44, frame: 0xf7f9f8, accent: 0x1f9a82, cap: 0xf7f7f4, capLine: 0x1f9a82 }, BLUE = { kind: 0, main: 0x2452b8, sub: 0xffffff, dark: 0x12285e, frame: 0xf7f9f8, accent: 0x2452b8, cap: 0xf7f7f4, capLine: 0x2452b8 }, PURPLE = { kind: 1, main: 0x4b2c86, sub: 0xff9224, dark: 0x24163f, frame: 0x23262e, accent: 0xff9224, cap: 0x34425a, capLine: 0xff9224, shoe: 0x2a2440 }, LIME = { kind: 1, main: 0xa6cc3c, sub: 0x25323a, dark: 0x3d4d1c, frame: 0x25323a, accent: 0x9dbb42, cap: 0x2b2f38, capLine: 0x9dbb42 };
export const LOOKS = {
  hero: { ...GREEN, hair: 0x2c2228, eye: 0xa03a26, style: 'hairSpiky', num: '47' },
  kiryu: { ...PURPLE, hair: 0x6b4030, eye: 0xd9742c, style: 'hairShort', num: '1' },
  kurosawa: { ...LIME, hair: 0x23262e, eye: 0x6f7f52, style: 'hairSpiky', flip: true, skin: 0xf0d8c4, num: '18', build: .006, tall: 1.02, base: { focus: .35 } },
  ace: { ...GREEN, cap: 0x20262e, hair: 0x3d3f44, eye: 0x6f8088, style: 'hairShort', cut: 'sweep', flip: true, shape: { eye: [.90, .10], brow: [1.15, .002, .10], jaw: -.02, long: .003 }, num: '41', tall: 1.03, build: .003 },
  hayase: { ...GREEN, cap: 0x7cc6ec, hair: 0x7a4630, eye: 0x6a3222, style: 'hairShort', cut: 'spiky', shape: { eye: [1.08, .18], brow: [1.3, .003, .28], jaw: .02 }, num: '45', tall: .97 },
  asahina: { ...GREEN, cap: 0xffffff, hair: 0xd4d6d8, eye: 0xb08a35, style: 'hairShort', cut: 'shag', flip: true, shape: { eye: [1.0, .06], brow: [.8, 0, .04], jaw: -.07 }, num: '46', tall: .96, build: -.004 },
  kijima: { ...GREEN, cap: 0xe0402f, hair: 0x1c1d22, eye: 0x5a3426, style: 'hairSpiky', cut: 'up', flip: true, shape: { eye: [.80, .12], brow: [3.2, .004, .22], jaw: .10, long: .003 }, num: '43', build: .009, tall: 1.03 },
  iguchi: { ...GREEN, cap: 0xf4c430, hair: 0xb08a5e, eye: 0x6b7a4a, style: 'hairShort', cut: 'bangs', shape: { eye: [.74, -.08], brow: [1.05, -.001, .02], jaw: .01, long: .004 }, num: '42', tall: 1.01 },
  togawa: { ...GREEN, cap: 0x2f62c4, hair: 0x23304a, eye: 0x4f6d92, style: 'hairShort', cut: 'sweep', flip: true, glasses: 0x59636e, shape: { eye: [.88, .02], brow: [1.0, .001, .05], jaw: -.04 }, num: '44', tall: .99, build: -.003 },
  kusunoki: { ...GREEN, cap: 0x14956f, hair: 0x241f1e, eye: 0x4a3426, style: 'hairSpiky', cut: 'buzz', shape: { eye: [.84, -.02], brow: [2.2, 0, .02], jaw: .15, long: .002 }, num: '48', tall: 1.07, build: .013 },
  ashida: { ...GREEN, cap: 0xff8a1e, hair: 0xe07a35, eye: 0x3f8f5a, style: 'hairSpiky', cut: 'up', flip: true, band: 0xf4f6f7, shape: { eye: [1.12, .12], brow: [1.2, .002, .20], jaw: -.01, long: -.003 }, num: '49', tall: .95 },
  // 新入生の顔 n1〜n24（だれがどの顔になるかは、遊ぶたびに変わる）
  n1: { ...GREEN, cap: 0x8a5ac8, hair: 0x1f2f66, eye: 0x4f86c0, style: 'hairShort', cut: 'tail', shape: { eye: [.86, .10], brow: [1.1, .002, .12], jaw: -.03, long: .002 }, num: '61', tall: 1.0 },
  n2: { ...GREEN, cap: 0xf27ea8, hair: 0xefe2b0, eye: 0x6a4630, style: 'hairSpiky', cut: 'buzz', shape: { eye: [.86, .04], brow: [2.0, .001, .10], jaw: .12 }, num: '62', build: .010, tall: 1.03 },
  n3: { ...GREEN, cap: 0xb7d63a, hair: 0x1c1a1c, eye: 0x7a4a30, style: 'hairSpiky', cut: 'curly', mark: 'freckle', flip: true, shape: { eye: [1.12, .02], brow: [1.3, .003, -.02], jaw: 0 }, num: '63', tall: .97 },
  n4: { ...GREEN, cap: 0x7a4a2c, hair: 0x4a3028, eye: 0x7a4a34, style: 'hairShort', cut: 'slick', flip: true, shape: { eye: [.76, .14], brow: [1.0, .002, .16], jaw: -.02, long: .003 }, num: '64', tall: 1.04 },
  n5: { ...GREEN, cap: 0x9aa4ae, hair: 0x1f6a50, eye: 0x3f8f6a, style: 'hairShort', cut: 'messy', glasses: 0x15161a, shape: { eye: [1.0, -.04], brow: [.9, .002, -.10], jaw: -.02 }, num: '65', tall: .97, build: -.003 },
  n6: { ...GREEN, cap: 0x8c1430, hair: 0xa01838, eye: 0xd98a2c, style: 'hairSpiky', cut: 'up', mark: 'tape', shape: { eye: [.90, .20], brow: [1.8, .003, .30], jaw: .04 }, num: '66', build: .005 },
  n7: { ...GREEN, cap: 0x2fc0c8, hair: 0x15161a, eye: 0x7a5aa8, style: 'hairShort', cut: 'bangs', flip: true, skin: 0xfdf3ee, shape: { eye: [.80, -.06], brow: [.8, 0, -.02], jaw: -.06, long: .002 }, num: '67', tall: .96, build: -.004 },
  n8: { ...GREEN, cap: 0xd8c08a, hair: 0xe0a23c, eye: 0x4f9a5a, style: 'hairSpiky', cut: 'up', flip: true, shape: { eye: [.96, .06], brow: [1.0, .002, .08], jaw: -.02 }, num: '68', tall: 1.02 },
  n9: { ...GREEN, cap: 0x4a5a2a, hair: 0x33241e, eye: 0x3a261c, style: 'hairSpiky', cut: 'afro', skin: 0xa8704c, shape: { eye: [1.0, 0], brow: [1.6, .002, .04], jaw: .06 }, num: '69', build: .006, tall: 1.01 },
  n10: { ...GREEN, cap: 0xf2b84a, hair: 0x15161a, eye: 0x6a4228, style: 'hairSpiky', cut: 'shaved', skin: 0xd9a272, shape: { eye: [.92, .10], brow: [1.5, .002, .16], jaw: .01 }, num: '50', tall: 1.02 },
  n11: { ...GREEN, cap: 0x2b3f6b, hair: 0xa8d4ee, eye: 0x7f98a8, style: 'hairShort', cut: 'shag', skin: 0xfdf3ee, shape: { eye: [.86, .04], brow: [.8, 0, .02], jaw: -.06, long: .002 }, num: '51', tall: .99, build: -.004 },
  n12: { ...GREEN, cap: 0xc65a3a, hair: 0x6b4328, eye: 0x5a3a26, style: 'hairShort', cut: 'bowl', manga: { wide: .17, chin: -.002, lid: .8 }, flip: true, shape: { eye: [.84, -.04], brow: [1.5, .002, -.04], jaw: .17, long: -.003 }, num: '52', tall: .98, build: .014 },
  n13: { ...GREEN, cap: 0x3a2a5a, hair: 0x7a4fc4, eye: 0x8a5ac8, style: 'hairSpiky', cut: 'spiky', shape: { eye: [1.04, .18], brow: [1.2, .003, .22], jaw: -.01 }, num: '53', tall: .98 },
  n14: { ...GREEN, cap: 0xe8d8b8, hair: 0x9a5a30, eye: 0x8a7a48, style: 'hairShort', cut: 'long', flip: true, shape: { eye: [.94, 0], brow: [1.0, .001, .02], jaw: -.02, long: .002 }, num: '54', tall: 1.03, build: -.002 },
  n15: { ...GREEN, cap: 0x5a6470, hair: 0x8e9196, eye: 0x4a4a52, style: 'hairShort', cut: 'bangs', mark: 'mole', shape: { eye: [.88, .06], brow: [1.0, .001, .08], jaw: -.03, long: .003 }, num: '55', tall: 1.03 },
  n16: { ...GREEN, cap: 0xffd0dc, hair: 0xf08a98, eye: 0x7a4a30, style: 'hairSpiky', cut: 'up', flip: true, shape: { eye: [1.04, .12], brow: [1.0, .002, .14], jaw: -.02, long: -.003 }, num: '56', tall: .94, build: -.002 },
  n17: { ...GREEN, cap: 0x101318, hair: 0x15161a, eye: 0x2c2422, style: 'hairSpiky', cut: 'slick', shape: { eye: [.84, .16], brow: [1.9, .001, .22], jaw: .02, long: .003 }, num: '57', tall: 1.04, build: .003 },
  n18: { ...GREEN, cap: 0xd83a3a, hair: 0xe6c468, eye: 0x4f9ad0, style: 'hairShort', cut: 'sweep', flip: true, glasses: 0xb02a30, shape: { eye: [.92, .08], brow: [1.0, .002, .10], jaw: -.03 }, num: '58', tall: 1.0, build: -.002 },
  n19: { ...GREEN, cap: 0xf28a3a, hair: 0x1a181a, eye: 0x4a2e20, style: 'hairShort', cut: 'dread', skin: 0x8a5638, shape: { eye: [.88, -.06], brow: [1.4, .002, .02], jaw: .02, long: .002 }, num: '59', tall: 1.05 },
  n20: { ...GREEN, cap: 0xffe23a, hair: 0x1a1a1e, eye: 0xd9a42c, style: 'hairSpiky', cut: 'spiky', streak: 0xffe21a, shape: { eye: [.96, .20], brow: [1.4, .003, .26], jaw: 0 }, num: '60', tall: .99 },
  n21: { ...GREEN, cap: 0xb0b8c0, hair: 0x121317, eye: 0x201c1c, style: 'hairSpiky', cut: 'slick', flip: true, shape: { eye: [.80, .12], brow: [2.2, .002, .24], jaw: .04, long: .003 }, num: '70', tall: 1.05, build: .006 },
  n22: { ...GREEN, cap: 0x6a7a3a, hair: 0x76824a, eye: 0x8a8f8a, style: 'hairShort', cut: 'bangs', flip: true, shape: { eye: [.76, -.10], brow: [1.0, -.001, -.02], jaw: -.02, long: .003 }, num: '72', tall: 1.02, build: -.004 },
  n23: { ...GREEN, cap: 0x1f4f9a, hair: 0x3a70a8, eye: 0x7f8a94, style: 'hairShort', cut: 'crop', shape: { eye: [.86, .08], brow: [2.0, .001, .14], jaw: .09 }, num: '73', tall: 1.03, build: .007 },
  n24: { ...GREEN, cap: 0xf6e6c8, hair: 0xdccaa8, eye: 0xa88a5a, style: 'hairShort', cut: 'sweep', skin: 0xfdeee2, shape: { eye: [1.04, -.02], brow: [.8, .001, -.02], jaw: -.07 }, num: '74', tall: .94, build: -.005 },
  ogochi: { kind: 0, main: 0xdc2a2c, sub: 0xffffff, dark: 0x5a1416, cap: 0xffffff, capLine: 0xdc2a2c, frame: 0xdc2a2c, accent: 0xffffff, hair: 0xe8c75a, eye: 0x3f8fd0, style: 'hairSpiky', num: '9', build: .012, tall: 1.05 },
  kamishiro: { kind: 1, main: 0x7cc6ec, sub: 0xffffff, dark: 0x2a5f86, cap: 0xffffff, capLine: 0x7cc6ec, frame: 0xf4f8fa, accent: 0x7cc6ec, hair: 0x2b3f6b, eye: 0x4f9a35, num: '5', build: -.004 },
  matteo: { kind: 1, main: 0xf2c21c, sub: 0x2a2a2a, dark: 0x6b5410, cap: 0xffffff, capLine: 0xf2c21c, frame: 0x2a2a2a, accent: 0xf2c21c, hair: 0x4a2c20, eye: 0xb0702a, style: 'hairSpiky', skin: 0xe6bf9c, num: '21' },
  soma: { ...BLUE, hair: 0x1c1d22, eye: 0x4a3a30, style: 'hairShort', num: '71', tall: 1.02, build: .004 },
  // 相手のエース（races.js の ACES）。服の色は play() の dye で学校の色になる
  seo: { ...PURPLE, kind: 0, hair: 0xa8562a, eye: 0x5a3426, style: 'hairSpiky', cut: 'messy', skin: 0xf0cba8, num: '3', base: { smirk: .5 } }, kai: { ...PURPLE, hair: 0x4a3228, eye: 0x6a4630, style: 'hairShort', cut: 'sweep', num: '2', tall: .97, build: -.003 }, toba: { ...PURPLE, kind: 0, hair: 0x1c1a1c, eye: 0x2a2422, style: 'hairSpiky', cut: 'buzz', shape: { eye: [.76, 0], brow: [2.4, 0, .05], jaw: .15 }, num: '6', tall: 1.07, build: .014 }, izumi: { ...PURPLE, kind: 0, hair: 0x15161a, eye: 0x3a3436, style: 'hairShort', cut: 'bangs', glasses: 0xb9c0c6, num: '8', build: -.003 },
  oba: { ...PURPLE, kind: 0, hair: 0x1c1a1c, eye: 0x5a3426, style: 'hairSpiky', cut: 'messy', skin: 0xe8ba92, num: '4', build: .005, base: { smirk: .5 } }, miyoshi: { ...PURPLE, kind: 0, hair: 0xa4a6aa, eye: 0x6f7780, style: 'hairShort', cut: 'shag', num: '11', build: -.004 }, shirai: { ...PURPLE, kind: 0, hair: 0xf0c860, eye: 0x7fb6dc, style: 'hairShort', cut: 'up', flip: true, skin: 0xfdf3ee, num: '14' },
  // ほかの学校の人。服の色は dye() で替える
  foe0: { ...PURPLE, kind: 0, hair: 0x2b2326, eye: 0x5a4030, style: 'hairShort', num: '12' }, foe1: { ...PURPLE, kind: 0, hair: 0x6b4030, eye: 0x6a4a2a, style: 'hairSpiky', num: '27', build: .006, tall: 1.02 }, foe2: { ...PURPLE, kind: 0, hair: 0x3a3f55, eye: 0x4f6d92, style: 'hairShort', flip: true, num: '33', tall: .97 }, foe3: { ...PURPLE, kind: 0, hair: 0x15161a, eye: 0x4a3426, style: 'hairSpiky', flip: true, num: '56', build: .010 },
  victor: { ...BLUE, hair: 0xd9b45a, eye: 0x7a8a96, style: 'hairShort', flip: true, num: '1', tall: 1.07, build: .008 },
};
/* 卒業後（o.pro）は、緑だった人も青いジャージで走る */
export const lookOf = id => { const base = id.replace('+', ''); return id.endsWith('+') ? { ...LOOKS[base], ...BLUE } : LOOKS[base]; };
const COLOR = { kiryu: '紫', matteo: '黄色', kamishiro: '水色' };
const PACK = [{ kind: 0, main: 0xdc2a2c, sub: 0xffffff, dark: 0x5a1416, cap: 0xffffff, capLine: 0xdc2a2c, frame: 0xdc2a2c, accent: 0xffffff, hair: 0xe8c75a, tall: 1.03 }, { kind: 1, main: 0x7cc6ec, sub: 0xffffff, dark: 0x2a5f86, cap: 0xffffff, capLine: 0x7cc6ec, frame: 0xf4f8fa, accent: 0x7cc6ec, hair: 0x2b3f6b }, { ...PURPLE, hair: 0x202028, build: .006 },
  { kind: 0, main: 0xf0bd2c, sub: 0x222222, dark: 0x333333, cap: 0x222222, capLine: 0xf0bd2c, frame: 0x222222, accent: 0xf0bd2c, hair: 0x33261f, tall: .97 }, { ...GREEN, hair: 0x4a3428, build: .004 }, { ...LIME, hair: 0x15161a, tall: 1.02 }], PLACE = [[-2.6, .85], [-3.2, -.95], [-4.5, .05], [-5.0, 1.45], [-5.6, -1.5], [-6.6, .6]];
const CLOTHES = [[0xffffff, 0xf4a259], [0xf4a259, 0xffffff], [0x5fa8d3, 0xffffff], [0xe76f7a, 0xffe3e6], [0xf2d16b, 0xd98e2b], [0x84b86b, 0xffffff], [0xb79ad6, 0xffffff], [0x3f6fb0, 0xf2f2f2]], HAIR = [0x2b2326, 0x6b4030, 0x3a3436, 0x8a5a36, 0x1f2026, 0x4a3428, 0x2c2a33, 0x9a938c];

/* ---------- 場面。act は時刻ごとの [前後のずれ(m), 横の位置]。shots は [時刻, 見せ方, だれを] ---------- */
const K = (...a) => a, AWAY = 2, n0 = o => o.rank; // AWAY 秒以上あいたら、競り合いを見せない
const LANE = [[[1.4, 1.8], .95], [[.3, .1], -1], [[-.9, -.6], 1.05], [[2.9, 2.6], -.75], [[-2.1, -1.9], -.55], [[3.9, 4.2], .45]]; // 集団の中。主人公のまわりの6人の [始めと終わりの前後, 横]
const crowd = (end, back = 0) => Object.fromEntries(LANE.map(([[a, b], u], i) => [i, [K([0, a - back], [end * .5, (a + b) / 2 + .35 * (i % 2 ? 1 : -1) - back], [end, b - back], [end + 4, b * 1.6 - back]), K([0, u], [end, u])]]));
/* 場面の頭に T 秒足して、仲間（mate）がエースの前を引き、横へよける所から始める */
const later = (d, T) => { const k = l => l.map(([t, v]) => [t + T, v]), kk = o => o && Object.fromEntries(Object.entries(o).map(([i, a]) => [i, a.map(k)])), n = o => o && Object.fromEntries(Object.entries(o).map(([i, v]) => [i, v + T])), l = a => a.map(([t, ...x]) => [t + T, ...x]); return { ...d, end: d.end + T, split: d.split < 0 ? d.split : d.split + T, hv: k(d.hv), act: kk(d.act), ...(d.ext ? { ext: kk(d.ext) } : {}), go: n(d.go), ...(d.cross ? { cross: n(d.cross) } : {}), ...(d.fade ? { fade: n(d.fade) } : {}), ...(d.glance ? { glance: Object.fromEntries(Object.entries(d.glance).map(([i, [a, b, v]]) => [i, [a + T, b + T, v]])) } : {}), slow: d.slow.map(([a, b, v]) => [a + T, b + T, v]), cuts: d.cuts.map(([a, b, ...x]) => [a + T, b + T, ...x]), shots: l(d.shots), talk: l(d.talk) }; };
function pulled(d, o) {
  const T = 3.2, x = later(d, T), u = d.act[0][1][0][1]; x.act[6] = [K([0, 1.95], [1.7, 1.95], [2.6, 1.2], [3.6, -1.2], [6, -14], [9, -60]), K([0, u], [1.3, u], [2.5, u + 1.15], [6, u + 1.3])]; x.go = { ...x.go, 6: 0 }; x.fade = { ...x.fade, 6: 1.9 };
  return { ...x, cuts: [[1.5, 2.7, 'M', '行け！'], ...x.cuts], shots: [[0, 'front', 6], [1.45, 'face', 6], [2.75, 'side', 0], ...x.shots], talk: [[0, o.mateName + 'が、' + o.meName + 'の前で、最後の力を使う！'], [1.7, o.mateName + 'が、横へよけた！'], ...x.talk] };
}
function script(o) {
  if (o.type === 'self' && o.mate) return pulled(script({ ...o, mate: '' }), o);
  if (o.type === 'self') { const n = o.rank; return script({ ...o, win: n === 1, type: n > 10 && (n > o.field * .4 || o.gap >= AWAY) ? 'alone' : n > 10 ? 'bunch' : n > 3 ? 'points' : o.gap >= AWAY ? 'solo' : o.sprint ? 'duel' : n === 1 ? 'attack' : 'hunt' }); } // 始まりの順位のまま着く（途中で抜かれたり抜いたりしない。大会の画面で見えた順番と合わせる）
  if (o.type === 'lead') o = { ...o, win: o.rank === 1 };
  const far = s => Math.min(40, Math.max(16, s * 8)); // 秒の差を、絵の中の距離に（m）
  /* 前とも後ろとも離れた1〜3位。1人で走ってくる */
  if (o.type === 'solo') { const w = o.win, me = o.meName, m = far(o.gap), c = o.color || '前', sec = Math.round(o.gap);
    return { end: 14, goal: 1, split: 0, only: 1, hv: o.sprint ? K([0, 7.8], [4, 9.6], [10, 11], [14, 12.6]) : K([0, 6], [4, 7], [10, 7.6], [14, 9]), win: w ? 0 : n0(o) === 3 ? -1 : 1, cross: { 1: w ? 14 : 12.2 }, focus: () => 0, slow: [], go: { 0: 3.4, 1: 0 }, glance: w ? { 0: [4.3, 5.7, -.8] } : {},
      act: { 0: [K([0, 0]), K([0, .1], [4, .45], [14, .4])], 1: [w ? K([0, -m - 3], [14, -m]) : K([0, m + 3], [14, m], [17, m + 3]), K([0, -.4])] }, ...(n0(o) === 3 ? { ext: { 3: [K([0, m + 12], [14, m + 9], [17, m + 12]), K([0, 1])] } } : {}),
      cuts: w ? [[1.9, 3, 'H', 'このまま、行く！'], [10.1, 11.2, 'H', '見えた！']] : [[2, 3.1, 'H', 'まだ、終わってない！']], shots: [[0, 'back', 0], [1.8, 'face', 0], [3.2, 'launch', 0], [4.3, 'face', 0], [5.9, 'side', 0], [7.6, 'foot', 0], [8.5, 'back', 0], [10, 'face', 0], [11.3, 'front', 0], [13, 'line', 0]],
      talk: w ? [[0, '先頭は、緑の' + me + '！ 後ろとの差は、' + sec + '秒！'], [4.3, '振り返る。まだ、だれも来ない。'], [6.4, 'あとは、自分の脚だけだ！'], [10, 'ゴールが見えた！ もう、だれも追いつけない！'], [14, '1人で来たぁー！ ' + me + 'が、いちばん先にゴール！']]
        : [[0, n0(o) + '番手の' + me + '。前の' + c + 'とは、' + sec + '秒の差。'], [4.3, '背中は遠い。それでも、踏むのをやめない！'], [8.5, '1秒でも、前へ。'], [12.2, '先に、' + c + 'のジャージがゴールした。'], [14, me + 'は、' + n0(o) + '位でゴール！']] }; }
  const w = o.win, ok = o.ok, R = o.rivalName, A = o.aceName, col = o.color || COLOR[o.rival] || '黄緑', me = o.meName, n = o.rank;
  const third = (a, b) => n === 3 ? { ext: { 3: [a, b] } } : {}; // 3位のときだけ、もう1人が前に出る
  if (o.type === 'attack') return { end: 20, goal: 1, ...third(K([0, -3], [6, -9], [14, -7], [17, -2], [19.2, .9], [20, 2.2], [24, 5]), K([0, -.95], [16, 1.3], [24, 1.3])), split: .5, hv: K([0, 5.5], [2.2, 9.2], [8, 8.4], [14, 7.8], [17, 9.3], [20, 10.2]), win: w ? 0 : 1, focus: () => 0, slow: [[1.25, 1.6, .32]], go: { 0: .9, 1: 5.2 },
    act: { 0: [K([0, 0]), K([0, .7], [1.4, 1.2], [5, .4], [20, .55])], 1: [w ? K([0, -1.6], [1.6, -2.4], [5, -9], [8, -11.5], [12, -8.5], [16, -3.2], [20, -.9], [24, -1.4]) : K([0, -1.6], [1.6, -2.4], [5, -8], [8, -9.5], [12, -6], [16, -2], [18.4, .1], [20, 1.4], [24, 3]), K([0, -.25], [12, -.3], [16, -.5], [20, -.6])] },
    cuts: [[.15, 1.2, 'H', '行くぞ！'], [5.5, 6.8, 'R', '逃がすか']], shots: [[0, 'face', 0], [1.2, 'launch', 0], [3.0, 'back', 0], [5.4, 'face', 1], [6.9, 'side', 0], [9.4, 'air', 0], [11.9, 'foot', 0], [12.8, 'chase', 0], [15.1, 'face', 0], [16.3, 'front', 0], [19.2, 'line', 0]],
    talk: [[0, '行った！ 緑のジャージが、集団から飛び出した！'], [3, '立ちこぎでぐんぐん離す。後ろはついて行けない！'], [5.4, 'いや、' + col + 'が動いた。' + R + 'が追ってくる！'], [9.4, 'つづら折りの先に、山頂の旗が見えてきた。'], [12.8, '差が詰まる！ 残りの脚は、もうわずか！'], [17, w ? '並ぶか、逃げ切るか！' : '並んだ！ ' + col + 'が横に並んだ！'], [20, w ? '逃げ切ったぁー！ ' + o.meName + 'が、峠を制した！' : 'ゴール直前、' + col + 'がかわした…！ ' + me + 'は、' + n + '位！']] };
  if (o.type === 'lead') {
    const far = n > 3;
    return { end: 20, goal: 1, split: .5, hv: K([0, 6], [7, 7.6], [9, 9.6], [14, 8.3], [20, 10.2]), win: w ? 5 : 1, focus: x => x < 7.9 || x > 10.9 && x < 13.6 ? 0 : 5, slow: [[9.1, 9.45, .32]], go: { 0: .6, 5: 8.7, 1: 9.4 }, fade: { 0: 9 }, ...(far ? { rank: [o.from, n], cross: { 1: 17.4 }, ext: { 0: [K([0, 9], [9, 7], [15, 3], [20, 1.6], [24, 4]), K([0, .95], [24, .95])], 1: [K([0, 11], [9, 9], [15, 5], [20, 3], [24, 6]), K([0, -.8], [24, -.8])], 3: [K([0, 6], [9, 4], [14, .4], [17, -1.2], [20, -2.2], [24, -2.6]), K([0, -1.2], [24, -1.2])] } } : third(K([0, -6], [12, -7], [17, -2], [19.4, .9], [20, 2], [24, 5]), K([0, 1.5], [24, 1.5]))),
      act: { 0: [K([0, 0], [7.5, 0], [12, -9], [14, -15], [20, -34], [24, -46]), K([0, .3], [7, .3], [9, -.6])], 5: [K([0, -1.9], [7, -1.9], [9.2, 1.5], [12, 1], [20, 0]), K([0, .3], [6.6, .35], [8, 1.3], [11, .6], [20, .55])],
        1: [far ? K([0, 14], [10, 20], [20, 24], [24, 28]) : w ? K([0, -4], [7.5, -3.8], [10, -5.5], [14, -5], [17, -2], [20, -.9], [24, -1.4]) : K([0, -4], [7.5, -3.8], [10, -5], [14, -3.6], [18, -.2], [20, 1.4], [24, 3]), K([0, -.5], [7, -.5], [20, -.6])] },
      cuts: [[.15, 1.3, 'H', o.senior ? '先輩、乗って！' : '乗れ！'], [7.95, 9.05, 'A', 'あとは任せろ'], [11.1, 12.4, 'H', '行けぇー！']], shots: [[0, 'face', 0], [1.4, 'front', 0], [3.8, 'side', 0], [6.0, 'foot', 0], [6.8, 'back', 0], [7.9, 'face', 5], [9.1, 'launch', 5], [11, 'face', 0], [12.4, 'back', 0], [13.6, 'chase', 5], [15.2, 'face', 5], [16.4, 'front', 5], [19.2, 'line', 5]],
      talk: [[0, '緑が動いた！ ' + me + 'が、' + A + 'を引いて上がっていく！'], [3.8, far ? '前を行くのは' + R + '。差は大きいが、まだ数人が射程に見える！' : '全部使い切るつもりだ。後ろは一列に伸びた！'], [7.9, '出た！ ' + A + 'が発射された！'], [11, '脚を使い切った' + me + 'が、道の先を見つめる。遠ざかっていく、' + A + 'の背中！'], [13.6, far ? A + 'が前の数人に迫る。1つでも上へ！' : col + 'の' + R + 'が来た。残り200メートル！'], [15.8, far ? '1人かわした！ まだ踏む！' : '並ぶ、並ぶ、どっちだ！'],
        [20, w ? A + 'だぁー！ 緑のジャージが、山頂で両手を上げた！' : far ? A + 'は、' + n + '位でゴール！' : '届かない…！ ' + A + 'は、' + n + '位！'], [21.6, me + 'も、' + o.me + '位でゴール。もう、ハンドルを握るのがやっとだ。']] };
  }
  if (o.type === 'hunt') return { end: 17, goal: 1, split: 3.2, ...third(K([0, 9], [8, 8], [14, 3], [17, 1.8], [17.8, 2.8], [19.2, 8]), K([0, 1.2], [21, 1.2])), hv: K([0, 6.4], [3.2, 6.6], [5, 8.8], [11, 8.2], [14, 9.4], [17, 10.2]), win: w ? 0 : n === 3 ? -1 : 1, focus: () => 0, slow: [[3.2, 3.55, .3]], go: { 0: 3.1, 1: 0 }, glance: { 1: [6.7, 8, -.7] },
    act: { 0: [K([0, 0]), K([0, .1], [4, .5], [17, .5])], 1: [w ? K([0, 9], [5, 9.5], [10, 5], [13.6, 1.4], [15.6, -.1], [17, -.9], [21, -1.6]) : K([0, 9], [5, 9.5], [10, 6], [14, 2.8], [17, 1.1], [18.2, 2], [19.6, 7]), K([0, -.3], [21, -.55])] },
    cuts: [[2, 3.1, 'H', 'まだ、届く！'], [6.8, 7.9, 'R', '…来たか']], shots: [[0, 'back', 0], [2, 'face', 0], [3.15, 'launch', 0], [4.9, 'air', 0], [6.7, 'face', 1], [8.1, 'chase', 0], [10.6, 'foot', 0], [11.4, 'back', 0], [13.2, 'face', 0], [14.3, 'front', 0], [16.2, 'line', 0]],
    talk: [[0, o.from + '番手の' + me + '。先頭は、ずっと上だ。'], [3.15, '出た！ ' + me + 'が、1人で前を追う！'], [6.7, R + 'が振り返った。緑が、近づいてくる！'], [10.6, '差が詰まる。5メートル、4メートル！'], [14.3, w ? '並んだ！ そして、前へ！' : 'あと少し！ その少しが、遠い！'], [17, w ? '逆転だぁー！ ' + me + 'が、最後の最後でつかまえた！' : '追い上げは、ここまで。' + me + 'は、' + n + '位！']] };
  if (o.type === 'points') { const f = o.gap >= AWAY ? far(o.gap) : 0, b = o.gapB >= AWAY ? far(o.gapB) : 0, go = (d, l) => l.map(([t, v]) => [t, v + d]); return { end: 15, goal: 1, split: 0, only: 1, hv: K([0, 6.4], [6, 7.2], [11, 7.8], [15, 9.4]), win: 1, cross: { 1: 12 }, rank: [o.from, n], after: { calm: .5, gasp: .6 }, focus: () => 0, slow: [], go: { 0: 4.6, 1: 0 },
    act: { 0: [K([0, 0]), K([0, .1], [15, .1])], 1: [K([0, 22], [15, 25], [19, 29]), K([0, -.2])] }, ext: { 0: [go(f, K([0, 4.6], [8, 3.2], [13, 1.9], [15, 1.3], [19, 3])), K([0, .95])], 1: [go(f, K([0, 6.4], [10, 4.4], [15, 2.9], [19, 6])), K([0, -.9])], 3: [go(-b, K([0, -2.6], [7, -.7], [10.5, -.5], [15, -1.9], [19, -2.4])), K([0, -.95])], 5: [go(f, K([0, 8.6], [15, 5], [19, 9])), K([0, .35])], 2: [go(-b, K([0, -2.2], [15, -2.8], [19, -3])), K([0, .8])] },
    cuts: [[2.4, 3.7, 'H', '1つでも、前へ…！']], shots: [[0, 'back', 0], [2.4, 'face', 0], [3.8, 'chase', 0], [6.2, 'side', 0], [8.6, 'foot', 0], [9.4, 'back', 0], [11.6, 'face', 0], [12.7, 'front', 0], [14.2, 'line', 0]],
    talk: [[0, '先頭は、もうゴールの目の前だ。' + (f ? n + '番手の' + me + '。前とは、' + Math.round(o.gap) + '秒の差。' : me + 'のすぐ前に、数人の背中。')], [3.8, '優勝争いの後ろにも、もう1つの戦いがある！'], [7, b ? '後ろは、まだ来ない。前だけを見て踏む！' : '後ろから1人、並びかけてくる！ 前へは行かせない！'], [11.6, 'ゴールで歓声が上がった。先頭が、いま着いた！'], [15, me + 'は、' + n + '位でゴール！']] }; }
  if (o.type === 'bunch') return { end: 12, goal: 1, split: 0, only: 1, hide: 1, hv: K([0, 6], [6, 6.6], [12, 9]), win: -1, rank: [o.from, n], after: { calm: .6, gasp: .5 }, focus: () => 0, slow: [], go: { 0: 7.5 }, act: { 0: [K([0, 0]), K([0, .02])], 1: [K([0, 60]), K([0, 0])] }, ext: crowd(12),
    cuts: [[4.2, 5.4, 'H', '抜けられない…！']], shots: [[0, 'pass', 0], [2, 'side', 0], [4.2, 'face', 0], [5.5, 'back', 0], [8, 'low', 0], [9.8, 'front', 0], [11.2, 'line', 0]],
    talk: [[0, '先頭は行ってしまった。大きな集団が、ひとかたまりで走ってくる。'], [4.2, '前も、横も、人の壁。' + me + 'は、その真ん中だ。'], [8, '最後の直線。全員が、いっせいに腰を上げる！'], [12, '集団がなだれこむ！ ' + me + 'は、' + n + '位。']] };
  if (o.type === 'alone') return { end: 13, goal: 1, split: 0, only: 1, hide: 1, cad: .95, hv: K([0, 4.4], [8, 4], [13, 4.9]), win: -1, rank: [o.from, n], after: { gasp: .8 }, focus: () => 0, slow: [], go: { 0: 9.5 }, act: { 0: [K([0, 0]), K([0, .3], [3, -.25], [6, .3], [9, -.15], [13, 0])], 1: [K([0, 60]), K([0, 0])] },
    cuts: [[6.4, 7.8, 'H', 'まだ…踏める']], shots: [[0, 'air', 0], [1.6, 'side', 0], [3.6, 'back', 0], [5.4, 'foot', 0], [6.4, 'face', 0], [8.2, 'back', 0], [10, 'front', 0], [12, 'line', 0]],
    talk: [[0, '集団は、もう見えない。道の上には、' + me + 'が1人だけ。'], [5, '聞こえるのは、自分の息と、チェーンの音。'], [8.2, '沿道の拍手が、ゆっくり近づいてくる。'], [13, n + '位。' + me + 'は、最後まで足をつかなかった。']] };
  /* 指示を選んでいる間、ずっと走っている絵 */
  if (o.type === 'cruise') { const near = Object.fromEntries([[1.9, .95], [-3.2, -1], [3.4, -.75], [-5.4, .8], [5.2, .5]].slice(0, o.near).map(([s, u], i) => [[0, 1, 3, 5, 2][i], [K([0, s], [12, s + .7], [24, s]), K([0, u], [24, u])]]));
    return { goal: 0, split: 0, only: 1, hide: !o.foe, win: -1, focus: () => 0, slow: [], go: {}, end: 24, with: o.ace ? 5 : 0, hv: K([0, 6.6], [24, 6.6]), rank: [1, 1], act: { 0: [K([0, 0]), K([0, .05], [12, -.1], [24, .05])], ...(o.ace ? { 5: [K([0, -2]), K([0, .1], [12, -.05], [24, .1])] } : {}), ...(o.mate ? { 6: [K([0, -4]), K([0, -.05], [12, .1], [24, -.05])] } : {}), 1: [K([0, 4.4], [12, 3.8], [24, 4.4]), K([0, -.3])] },
      ext: near, cuts: [], shots: [[0, 'front', 0], [5.5, 'side', 0], [10, 'back', 0], [14.5, 'face', o.ace ? 5 : 0], [18, 'front', 0]], talk: [] }; }
  /* 途中の場面 */
  const mid = { goal: 0, split: 0, only: 1, win: -1, focus: () => 0, slow: [], rank: [o.from, o.to] }, tell = o.to + '番手';
  if (o.type === 'rise') return { ...mid, end: 9, hv: K([0, 6.4], [3, 7.6], [9, 7.6]), go: { 0: 1.4 }, act: { 0: [K([0, 0]), K([0, -.1], [3, .05], [9, 0])], 1: [K([0, 13], [9, 6]), K([0, -.3])] },
    ext: { 0: [K([0, 2.4], [3, .8], [9, -6]), K([0, .98])], 1: [K([0, 3.2], [3.3, -.2], [4.6, -2.2], [9, -6]), K([0, -.98])], 2: [K([0, 5.4], [6, .6], [9, -2.2]), K([0, 1])], 3: [K([0, 6.9], [7.6, .5], [9, -.7]), K([0, -1])], 5: [K([0, 9.4], [9, 2.8]), K([0, .55])], 4: [K([0, -2.4], [9, -9]), K([0, .4])] },
    cuts: [[3.1, 4.2, 'H', '前へ！']], shots: [[0, 'pass', 0], [1.5, 'back', 0], [3.1, 'face', 0], [4.3, 'side', 0], [6.2, 'back', 0], [7.7, 'front', 0]], talk: [[0, '集団の' + o.from + '番手。' + me + 'が、腰を上げた。'], [3.1, 'すき間をぬって、1人、また1人とかわしていく！'], [7, 'いま、' + tell + '。先頭の背中が、見える所まで来た！']] };
  if (o.type === 'hold') return { ...mid, end: 8, hv: K([0, 6.4], [4, 7.4], [8, 7.4]), go: { 0: 4.6 }, act: { 0: [K([0, 0]), K([0, .02])], 1: [K([0, 8.5], [8, 8.5]), K([0, -.2])] }, ext: crowd(8),
    cuts: [[4.4, 5.5, 'H', '離れない！']], shots: [[0, 'pass', 0], [1.9, 'side', 0], [4.3, 'face', 0], [5.6, 'back', 0], [7, 'low', 0]], talk: [[0, '集団の真ん中。前も横も、人の壁だ。'], [2.6, '速さが、じわりと上がる。1人ずつ、息が荒くなる。'], [5.6, '耐えた。' + me + 'は、まだ' + tell + 'にいる。']] };
  if (o.type === 'crack') return { ...mid, end: 8.6, hv: K([0, 6.6], [3, 6.2], [8.6, 5.8]), go: { 0: .8 }, fail: 3.4, act: { 0: [K([0, 0]), K([0, .1], [4, -.1], [8.6, .1])], 1: [K([0, 6], [8.6, 15]), K([0, -.2])] },
    ext: { 0: [K([0, 1.6], [2.5, 1.9], [4.4, 1.5], [8.6, 5.4]), K([0, .85])], 1: [K([0, 1.1], [2.5, 1.7], [4.4, 1.3], [8.6, 4.8]), K([0, -.95])], 2: [K([0, 3], [8.6, 7.4]), K([0, .7])], 3: [K([0, 3.6], [8.6, 8.6]), K([0, -.7])], 5: [K([0, 5], [8.6, 11]), K([0, .5])], 4: [K([0, -1.8], [4, -4], [8.6, -9]), K([0, .6])] },
    cuts: [[3.9, 5.1, 'H', '離れるな…！']], shots: [[0, 'side', 0], [2, 'back', 0], [3.8, 'face', 0], [5.2, 'foot', 0], [6, 'back', 0], [7.6, 'face', 0]], talk: [[0, '集団の速さが上がった。' + me + 'の前に、すき間があく。'], [2.8, '離れる。戻る。また、離れる。'], [6, 'じりじりと下がって、' + tell + '。それでも、踏むのをやめない。']] };
  if (o.type === 'wind') return { ...mid, with: 5, end: 9, hv: K([0, 7], [9, 8]), go: { 0: 99 }, fail: ok ? 0 : 4.6, act: { 0: [K([0, 0]), K([0, .1], [9, .1])], 5: [K([0, -1.95], [9, ok ? -1.95 : -2.2]), K([0, .1], [9, .12])], 1: [ok ? K([0, -5.6], [9, -6.4]) : K([0, -5.6], [5, -4], [9, 3.5]), K([0, -.6], [9, -.95])] },
    ext: { 0: [ok ? K([0, -4], [9, -4.6]) : K([0, -4], [5, -2], [9, 5.4]), K([0, .5], [5, 1.1])], 1: [ok ? K([0, -7.4], [9, -9]) : K([0, -7.4], [6, -4], [9, 1.4]), K([0, .3], [5, -1])], 3: [K([0, -9], [9, ok ? -12 : -3]), K([0, -.3])], 2: [K([0, -10.8], [9, ok ? -15 : -5]), K([0, .5])], 5: [K([0, -12.6], [9, ok ? -18 : -7]), K([0, -.1])] },
    cuts: [[1.9, 3.2, 'H', o.senior ? '前、行きます！' : '後ろにいろ！'], ...(ok ? [[6.1, 7.3, 'A', '助かる！']] : [])], shots: [[0, 'front', 0], [1.9, 'face', 0], [3.3, 'side', 0], [5, 'back', 0], ...(ok ? [[6, 'face', 5], [7.4, 'front', 0]] : [[6, 'face', 0], [7.4, 'side', 0]])],
    talk: [[0, '先頭に出たのは、緑の' + me + '。' + A + 'の前で、風を全部受ける！'], [3.3, 'すぐ後ろの' + A + 'は、まだ一度も風に当たっていない。'], [6, ok ? A + 'は' + tell + '。脚を残したまま、前へ運んでいく！' : '風に押し戻される。それでも、' + A + 'の前だけは譲らない。']] };
  if (o.from > 6) return { ...mid, end: 10.6, hv: K([0, 6.4], [4.2, 6.4], [6, 7.6], [10.6, 7.4]), slow: [[4.15, 4.45, .3]], go: { 1: 3.9, 0: 5.1, 5: 5.1 }, fail: ok ? 0 : 7.4, act: { 0: [K([0, 0]), K([0, 0])], 1: [K([0, 7.6], [4, 7.8], [5.7, 12.5], [7.9, ok ? 9 : 15], [10.6, ok ? 5 : 21]), K([0, .2], [10.6, -.2])], ...(o.withAce ? { 5: [K([0, -2.1]), K([0, .05])] } : {}) },
    ext: { 0: [K([0, 1.9], [5, 1.8], [10.6, ok ? -5.4 : 2.8]), K([0, .98])], 1: [K([0, 3], [5.4, 2.8], [10.6, ok ? -3.4 : 3.6]), K([0, -.98])], 3: [K([0, 4.6], [6, 4], [10.6, ok ? -1.2 : 5]), K([0, .95])], 5: [K([0, 5.8], [6, 5.4], [10.6, ok ? 1.6 : 6.4]), K([0, -.85])], 2: [K([0, -1.2], [10.6, -8]), K([0, -.95])], 4: [K([0, -3.6], [10.6, -11]), K([0, .8])] },
    cuts: [[1.9, 3.3, 'R', 'ここまで来られるか'], [5.45, 6.6, 'H', ok ? '通してくれ！' : 'くそっ、遠い…！']], shots: [[0, 'back', 0], [1.8, 'face', 1], [3.35, 'foot', 1], [4.15, 'launch', 1], [5.35, 'face', 0], [6.6, 'back', 0], [8.6, ok ? 'side' : 'face', 0], [9.6, 'front', 0]],
    talk: [[0, '集団の' + o.from + '番手。先頭の' + R + 'は、人の壁の向こうだ。'], [1.8, R + 'が、一度だけ振り返った。'], [4.15, R + 'が仕掛けた！ 集団の前が、一瞬で割れる！'], [5.4, me + 'は、まだ後ろ。人の間をぬって追う！'], [8.2, ok ? '抜けた！ ' + col + 'の背中まで、あと少し！' : '道があかない。' + col + 'の背中が、小さくなっていく…！']] };
  if (o.type === 'duel') return { end: 13, goal: 1, ...third(K([0, 2.6], [8, 1.9], [13, 1.2], [13.8, 2.4], [15.2, 8]), K([0, 1.4], [16, 1.4])), duel: 1, split: -1, hv: K([0, 7.8], [2, 10.6], [8, 12.2], [13, 14.2]), win: w ? 0 : n === 3 ? -1 : 1, focus: () => 0, slow: [], go: { 0: 0, 1: 0 },
    act: { 0: [w ? K([0, 0], [2.5, .4], [6, .3], [10, .15], [13, .02]) : K([0, -.5], [2.5, -1], [6, -.6], [10, -.3], [13, -.02]), K([0, .55], [13, .5])], 1: [w ? K([0, -.6], [2.5, -.9], [6, -.3], [10, -.05], [12.4, -.1], [13, -.3], [15, -.6]) : K([0, .9], [2.5, .5], [6, .2], [10, .1], [12.4, .12], [13, .32], [14.2, 1.2], [15.6, 6.5]), K([0, -.38], [13, -.42])] },
    cuts: [[.15, 1.2, 'H', 'ここだ！'], [6.7, 7.9, 'R', '負けるか！']], shots: [[0, 'face', 0], [1.3, 'front', 0], [3.4, 'side', 0], [5.6, 'foot', 0], [6.6, 'face', 1], [8, 'low', 0], [10, 'face', 0], [11, 'low', 0], [12.1, 'line', 0]],
    talk: [[0, '最後の直線！ ' + (w ? me + 'が、先頭！' : col + 'の' + R + 'が、わずかに前だ！')], [3.4, w ? col + 'が追ってくる！ 差は、車輪1つ！' : me + 'が追う！ 差は、車輪1つ！'], [6.6, col + 'の' + R + 'と、緑の' + o.meName + '！ ハンドルが触れそうだ！'], [9.6, '線が見えた！ ' + (w ? 'まだ前だ！' : 'あと少し！')], [11.6, '前輪を投げ出した！'], [13, w ? 'わずかに緑！ ' + o.meName + 'が、車輪半分で勝った！' : 'わずかに' + col + '…！ 車輪半分、届かない！ ' + me + 'は、' + n + '位！']] };
  const mv = ok ? K([0, -.9], [4.2, -.9], [5.6, -.2], [7.9, 3.7], [10.6, 4.85]) : K([0, -.9], [4.2, -.9], [5.6, -.2], [7.2, 1.4], [8.4, 0], [10.6, -6]);
  return { end: 10.6, goal: 0, split: 4.2, rank: [o.from, o.to], hv: K([0, 6.4], [4.2, 6.4], [6, 7.4], [10.6, 7]), win: -1, focus: () => 0, slow: [[4.15, 4.45, .3]], go: { 1: 3.9, 0: 5.1, 5: 5.1 }, glance: { 1: [1.75, 3.4, .8] }, smirk: 3.3, fail: ok ? 0 : 7.4,
    act: { 1: [K([0, -.5], [2.2, -.25], [4, .1], [5.7, 5.2], [7.9, 5.6], [10.6, 5]), K([0, .95], [3.6, .9], [5, .15], [10.6, .1])], 0: [mv, K([0, -.15], [4.8, -.2], [7.4, .72], [10.6, .95])], ...(o.withAce ? { 5: [mv.map(([a, b]) => [a, b - 2.1]), K([0, -.3], [7, .45], [10.6, .4])] } : {}) },
    cuts: [[1.8, 3.35, 'R', 'ついて来られるか'], [5.45, 6.6, 'H', ok ? '行かせるか！' : 'くそっ…！']], shots: [[0, 'pass', 0], [1.7, 'face', 1], [3.35, 'foot', 1], [4.15, 'launch', 1], [5.35, 'face', 0], [6.6, 'chase', 0], ...(ok ? [[8.4, 'front', 1]] : [[8.0, 'face', 0], [9.0, 'front', 1]])],
    talk: [[0, '勾配がきつくなる。集団の先頭が、にらみ合う。'], [1.7, R + 'が、横目でこちらを見た。'], [4.15, R + 'が仕掛けた！ 集団が、一瞬で割れる！'], [5.4, '緑の' + o.meName + 'が反応した。腰を上げて追う！'], [8, ok ? '届くか…届いた！ ' + col + 'の横に、並びかけた！' : '開いていく。1メートル、また1メートル…！']] };
}

async function make(canvas, over) {
  await loadKit(); const calm = matchMedia('(prefers-reduced-motion:reduce)').matches, R = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' }); R.outputColorSpace = THREE.LinearSRGBColorSpace; R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFSoftShadowMap; R.info.autoReset = false;
  const S = new THREE.Scene(), cam = new THREE.PerspectiveCamera(40, 1, .05, 4000), g = over.getContext('2d'), fans = CLOTHES.map(([main, sub], i) => new Rider({ kind: 2, main, sub, dark: [0x34455e, 0x5a5048, 0x6d7781][i % 3], hair: HAIR[i], num: '1', tall: .94 + (i % 4) * .03 }, true)), world = makeWorld(S, R, fans);
  const cast = {}, who = id => { if (!cast[id]) { cast[id] = new Rider(lookOf(id)); cast[id].root.visible = false; S.add(cast[id].root); } return cast[id]; }, pack = PACK.map(x => new Rider({ num: String(10 + Math.floor(Math.random() * 80)), ...x }, true)); pack.forEach(r => S.add(r.root)); who('hero'); who('kiryu');
  let D = null, opt = {}, main = {}, on = false, done = null, t = 0, clock = 0, lead = 0, tail = 0, s0 = 14, finish = 1e9, run = 1, pick = 'auto', said = '', last = 0, shot = '', from = 0, anchor = null, turn = 0, W = 1, H = 1, light = 1, pace = .016, kicked = -1; const stat = [];
  const hv = x => x < D.end || !D.goal ? keys(D.hv, x) : keys([[D.end, D.hv.at(-1)[1]], [D.end + 4, 4]], x), at = (r, s, u) => { r.root.position.copy(P(s, u)); r.root.rotation.set(-grade(s), heading(s), 0, 'YXZ'); r.s = s; r.u = u; };
  const rate = () => calm ? 1 : D.goal && t > D.end - .25 && t < D.end + 1.1 ? .4 : D.slow.find(([a, b]) => t >= a && t < b)?.[2] ?? 1;
  function step(dt) {
    clock += dt; dt *= rate(); t += dt; const v = hv(t), E = D.end, over_ = D.goal ? ease((t - E - .1) / .7) : 0; lead += v * dt; tail += (t < D.split ? v : 5.3) * dt;
    for (const [i, r] of Object.entries(main)) {
      const a = D.act[i], go = D.go[i] ?? 99, st = ease((t - go) / .5) * (D.fade && t > (D.fade[i] ?? 99) ? 0 : 1), end = D.goal && t > E - 4, gl = D.glance?.[i], won = D.goal && D.win === +i, X = D.cross?.[i] ?? E, f = t - (D.fade?.[i] ?? 99) > 0;
      Object.assign(r, { speed: v, cad: over_ ? mix(1.6, .4, over_) : D.duel ? 2 : D.cad && i === '0' ? D.cad : mix(1.35, 1.72, st), stand: Math.max(0, st - over_ * 1.2) * (D.duel || t - go < 5 || end || !D.goal ? 1 : ease((Math.sin((t + +i) * .9) + .55) * 2)), push: st, win: won ? ease((t - X - (D.duel ? .45 : .05)) / .6) : 0, thr: D.duel ? ease((t - E + .9) / .55) * (1 - ease((t - E - .3) / .4)) : 0, sweat: 1, wave: i === '6' ? ease((t - 1.5) / .3) * (1 - ease((t - 3) / .4)) : 0,
        yaw: gl ? gl[2] * ease((t - gl[0]) / .4) * (1 - ease((t - gl[1]) / .3)) : 0, pitch: won && t > E ? -.05 : over_ && !won ? .5 * over_ : st > .5 ? .10 * Math.max(0, 1 - (t - go) / 1.2) : .03,
        mood: over_ > .3 ? (won ? { shout: .9 } : i === '0' && D.after || { sad: .9 }) : f ? { gasp: 1, sad: .3 } : D.fail && +i === 0 && t > D.fail || D.cad && i === '0' ? { gasp: .7, grit: .4 } : D.smirk && i === '1' && t < D.smirk ? (t < 1.75 ? { calm: 1 } : { smirk: 1 }) : end ? { shout: +i === 1 ? .2 : .75, grit: .4 } : st > .5 ? { grit: 1 } : { focus: .7, gasp: .35 } });
      at(r, s0 + lead + keys(a[0], t), keys(a[1], t)); r.root.visible = !(D.hide && i === '1'); r.update(dt);
    }
    pack.forEach((r, i) => { if (opt.lone) { r.root.visible = false; return; } const x = D.ext?.[i]; if (x) { const go = D.goal && t > E - 3.5; at(r, s0 + lead + keys(x[0], t), keys(x[1], t)); r.root.visible = r.s > -45; Object.assign(r, { speed: v, cad: 1.3 + i * .05, push: go ? .9 : .5, stand: over_ ? 0 : go ? ease(Math.sin(clock + i * 1.7) * 2 + .8) : ease(Math.sin(clock * .5 + i * 2.1) * 3 - 1.6), mood: { focus: .8 } }); return r.update(dt); }
      if (D.only) { r.root.visible = false; return; } const s = s0 + tail + PLACE[i][0] + (D.split < 0 ? -26 : -.4) + .15 * Math.sin(clock * .5 + i * 2); at(r, Math.max(-45, s), PLACE[i][1]); r.root.visible = r.s > s0 + lead - 60 && (light === 1 || i % 2 === 0); if (!r.root.visible) return; Object.assign(r, { speed: 5.5, cad: 1.2 + i * .04, push: .4, stand: ease(Math.sin(clock * .5 + i * 2.1) * 3 - 1.6), mood: { focus: .8 } }); r.update(dt); });
    world.wind.value += dt; if (world.env.lift) world.lift(D.goal ? ease((t - E * .55) / (E * .4)) : 0);
    opt.cut(D.cuts.find(c => t >= c[0] && t < c[1]) || null); let q = ''; for (const [a, b] of D.talk) if (t >= a) q = b; if (opt.pro) q = q.replace(/緑/g, '青'); if (q !== said) opt.say(said = q);
    D.slow.forEach(([a], i) => { if (t >= a && kicked < i) { kicked = i; opt.se?.('kick'); } });
  }
  /* ---------- カメラ ---------- */
  const shake = (k, f = clock) => V(Math.sin(f * 31) * k, Math.sin(f * 43 + 1) * k, Math.sin(f * 37 + 2) * k), look = V();
  function shoot() {
    let i = 0; D.shots.forEach((c, k) => { if (t >= c[0]) i = k; }); let [a0, m, who_] = D.shots[i], a1 = D.shots[i + 1]?.[0] ?? D.end + (D.goal ? 1.5 : 0); if (pick !== 'auto') { m = pick; who_ = D.focus(t); a0 = 0; a1 = 1; }
    const id = i + m + who_, h = main[who_] ?? main[0]; let e = who_ === 1 ? main[0] : who_ === 6 ? main[0] : main[6] && t < 3.2 ? main[6] : who_ === 0 && t < 7.9 && D.fade && main[5] ? main[5] : main[1]; const u = clamp((t - a0) / (a1 - a0)); if (D.with && who_ === 0) e = main[D.with]; if (Math.abs(e.s - h.s) > (D.only && (m === 'front' || m === 'low') ? 3 : 14) || D.hide && e === main[1]) e = h; if (id !== shot) { shot = id; anchor = h.s; } h.root.updateMatrixWorld(true); e.root.updateMatrixWorld(true);
    const L = (x, y, z, r = h) => r.root.localToWorld(V(x, y, z)), tall = W < H, sgn = h.u > e.u ? 1 : -1; let p, a, f, roll = 0, k = .005;
    if (m === 'pass') { p = P(anchor + 11.5, 2.35, .42); a = L(.3, .85 + .1 * u, .1); f = mix(34, 46, u); k = .004 + .01 * u; }                                   // 道ばたの低い所。目の前を通りすぎる
    else if (m === 'face') { const c = h.head(), x = who_ === 1 && !D.goal ? .72 : who_ === 1 ? .42 : -.40; a = c.clone().add(V(0, .045, 0)); p = c.clone().add(L(x - .12 * x * u, -.10, 1.62 - .22 * u).sub(L(0, 0, 0))); f = 27; roll = who_ === 1 ? 0 : -.06; k = .004; }  // 顔の大写し
    else if (m === 'foot') { p = L(-1.45, .34, .55 - .15 * u); a = L(0, .40, -.02); f = 40; roll = -.10; k = .006; }
    else if (m === 'launch') { const q = ease(u); p = L(mix(-1.05, -.75, q), mix(.42, .62, q), mix(2.1, 3.4, q)); a = L(.02, mix(1.02, .95, q), .1); f = mix(50, 46, q); roll = mix(.16, .04, q); k = rate() < 1 ? .003 : .012; }  // 仕掛け。正面の低い所から
    else if (m === 'back') { p = P(h.s - 3.7, h.u + .75, 1.35); a = P(h.s + 3, h.u - .15, 1.0); f = 50; k = .010; }
    else if (m === 'chase') { const c = D.goal ? e : h, z = c.s < h.s ? c : h, y = z === h ? e : h, gap = clamp(y.s - z.s, 0, 9); p = L(mix(-1.25, -.85, u), mix(.60, .95, u), -2.4, z); a = P(z.s + .8 + gap * .4, mix(z.u, y.u, .55), .95); f = 50; roll = .04; k = .010; }  // 追う側の後ろから
    else if (m === 'side') { const gap = Math.abs(e.s - h.s) < 3 ? e.s - h.s : 0, x = h.s + gap * .5; p = P(x + mix(.9, .1, u), Math.min(h.u, e.u) - 3.5, .85); a = P(x, h.u, .88); f = Math.abs(e.s - h.s) < 3 ? 60 + 16 * Math.abs(gap) : 48; k = .008; }
    else if (m === 'air') { const s = mix(h.s, e.s, .4); p = P(s - 9 + 3 * u, -2.2, 8.5 - 1.5 * u); a = P(s + 4, .5, .3); f = 54; k = 0; }
    else if (m === 'low') { const x = Math.max(h.s, e.s); p = P(x + mix(3.6, 3.1, u), (h.u + e.u) / 2 + mix(.35, -.25, u), mix(.36, .5, u)); a = P(x - .3, (h.u + e.u) / 2, .92); f = 56; k = .010; roll = mix(.05, -.03, u); }
    else if (m === 'line') { const x = Math.max(h.s, finish), z = Math.max(h.s, e.s); const o = z - Math.min(h.s, e.s) < 3 ? 1 - ease((t - D.end - .5) / .8) : 0, q = h; p = P(x + 3.5, -1.55, .85); a = P(Math.max(mix(h.s, z, o), finish) - .2 - .4 * o, mix(q.u, (h.u + e.u) / 2, o), t > D.end + .3 ? 1.12 : .95); f = 56; k = .005; }
    else { const x = Math.max(h.s, e.s), near = x - Math.min(h.s, e.s) < 2.2, mid = near ? (h.u + e.u) / 2 : h.u; p = P(x + mix(3.3, 2.9, u), mid - .55 * sgn, mix(.62, .82, u)); a = P(near ? x : h.s, near ? mid : mix(h.u, e.u, .25), .98); f = near ? 60 : 50; k = .007; roll = .04; }  // 正面。近ければ2人を並べる
    if (!tall) f *= .72; if (!calm) p.add(shake(k)); cam.position.copy(p); cam.up.set(Math.sin(roll), Math.cos(roll), 0); cam.fov = f; cam.aspect = W / H; cam.setViewOffset(W, H, 0, H * (m === 'face' ? .055 : .05), W, H); cam.lookAt(look.copy(a)); cam.updateMatrixWorld(true); pack.forEach(r => { if (r.root.visible && Math.hypot(r.root.position.x - p.x, r.root.position.z - p.z) < 2.1) r.root.visible = false; }); /* カメラの目の前をふさぐ選手は写さない */ world.follow(cam, m === 'air' || m === 'pass' ? h.root.position : a); return m;
  }
  /* ---------- 重ねる絵：集中線・ふちの陰・光 ---------- */
  function lines(n, w, h) { if (!n) return; let z = Math.floor(performance.now() / 71) * 97 + 13; const r = () => (z = (z * 16807) % 2147483647) / 2147483647, cx = w / 2, cy = h * .45, R0 = Math.hypot(w, h) * .8, e = h > w ? 1.25 : .7; for (let i = 0; i < 90; i++) { const a = r() * 6.283, b = (.004 + r() * .015) * n, c = .56 + r() * .36; g.fillStyle = r() < .72 ? `rgba(255,255,255,${.85 * n})` : `rgba(26,18,44,${.6 * n})`; g.beginPath(); g.moveTo(cx + Math.cos(a) * w * c * .85, cy + Math.sin(a) * w * c * e); g.lineTo(cx + Math.cos(a - b) * R0, cy + Math.sin(a - b) * R0); g.lineTo(cx + Math.cos(a + b) * R0, cy + Math.sin(a + b) * R0); g.fill(); } }
  function overlay(m) {
    const w = over.width, h = over.height; g.clearRect(0, 0, w, h); const q = D.slow.find(([a]) => t >= a - .02 && t < a + 1.4), near = D.goal && t > D.end - 3 && t < D.end, n = calm ? 0 : q && m === 'launch' ? 1 - .5 * ease((t - q[0]) / 1.4) : m === 'face' && D.cuts.some(c => t >= c[0] && t < c[1]) && t > .1 && !(D.smirk && t < D.smirk) ? .75 : near && m !== 'face' ? .5 : m === 'chase' || m === 'back' ? .35 : 0;
    lines(n, w, h);
    const v = g.createRadialGradient(w / 2, h * .46, h * .30, w / 2, h * .46, h * .75); v.addColorStop(0, 'rgba(20,16,60,0)'); v.addColorStop(1, 'rgba(20,16,60,.34)'); g.fillStyle = v; g.fillRect(0, 0, w, h);
    const fl = q ? clamp(1 - (t - q[0]) / .05) * .8 : 0; if (fl > 0 && !calm) { g.fillStyle = `rgba(255,255,255,${fl})`; g.fillRect(0, 0, w, h); }
  }
  function size() { W = canvas.clientWidth || 1; H = canvas.clientHeight || 1; R.setPixelRatio(Math.min(devicePixelRatio || 1, light === 1 ? 2 : light > .5 ? 1.4 : 1)); R.setSize(W, H, false); over.width = W; over.height = H; }
  function draw(dt) {
    step(dt); const m = shoot(), all = [...Object.values(main), ...pack]; R.info.reset(); if (world.env.rain) { world.pour(dt * rate(), cam, all.filter(r => r.root.visible)); if (light > .5 && m !== 'face') world.mirror(cam, look, main[D.focus(t)].s, Object.values(main)); }
    R.render(S, cam); overlay(m); opt.hud({ left: D.goal ? Math.max(0, 1 - lead / run) : null, ...standing(), v: hv(t), who: D.focus(t), over: D.goal && t >= D.end });
  }
  /* いま何番手か。前で競る場面は見えている人で数え、ほかは from から to へ動かす。lag は先頭との差（秒）で、分からないときは null */
  function standing() {
    const id = D.focus(t), h = main[id]; if (D.goal && t >= D.end) return { place: id === 0 && opt.type === 'lead' ? opt.me : opt.rank, lag: null };
    if (D.rank) return { place: Math.round(mix(D.rank[0], D.rank[1], clamp(t / D.end))), lag: opt.lag ?? null };
    const all = [...Object.values(main).filter(r => D.goal ? r !== main[6] : 1), ...pack.filter((r, i) => D.ext?.[i])].map(r => r.s); return { place: 1 + all.filter(x => x > h.s + .02).length, lag: opt.lag ?? (Math.max(...all) - h.s) / hv(t) };
  }
  function stop() { if (!on) return; on = false; opt.cut?.(null); const d = done; done = null; if (d) d(); }
  /* 流す絵は秒30こまに抑え、くり返す（電池と熱のため） */
  function glide(now, me) { if (!on || me !== turn) return; const raw = (now - last) / 1000; if (raw > .03) { last = now; if (t >= D.end) set(opt); draw(Math.min(raw, .05)); } requestAnimationFrame(n => glide(n, me)); }
  /* 重いときは描く細かさを2段階で落とし、集団も半分にする */
  function adapt(raw) { if (raw <= 0 || raw >= .5) return; stat.push(raw); if (stat.length > 3000) stat.shift(); pace = pace * .97 + raw * .03; if (pace > .027 && light > .5) { light = light === 1 ? .7 : .5; pace = .016; size(); } }
  function loop(now, me) {
    if (!on || me !== turn) return; const raw = (now - last) / 1000; last = now;
    adapt(raw);
    draw(clamp(raw, 0, .05)); if (t >= (D.goal ? D.end + 3.4 : D.end)) return stop(); requestAnimationFrame(n => loop(n, me));
  }
  function set(o) {
    opt = o; D = script(o); t = lead = tail = 0; said = ''; pick = 'auto'; shot = ''; kicked = -1; run = 0; for (let x = 0; x < D.end; x += 1 / 120) run += hv(x) / 120; s0 = 14 + Math.floor(Math.random() * 3) * 46; if (D.goal) s0 = Math.min(s0, TRACK - 62 - run); finish = D.goal ? s0 + run : 1e9;
    Object.values(cast).forEach(r => { r.root.visible = false; }); const T = o.pro ? '+' : ''; main = { 0: who((o.hero || 'hero') + T), 1: who(o.rival || 'kiryu') }; if (o.dye) main[1].dye(o.dye); if (o.dyeTop && o.rank === 3) pack[3].dye(o.dyeTop); /* 3位の時、いちばん前を行く人 */ if (D.act[5]) main[5] = who((o.ace && LOOKS[o.ace] ? o.ace : 'ace') + T); if (D.act[6]) main[6] = who(o.mate + T); Object.values(main).forEach((r, i) => { r.ph = i * 1.3; r.blinkAt = 9; r.t = 0; }); world.dress(o.env, o.lone ? { fans: 0 } : {}); world.showGoal(!!D.goal, !!D.goal && !o.lone); if (D.goal) world.placeGoal(finish);
  }
  const duel = makeChase({ who, pack, cam, world, calm, view: () => [W, H], render(n, dt, all) { R.info.reset(); if (world.env.rain) world.pour(dt, cam, all.filter(r => r.root.visible)); world.wind.value += dt; R.render(S, cam); const w = over.width, h = over.height; g.clearRect(0, 0, w, h); lines(n, w, h); } });
  function clear(o) { Object.values(cast).forEach(r => { r.root.visible = false; }); pack.forEach(r => { r.root.visible = false; }); const p = SPOTS[o.kind] || {}; world.dress(o.env, { ...p, ...(o.autumn ? { leaf: 0xf0a860, grass: [0xd9b45a, 0x9a8a4a] } : {}), fans: 0 }); o.at = 14 + Math.floor(Math.random() * 4) * 62; world.showGoal(false, !!p.crowd); if (p.crowd) world.placeGoal(o.at + 96); }
  addEventListener('resize', () => { if (on) size(); });
  // 初めの1こまで絵の具（シェーダー）を全部そろえておく
  { const no = () => {}; set({ type: 'self', rank: 1, from: 1, field: 9, env: 'rain', rivalName: '', aceName: '', meName: '', say: no, cut: no, hud: no }); W = H = 64; R.setSize(64, 64, false); draw(.01); Object.values(cast).forEach(r => { r.root.visible = false; }); }
  return {
    play(o) { stop(); set(o); size(); on = true; const me = ++turn; return new Promise(f => { done = f; requestAnimationFrame(n => { last = n; loop(n, me); }); }); },
    cruise(o) { stop(); const no = () => {}; set({ field: 80, rivalName: '', aceName: '', meName: '', say: no, cut: no, hud: no, ...o, type: 'cruise' }); size(); on = true; const me = ++turn; requestAnimationFrame(n => { last = n - 40; glide(n, me); }); },
    /* 抜き合い。終わると { how } を返す */
    chase(o) { stop(); clear(o); duel.start(o); size(); on = true; const me = ++turn; return new Promise(f => { done = () => { duel.close(); f(); }; const run = now => { if (!on || me !== turn) return; const raw = (now - last) / 1000; last = now; adapt(raw); if (duel.frame(clamp(raw, 0, .05))) { on = false; const d = done; done = null; return d(); } requestAnimationFrame(run); }; requestAnimationFrame(n => { last = n; run(n); }); }); },
    get chasing() { return duel.at; },
    stop, camera(k) { pick = k; }, seek(x) { while (on && t < x - 1e-6) step(1 / 60); draw(1e-4); },
    fps() { if (stat.length < 30) return null; const a = [...stat].sort((x, y) => y - x); return { avg: Math.round(a.length / a.reduce((x, y) => x + y, 0)), low: Math.round(1 / a[Math.floor(a.length * .05)]) }; },
    get cost() { return R.info.render; }, get t() { return t; },
  };
}
window.Scene3D = { make };
