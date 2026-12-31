'use strict';
// 地形と球の動き。長さはヤード。x は右、f は前、y は上。絵を持たないので node でも動く。
const { sin, cos, atan2, hypot, sqrt, min, max, abs, PI, round, floor } = Math;
const clamp = (v, a, b) => max(a, min(b, v)), lerp = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const rngOf = s => () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296);

const SEA = -1.2;
// コースは20、3ホールずつ。edge は土地のふちの高さ（マイナスなら海へ落ちる）、rise はまわりの丘の高さ、pine は針葉樹の割合、peaks は遠くの山の高さ。
// tint・oak は葉の色（濃さと4色）、fir は針葉樹も染める濃さ、fringe は道のふち、mow は刈り目の2色、bush は下草、deco は広い所に散らす草花、drift は舞うものの色
const COURSE = { edge: 7, rise: 9, pine: .5, peaks: .7, hill: '#86b878', trees: 300, grass: '#4c7a34', homes: 0 };
const TOWN = { ...COURSE, trees: 150, grass: '#55803a', homes: 26 };
const SHORE = { ...COURSE, edge: -6, hill: '#6f8fa8', trees: 340, peaks: .36 };
const PEAK = { ...COURSE, edge: 26, hill: '#7f9f6c', trees: 420, grass: '#6b8238', peaks: 1.25, tint: .9, oak: ['#b5502a', '#cf6a2c', '#dd8a35', '#e8a63e'], bush: ['bush0', 'bush1', 'bush0', 'reed'] };
const RIVER = { ...COURSE, edge: 5, rise: 5, pine: .06, peaks: .55, trees: 190, grass: '#5f8c40', homes: 9, tint: 1.55, oak: ['#f7a8c2', '#fbbdd0', '#f49cba', '#ffd0de'], drift: '#ffd3e0' };
const MEADOW = { ...COURSE, edge: 16, rise: 12, pine: .82, peaks: 1.6, hill: '#7ba08c', trees: 170, grass: '#5c8c3e', deco: { n: 1500, kinds: ['bloom', 'bloom1', 'bloom2', 'bloom3'], high: 1.15 } };
const DUNES = { ...COURSE, edge: -6, rise: 6, dune: 1.5, pine: 0, peaks: .22, hill: '#8a9aa0', trees: 0, grass: '#9c8a4c', fringe: '#8d8a48', mow: ['#8ea25a', '#77904c'], deco: { n: 900, kinds: ['reed'], high: 1.15, tint: '#dcbb6e', tone: 1.8 } };
const LAKE = { ...COURSE, edge: 12, rise: 7, pine: .88, peaks: 1.05, hill: '#5f8a78', trees: 440, grass: '#46743a' };
const ISLE = { ...COURSE, edge: -6, rise: 3, palm: true, pine: 0, peaks: .16, hill: '#6fa3a8', trees: 170, grass: '#5e9440', bush: ['bush1', 'bloom1', 'bush0', 'bloom3', 'bush1', 'bloom'] };
const SNOW = { ...COURSE, edge: 26, rise: 12, pine: .9, peaks: 1.7, hill: '#e4ecf4', trees: 380, grass: '#dfe5ec', fringe: '#a9b8a4', mow: ['#8fa86c', '#7b965c'], homes: 7, roof: '#eef3f8', tint: 1.5, fir: 1.4, oak: ['#d3e2e4', '#c0d3d4', '#e4eef2', '#b4cac8'], bush: ['bush0'], drift: '#ffffff' };
const TEA = { ...COURSE, edge: 15, rise: 13, pine: .55, peaks: 1.15, hill: '#6f9a72', trees: 80, grass: '#5d8a3c', homes: 5 };
const SUNNY = { ...COURSE, edge: 6, rise: 4, pine: .1, peaks: .5, hill: '#86ad74', trees: 55, grass: '#6c8f3a', homes: 7 };
const BAMBOO = { ...COURSE, edge: 9, rise: 7, bamboo: true, pine: 0, peaks: .6, hill: '#7fa86a', trees: 330, grass: '#566f33', fringe: '#5d7d36', mow: ['#86aa50', '#67913c'], bush: ['bush0', 'reed'] };
// ash は砂の色（火山の黒い砂）
const VOLCANO = { ...COURSE, edge: 12, rise: 10, pine: .8, peaks: .5, hill: '#7c7a6c', trees: 110, grass: '#6a6c44', fringe: '#66703a', mow: ['#7fa24c', '#628a3c'], ash: '#5d5854', bush: ['reed', 'bush0', 'reed'] };
const FALLS = { ...COURSE, edge: 30, rise: 17, pine: .72, peaks: 1.35, hill: '#5d8a6c', trees: 330, grass: '#4b7a3a', bush: ['bush0', 'bush1', 'bush1', 'reed'] };
const PURPLE = { ...COURSE, edge: 9, rise: 8, pine: .5, peaks: 1.2, hill: '#7d9ab0', trees: 60, grass: '#6f9245', homes: 6 };
const TEMPLE = { ...COURSE, edge: 13, rise: 9, pine: .45, peaks: .95, hill: '#7a9a80', trees: 230, grass: '#557f38', tint: 1.1, oak: ['#c8412c', '#d9622e', '#7f9a3c', '#e08a34'] };
const CASTLE = { ...COURSE, edge: 10, rise: 9, pine: .25, peaks: .6, hill: '#7f9a88', trees: 90, grass: '#6d8a3e', fringe: '#6c8a3c', deco: { n: 700, kinds: ['bloom1', 'reed'], high: 1 } };
const ICE = { ...COURSE, edge: 16, rise: 9, pine: 1, peaks: 1.9, hill: '#dcebf6', trees: 45, grass: '#dbe8f1', fringe: '#9fb6ab', mow: ['#86a878', '#719766'], fir: 1.2, tint: 1.3, oak: ['#cfe2e8', '#bcd4dc', '#e2eff5', '#b0cad4'], bush: ['bush0'], ash: '#cfd8dc' };
const CANYON = { ...COURSE, edge: 24, rise: 13, pine: .7, peaks: .25, hill: '#c08a68', trees: 70, grass: '#a9643c', fringe: '#8c7a3e', mow: ['#8aa24e', '#6f8a40'], ash: '#e9b98a', bush: ['reed', 'bush0', 'reed'] };
const DESERT = { ...COURSE, edge: 7, rise: 8, dune: 1.3, palm: true, pine: 0, peaks: .2, hill: '#dcb98c', trees: 55, grass: '#d8b06a', fringe: '#9a9048', mow: ['#8fae52', '#76964a'], ash: '#f4e3bd', bush: ['reed', 'reed', 'bush1'] };
// ここから7つは、難しいコース。close は木を植える、道の真ん中からの近さ。lift は土地の高さ（海からの崖）、gust は風の強さの倍率
const CLIFF = { ...COURSE, edge: -6, lift: 13, gust: 1.4, rise: 4, pine: .75, peaks: .3, hill: '#6d8796', trees: 70, grass: '#6f7a45', fringe: '#6f7d42', mow: ['#7d9f52', '#688a43'], deco: { n: 1000, kinds: ['bloom1', 'reed'], high: 1 }, bush: ['bush0', 'reed'] };
const MARSH = { ...COURSE, edge: 5, rise: 3, pine: .25, peaks: .45, hill: '#86a193', trees: 90, grass: '#71803f', fringe: '#6c8a3f', mow: ['#86a850', '#6d9140'], deco: { n: 1500, kinds: ['reed', 'reed', 'bloom2'], high: 1.3 }, bush: ['reed', 'bush1', 'reed'] };
const ONI = { ...COURSE, close: 18, edge: 28, rise: 15, pine: .9, peaks: .8, hill: '#66736f', trees: 330, grass: '#56623c', fringe: '#5f7040', mow: ['#7a9a50', '#648443'], ash: '#a39c92', bush: ['bush0', 'reed'] };
// ここから4つは、世界の難しいホールの形を参考にしたコース（名前と図面は使わない）。リンクス・名門の松林・砂の荒野・水ぎわの決戦コース
const LINKS = { ...COURSE, edge: -6, gust: 1.35, rise: 4, dune: 1.7, pine: 0, peaks: .25, hill: '#7f93a0', trees: 0, grass: '#93894c', fringe: '#8b8a48', mow: ['#93a65c', '#7c9350'], ash: '#e3d3ae', deco: { n: 1700, kinds: ['reed', 'reed', 'bloom1'], high: 1.05, tint: '#d9c07a', tone: 1.5 }, bush: ['bloom1', 'reed', 'bush0'] };
const PINES = { ...COURSE, close: 23, edge: 22, rise: 9, pine: 1, peaks: .5, hill: '#5f8468', trees: 400, grass: '#56803a', fringe: '#5b913c', mow: ['#79bd50', '#5ea43f'], ash: '#fbf8ee', deco: { n: 1100, kinds: ['bloom', 'bloom3'], high: 1.3 }, bush: ['bloom', 'bush1', 'bloom3', 'bush0'] };
const WASTE = { ...COURSE, close: 25, edge: 14, rise: 7, pine: .95, peaks: .4, hill: '#7e8f74', trees: 210, grass: '#8b8248', fringe: '#7f8a44', mow: ['#86ad55', '#6d9645'], ash: '#ecd6a4', bush: ['reed', 'bush0', 'reed'] };
const CANAL = { ...COURSE, edge: 5, rise: 3, pine: .3, peaks: .35, hill: '#7fa39a', trees: 130, homes: 12, grass: '#588a3c', fringe: '#5c9340', mow: ['#7fc255', '#64a944'] };
// ここから23は、50コースにしたときの分（名ホールの仕組みを、景色を変えて割り振ったもの）
const ESTUARY = { ...COURSE, edge: -6, gust: 1.2, rise: 3, pine: .1, peaks: .3, hill: '#8aa3a6', trees: 60, grass: '#8a9150', fringe: '#7d8f48', mow: ['#8db85a', '#74a147'], deco: { n: 1500, kinds: ['reed', 'reed', 'bloom2'], high: 1.2 }, bush: ['reed', 'bush1'] };
const ALPINE = { ...COURSE, edge: 30, rise: 15, pine: 1, peaks: 2.2, hill: '#e6eef5', trees: 330, grass: '#5f8f42', fringe: '#5c9040', mow: ['#7dbb52', '#62a240'], ash: '#e6e2d6', deco: { n: 900, kinds: ['bloom2', 'bloom3'], high: .9 }, bush: ['bush0', 'bloom2'] };
const CRATER = { ...COURSE, edge: 26, rise: 14, pine: .6, peaks: .8, hill: '#6f6a66', trees: 120, grass: '#6f6a48', fringe: '#66703c', mow: ['#7fa64e', '#648a3e'], ash: '#6e6866', bush: ['reed', 'bush0'] };
const BIRCH = { ...COURSE, edge: 14, rise: 7, pine: .15, peaks: 1.1, hill: '#7f9fa6', trees: 300, grass: '#6d9446', fringe: '#649042', mow: ['#86bd58', '#6ba645'], tint: 1.1, oak: ['#a9c65a', '#c2d36a', '#8fb84e', '#d5dc7c'], homes: 4 };
const OLIVE = { ...COURSE, edge: -6, rise: 8, pine: .12, peaks: .7, hill: '#b3a48c', trees: 170, grass: '#a59a58', fringe: '#8c9350', mow: ['#8fb25a', '#769a48'], ash: '#fff4dc', tint: .9, oak: ['#8d9c6a', '#a0ab7c', '#7d8c5c', '#b0b88c'], homes: 10, bush: ['bloom3', 'bush0', 'reed'] };
const LAGOON = { ...COURSE, edge: -6, rise: 2, palm: true, pine: 0, peaks: .7, hill: '#4f8f7c', trees: 240, grass: '#5aa046', mow: ['#84cc5c', '#67b248'], ash: '#fffaf0', bush: ['bloom', 'bush1', 'bloom1', 'bush1', 'bloom3'] };
const QUARRY = { ...COURSE, edge: 24, rise: 12, pine: .5, peaks: .5, hill: '#97a09a', trees: 160, grass: '#75834a', fringe: '#6c8644', mow: ['#84ad56', '#6a9545'], ash: '#d6d8d4', bush: ['bush0', 'reed', 'bush1'] };
const VINE = { ...COURSE, edge: 13, rise: 10, pine: .35, peaks: .9, hill: '#a39a78', trees: 60, grass: '#9a8f4e', fringe: '#7f8f46', mow: ['#8bb556', '#719c45'], ash: '#f0dcae', homes: 8 };
const CAPE = { ...COURSE, edge: -6, lift: 9, gust: 1.45, rise: 3, pine: .3, peaks: .2, hill: '#6b8a9c', trees: 25, grass: '#64893f', fringe: '#64893f', mow: ['#7fb050', '#669a40'], deco: { n: 1300, kinds: ['bloom2', 'reed', 'bloom'], high: .9 }, bush: ['bush0', 'bloom2'] };
const MOAT = { ...COURSE, edge: 9, rise: 6, pine: .2, peaks: .6, hill: '#7d958c', trees: 200, grass: '#5d8c40', mow: ['#7dbb54', '#63a243'], homes: 6, bush: ['bloom', 'bloom1', 'bush0'] };
const REDPINE = { ...COURSE, close: 22, edge: 20, rise: 9, pine: .85, peaks: .8, hill: '#7e9c92', trees: 390, grass: '#7f8a48', fringe: '#6b8a42', mow: ['#86b257', '#6c9a45'], ash: '#efe2c6', tint: .8, oak: ['#a9793c', '#8c9446', '#b98a44', '#7d8f42'] };
const STREAM = { ...COURSE, edge: 28, rise: 16, pine: .5, peaks: 1.3, hill: '#5f8a72', trees: 340, grass: '#4f8040', mow: ['#76b04e', '#5c983d'], ash: '#d8d2c0', bush: ['bush1', 'bush0', 'reed', 'bush1'] };
const HEATH = { ...COURSE, edge: 10, rise: 6, pine: .8, peaks: .3, hill: '#8f8fa2', trees: 110, grass: '#84707a', fringe: '#7f8246', mow: ['#8fae58', '#769647'], deco: { n: 3200, kinds: ['bloom3', 'bloom3', 'bloom3', 'reed'], high: .8 }, bush: ['bloom3', 'bush0'] };
const BLACKWOOD = { ...COURSE, close: 17, edge: 24, rise: 12, pine: 1, peaks: .9, hill: '#4f6a5c', trees: 520, grass: '#3f6334', fringe: '#4a7038', mow: ['#68a048', '#4f8838'], fir: .8, tint: .8, oak: ['#5d7d5c', '#4f7052', '#6a8a64', '#48684c'], ash: '#e6dcc4', bush: ['bush0', 'bush0', 'reed'] };
const SAVANNA = { ...COURSE, edge: 10, rise: 5, pine: 0, peaks: .4, hill: '#b59a6c', trees: 60, grass: '#c2a052', fringe: '#93904a', mow: ['#92b256', '#789a46'], ash: '#e8b98a', tint: .9, oak: ['#8a9a4a', '#9ca654', '#7a8a40', '#a8a85c'], deco: { n: 1600, kinds: ['reed'], high: 1.3, tint: '#e0bd62', tone: 1.7 }, bush: ['reed'] };
const TIDAL = { ...COURSE, edge: -4, rise: 2, pine: .55, peaks: .15, hill: '#8fa58c', trees: 210, grass: '#7f8f44', fringe: '#6f9040', mow: ['#7dbe56', '#63a644'], ash: '#f2e8cc', deco: { n: 1400, kinds: ['reed'], high: 1.4, tint: '#c8b860', tone: 1.5 }, bush: ['reed', 'reed', 'bush0'] };
const GINKGO = { ...COURSE, edge: 16, rise: 9, pine: .1, peaks: .8, hill: '#a08c64', trees: 340, grass: '#83904a', fringe: '#73903f', mow: ['#8cb956', '#72a044'], tint: 1.5, oak: ['#f2c230', '#ffd84a', '#e6ac22', '#f7e070'], drift: '#ffd84a', homes: 5, bush: ['bush0', 'reed'] };
const THAW = { ...COURSE, edge: 22, rise: 11, pine: .8, peaks: 1.9, hill: '#eef4fa', trees: 210, grass: '#9aa07a', fringe: '#7f9860', mow: ['#8fb868', '#769f54'], ash: '#e8ecef', fir: 1, tint: 1.2, oak: ['#cdb8a0', '#d8c8b2', '#bfa88e', '#e2d6c4'], deco: { n: 800, kinds: ['bloom2', 'bloom'], high: .7 }, bush: ['bush0'] };
const ISLES = { ...COURSE, edge: -6, gust: 1.25, rise: 3, pine: .9, peaks: .5, hill: '#56808f', trees: 110, grass: '#5c8a48', fringe: '#5c8a42', mow: ['#7ab858', '#61a046'], ash: '#f6efdc', bush: ['bush0', 'bush1'] };
const PRAIRIE = { ...COURSE, edge: 8, gust: 1.5, rise: 5, dune: 1.2, pine: 0, peaks: .12, hill: '#b2a878', trees: 0, grass: '#b89a4e', fringe: '#9a9048', mow: ['#93b45a', '#7a9c48'], ash: '#e9dcb4', deco: { n: 2200, kinds: ['reed', 'reed', 'reed', 'bloom2'], high: 1.3, tint: '#e6c878', tone: 1.8 }, bush: ['reed'] };
const MIRROR = { ...COURSE, edge: 18, rise: 9, pine: .35, peaks: 1.2, hill: '#6f8f98', trees: 260, grass: '#5a8040', tint: 1.2, oak: ['#b8462e', '#d8752e', '#8a9a3c', '#c85a34'], mow: ['#7ab24e', '#609a3e'], ash: '#f6f2e6' };
const WHITE = { ...COURSE, edge: -6, gust: 1.2, rise: 6, dune: 1.7, lift: 2, pine: .4, peaks: .3, hill: '#9fb4bc', trees: 45, grass: '#e6dcc0', fringe: '#a9a870', mow: ['#8cc064', '#72a850'], ash: '#f3ecdc', bush: ['reed', 'bush0'] };
const CROWN = { ...COURSE, close: 23, edge: 18, rise: 10, pine: .6, peaks: 1.5, hill: '#6d8f9e', trees: 330, grass: '#4a7a36', fringe: '#4a8238', mow: ['#72c04c', '#56a63a'], ash: '#ece5d6', deco: { n: 900, kinds: ['bloom', 'bloom1', 'bloom2', 'bloom3'], high: 1 }, bush: ['bloom', 'bloom1', 'bloom2', 'bloom3', 'bush0'] };
const HOLES = [
  { look: TOWN, par: 3, land: [-80, 80, -35, 165], road: [[0, 70], [4, 78]], w: 22, tee: 5, aim: [4, 92], tilt: [.022, .026],
    green: { x: 4, f: 92, rx: 14, rf: 11 }, lakes: [], sands: [{ x: -14, f: 86, rx: 5, rf: 6 }, { x: 22, f: 97, rx: 4, rf: 7 }], pins: [[1, 95], [9, 90], [0, 89]] },
  { look: TOWN, par: 4, land: [-110, 95, -35, 305], road: [[0, 40], [15, 95], [12, 145], [-8, 190], [-22, 205]], w: 32, tee: 6, aim: [16, 125], tilt: [-.024, .026],
    green: { x: -30, f: 226, rx: 15, rf: 12 }, lakes: [{ x: -33, f: 128, rx: 26, rf: 44 }], sands: [{ x: 36, f: 150, rx: 6, rf: 10 }, { x: -9, f: 228, rx: 5, rf: 7 }], pins: [[-33, 229], [-25, 224], [-35, 221]] },
  { look: TOWN, par: 4, land: [-95, 95, -35, 320], road: [[0, 38], [-6, 90], [-4, 150], [8, 205], [10, 222]], w: 34, tee: 5, aim: [-6, 110], tilt: [.026, .024],
    green: { x: 12, f: 244, rx: 15, rf: 12 }, lakes: [{ x: -4, f: 142, rx: 48, rf: 11 }], sands: [{ x: -9, f: 240, rx: 5, rf: 8 }, { x: 31, f: 236, rx: 5, rf: 7 }], pins: [[9, 247], [18, 243], [8, 240]] },
  { look: SHORE, par: 4, land: [-130, 110, -40, 430], road: [[0, 58], [8, 130], [0, 200], [-26, 262], [-46, 312]], w: 36, tee: 9.5, aim: [-21, 250], tilt: [.034, .03],
    green: { x: -52, f: 338, rx: 17, rf: 14 }, lakes: [{ x: -66, f: 180, rx: 44, rf: 66 }], coves: [{ x: 88, f: 235, rx: 46, rf: 115 }], light: [52, 372],
    sands: [{ x: 26, f: 226, rx: 8, rf: 12 }, { x: -33, f: 322, rx: 7, rf: 8 }, { x: -74, f: 334, rx: 6, rf: 10 }, { x: -48, f: 360, rx: 11, rf: 5 }], pins: [[-55, 341], [-46, 334], [-58, 332]] },
  { look: SHORE, par: 3, land: [-105, 105, -40, 235], road: [[2, 124], [6, 136]], w: 24, tee: 12, aim: [6, 150], tilt: [-.03, .034],
    green: { x: 6, f: 152, rx: 18, rf: 13 }, lakes: [{ x: 4, f: 84, rx: 52, rf: 36 }], coves: [{ x: -30, f: 222, rx: 70, rf: 38 }], light: [42, 200],
    sands: [{ x: 31, f: 146, rx: 6, rf: 9 }, { x: -19, f: 158, rx: 6, rf: 8 }, { x: 8, f: 173, rx: 12, rf: 5 }], pins: [[-3, 149], [14, 156], [5, 146]] },
  { look: SHORE, par: 5, land: [-110, 150, -40, 570], road: [[0, 58], [-8, 150], [0, 240], [36, 320], [66, 385], [64, 440]], w: 36, tee: 8, aim: [0, 250], tilt: [.028, .032],
    green: { x: 34, f: 476, rx: 17, rf: 14 }, lakes: [{ x: 20, f: 424, rx: 25, rf: 27 }], coves: [{ x: -90, f: 230, rx: 50, rf: 130 }], light: [-52, 384],
    sands: [{ x: -27, f: 236, rx: 7, rf: 13 }, { x: 57, f: 480, rx: 6, rf: 9 }, { x: 11, f: 484, rx: 6, rf: 8 }], pins: [[32, 480], [41, 473], [27, 472]] },
  { look: PEAK, par: 4, land: [-120, 130, -40, 460], road: [[0, 62], [-8, 140], [-2, 215], [26, 275], [46, 318]], w: 30, tee: 24, aim: [-1, 232], tilt: [-.03, .032],
    green: { x: 54, f: 346, rx: 15, rf: 13 }, lakes: [], sands: [{ x: 34, f: 338, rx: 6, rf: 8 }, { x: 74, f: 350, rx: 5, rf: 9 }, { x: -26, f: 236, rx: 6, rf: 12 }], pins: [[51, 349], [60, 344], [50, 341]] },
  { look: PEAK, par: 3, land: [-105, 105, -40, 270], road: [[-2, 142], [-4, 152]], w: 24, tee: 30, aim: [-6, 172], tilt: [.032, .03],
    green: { x: -6, f: 172, rx: 16, rf: 12 }, lakes: [{ x: 26, f: 132, rx: 28, rf: 28 }], sands: [{ x: -28, f: 166, rx: 6, rf: 9 }, { x: -4, f: 191, rx: 11, rf: 4 }], pins: [[-10, 175], [2, 171], [-9, 168]] },
  { look: PEAK, par: 5, land: [-130, 130, -40, 590], road: [[0, 58], [10, 140], [2, 230], [-34, 305], [-46, 380], [-24, 445]], w: 34, tee: 14, aim: [3, 240], tilt: [-.026, .036], high: 9,
    green: { x: -6, f: 492, rx: 16, rf: 14 }, lakes: [{ x: 4, f: 352, rx: 24, rf: 40 }], sands: [{ x: 26, f: 250, rx: 7, rf: 12 }, { x: -28, f: 488, rx: 6, rf: 9 }, { x: 14, f: 478, rx: 6, rf: 7 }], pins: [[-8, 496], [1, 490], [-11, 488]] },
  // 桜の川
  { look: RIVER, par: 3, land: [-85, 85, -35, 175], road: [[-2, 80], [-4, 88]], w: 24, tee: 5, aim: [-5, 98], tilt: [-.022, .026], bridge: [34, 52, 0, 26],
    green: { x: -5, f: 99, rx: 15, rf: 11 }, lakes: [{ x: 0, f: 52, rx: 230, rf: 10, run: true }], sands: [{ x: 15, f: 95, rx: 5, rf: 6 }, { x: -24, f: 102, rx: 4, rf: 7 }], pins: [[-9, 101], [1, 97], [-4, 103]] },
  { look: RIVER, par: 4, land: [-100, 95, -35, 305], road: [[0, 40], [9, 95], [11, 150], [2, 200]], w: 34, tee: 6, aim: [10, 120], tilt: [.024, .026], bridge: [-47, 196, 1.57, 42],
    green: { x: -5, f: 226, rx: 15, rf: 12 }, lakes: [{ x: -48, f: 150, rx: 17, rf: 420, run: true }], sands: [{ x: 38, f: 140, rx: 6, rf: 10 }, { x: 16, f: 224, rx: 5, rf: 7 }], pins: [[-9, 228], [1, 224], [-6, 220]] },
  { look: RIVER, par: 4, land: [-90, 110, -35, 325], road: [[0, 38], [-4, 90], [2, 140], [18, 195], [26, 222]], w: 34, tee: 5, aim: [-1, 118], tilt: [-.026, .024], bridge: [46, 166, 0, 24],
    green: { x: 32, f: 246, rx: 15, rf: 12 }, lakes: [{ x: 0, f: 166, rx: 260, rf: 9, run: true }], sands: [{ x: 11, f: 242, rx: 5, rf: 8 }, { x: 52, f: 250, rx: 5, rf: 7 }], pins: [[28, 249], [38, 245], [30, 241]] },
  // 高原
  { look: MEADOW, par: 4, land: [-105, 100, -35, 315], road: [[0, 45], [-10, 100], [-14, 160], [-4, 212]], w: 36, tee: 15, aim: [-13, 140], tilt: [.026, .028], barn: [48, 206],
    green: { x: 4, f: 236, rx: 15, rf: 12 }, lakes: [], sands: [{ x: 16, f: 150, rx: 7, rf: 10 }, { x: -17, f: 232, rx: 5, rf: 8 }, { x: 25, f: 240, rx: 5, rf: 7 }], pins: [[0, 239], [10, 234], [2, 231]] },
  { look: MEADOW, par: 3, land: [-95, 95, -35, 200], road: [[-2, 92], [-4, 104]], w: 24, tee: 20, aim: [-4, 118], tilt: [-.03, .028], barn: [-46, 142],
    green: { x: -4, f: 119, rx: 16, rf: 12 }, lakes: [{ x: 28, f: 96, rx: 22, rf: 24 }], sands: [{ x: -26, f: 114, rx: 5, rf: 8 }, { x: -2, f: 138, rx: 10, rf: 4 }], pins: [[-8, 122], [4, 118], [-6, 114]] },
  { look: MEADOW, par: 4, land: [-95, 125, -35, 330], road: [[0, 45], [12, 110], [28, 170], [36, 222]], w: 34, tee: 12, aim: [20, 142], tilt: [-.026, .026], barn: [-38, 226], high: 3,
    green: { x: 35, f: 250, rx: 15, rf: 12 }, lakes: [{ x: -18, f: 158, rx: 24, rf: 32 }], sands: [{ x: 52, f: 160, rx: 6, rf: 10 }, { x: 56, f: 246, rx: 5, rf: 8 }, { x: 14, f: 254, rx: 5, rf: 7 }], pins: [[31, 253], [41, 248], [33, 245]] },
  // 風の丘。木はほとんど無く、小さくて深い砂が並ぶ
  { look: DUNES, par: 4, land: [-115, 115, -40, 430], road: [[0, 58], [-12, 130], [-18, 210], [-4, 285], [4, 312]], w: 38, tee: 9, aim: [-16, 190], tilt: [.03, .03],
    green: { x: 8, f: 338, rx: 18, rf: 14 }, lakes: [], coves: [{ x: 92, f: 190, rx: 42, rf: 110 }],
    sands: [{ x: 8, f: 198, rx: 5, rf: 5 }, { x: 13, f: 212, rx: 4, rf: 5 }, { x: -44, f: 226, rx: 5, rf: 6 }, { x: -13, f: 326, rx: 4.5, rf: 5 }, { x: -15, f: 342, rx: 4.5, rf: 5 }, { x: 31, f: 334, rx: 5, rf: 6 }], pins: [[3, 341], [15, 336], [7, 331]] },
  { look: DUNES, par: 3, land: [-105, 105, -40, 235], road: [[-2, 118], [-4, 134]], w: 26, tee: 11, aim: [-4, 150], tilt: [-.03, .032],
    green: { x: -4, f: 151, rx: 17, rf: 13 }, lakes: [], coves: [{ x: -96, f: 110, rx: 48, rf: 80 }],
    sands: [{ x: -13, f: 131, rx: 4.5, rf: 4.5 }, { x: 6, f: 130, rx: 4.5, rf: 4.5 }, { x: 20, f: 146, rx: 4.5, rf: 5 }, { x: -28, f: 152, rx: 4.5, rf: 6 }], pins: [[-11, 154], [4, 150], [-5, 145]] },
  { look: DUNES, par: 5, land: [-120, 125, -40, 565], road: [[0, 58], [14, 150], [24, 240], [10, 320], [-10, 395], [-13, 440]], w: 38, tee: 9, aim: [20, 200], tilt: [.028, .032],
    green: { x: -12, f: 474, rx: 17, rf: 14 }, lakes: [{ x: 0, f: 420, rx: 280, rf: 8, run: true }], coves: [{ x: -98, f: 250, rx: 44, rf: 120 }],
    sands: [{ x: -4, f: 206, rx: 5, rf: 6 }, { x: 48, f: 222, rx: 5, rf: 6 }, { x: -12, f: 330, rx: 5, rf: 6 }, { x: 9, f: 466, rx: 5, rf: 5 }, { x: -34, f: 478, rx: 5, rf: 6 }], pins: [[-16, 478], [-5, 472], [-15, 468]] },
  // 湖。2つめは、水に浮かぶグリーン
  { look: LAKE, par: 4, land: [-130, 115, -40, 435], road: [[0, 60], [16, 140], [18, 215], [-8, 280], [-28, 316]], w: 34, tee: 10, aim: [18, 205], tilt: [.03, .03],
    green: { x: -38, f: 342, rx: 16, rf: 13 }, lakes: [{ x: -46, f: 190, rx: 46, rf: 84 }], sands: [{ x: 45, f: 212, rx: 7, rf: 12 }, { x: -16, f: 340, rx: 5, rf: 8 }, { x: -60, f: 346, rx: 5, rf: 9 }], pins: [[-42, 345], [-32, 339], [-40, 336]] },
  { look: LAKE, par: 3, land: [-115, 115, -40, 255], road: [[0, 148], [0, 156]], w: 20, tee: 12, aim: [0, 158], tilt: [-.024, .03],
    green: { x: 0, f: 158, rx: 19, rf: 15 }, lakes: [{ x: 0, f: 146, rx: 72, rf: 66 }], sands: [{ x: 0, f: 179, rx: 9, rf: 3.5 }], pins: [[-6, 161], [6, 158], [-2, 153]] },
  { look: LAKE, par: 5, land: [-125, 130, -40, 585], road: [[0, 58], [-14, 140], [-20, 230], [6, 310], [28, 385], [18, 445]], w: 34, tee: 9, aim: [-19, 205], tilt: [.028, .032],
    green: { x: 6, f: 488, rx: 17, rf: 14 }, lakes: [{ x: 42, f: 212, rx: 38, rf: 72 }, { x: -34, f: 372, rx: 36, rf: 46 }], sands: [{ x: -46, f: 236, rx: 6, rf: 12 }, { x: 28, f: 484, rx: 5, rf: 9 }, { x: -16, f: 480, rx: 5, rf: 8 }], pins: [[2, 492], [12, 487], [3, 482]] },
  // 南の島
  { look: ISLE, par: 4, land: [-110, 125, -40, 440], road: [[0, 60], [-16, 140], [-20, 215], [4, 280], [24, 320]], w: 36, tee: 8, aim: [-20, 208], tilt: [-.03, .03],
    green: { x: 33, f: 347, rx: 17, rf: 13 }, lakes: [], coves: [{ x: 60, f: 200, rx: 52, rf: 84 }], sands: [{ x: -46, f: 214, rx: 7, rf: 12 }, { x: 11, f: 344, rx: 5, rf: 9 }, { x: 55, f: 350, rx: 5, rf: 8 }], pins: [[28, 350], [39, 345], [31, 341]] },
  { look: ISLE, par: 3, land: [-110, 110, -40, 250], road: [[2, 140], [3, 150]], w: 24, tee: 11, aim: [4, 166], tilt: [.028, .032],
    green: { x: 4, f: 167, rx: 18, rf: 13 }, lakes: [], coves: [{ x: 0, f: 88, rx: 170, rf: 40 }], sands: [{ x: -19, f: 162, rx: 6, rf: 8 }, { x: 27, f: 170, rx: 5, rf: 9 }, { x: 4, f: 188, rx: 11, rf: 4 }], pins: [[-3, 170], [12, 166], [3, 160]] },
  { look: ISLE, par: 5, land: [-130, 130, -40, 590], road: [[0, 58], [-12, 150], [0, 240], [22, 320], [18, 390], [-4, 455]], w: 36, tee: 8, aim: [-6, 210], tilt: [.028, .032],
    green: { x: -14, f: 497, rx: 17, rf: 14 }, lakes: [], coves: [{ x: -76, f: 300, rx: 56, rf: 116 }, { x: 84, f: 150, rx: 46, rf: 72 }], sands: [{ x: 28, f: 236, rx: 6, rf: 12 }, { x: 8, f: 490, rx: 6, rf: 8 }, { x: -36, f: 502, rx: 5, rf: 9 }], pins: [[-18, 501], [-8, 494], [-17, 491]] },
  // 雪の山
  { look: SNOW, par: 4, land: [-125, 125, -40, 465], road: [[0, 62], [10, 140], [4, 220], [-20, 285], [-36, 324]], w: 32, tee: 26, aim: [5, 212], tilt: [.03, .032],
    green: { x: -46, f: 352, rx: 16, rf: 13 }, lakes: [{ x: -12, f: 352, rx: 20, rf: 24 }], sands: [{ x: 33, f: 226, rx: 6, rf: 12 }, { x: -68, f: 346, rx: 5, rf: 9 }], pins: [[-50, 355], [-39, 351], [-49, 347]] },
  { look: SNOW, par: 3, land: [-105, 105, -40, 270], road: [[2, 146], [4, 156]], w: 24, tee: 31, aim: [6, 175], tilt: [-.032, .03],
    green: { x: 6, f: 175, rx: 16, rf: 12 }, lakes: [{ x: -28, f: 156, rx: 26, rf: 30 }], sands: [{ x: 28, f: 170, rx: 6, rf: 9 }, { x: 4, f: 194, rx: 11, rf: 4 }], pins: [[1, 178], [13, 174], [3, 170]] },
  { look: SNOW, par: 5, land: [-120, 145, -40, 600], road: [[0, 58], [-12, 140], [-6, 230], [30, 305], [44, 380], [26, 450]], w: 34, tee: 16, aim: [-7, 215], tilt: [.026, .034], high: 8,
    green: { x: 10, f: 497, rx: 16, rf: 14 }, lakes: [{ x: -2, f: 356, rx: 24, rf: 42 }], sands: [{ x: -34, f: 236, rx: 6, rf: 12 }, { x: 32, f: 492, rx: 6, rf: 8 }, { x: -11, f: 486, rx: 5, rf: 8 }], pins: [[7, 501], [16, 495], [6, 492]] },
  // ここから5つは、はじめから実際の長さで書いてある（LONG で伸ばすのはパー5だけ）。茶畑
  { look: TEA, par: 4, land: [-120, 110, -40, 450], road: [[0, 60], [14, 140], [20, 215], [2, 285], [-12, 325]], w: 34, tee: 18, aim: [19, 205], tilt: [.028, .03],
    green: { x: -16, f: 352, rx: 16, rf: 13 }, lakes: [{ x: -46, f: 304, rx: 20, rf: 22 }], sands: [{ x: 47, f: 214, rx: 6, rf: 11 }, { x: 6, f: 350, rx: 5, rf: 8 }, { x: -38, f: 356, rx: 5, rf: 8 }], pins: [[-20, 355], [-10, 350], [-18, 346]] },
  { look: TEA, par: 3, land: [-105, 105, -40, 260], road: [[2, 138], [6, 148]], w: 24, tee: 28, aim: [8, 167], tilt: [-.03, .03],
    green: { x: 8, f: 167, rx: 16, rf: 12 }, lakes: [{ x: -20, f: 134, rx: 24, rf: 20 }], sands: [{ x: 30, f: 163, rx: 5, rf: 9 }, { x: 8, f: 187, rx: 10, rf: 4 }], pins: [[4, 170], [15, 166], [5, 162]] },
  { look: TEA, par: 5, land: [-125, 130, -40, 590], road: [[0, 58], [-13, 140], [-14, 225], [14, 300], [32, 375], [16, 445]], w: 34, tee: 15, aim: [-15, 210], tilt: [.028, .034], high: 6,
    green: { x: 4, f: 492, rx: 16, rf: 14 }, lakes: [{ x: 12, f: 412, rx: 20, rf: 20 }], sands: [{ x: -43, f: 226, rx: 6, rf: 12 }, { x: 25, f: 486, rx: 5, rf: 8 }, { x: -18, f: 496, rx: 5, rf: 8 }], pins: [[0, 496], [10, 490], [0, 487]] },
  // ひまわり
  { look: SUNNY, par: 4, land: [-125, 115, -40, 455], road: [[0, 60], [-14, 140], [-20, 220], [-2, 290], [16, 332]], w: 36, tee: 8, aim: [-20, 210], tilt: [-.028, .03],
    green: { x: 24, f: 358, rx: 17, rf: 13 }, lakes: [{ x: 46, f: 300, rx: 24, rf: 26 }], sands: [{ x: 12, f: 226, rx: 6, rf: 11 }, { x: 1, f: 356, rx: 5, rf: 8 }, { x: 47, f: 362, rx: 5, rf: 8 }], pins: [[19, 361], [31, 357], [22, 352]] },
  { look: SUNNY, par: 3, land: [-105, 105, -40, 260], road: [[-4, 136], [-5, 144]], w: 24, tee: 10, aim: [-6, 164], tilt: [.028, .03],
    green: { x: -6, f: 164, rx: 17, rf: 13 }, lakes: [{ x: 6, f: 122, rx: 42, rf: 24 }], sands: [{ x: -29, f: 160, rx: 5, rf: 9 }, { x: 16, f: 170, rx: 5, rf: 8 }], pins: [[-12, 167], [2, 163], [-8, 159]] },
  { look: SUNNY, par: 5, land: [-130, 130, -40, 590], road: [[0, 58], [14, 150], [22, 235], [4, 315], [-20, 385], [-16, 450]], w: 36, tee: 8, aim: [20, 212], tilt: [-.028, .032],
    green: { x: -6, f: 494, rx: 17, rf: 14 }, lakes: [{ x: 34, f: 340, rx: 24, rf: 40 }, { x: -50, f: 452, rx: 22, rf: 26 }], sands: [{ x: 51, f: 234, rx: 6, rf: 12 }, { x: 16, f: 490, rx: 5, rf: 8 }, { x: -29, f: 498, rx: 5, rf: 8 }], pins: [[-10, 498], [0, 492], [-10, 489]] },
  // 竹林。道がせまい
  { look: BAMBOO, par: 4, land: [-115, 115, -40, 440], road: [[0, 60], [10, 130], [6, 205], [-14, 275], [-26, 318]], w: 30, tee: 9, aim: [7, 200], tilt: [.026, .03],
    green: { x: -34, f: 344, rx: 16, rf: 13 }, lakes: [{ x: 4, f: 306, rx: 18, rf: 22 }], sands: [{ x: -20, f: 208, rx: 5, rf: 10 }, { x: -56, f: 340, rx: 5, rf: 9 }], pins: [[-38, 347], [-28, 343], [-36, 339]] },
  { look: BAMBOO, par: 3, land: [-95, 95, -40, 255], road: [[0, 132], [2, 142]], w: 22, tee: 13, aim: [2, 160], tilt: [-.028, .03],
    green: { x: 2, f: 160, rx: 16, rf: 12 }, lakes: [{ x: 0, f: 102, rx: 220, rf: 9, run: true }], bridge: [-27, 102, 0, 24], sands: [{ x: -20, f: 156, rx: 5, rf: 8 }, { x: 24, f: 164, rx: 5, rf: 8 }], pins: [[-3, 163], [8, 159], [0, 155]] },
  { look: BAMBOO, par: 4, land: [-110, 120, -40, 460], road: [[0, 60], [-10, 135], [-6, 210], [16, 280], [28, 336]], w: 31, tee: 8, aim: [-7, 202], tilt: [-.026, .032],
    green: { x: 34, f: 366, rx: 16, rf: 13 }, lakes: [{ x: -34, f: 292, rx: 26, rf: 34 }], sands: [{ x: 22, f: 218, rx: 5, rf: 10 }, { x: 12, f: 364, rx: 5, rf: 8 }, { x: 56, f: 370, rx: 5, rf: 8 }], pins: [[30, 369], [41, 365], [31, 361]] },
  // 火山。黒い砂と、湯気の立つ池
  { look: VOLCANO, par: 4, land: [-125, 120, -40, 465], road: [[0, 60], [-12, 140], [-8, 220], [16, 290], [26, 338]], w: 35, tee: 20, aim: [-9, 212], tilt: [.03, .03],
    green: { x: 30, f: 368, rx: 17, rf: 13 }, lakes: [{ x: -28, f: 306, rx: 24, rf: 30 }], sands: [{ x: 20, f: 222, rx: 7, rf: 12 }, { x: -36, f: 232, rx: 6, rf: 11 }, { x: 7, f: 366, rx: 5, rf: 9 }, { x: 53, f: 364, rx: 5, rf: 9 }], pins: [[25, 371], [37, 367], [28, 362]] },
  { look: VOLCANO, par: 3, land: [-110, 110, -40, 275], road: [[0, 146], [-2, 156]], w: 24, tee: 26, aim: [-4, 176], tilt: [-.03, .032],
    green: { x: -4, f: 176, rx: 17, rf: 13 }, lakes: [{ x: 22, f: 138, rx: 28, rf: 24 }], sands: [{ x: -27, f: 170, rx: 6, rf: 10 }, { x: 19, f: 184, rx: 5, rf: 7 }, { x: -6, f: 196, rx: 11, rf: 4 }], pins: [[-10, 179], [4, 175], [-6, 171]] },
  { look: VOLCANO, par: 5, land: [-130, 135, -40, 605], road: [[0, 58], [14, 145], [10, 230], [-18, 305], [-26, 385], [-4, 455]], w: 36, tee: 14, aim: [11, 212], tilt: [.028, .034], high: 5,
    green: { x: 8, f: 508, rx: 17, rf: 14 }, lakes: [{ x: 28, f: 352, rx: 34, rf: 42 }], sands: [{ x: 41, f: 232, rx: 7, rf: 12 }, { x: -20, f: 230, rx: 5, rf: 10 }, { x: 30, f: 502, rx: 6, rf: 9 }, { x: -14, f: 512, rx: 5, rf: 9 }], pins: [[4, 512], [14, 506], [4, 503]] },
  // 滝の谷。fall は滝の場所（x・f・高さ・幅）
  { look: FALLS, par: 4, land: [-120, 120, -40, 460], road: [[0, 60], [12, 140], [8, 215], [-12, 285], [-20, 330]], w: 33, tee: 20, aim: [9, 205], tilt: [-.03, .03], fall: [36, 379, 38, 14],
    green: { x: -22, f: 360, rx: 16, rf: 13 }, lakes: [{ x: 32, f: 340, rx: 26, rf: 50 }], sands: [{ x: -20, f: 212, rx: 6, rf: 11 }, { x: -44, f: 356, rx: 5, rf: 9 }], pins: [[-26, 363], [-15, 360], [-24, 355]] },
  { look: FALLS, par: 3, land: [-105, 105, -40, 265], road: [[-2, 140], [-3, 150]], w: 24, tee: 27, aim: [-6, 168], tilt: [.03, .032], fall: [30, 193, 36, 13],
    green: { x: -6, f: 168, rx: 17, rf: 12 }, lakes: [{ x: 28, f: 156, rx: 20, rf: 46 }], sands: [{ x: -29, f: 164, rx: 5, rf: 9 }, { x: -8, f: 188, rx: 10, rf: 4 }], pins: [[-11, 171], [1, 167], [-8, 163]] },
  { look: FALLS, par: 5, land: [-130, 130, -40, 600], road: [[0, 58], [-12, 140], [-16, 225], [6, 305], [24, 380], [16, 450]], w: 34, tee: 16, aim: [-15, 210], tilt: [-.028, .034], high: 4, fall: [-38, 521, 42, 15], bridge: [-24, 400, 0, 24],
    green: { x: 10, f: 500, rx: 17, rf: 14 }, lakes: [{ x: 0, f: 400, rx: 280, rf: 9, run: true }, { x: -36, f: 486, rx: 22, rf: 46 }], sands: [{ x: 16, f: 222, rx: 6, rf: 12 }, { x: 33, f: 496, rx: 5, rf: 9 }], pins: [[5, 504], [16, 498], [8, 495]] },
  // ラベンダーの丘
  { look: PURPLE, par: 4, land: [-120, 115, -40, 450], road: [[0, 60], [12, 135], [18, 210], [6, 280], [-6, 322]], w: 35, tee: 16, aim: [17, 205], tilt: [.028, .03],
    green: { x: -12, f: 350, rx: 17, rf: 13 }, lakes: [{ x: -38, f: 296, rx: 20, rf: 24 }], sands: [{ x: 46, f: 212, rx: 6, rf: 11 }, { x: 11, f: 346, rx: 5, rf: 8 }, { x: -35, f: 354, rx: 5, rf: 8 }], pins: [[-17, 353], [-6, 349], [-14, 344]] },
  { look: PURPLE, par: 3, land: [-105, 105, -40, 260], road: [[-2, 134], [-6, 144]], w: 24, tee: 22, aim: [-8, 163], tilt: [.03, .03],
    green: { x: -8, f: 163, rx: 16, rf: 12 }, lakes: [{ x: 24, f: 140, rx: 24, rf: 24 }], sands: [{ x: -30, f: 160, rx: 5, rf: 9 }, { x: -8, f: 183, rx: 10, rf: 4 }], pins: [[-13, 166], [-1, 162], [-9, 158]] },
  { look: PURPLE, par: 5, land: [-130, 125, -40, 585], road: [[0, 58], [14, 145], [16, 230], [-10, 305], [-28, 380], [-12, 445]], w: 35, tee: 14, aim: [16, 212], tilt: [-.028, .032], high: 5,
    green: { x: -2, f: 488, rx: 16, rf: 14 }, lakes: [{ x: 14, f: 396, rx: 20, rf: 24 }], sands: [{ x: 45, f: 230, rx: 6, rf: 12 }, { x: 20, f: 484, rx: 5, rf: 8 }, { x: -24, f: 492, rx: 5, rf: 8 }], pins: [[-6, 492], [5, 486], [-5, 483]] },
  // 五重の塔。tower は塔の場所
  { look: TEMPLE, par: 4, land: [-115, 120, -40, 450], road: [[0, 60], [-10, 135], [-14, 208], [2, 280], [14, 322]], w: 33, tee: 14, aim: [-13, 203], tilt: [-.026, .03], tower: [-20, 408],
    green: { x: 20, f: 350, rx: 16, rf: 13 }, lakes: [{ x: 44, f: 298, rx: 22, rf: 28 }], sands: [{ x: -42, f: 214, rx: 5, rf: 11 }, { x: -2, f: 348, rx: 5, rf: 8 }], pins: [[15, 353], [26, 349], [18, 344]] },
  { look: TEMPLE, par: 3, land: [-105, 100, -40, 255], road: [[0, 132], [3, 142]], w: 23, tee: 16, aim: [4, 161], tilt: [.028, .03], tower: [44, 214], bridge: [-26, 112, 0, 26],
    green: { x: 4, f: 161, rx: 16, rf: 12 }, lakes: [{ x: 0, f: 112, rx: 230, rf: 10, run: true }], sands: [{ x: -18, f: 158, rx: 5, rf: 8 }, { x: 26, f: 164, rx: 5, rf: 8 }], pins: [[-1, 164], [10, 160], [2, 156]] },
  { look: TEMPLE, par: 5, land: [-125, 130, -40, 590], road: [[0, 58], [-12, 145], [-8, 230], [18, 305], [28, 385], [12, 450]], w: 34, tee: 13, aim: [-9, 212], tilt: [.026, .032], tower: [38, 545],
    green: { x: 4, f: 492, rx: 17, rf: 14 }, lakes: [{ x: -16, f: 372, rx: 26, rf: 40 }], sands: [{ x: 21, f: 232, rx: 5, rf: 12 }, { x: 27, f: 488, rx: 5, rf: 8 }, { x: -19, f: 496, rx: 5, rf: 8 }], pins: [[0, 496], [10, 490], [2, 487]] },
  // 古城。castle は城の場所
  { look: CASTLE, par: 4, land: [-120, 120, -40, 470], road: [[0, 60], [14, 140], [10, 215], [-10, 288], [-20, 336]], w: 34, tee: 12, aim: [12, 208], tilt: [.028, .032], castle: [18, 430],
    green: { x: -24, f: 364, rx: 17, rf: 13 }, lakes: [], sands: [{ x: 39, f: 218, rx: 6, rf: 9 }, { x: -20, f: 224, rx: 5, rf: 8 }, { x: -2, f: 356, rx: 5, rf: 8 }, { x: -47, f: 368, rx: 5, rf: 8 }, { x: -22, f: 340, rx: 6, rf: 4 }], pins: [[-28, 367], [-17, 363], [-25, 358]] },
  { look: CASTLE, par: 3, land: [-105, 110, -40, 270], road: [[0, 142], [4, 152]], w: 24, tee: 20, aim: [6, 172], tilt: [-.03, .032], castle: [-42, 226],
    green: { x: 6, f: 172, rx: 16, rf: 12 }, lakes: [{ x: -26, f: 144, rx: 24, rf: 22 }], sands: [{ x: 28, f: 168, rx: 5, rf: 8 }, { x: 8, f: 192, rx: 9, rf: 4 }, { x: 22, f: 184, rx: 4, rf: 4 }], pins: [[1, 175], [12, 171], [4, 167]] },
  { look: CASTLE, par: 5, land: [-130, 125, -40, 600], road: [[0, 58], [12, 145], [18, 232], [-4, 310], [-24, 388], [-14, 455]], w: 35, tee: 12, aim: [17, 214], tilt: [.028, .034], castle: [-46, 552],
    green: { x: -4, f: 500, rx: 17, rf: 14 }, lakes: [{ x: 18, f: 402, rx: 22, rf: 26 }], sands: [{ x: 47, f: 236, rx: 5, rf: 9 }, { x: -11, f: 240, rx: 5, rf: 9 }, { x: 19, f: 496, rx: 5, rf: 8 }, { x: -27, f: 504, rx: 5, rf: 8 }], pins: [[-8, 504], [3, 498], [-6, 495]] },
  // 氷河。ice は氷の壁（x・f・高さ・幅）
  { look: ICE, par: 4, land: [-120, 120, -40, 450], road: [[0, 60], [-12, 138], [-10, 212], [10, 284], [20, 326]], w: 34, tee: 16, aim: [-10, 206], tilt: [-.028, .03], ice: [-26, 402, 34, 13],
    green: { x: 26, f: 354, rx: 16, rf: 13 }, lakes: [{ x: -22, f: 326, rx: 26, rf: 36 }], sands: [{ x: -40, f: 216, rx: 5, rf: 10 }, { x: 48, f: 350, rx: 5, rf: 8 }], pins: [[21, 357], [32, 353], [24, 348]] },
  { look: ICE, par: 3, land: [-105, 105, -40, 260], road: [[2, 136], [5, 146]], w: 24, tee: 20, aim: [8, 165], tilt: [-.028, .03], ice: [-28, 200, 32, 12],
    green: { x: 8, f: 165, rx: 17, rf: 12 }, lakes: [{ x: -26, f: 148, rx: 22, rf: 40 }], sands: [{ x: 31, f: 161, rx: 5, rf: 9 }, { x: 12, f: 185, rx: 9, rf: 4 }], pins: [[3, 168], [14, 164], [6, 160]] },
  { look: ICE, par: 5, land: [-130, 130, -40, 590], road: [[0, 58], [-14, 145], [-18, 228], [6, 302], [24, 378], [16, 446]], w: 35, tee: 14, aim: [-17, 210], tilt: [.028, .032], ice: [46, 548, 38, 14],
    green: { x: 6, f: 492, rx: 17, rf: 14 }, lakes: [{ x: -20, f: 372, rx: 26, rf: 34 }, { x: 46, f: 494, rx: 16, rf: 42 }], sands: [{ x: 14, f: 226, rx: 5, rf: 11 }, { x: -17, f: 488, rx: 5, rf: 8 }], pins: [[2, 496], [12, 490], [2, 487]] },
  // 赤い岩
  { look: CANYON, par: 4, land: [-115, 120, -40, 460], road: [[0, 60], [10, 138], [4, 212], [-14, 284], [-18, 330]], w: 33, tee: 22, aim: [6, 206], tilt: [.03, .03],
    green: { x: -18, f: 360, rx: 16, rf: 13 }, lakes: [{ x: 20, f: 318, rx: 22, rf: 26 }], sands: [{ x: -26, f: 214, rx: 6, rf: 11 }, { x: -41, f: 356, rx: 5, rf: 9 }, { x: 4, f: 364, rx: 5, rf: 8 }], pins: [[-22, 363], [-12, 359], [-20, 354]] },
  { look: CANYON, par: 3, land: [-100, 105, -40, 270], road: [[0, 144], [-2, 154]], w: 24, tee: 30, aim: [-4, 173], tilt: [.03, .032],
    green: { x: -4, f: 173, rx: 16, rf: 12 }, lakes: [{ x: 0, f: 116, rx: 220, rf: 10, run: true }], sands: [{ x: -26, f: 170, rx: 5, rf: 9 }, { x: 18, f: 176, rx: 5, rf: 9 }, { x: -4, f: 192, rx: 9, rf: 4 }], pins: [[-9, 176], [2, 172], [-6, 168]] },
  { look: CANYON, par: 5, land: [-130, 130, -40, 600], road: [[0, 58], [-12, 142], [-18, 228], [2, 306], [22, 384], [10, 452]], w: 34, tee: 18, aim: [-16, 211], tilt: [-.03, .034], high: 5,
    green: { x: 0, f: 498, rx: 17, rf: 14 }, lakes: [{ x: -20, f: 396, rx: 24, rf: 32 }], sands: [{ x: 14, f: 226, rx: 6, rf: 12 }, { x: 23, f: 494, rx: 5, rf: 9 }, { x: -23, f: 502, rx: 5, rf: 8 }], pins: [[-4, 502], [6, 496], [-2, 493]] },
  // 砂漠。まわりは全部、砂
  { look: DESERT, par: 4, land: [-125, 120, -40, 460], road: [[0, 60], [-14, 140], [-16, 216], [6, 288], [18, 334]], w: 35, tee: 10, aim: [-16, 208], tilt: [-.026, .03],
    green: { x: 24, f: 362, rx: 17, rf: 13 }, lakes: [{ x: 50, f: 306, rx: 22, rf: 28 }], sands: [{ x: 15, f: 222, rx: 6, rf: 12 }, { x: -46, f: 220, rx: 6, rf: 11 }, { x: 1, f: 360, rx: 5, rf: 9 }], pins: [[19, 365], [30, 361], [22, 356]] },
  { look: DESERT, par: 3, land: [-105, 105, -40, 265], road: [[0, 138], [4, 148]], w: 24, tee: 12, aim: [6, 168], tilt: [.026, .03],
    green: { x: 6, f: 168, rx: 17, rf: 13 }, lakes: [{ x: -22, f: 146, rx: 26, rf: 24 }], sands: [{ x: 30, f: 164, rx: 6, rf: 10 }, { x: 8, f: 190, rx: 11, rf: 5 }], pins: [[1, 171], [13, 167], [4, 163]] },
  { look: DESERT, par: 5, land: [-130, 130, -40, 605], road: [[0, 58], [14, 145], [20, 232], [-2, 312], [-24, 390], [-12, 456]], w: 36, tee: 10, aim: [19, 214], tilt: [.026, .032],
    green: { x: 0, f: 504, rx: 17, rf: 14 }, lakes: [{ x: 20, f: 406, rx: 24, rf: 28 }], sands: [{ x: 50, f: 234, rx: 6, rf: 12 }, { x: -11, f: 238, rx: 6, rf: 12 }, { x: 23, f: 500, rx: 5, rf: 9 }, { x: -23, f: 508, rx: 5, rf: 9 }], pins: [[-4, 508], [7, 502], [-3, 499]] },
  // ここから21は、難しいホール。実際の長さで書いてあり、あとから伸ばさない。name は紹介で出る呼び名、apron は水ぎわのグリーンのまわりの広さ（ふつうは2）、hard はふつうのホールより何打むずかしいか（ほかの選手の打数に足す。node tool/golf/hard.js で測る）
  // 断崖。海を越えて打つ
  { look: CLIFF, name: '入り江越え', hard: .6, apron: 1.6, par: 4, land: [-140, 110, -40, 480], road: [[6, 62], [22, 140], [24, 215], [4, 290], [-28, 345]], w: 30, tee: 32, aim: [20, 235], tilt: [.028, .03], high: 12,
    green: { x: -52, f: 380, rx: 15, rf: 12 }, lakes: [], coves: [{ x: -64, f: 215, rx: 62, rf: 116 }, { x: -112, f: 392, rx: 34, rf: 44 }], sands: [{ x: 47, f: 228, rx: 6, rf: 11 }, { x: -31, f: 372, rx: 5, rf: 7 }, { x: -50, f: 401, rx: 10, rf: 4 }], pins: [[-56, 383], [-46, 378], [-54, 374]] },
  { look: CLIFF, name: '海ごえの崖', hard: .15, apron: 1.5, par: 3, land: [-115, 115, -40, 290], road: [[0, 172], [2, 182]], w: 22, tee: 32, aim: [2, 196], tilt: [-.03, .032], high: 12,
    green: { x: 2, f: 197, rx: 12, rf: 9 }, lakes: [], coves: [{ x: 0, f: 104, rx: 180, rf: 64 }, { x: 40, f: 206, rx: 26, rf: 40 }, { x: -46, f: 212, rx: 24, rf: 30 }, { x: -6, f: 234, rx: 70, rf: 22 }], sands: [{ x: -17, f: 194, rx: 5, rf: 8 }], pins: [[-3, 199], [7, 196], [0, 193]] },
  { look: CLIFF, name: '二つの裂け目', hard: .75, par: 5, land: [-125, 135, -40, 670], road: [[0, 60], [-12, 150], [-8, 235], [10, 330], [16, 410], [4, 460], [-8, 530]], w: 32, tee: 32, aim: [-9, 215], tilt: [.028, .032], high: 12,
    green: { x: -10, f: 572, rx: 16, rf: 13 }, lakes: [], coves: [{ x: 0, f: 288, rx: 240, rf: 16 }, { x: 0, f: 498, rx: 240, rf: 17 }, { x: 88, f: 392, rx: 40, rf: 60 }], sands: [{ x: 16, f: 226, rx: 6, rf: 11 }, { x: -14, f: 404, rx: 6, rf: 11 }, { x: 12, f: 568, rx: 5, rf: 8 }, { x: -33, f: 576, rx: 5, rf: 8 }], pins: [[-14, 576], [-4, 570], [-12, 566]] },
  // 湿原。短い芝が、水に切られた島になっている
  { look: MARSH, name: '飛び石', hard: .5, par: 4, land: [-125, 125, -40, 480], road: [[2, 175], [6, 215], [4, 262], [-6, 356]], w: 34, tee: 12, aim: [5, 222], tilt: [-.026, .03],
    green: { x: -10, f: 386, rx: 14, rf: 11 }, lakes: [{ x: 0, f: 118, rx: 260, rf: 40 }, { x: 0, f: 318, rx: 260, rf: 32 }, { x: -72, f: 218, rx: 42, rf: 62 }, { x: 82, f: 218, rx: 42, rf: 62 }, { x: 22, f: 388, rx: 14, rf: 26 }], sands: [{ x: -31, f: 382, rx: 5, rf: 8 }], pins: [[-14, 389], [-4, 385], [-12, 381]] },
  { look: MARSH, name: '浮き島', hard: .3, par: 3, land: [-120, 120, -40, 280], road: [[0, 158], [0, 164]], w: 14, tee: 12, aim: [0, 172], tilt: [.024, .028],
    green: { x: 0, f: 172, rx: 14, rf: 11.5 }, lakes: [{ x: 0, f: 145, rx: 92, rf: 84 }], sands: [], pins: [[-4, 174], [5, 172], [-1, 168]] },
  { look: MARSH, name: '水の階段', hard: .2, par: 5, land: [-130, 130, -40, 665], road: [[0, 165], [14, 235], [10, 288], [-10, 362], [-16, 436], [-4, 530]], w: 34, tee: 12, aim: [13, 228], tilt: [.026, .032],
    green: { x: 0, f: 566, rx: 16, rf: 13 }, lakes: [{ x: 0, f: 126, rx: 260, rf: 30 }, { x: 0, f: 326, rx: 260, rf: 24 }, { x: 0, f: 487, rx: 260, rf: 32 }, { x: -64, f: 232, rx: 36, rf: 52 }, { x: 66, f: 404, rx: 42, rf: 46 }], sands: [{ x: 42, f: 240, rx: 5, rf: 11 }, { x: 22, f: 562, rx: 5, rf: 8 }, { x: -23, f: 570, rx: 5, rf: 8 }], pins: [[-4, 570], [6, 564], [-2, 561]] },
  // 鬼岩の谷。せまい道と、岩の上のグリーン
  { look: ONI, name: '針の穴', hard: .55, par: 4, land: [-125, 115, -40, 575], road: [[0, 60], [6, 150], [2, 235], [-18, 330], [-32, 425]], w: 21, tee: 22, aim: [2, 240], tilt: [.028, .032], high: 7,
    green: { x: -38, f: 468, rx: 13, rf: 11 }, lakes: [], sands: [{ x: -16, f: 256, rx: 5, rf: 13 }, { x: 19, f: 240, rx: 5, rf: 13 }, { x: -19, f: 461, rx: 5, rf: 8 }, { x: -57, f: 470, rx: 5, rf: 8 }], pins: [[-42, 471], [-33, 467], [-40, 463]] },
  { look: ONI, name: '鬼の口', hard: .2, par: 3, land: [-110, 110, -40, 320], road: [[0, 178], [0, 186]], w: 12, tee: 24, aim: [0, 218], tilt: [-.03, .032], high: 8,
    green: { x: 0, f: 218, rx: 12.5, rf: 10 }, lakes: [], sands: [{ x: 0, f: 200, rx: 17, rf: 6 }, { x: -20, f: 218, rx: 6, rf: 9 }, { x: 20, f: 219, rx: 6, rf: 9 }, { x: 0, f: 235, rx: 13, rf: 4 }], pins: [[-4, 220], [5, 217], [-1, 214]] },
  { look: ONI, name: '竜の背', hard: .25, par: 5, land: [-140, 150, -40, 705], road: [[0, 58], [-26, 140], [-30, 226], [12, 318], [48, 395], [38, 475], [4, 555]], w: 23, tee: 18, aim: [-29, 218], tilt: [-.028, .034], high: 7,
    green: { x: -12, f: 602, rx: 13, rf: 11 }, lakes: [{ x: 28, f: 206, rx: 30, rf: 66 }, { x: -14, f: 404, rx: 38, rf: 58 }], sands: [{ x: -52, f: 238, rx: 5, rf: 12 }, { x: 70, f: 404, rx: 5, rf: 12 }, { x: 8, f: 595, rx: 5, rf: 8 }, { x: -32, f: 605, rx: 5, rf: 8 }], pins: [[-16, 605], [-7, 601], [-14, 597]] },
  // ここから12は、世界の難しいホールの形を参考にしたもの。sands の d は砂の深さ（ふつうは1.25）
  // リンクス。人の背より深い砂つぼと、くねる小川
  { look: LINKS, name: '裏道の砂つぼ', hard: .6, par: 4, land: [-110, 135, -40, 585], road: [[0, 60], [-8, 150], [2, 235], [26, 330], [36, 420]], w: 28, tee: 9, aim: [2, 240], tilt: [.024, .032], high: 2.5,
    green: { x: 40, f: 490, rx: 18, rf: 9 }, lakes: [], sands: [{ x: 33, f: 477, rx: 4.5, rf: 4, d: 2.5 }, { x: 24, f: 238, rx: 4, rf: 4, d: 2.1 }, { x: 28, f: 254, rx: 4, rf: 4, d: 2.1 }, { x: -20, f: 262, rx: 4, rf: 4, d: 2.1 }, { x: 64, f: 484, rx: 4, rf: 5, d: 2.1 }], pins: [[33, 491], [47, 490], [40, 487]] },
  { look: LINKS, name: 'ひとつまみ', hard: .1, apron: 2.4, par: 3, land: [-95, 95, -40, 215], road: [[0, 92], [0, 98]], w: 14, tee: 15, aim: [0, 126], tilt: [.022, .03], high: 5,
    green: { x: 0, f: 127, rx: 7, rf: 10.5 }, lakes: [], sands: [{ x: -12.5, f: 121, rx: 3.6, rf: 4.5, d: 2.3 }, { x: -12.5, f: 133, rx: 3.6, rf: 4.5, d: 2.3 }, { x: 12.5, f: 119, rx: 3.6, rf: 4, d: 2.3 }, { x: 13, f: 131, rx: 3.6, rf: 5, d: 2.3 }, { x: 1, f: 110, rx: 6, rf: 3.6, d: 2.3 }], pins: [[-2, 131], [3, 126], [-1, 121]] },
  { look: LINKS, name: '蛇の小川', hard: .65, apron: 1.7, par: 4, land: [-115, 115, -40, 585], road: [[0, 60], [4, 150], [0, 235], [-10, 330], [-6, 430]], w: 30, tee: 13, aim: [0, 245], tilt: [-.024, .03], bridge: [-6, 462, 0, 15],
    green: { x: -2, f: 488, rx: 16, rf: 12 }, lakes: [{ x: 0, f: 178, rx: 280, rf: 5, run: true }, { x: 0, f: 462, rx: 280, rf: 5, run: true }, { x: 38, f: 262, rx: 9, rf: 72 }], sands: [{ x: -24, f: 240, rx: 4, rf: 4, d: 2.1 }, { x: -26, f: 256, rx: 4, rf: 4, d: 2.1 }, { x: 20, f: 484, rx: 4, rf: 5, d: 2.1 }, { x: -25, f: 486, rx: 4, rf: 5, d: 2.1 }], pins: [[-7, 491], [4, 487], [-3, 482]] },
  // 名門の松林。つつじと、池と小川の3ホール
  { look: PINES, name: '池ぎわの下り', hard: .55, apron: 1.6, par: 4, land: [-120, 120, -40, 600], road: [[0, 60], [-6, 150], [-2, 240], [12, 340], [14, 440]], w: 34, tee: 26, aim: [-2, 245], tilt: [-.03, .03],
    green: { x: 6, f: 502, rx: 15, rf: 12 }, lakes: [{ x: -28, f: 494, rx: 20, rf: 28 }], sands: [{ x: 14, f: 520, rx: 9, rf: 4, d: 1.6 }], pins: [[0, 505], [11, 501], [3, 496]] },
  { look: PINES, name: '小川の向こう', hard: .3, apron: 1.5, par: 3, land: [-105, 105, -40, 250], road: [[0, 104], [0, 110]], w: 16, tee: 18, aim: [1, 157], tilt: [.022, .034], bridge: [-26, 136, 0, 22],
    green: { x: 1, f: 157, rx: 17, rf: 6.8 }, lakes: [{ x: 0, f: 136, rx: 280, rf: 8, run: true }], sands: [{ x: -9, f: 170, rx: 6, rf: 3.4, d: 1.6 }, { x: 11, f: 170, rx: 6, rf: 3.4, d: 1.6 }], pins: [[-8, 158], [10, 158], [1, 155]] },
  { look: PINES, name: 'つつじの曲がり角', hard: .6, apron: 1.6, par: 5, land: [-215, 105, -40, 625], road: [[0, 60], [6, 150], [-4, 235], [-46, 315], [-86, 400], [-104, 470]], w: 27, tee: 20, aim: [-2, 236], tilt: [-.026, .032], bridge: [-108, 513, 0, 15],
    green: { x: -114, f: 536, rx: 15, rf: 9.5 }, lakes: [{ x: -110, f: 513, rx: 280, rf: 5, run: true }, { x: -36, f: 224, rx: 10, rf: 64 }, { x: -108, f: 372, rx: 9, rf: 52 }], sands: [{ x: 17, f: 252, rx: 6, rf: 14 }, { x: -128, f: 548, rx: 8, rf: 4, d: 1.6 }, { x: -101, f: 548, rx: 8, rf: 4, d: 1.6 }], pins: [[-120, 538], [-108, 535], [-114, 531]] },
  // 砂の荒野。芝が、砂の海に浮かぶ島になっている
  { look: WASTE, name: '荒れ地越え', hard: .4, par: 4, land: [-125, 125, -40, 560], road: [[2, 192], [4, 235], [0, 290], [-6, 338]], w: 29, tee: 14, aim: [3, 246], tilt: [-.026, .032], high: 3,
    green: { x: -6, f: 466, rx: 12, rf: 10 }, lakes: [], sands: [{ x: 0, f: 105, rx: 105, rf: 56, d: 1 }, { x: -4, f: 390, rx: 105, rf: 26, d: 1 }, { x: -24, f: 464, rx: 5, rf: 10, d: 2 }, { x: 12, f: 467, rx: 5, rf: 10, d: 2 }, { x: -6, f: 449, rx: 9, rf: 3.6, d: 2 }], pins: [[-10, 469], [-2, 465], [-7, 461]] },
  { look: WASTE, name: 'ざんごう', hard: .1, par: 3, land: [-110, 110, -40, 330], road: [[0, 184], [0, 194]], w: 15, tee: 14, aim: [0, 232], tilt: [.026, .03], high: 5,
    green: { x: 0, f: 232, rx: 9, rf: 13 }, lakes: [], sands: [{ x: -17, f: 228, rx: 5.5, rf: 22, d: 2.2 }, { x: 17, f: 230, rx: 5.5, rf: 22, d: 2.2 }, { x: 0, f: 212, rx: 9, rf: 4, d: 2.2 }, { x: 0, f: 251, rx: 9, rf: 3.6, d: 2 }], pins: [[-2, 238], [3, 231], [-2, 225]] },
  { look: WASTE, name: 'はしご砂', hard: .1, par: 5, land: [-130, 130, -40, 695], road: [[0, 60], [-4, 150], [4, 240], [14, 330], [4, 402], [-8, 480], [-4, 550]], w: 21, tee: 12, aim: [4, 240], tilt: [.026, .032], high: 3,
    green: { x: 0, f: 606, rx: 10, rf: 9 }, lakes: [], sands: [...[212, 224, 236, 248, 260].map(f => ({ x: -22, f, rx: 13, rf: 3.6, d: 2.2 })), ...[218, 230, 242, 254].map(f => ({ x: 30, f, rx: 12, rf: 3.6, d: 2.2 })), { x: 0, f: 440, rx: 64, rf: 18, d: 2 }, { x: -18, f: 602, rx: 5, rf: 9, d: 2 }, { x: 18, f: 605, rx: 5, rf: 9, d: 2 }, { x: 0, f: 589, rx: 8, rf: 3.6, d: 2 }], pins: [[-4, 609], [4, 605], [-1, 601]] },
  // 水ぎわの決戦コース。最初から最後まで、横に水がある
  { look: CANAL, name: '岬のグリーン', hard: .65, apron: 1.5, par: 5, land: [-125, 135, -40, 625], road: [[0, 60], [-10, 150], [-8, 240], [2, 330], [2, 410], [10, 480]], w: 34, tee: 9, aim: [-8, 240], tilt: [.028, .03],
    green: { x: 36, f: 528, rx: 16, rf: 12 }, lakes: [{ x: 56, f: 500, rx: 44, rf: 66 }], sands: [{ x: -32, f: 246, rx: 6, rf: 12 }, { x: 13, f: 532, rx: 4.5, rf: 8, d: 1.8 }], pins: [[31, 531], [42, 528], [35, 523]] },
  { look: CANAL, name: '運河の角', hard: .65, apron: 1.45, par: 3, land: [-110, 115, -40, 315], road: [[-22, 178], [-16, 192]], w: 16, tee: 15, aim: [0, 218], tilt: [-.028, .028],
    green: { x: 2, f: 219, rx: 14, rf: 11 }, lakes: [{ x: 50, f: 160, rx: 42, rf: 100 }], sands: [{ x: -19, f: 222, rx: 5, rf: 9, d: 1.8 }, { x: -4, f: 236, rx: 9, rf: 4, d: 1.8 }], pins: [[-4, 221], [8, 219], [2, 214]] },
  { look: CANAL, name: '最後の水ぎわ', hard: .7, apron: 1.45, par: 4, land: [-135, 115, -40, 565], road: [[10, 60], [14, 150], [10, 240], [-4, 330], [-16, 410]], w: 30, tee: 14, aim: [10, 245], tilt: [-.028, .03],
    green: { x: -20, f: 470, rx: 15, rf: 12 }, lakes: [{ x: -52, f: 230, rx: 44, rf: 190 }, { x: -62, f: 450, rx: 32, rf: 80 }], sands: [{ x: 38, f: 250, rx: 5, rf: 14 }, { x: 4, f: 470, rx: 5, rf: 9, d: 1.8 }], pins: [[-26, 473], [-14, 470], [-21, 464]] },
];
// 50コースにしたときの69ホール（番号81〜）。もとの配列より短く書ける形。土地の広さ・ねらい・旗3つは、道とグリーンから決まる
// 道 [x, f]…、幅、グリーン [x, f, 横, 縦]、砂 [x, f, 横, 縦, 深さ]、水 [x, f, 横, 縦]、川 [x, f, 横, 縦]（土地の外まで流れる）
const brief = (look, name, hard, par, road, w, [x, f, rx, rf], { sand = [], lake = [], burn = [], cove, ...rest } = {}) => {
  const i = HOLES.length, xs = [...road.map(p => p[0]), x], s = i % 2 ? 1 : -1, at = road.reduce((a, p) => abs(p[1] - 240) < abs(a[1] - 240) ? p : a), pond = run => ([x, f, rx, rf]) => ({ x, f, rx, rf, ...(run ? { run } : {}) });
  HOLES.push({ look, name, hard, par, land: [min(...xs) - 112, max(...xs) + 112, -40, f + 95], road, w, tee: 12, aim: par === 3 ? [x, f] : at, tilt: [.026 * s, .031], green: { x, f, rx, rf }, pins: [[x - .3 * rx, f + .26 * rf], [x + .32 * rx, f - .02 * rf], [x - .06 * rx, f - .4 * rf]],
    lakes: [...lake.map(pond()), ...burn.map(pond(true))], ...(cove ? { coves: cove.map(pond()) } : {}), sands: sand.map(([x, f, rx, rf, d]) => ({ x, f, rx, rf, ...(d ? { d } : {}) })), ...rest });
};
const START = [0, 60];
// 河口
brief(ESTUARY, '潮の曲がり', .3, 4, [START, [16, 140], [26, 225], [8, 315], [-24, 380]], 30, [-46, 428, 15, 12], { apron: 1.6, lake: [[-52, 250, 54, 120]], sand: [[50, 236, 5, 13], [-26, 436, 5, 8, 1.6]] });
brief(ESTUARY, '渡し舟', 0, 3, [[0, 160], [2, 168]], 14, [3, 192, 14, 10], { apron: 1.6, tee: 15, lake: [[0, 116, 260, 36]], sand: [[-17, 194, 5, 8, 1.6], [22, 190, 5, 8, 1.6]] });
brief(ESTUARY, '三日月の入り江', 0, 5, [START, [-14, 150], [-20, 240], [-8, 330], [18, 400], [32, 470]], 32, [32, 548, 16, 12], { apron: 1.6, lake: [[36, 252, 34, 70]], burn: [[0, 514, 280, 8]], sand: [[-44, 246, 5, 13], [54, 546, 5, 8]] });
// 高地。打ち下ろしと、尾根
brief(ALPINE, '雲の上から', .2, 4, [START, [8, 150], [6, 240], [-10, 330], [-12, 410]], 27, [-14, 466, 14, 11], { tee: 38, sand: [[-18, 246, 5, 13, 1.7], [28, 264, 5, 13, 1.7], [6, 462, 5, 8, 1.7], [-34, 468, 5, 8, 1.7]] });
brief(ALPINE, '谷わたり', .45, 3, [[0, 172], [0, 180]], 14, [0, 208, 12, 10], { tee: 26, high: 7, burn: [[0, 120, 280, 14]], sand: [[0, 190, 13, 4, 2], [-19, 208, 5, 9, 1.7]] });
brief(ALPINE, '尾根づたい', .05, 5, [START, [20, 150], [28, 238], [4, 330], [-26, 420], [-18, 505]], 22, [-6, 582, 12, 10], { tee: 20, high: 6, sand: [[8, 246, 5, 13, 1.7], [48, 232, 5, 13, 1.7], [-46, 420, 5, 13, 1.7], [13, 578, 5, 8, 2], [-25, 584, 5, 8, 2]] });
// 火口湖
brief(CRATER, '火口のふち', .45, 4, [START, [-10, 150], [-10, 240], [6, 330], [22, 400]], 30, [36, 452, 15, 11], { apron: 1.6, lake: [[52, 230, 44, 160]], sand: [[-34, 250, 5, 14, 1.7], [36, 471, 9, 4, 1.8]] });
brief(CRATER, '黒砂の目玉', 0, 3, [[0, 128], [0, 134]], 12, [0, 164, 9, 9], { tee: 18, high: 3, sand: [[0, 149, 11, 4, 2], [-15, 164, 4.5, 9, 2], [15, 164, 4.5, 9, 2], [0, 179, 10, 3.6, 2]] });
brief(CRATER, '湯けむりの谷', 0, 5, [START, [12, 150], [16, 236], [-14, 320], [-36, 400], [-24, 490]], 30, [-6, 568, 15, 11], { apron: 1.6, lake: [[-34, 236, 28, 52], [16, 400, 34, 48]], burn: [[0, 538, 280, 6]], sand: [[42, 246, 5, 13], [-28, 566, 5, 8, 1.8]] });
// 白樺の林
brief(BIRCH, '白い門', .25, 4, [START, [0, 150], [4, 240], [18, 320], [40, 385]], 23, [52, 432, 14, 11], { sand: [[-16, 252, 5, 14], [24, 244, 5, 14], [31, 428, 5, 9, 1.7], [73, 434, 5, 9, 1.7]] });
brief(BIRCH, '片流れ', .05, 3, [[-10, 158], [-6, 168]], 15, [4, 196, 17, 8], { apron: 1.8, tilt: [-.045, -.028], sand: [[4, 183, 12, 3.6, 2.2], [-20, 192, 5, 7, 1.8]] });
brief(BIRCH, '木もれ日の長道', .1, 5, [START, [-10, 150], [-22, 240], [-12, 330], [12, 420], [16, 510]], 24, [8, 600, 13, 11], { lake: [[24, 236, 26, 48]], sand: [[-44, 250, 5, 14], [-14, 418, 5, 13], [28, 596, 5, 9, 1.8], [-12, 602, 5, 9, 1.8]] });
// オリーブの丘
brief(OLIVE, '石段の丘', .25, 4, [START, [10, 150], [16, 240], [2, 320], [-14, 385]], 28, [-20, 436, 14, 11], { high: 8, sand: [[-8, 248, 5, 13], [40, 238, 5, 13], [-20, 418, 13, 4, 2.2], [1, 436, 5, 8, 1.8]] });
brief(OLIVE, '海へ落ちる', .8, 3, [[0, 136], [0, 142]], 13, [2, 172, 13, 9], { apron: 1.5, tee: 24, cove: [[-6, 208, 90, 22], [50, 170, 26, 60]], sand: [[-17, 170, 5, 8, 1.8], [2, 157, 9, 3.6, 1.8]] });
brief(OLIVE, '白壁の村まで', 0, 5, [START, [-6, 150], [-2, 240], [28, 330], [58, 410], [64, 480]], 29, [58, 552, 15, 11], { cove: [[-70, 330, 44, 110]], sand: [[-28, 250, 5, 13], [26, 236, 5, 13], [36, 410, 5, 13], [58, 534, 13, 4, 2], [79, 552, 5, 8, 1.8]] });
// やしの入り江
brief(LAGOON, '白浜ぞい', .6, 4, [START, [-12, 150], [-14, 240], [0, 330], [16, 395]], 31, [28, 444, 14, 11], { apron: 1.5, cove: [[62, 250, 52, 130], [66, 446, 26, 40]], sand: [[-38, 246, 5, 14], [8, 446, 5, 9]] });
brief(LAGOON, 'さんごの輪', .85, 3, [[0, 134], [0, 140]], 12, [0, 158, 12, 10], { apron: 1.45, tee: 16, lake: [[0, 128, 78, 66]], sand: [[-16, 162, 4, 7]] });
brief(LAGOON, '二つの浜', 0, 5, [START, [12, 150], [18, 238], [6, 320], [-20, 396], [-26, 470]], 32, [-22, 540, 15, 11], { apron: 1.5, cove: [[-58, 240, 50, 90], [44, 428, 42, 80], [0, 508, 260, 10]], sand: [[42, 240, 5, 13], [-43, 540, 5, 8]] });
// 石切り場。深い穴の向こうへ打つ
brief(QUARRY, '石切り場ごえ', .8, 4, [START, [-8, 150], [-6, 240], [2, 318], [4, 336]], 27, [8, 450, 14, 11], { apron: 1.7, high: 4, lake: [[4, 392, 70, 34]], sand: [[-30, 250, 5, 13, 1.8], [18, 238, 5, 13, 1.8], [-12, 450, 5, 8, 1.8]] });
brief(QUARRY, '切り立つ壁', .15, 3, [[0, 176], [0, 184]], 13, [0, 212, 14, 8], { high: 8, tee: 18, sand: [[-9, 197, 8, 4, 2.4], [10, 197, 8, 4, 2.4], [21, 212, 4.5, 8, 2]] });
brief(QUARRY, '運び出しの坂', 0, 5, [START, [14, 150], [22, 240], [18, 330], [-6, 410], [-18, 490]], 26, [-16, 574, 13, 11], { high: 6, lake: [[-24, 268, 28, 60]], sand: [[44, 246, 5, 14, 1.8], [18, 420, 6, 13, 2], [-16, 556, 12, 4, 2.4], [5, 574, 5, 8, 2]] });
// ぶどう畑
brief(VINE, '畑の近道', 0, 4, [START, [14, 130], [26, 200], [20, 250], [4, 290]], 25, [-10, 322, 10, 8.5], { high: 3, sand: [[-8, 268, 6, 12, 2], [4, 306, 6, 4, 2.2], [-25, 320, 4.5, 8, 2.2], [5, 330, 4.5, 7, 2.2], [48, 214, 5, 13]] });
brief(VINE, '長い棚', .1, 3, [[0, 172], [0, 184]], 16, [0, 218, 9, 19], { sand: [[-17, 212, 5, 15, 1.9], [17, 222, 5, 15, 1.9]] });
brief(VINE, '一番しぼり', 0, 5, [START, [-14, 150], [-26, 240], [-18, 330], [10, 410], [30, 490]], 27, [36, 566, 13, 11], { burn: [[0, 380, 280, 7]], sand: [[-48, 246, 5, 13], [-4, 232, 5, 13], [15, 562, 5, 9, 1.9], [57, 568, 5, 9, 1.9], [36, 548, 9, 3.6, 1.9]] });
// 岬。風の強い、海の上の芝
brief(CAPE, '岬まわり', .45, 4, [START, [22, 140], [34, 215], [22, 300], [-10, 370]], 30, [-34, 424, 15, 11], { apron: 1.5, tee: 26, high: 8, cove: [[-58, 240, 66, 130], [-74, 426, 24, 46]], sand: [[57, 228, 5, 12], [-34, 443, 10, 4, 1.8]] });
brief(CAPE, '風のとどまる所', 0, 3, [[0, 120], [0, 126]], 14, [0, 148, 10, 8], { apron: 1.5, tee: 28, high: 8, cove: [[0, 82, 180, 46], [44, 158, 26, 40]], sand: [[-14, 150, 4, 7, 2], [0, 161, 8, 3.4, 2]] });
brief(CAPE, '灯台へつづく道', 0, 5, [START, [-10, 150], [-14, 240], [4, 330], [26, 410], [28, 486]], 29, [22, 566, 14, 11], { apron: 1.5, tee: 24, high: 8, cove: [[56, 236, 42, 80], [-34, 440, 36, 80], [0, 526, 240, 13]], sand: [[-38, 250, 5, 13], [42, 566, 4.5, 8]] });
// 堀の城
brief(MOAT, '城門', .4, 4, [START, [-6, 150], [-12, 240], [-8, 320], [2, 380]], 27, [4, 446, 15, 11], { apron: 1.5, burn: [[0, 414, 280, 9]], castle: [66, 470], sand: [[-34, 250, 5, 13], [12, 244, 5, 13], [-17, 448, 5, 8, 1.8], [4, 464, 9, 3.6, 1.8]] });
brief(MOAT, 'うち堀', .75, 3, [[-20, 146], [-14, 156]], 14, [0, 184, 14, 10], { apron: 1.45, lake: [[24, 146, 40, 70], [30, 196, 16, 30]], castle: [-62, 214], sand: [[-19, 186, 5, 8, 1.8]] });
brief(MOAT, 'そと堀', .1, 5, [START, [10, 150], [14, 240], [2, 330], [-10, 410], [2, 490]], 28, [18, 560, 14, 11], { apron: 1.5, burn: [[0, 352, 280, 9]], lake: [[-32, 220, 30, 70], [48, 548, 30, 62]], castle: [-64, 566], sand: [[38, 248, 5, 13], [-3, 562, 5, 8, 1.8]] });
// 赤松の林。人の背ほどの、あごの高い砂
brief(REDPINE, '林間の関', .65, 4, [START, [8, 150], [6, 240], [-6, 330], [-8, 420]], 25, [-6, 482, 14, 11], { high: 3, sand: [[-14, 238, 5, 9, 2.3], [26, 254, 5, 9, 2.3], [-20, 262, 5, 9, 2.3], [-10, 466, 9, 4, 2.4], [14, 480, 5, 9, 2.4]] });
brief(REDPINE, '池ごしの松', .05, 3, [[0, 150], [0, 158]], 13, [0, 186, 14, 9], { apron: 1.6, lake: [[-4, 130, 60, 34]], sand: [[-19, 184, 5, 8, 2.3], [19, 188, 5, 8, 2.3], [2, 200, 9, 3.6, 2.2]] });
brief(REDPINE, 'あごの深い谷', 0, 5, [START, [-12, 150], [-24, 240], [-14, 330], [8, 420], [12, 510]], 25, [6, 592, 13, 10], { high: 3, sand: [[-6, 246, 5, 10, 2.3], [-46, 254, 5, 10, 2.3], [-2, 372, 40, 8, 2.3], [6, 576, 11, 4, 2.4], [-13, 592, 5, 8, 2.3], [25, 594, 5, 8, 2.3]] });
// 渓流
brief(STREAM, '三度わたる', .25, 4, [START, [0, 150], [-4, 240], [6, 330], [10, 380]], 30, [12, 440, 15, 11], { apron: 1.6, burn: [[0, 174, 280, 6], [0, 410, 280, 7]], lake: [[34, 262, 12, 58]], sand: [[-28, 250, 5, 13], [-9, 442, 5, 8, 1.8]], bridge: [-14, 410, 0, 20] });
brief(STREAM, '滝の前', .65, 3, [[0, 122], [0, 128]], 13, [-2, 154, 13, 9], { apron: 1.6, lake: [[22, 132, 40, 32]], fall: [34, 193, 36, 13], sand: [[-20, 156, 5, 8, 1.8]] });
brief(STREAM, '沢の曲がり', 0, 5, [START, [-8, 150], [-2, 236], [34, 310], [66, 390], [72, 460]], 29, [70, 532, 14, 11], { apron: 1.6, burn: [[60, 500, 280, 6]], lake: [[34, 226, 14, 60], [36, 402, 12, 50]], sand: [[-24, 248, 5, 13], [92, 530, 5, 8, 1.8]] });
// ヒースの荒れ野
brief(HEATH, '紫の帯', .25, 4, [[0, 172], [-4, 240], [-10, 320], [-6, 400]], 29, [0, 458, 14, 12], { burn: [[0, 372, 280, 4]], sand: [[-30, 246, 6, 11, 1.9], [20, 232, 6, 11, 1.9], [-20, 456, 5, 9, 2], [20, 462, 5, 9, 2]] });
brief(HEATH, '皿のふち', 0, 3, [[0, 148], [0, 156]], 14, [0, 184, 11, 11], { apron: 2.4, high: 5, sand: [[-17, 176, 5, 7, 2.2], [17, 180, 5, 7, 2.2], [-15, 195, 5, 6, 2.2]] });
brief(HEATH, '風見の丘', 0, 5, [START, [14, 150], [10, 240], [-16, 330], [-30, 420], [-14, 510]], 26, [4, 588, 13, 11], { sand: [[-14, 236, 6, 9, 2], [34, 250, 6, 9, 2], [-22, 256, 6, 9, 2], [-4, 414, 6, 11, 2], [-52, 424, 6, 11, 2], [4, 571, 12, 4, 2.2], [-15, 588, 4.5, 8, 2]] });
// 黒い森
brief(BLACKWOOD, '森のろうか', .55, 4, [START, [4, 150], [0, 240], [-10, 330], [-8, 420]], 20, [-4, 486, 13, 11], { sand: [[-23, 484, 5, 9, 1.8], [16, 488, 5, 9, 1.8]] });
brief(BLACKWOOD, '木こりの窓', .15, 3, [[0, 168], [0, 178]], 12, [0, 206, 12, 9], { tee: 20, burn: [[0, 184, 280, 4]], apron: 1.6, sand: [[-17, 207, 4.5, 8, 1.9], [17, 206, 4.5, 8, 1.9]] });
brief(BLACKWOOD, '直角の曲がり', 0, 5, [START, [2, 150], [6, 236], [44, 292], [102, 330], [150, 384], [170, 440]], 26, [180, 500, 14, 11], { lake: [[104, 386, 24, 24]], sand: [[-14, 256, 6, 12, 1.8], [160, 494, 5, 9, 1.9], [200, 502, 5, 9, 1.9]] });
// サバンナ
brief(SAVANNA, '水飲み場', .75, 4, [START, [-10, 150], [-16, 240], [-6, 330], [8, 390]], 31, [16, 446, 14, 11], { apron: 1.6, lake: [[24, 408, 34, 24]], sand: [[-40, 246, 6, 13], [10, 236, 6, 13], [-5, 448, 5, 9, 1.8]] });
brief(SAVANNA, 'けもの道', 0, 3, [[0, 178], [0, 190]], 15, [0, 226, 14, 12], { sand: [[0, 206, 16, 5, 2], [-20, 226, 5, 10, 1.8], [20, 228, 5, 10, 1.8]] });
brief(SAVANNA, '地平線', .2, 5, [START, [10, 150], [20, 240], [14, 340], [-6, 440], [-8, 540]], 29, [-2, 640, 14, 11], { sand: [[-4, 246, 6, 13], [44, 250, 6, 13], [6, 388, 44, 9, 1.8], [-22, 638, 5, 9, 1.9], [18, 642, 5, 9, 1.9]] });
// 干潟
brief(TIDAL, '干潟ごえ', .2, 4, [[6, 176], [14, 235], [6, 300], [-4, 344]], 31, [-16, 438, 14, 11], { apron: 1.6, lake: [[0, 116, 260, 38], [-14, 390, 260, 22]], sand: [[38, 240, 5, 12], [6, 440, 5, 8, 1.7]] });
brief(TIDAL, '杭のならぶ岸', .8, 3, [[-18, 148], [-12, 156]], 14, [0, 184, 17, 8], { apron: 1.45, lake: [[8, 146, 44, 34]], sand: [[-6, 197, 10, 3.6, 1.8], [-22, 184, 4, 7, 1.7]] });
brief(TIDAL, '潮どき', 0, 5, [START, [-10, 150], [-12, 240], [6, 320], [30, 400], [24, 480]], 30, [4, 548, 14, 11], { apron: 1.5, lake: [[-56, 250, 30, 80], [-32, 508, 34, 74], [68, 384, 22, 60]], sand: [[14, 246, 5, 13], [25, 548, 5, 8, 1.7]] });
// 銀杏
brief(GINKGO, '黄金の並木', .35, 4, [START, [-4, 150], [-2, 240], [10, 330], [10, 410]], 22, [6, 474, 14, 11], { high: 3, sand: [[-18, 256, 5, 12, 1.7], [-15, 472, 5, 9, 1.8], [27, 474, 5, 9, 1.8]] });
brief(GINKGO, '落ち葉の池', 1.05, 3, [[14, 144], [12, 152]], 14, [0, 178, 13, 10], { apron: 1.5, lake: [[-26, 158, 32, 50]], sand: [[18, 180, 5, 9, 1.8]] });
brief(GINKGO, '木々のひじ', .05, 5, [START, [-4, 150], [2, 236], [-26, 316], [-64, 390], [-80, 470]], 26, [-84, 548, 14, 11], { sand: [[24, 250, 6, 13, 1.8], [-16, 262, 6, 9, 1.8], [-40, 398, 6, 13, 1.8], [-84, 531, 12, 4, 2], [-104, 550, 5, 8, 1.8]] });
// 雪どけ
brief(THAW, '雪どけ水', .25, 4, [START, [10, 150], [18, 240], [10, 330], [-6, 390]], 30, [-16, 446, 14, 11], { apron: 1.6, lake: [[-24, 240, 20, 70]], burn: [[0, 418, 280, 6]], sand: [[43, 246, 5, 13], [5, 448, 5, 8, 1.7]] });
brief(THAW, '雪の小鉢', 0, 3, [[0, 100], [0, 106]], 12, [0, 138, 8, 9], { tee: 26, high: 3, sand: [[0, 123, 9, 3.8, 2.2], [-13.5, 138, 4, 8, 2.2], [13.5, 139, 4, 8, 2.2]] });
brief(THAW, '峰を仰ぐ', 0, 5, [START, [-12, 150], [-16, 240], [4, 330], [26, 420], [20, 510]], 26, [8, 596, 13, 11], { high: 7, sand: [[-40, 246, 5, 13], [10, 236, 5, 13], [50, 414, 5, 13], [8, 578, 13, 4, 2.2], [-12, 596, 5, 8, 2]] });
// 島めぐり。海を越えて、島から島へ
brief(ISLES, '一の島', .1, 4, [[0, 168], [6, 235], [2, 290], [-2, 322]], 32, [-4, 430, 15, 11], { apron: 1.6, tee: 18, cove: [[0, 114, 200, 36], [0, 376, 200, 32], [-66, 236, 38, 70]], sand: [[32, 240, 5, 12], [-25, 432, 5, 8, 1.7]] });
brief(ISLES, '二の島', .1, 3, [[0, 178], [2, 184]], 14, [4, 205, 14, 10], { apron: 1.5, tee: 20, cove: [[0, 122, 190, 44], [44, 210, 24, 34], [-42, 214, 24, 34]], sand: [[4, 220, 9, 3.6, 1.8]] });
brief(ISLES, '三の島', 0, 5, [[2, 160], [-6, 235], [-2, 300], [10, 400], [12, 470]], 33, [6, 556, 15, 11], { apron: 1.6, tee: 18, cove: [[0, 108, 200, 32], [0, 350, 200, 24], [0, 512, 200, 16]], sand: [[-32, 240, 5, 12], [36, 432, 5, 12], [27, 556, 5, 8, 1.7]] });
// 大草原。木が無く、風と、草むらの中の砂
brief(PRAIRIE, '風よけなし', .5, 4, [START, [-10, 150], [-8, 240], [12, 340], [18, 430]], 27, [18, 498, 14, 11], { sand: [[-32, 240, 7, 8, 2], [15, 252, 7, 8, 2], [-26, 262, 6, 6, 2], [-2, 496, 5, 9, 2], [38, 500, 5, 9, 2]] });
brief(PRAIRIE, '丘のうえの皿', .05, 3, [[0, 124], [0, 130]], 13, [0, 162, 10, 9], { apron: 2.4, high: 6, sand: [[-15, 156, 5, 7, 2.3], [15, 158, 5, 7, 2.3], [2, 146, 8, 4, 2.3], [-12, 172, 5, 5, 2.3]] });
brief(PRAIRIE, '草の海', .05, 5, [START, [14, 150], [22, 240], [0, 350], [-22, 450], [-10, 540]], 27, [6, 632, 13, 11], { sand: [[-2, 250, 7, 9, 2], [46, 240, 7, 9, 2], [22, 356, 8, 9, 2], [-48, 448, 7, 10, 2], [6, 614, 12, 4, 2.2], [-14, 632, 5, 8, 2]] });
// 鏡池
brief(MIRROR, '塔をうつす', .95, 4, [START, [8, 150], [14, 240], [6, 330], [-6, 390]], 28, [-20, 440, 14, 11], { apron: 1.5, lake: [[-34, 330, 34, 92]], tower: [38, 478], sand: [[38, 248, 5, 13], [1, 442, 5, 8, 1.8]] });
brief(MIRROR, '水かがみ', .75, 3, [[0, 158], [0, 164]], 14, [0, 188, 16, 8.5], { apron: 1.45, lake: [[0, 142, 74, 42]], tower: [-44, 226], sand: [[-10, 201, 7, 3.6, 1.8], [11, 201, 7, 3.6, 1.8]] });
brief(MIRROR, '石橋わたり', .65, 5, [START, [-12, 150], [-20, 240], [-10, 330], [12, 410], [18, 480]], 28, [16, 556, 14, 11], { apron: 1.5, lake: [[20, 240, 28, 66], [18, 516, 56, 24]], tower: [-46, 566], sand: [[-44, 250, 5, 13], [-5, 558, 5, 8, 1.8]] });
// 白い砂丘
brief(WHITE, '砂丘の谷間', .35, 4, [START, [10, 150], [6, 240], [-16, 330], [-22, 400]], 25, [-18, 464, 14, 11], { sand: [[-18, 240, 8, 16, 1.6], [32, 250, 8, 16, 1.6], [-40, 460, 6, 12, 1.8], [4, 466, 6, 12, 1.8]] });
brief(WHITE, '白い器', 0, 3, [[0, 160], [0, 170]], 14, [0, 198, 13, 11], { sand: [[0, 128, 50, 26, 1.2], [-20, 198, 6, 13, 1.8], [20, 200, 6, 13, 1.8]] });
brief(WHITE, '砂の川', .2, 5, [START, [-8, 150], [-18, 240], [4, 330], [28, 420], [18, 500]], 27, [2, 580, 13, 11], { cove: [[60, 270, 36, 80]], sand: [[8, 246, 7, 15, 1.7], [-44, 250, 7, 15, 1.7], [14, 372, 50, 11, 1.7], [22, 578, 5, 10, 1.9], [-18, 580, 5, 10, 1.9]] });
// 王者のコース。長さ・池・砂・せまさが、全部ある
brief(CROWN, '王者の門', .7, 4, [START, [-4, 150], [0, 240], [14, 340], [18, 430]], 24, [14, 506, 13, 10], { apron: 1.6, high: 2, lake: [[-29, 262, 16, 54]], sand: [[23, 250, 5, 14, 2], [-6, 504, 5, 9, 2.2], [14, 522, 10, 3.8, 2]] });
brief(CROWN, '王者の水', .8, 3, [[-8, 172], [-6, 182]], 13, [0, 220, 14, 11], { apron: 1.7, lake: [[8, 180, 54, 24]], sand: [[-19, 226, 5, 9, 2.2], [3, 239, 10, 3.8, 2.2]] });
brief(CROWN, '王者の道', .6, 5, [START, [10, 150], [18, 240], [-4, 330], [-30, 420], [-24, 510]], 25, [-10, 602, 13, 10], { apron: 1.5, lake: [[-14, 236, 18, 60], [2, 440, 18, 62], [-8, 574, 60, 13]], sand: [[42, 248, 5, 14, 2], [-54, 424, 5, 14, 2], [-10, 617, 10, 3.6, 2.2]] });
// 図より長くするホール（番号: 倍率）。グリーンの45ヤード手前から先は形を変えずに前へずらし、その手前だけを伸ばす
const LONG = { 0: 1.42, 1: 1.5, 2: 1.45, 3: 1.18, 5: 1.23, 6: 1.13, 8: 1.19, 9: 1.5, 10: 1.7, 11: 1.62, 12: 1.5, 13: 1.33, 14: 1.48, 15: 1.2, 17: 1.23, 18: 1.08, 20: 1.16, 21: 1.08, 23: 1.15, 24: 1.17, 26: 1.19,
  29: 1.15, 32: 1.16, 38: 1.13, 41: 1.15, 44: 1.16, 47: 1.16, 50: 1.15, 53: 1.16, 56: 1.14, 59: 1.13 }; // パー5は560〜590ヤード。500ヤードだと2打で乗り、上手い人は4割イーグルになった
const stretch = (h, k) => {
  const g = h.green.f, far = f => f > g - 45 ? f + g * (k - 1) : f > 0 ? f * (g * k - 45) / (g - 45) : f, s = (g * k - 45) / (g - 45), move = o => ({ ...o, f: far(o.f), rf: o.rf > 15 && !o.run && o.f <= g - 45 ? o.rf * s : o.rf });
  const at = p => p && p.map((v, j) => j === 1 ? far(v) : v);
  return { ...h, k: (h.k ?? 1) * k, land: [...h.land.slice(0, 3), h.land[3] + g * (k - 1)], road: h.road.map(at), aim: at(h.aim), pins: h.pins.map(at), green: { ...h.green, f: far(g) }, lakes: h.lakes.map(move), coves: h.coves?.map(move), sands: h.sands.map(move), light: at(h.light), bridge: at(h.bridge), barn: at(h.barn), fall: at(h.fall), ice: at(h.ice), tower: at(h.tower), castle: at(h.castle) };
};
for (const [i, k] of Object.entries(LONG)) HOLES[i] = stretch(HOLES[i], k);
// パー3とパー4は、さらに1割ほど長く（パー3は約180ヤード、パー4は約420ヤード。短いと、グリーンを狙う1打が150ヤードで済み、半分がバーディになった）。父との最初の3ホールだけは、そのまま
HOLES.forEach((h, i) => { if (h.par < 5 && i > 2 && !h.name) HOLES[i] = stretch(h, h.par > 3 ? 1.13 : 1.1); });
// 女子の大会は、前のティーから。同じホールを、手前だけ縮める（k は長さの割合）
let tees = 1; const FULL = [...HOLES], setTees = (k = 1) => { if (k === tees) return; tees = k; HUMPS.length = 0; FULL.forEach((h, i) => HOLES[i] = k === 1 ? h : stretch(h, k)); };
let HOLE, WAVE, HILLS, APRON, LAND, ROAD, ROAD_W, GREEN, LAKES, SANDS, PINS, PAR, road, TREES;

const wob = (o, a) => 1 + .08 * sin(3 * a + o.x) + .05 * sin(5 * a + o.f);
const rad = (o, x, f) => { const u = (x - o.x) / o.rx, v = (f - o.f) / o.rf; return hypot(u, v) / wob(o, atan2(v, u)); }; // 1がふち
const by = (o, x, f, k) => abs(x - o.x) < o.rx * k * 1.13 && abs(f - o.f) < o.rf * k * 1.13; // rad が k より小さい見込みがあるか。遠い所で重い計算をしないため（wob は1.13まで）
const smoothRoad = () => { // 折れ線をなめらかに
  const q = [], g = i => ROAD[clamp(i, 0, ROAD.length - 1)];
  for (let i = 0; i < ROAD.length - 1; i++) for (let k = 0; k < 12; k++) {
    const t = k / 12, [a, b, c, d] = [g(i - 1), g(i), g(i + 1), g(i + 2)];
    q.push([0, 1].map(j => .5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t)));
  }
  return q.concat([ROAD[ROAD.length - 1]]);
};
const roadD = (x, f) => { let m = 1e9; for (const p of road) m = min(m, (p[0] - x) ** 2 + (p[1] - f) ** 2); return sqrt(m); };
let roadXs, treeAt; // 道の真ん中（1ヤードごと）と、木の升目（8ヤードごと）
const roadX = f => { const i = clamp(f - LAND.f0, 0, roadXs.length - 1.01), k = floor(i); return lerp(roadXs[k], roadXs[k + 1], i - k); };

// グリーンの起伏。0 二段、1 尾根、2 谷、3 こぶとくぼみ、4 三段。u は起伏の向き、v はその横（グリーンの真ん中から、ヤード）
// 転がりの抵抗から、傾きが0.22を超えると球が止まれない（雪と夕方は0.18）。段の坂は、もとの傾きと合わせて0.17まで
const KINDS = 5, hump = (u, s) => Math.exp(-u * u / s / s), step = (u, w) => smooth(-w / 2, w / 2, u) - .5;
const swell = ({ kind, a, o }, dx, df) => { const u = dx * sin(a) + df * cos(a) - o, v = dx * cos(a) - df * sin(a); return [() => .85 * step(u, 8.5), () => .85 * hump(u, 5.4), () => -.85 * hump(u, 5.4), () => .8 * hump(hypot(u - 8, v), 5) - .7 * hump(hypot(u + 8, v), 5), () => .62 * (step(u + 5.5, 6.4) + step(u - 5.5, 6.4))][kind](); };
const GRADE = .45, lay = (h, w, dx, df) => GRADE * (h.tilt[0] * dx + h.tilt[1] * df) + .04 * sin(dx * .33 + 1) * cos(df * .3) + swell(w, dx, df);
// 向きと位置は、3つの旗のまわりがなだらかで、旗どうしに高さの差が付くものを選ぶ（ホールごとに、いつも同じ）。種類はホールの順に回し、旗のまわりが0.085より急になるなら次の種類にする
const WAVES = [];
const waveOf = i => WAVES[i] ??= (() => {
  const h = HOLES[i]; let best = null, low = 1e9, steep = 1;
  for (let k = 0; k < KINDS && steep > .085; k++) for (let n = 0; n < 24; n++) for (let o = -4; o <= 4; o++) {
    const w = { kind: (i + k * 3) % KINDS, a: n / 24 * 2 * PI, o }, at = h.pins.map(p => { const x = p[0] - h.green.x, f = p[1] - h.green.f, y = (dx, df) => lay(h, w, x + dx, f + df); let m = 0; for (const [dx, df] of [[0, 0], [1.2, 0], [-1.2, 0], [0, 1.2], [0, -1.2]]) m = max(m, hypot(y(dx + .2, df) - y(dx - .2, df), y(dx, df + .2) - y(dx, df - .2)) / .4); return [m, y(0, 0)]; });
    const ys = at.map(v => v[1]), worst = max(...at.map(v => v[0])), cost = max(.065, worst) * 12 - min(.6, max(...ys) - min(...ys)) * .5; if (cost < low) { low = cost; best = w; steep = worst; }
  }
  return best;
})();
// 道の丘。高さ・間隔・ずれ・ななめ具合が、ホールごとに違う（いつも同じ）。池の水より低くならないよう、上へだけ盛る
// 丘の並び（ずれ）は、2打目を打つ所から旗がいちばん見えるものを選ぶ。旗の手前の丘は低くする
const HUMPS = [], hillOf = i => HUMPS[i] ??= (() => {
  const make = at => [2.6 + i * .37 % 1 * 1.8, 2 * PI / (95 + i * .61 % 1 * 55), at, (i * .83 % 1 - .5) * .07]; if (PAR < 4) return make(i * 2.4); let best = null, low = 1e9;
  for (let n = 0; n < 12; n++) {
    HILLS = make(i * 2.4 + n / 12 * 2 * PI); let cost = n * .01;
    for (const p of road) { const d = hypot(GREEN.x - p[0], GREEN.f - p[1]); if (d < 60 || d > 230) continue; const y0 = height(...p) + 2.3, y1 = 5 + (HOLE.high ?? 0); for (let k = 6; k < d - 14; k += 6) if (height(lerp(p[0], GREEN.x, k / d), lerp(p[1], GREEN.f, k / d)) > lerp(y0, y1, k / d)) { cost++; break; } }
    if (cost < low) { low = cost; best = HILLS; }
  }
  return best;
})();
function height(x, f) {
  const [up, k, at, skew] = HILLS; let h = 1.6 + .9 * sin(x * .031 + 1) * cos(f * .027) + .55 * sin(x * .07 + f * .045) + up * (.5 + .5 * sin(f * k + at + x * skew)) * LAKES.reduce((m, l) => by(l, x, f, 2) ? m * smooth(1, 2, rad(l, x, f)) : m, smooth(10, 150, hypot(x - GREEN.x, f - GREEN.f)));
  h += (HOLE.look.lift ?? 0) + HOLE.look.rise * smooth(38, 92, abs(x - roadX(f)));
  if (HOLE.look.dune) h += HOLE.look.dune * sin(x * .11 + f * .05) * cos(f * .083 - x * .03) * smooth(10, 34, abs(x - roadX(f)));
  h += (HOLE.tee - h) * (1 - smooth(...HOLE.look.lift ? [5, 24] : [9, 74], hypot(x * 1.1, f)));
  for (const l of LAKES) if (!l.run && by(l, x, f, 1.16)) h = lerp(h, -5, 1 - smooth(.86, 1.16, rad(l, x, f)));
  const g = by(GREEN, x, f, APRON) ? rad(GREEN, x, f) : APRON;
  if (g < APRON) { const dx = x - GREEN.x, df = f - GREEN.f; h = lerp(h, 3.3 + (HOLE.high ?? 0) + lay(HOLE, WAVE, dx, df), 1 - smooth(1.08, APRON, g)); }
  for (const s of SANDS) if (by(s, x, f, 1)) { const r = rad(s, x, f); if (r < 1) h -= (s.d ?? 1.25) * (1 - r ** 4); }
  const e = min(x - LAND.x0, LAND.x1 - x, f - LAND.f0, LAND.f1 - f); // 海のコースは、ふちが海へ落ちる。ほかは丘で囲む
  if (e <= 34) h = lerp(HOLE.look.edge, h, smooth(0, 34, e + 3 * sin(x * .09) + 3 * sin(f * .08)));
  for (const l of LAKES) if (l.run && by(l, x, f, 1.75)) h = lerp(h, -5, 1 - smooth(.6, 1.75, rad(l, x, f))); // 川は、土地のふちの外まで流れる
  return h;
}
const slope = (x, f) => [(height(x + .2, f) - height(x - .2, f)) / .4, (height(x, f + .2) - height(x, f - .2)) / .4];
const surf = (x, f) => height(x, f) < SEA ? 'water' : SANDS.some(s => rad(s, x, f) < 1) ? 'sand' : rad(GREEN, x, f) < 1 ? 'green'
  : roadD(x, f) < ROAD_W / 2 || rad(GREEN, x, f) < 1.22 || (abs(x) < 5 && abs(f) < 5) ? 'fair' : 'rough';

// OB。フェアウェイ・ティーからの線・グリーン・近道のねらい所・砂のどれからも、25ヤードより外（最初の町と、海で囲まれたコースには無い）。止まった所で決まる
const OB_FAR = 25, hasOB = () => obOn; let obOn = false;
const obD = (x, f) => min(roadD(x, f) - ROAD_W / 2, nearTee(x, f) - 18, hypot(x - GREEN.x, f - GREEN.f) - max(GREEN.rx, GREEN.rf) - 7, hypot(x - HOLE.aim[0], f - HOLE.aim[1]) - 20, ...SANDS.map(s => hypot(x - s.x, f - s.f) - max(s.rx, s.rf) + 18)) - OB_FAR;
const isOB = (x, f) => hasOB() && obD(x, f) > 0;
// OB の境目の線。[x, f, x, f] の短い線の並び。水の上には引かない
function obLine(step = 4) {
  const out = []; if (!hasOB()) return out; const n = floor((LAND.x1 - LAND.x0) / step), m = floor((LAND.f1 - LAND.f0) / step), g = Array.from({ length: n + 1 }, (_, i) => Array.from({ length: m + 1 }, (_, j) => obD(LAND.x0 + i * step, LAND.f0 + j * step)));
  for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) {
    const c = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]], p = []; for (let k = 0; k < 4; k++) { const [a, b] = c[k], [q, r] = c[(k + 1) % 4], u = g[a][b], v = g[q][r]; if (u > 0 !== v > 0) { const t = u / (u - v); p.push(LAND.x0 + lerp(a, q, t) * step, LAND.f0 + lerp(b, r, t) * step); } }
    for (let k = 0; k + 3 < p.length; k += 4) if (height(p[k], p[k + 1]) > SEA + .3) out.push(p.slice(k, k + 4));
  }
  return out;
}

// 芝の深さ（0〜1）。短い芝から離れるほど深く、ところどころに濃い茂りがある。絵（nature.js の turf）も同じ式で伸ばす
const DEEP = 16, shortBy = (x, f) => min(roadD(x, f) - ROAD_W / 2, (rad(GREEN, x, f) - 1.22) * min(GREEN.rx, GREEN.rf)), clump = (x, f) => .8 + .3 * sin(x * .42 + 2 * sin(f * .23)) * sin(f * .37 + x * .11);
const deep = (x, f) => clamp((.3 + .7 * clamp(shortBy(x, f) / DEEP, 0, 1)) * clump(x, f), 0, 1);

const plant = () => {
  const r = rngOf(4), out = [];
  for (let i = 0; i < 5200 * (HOLE.k ?? 1) && out.length < HOLE.look.trees * (HOLE.k ?? 1); i++) {
    const x = lerp(LAND.x0 + 14, LAND.x1 - 14, r()), f = lerp(LAND.f0 + 14, LAND.f1 - 14, r()), d = roadD(x, f), s = .8 + r() * .6, pine = r() < HOLE.look.pine;
    if (d < (HOLE.look.close ?? 27) || nearTee(x, f) < (HOLE.look.close ?? 23) || height(x, f) < .4 || rad(GREEN, x, f) < 2.1 || LAKES.some(l => rad(l, x, f) < 1.25) || SANDS.some(b => rad(b, x, f) < 1.7)) continue;
    if (r() > (d < 62 ? .85 : .35) || out.some(t => hypot(t.x - x, t.f - f) < 4.4)) continue;
    out.push({ x, f, s, pine, y: height(x, f), a: r() * 6, c: r() });
  }
  return out;
};
// ティーから道の始まりまでの線からの近さ。ここには木を植えない
const nearTee = (x, f) => { const [a, b] = ROAD[0], t = clamp((x * a + f * b) / (a * a + b * b), 0, 1); return hypot(x - a * t, f - b * t); };
function setHole(i) {
  HOLE = HOLES[i]; obOn = i > 2 && HOLE.look.edge > 0; WAVE = waveOf(i); const l = HOLE.land; LAND = { x0: l[0], x1: l[1], f0: l[2], f1: l[3] };
  ROAD = HOLE.road; ROAD_W = HOLE.w; GREEN = HOLE.green; LAKES = [...HOLE.lakes, ...HOLE.coves ?? []]; // coves は海の入り江
  SANDS = HOLE.sands; PINS = HOLE.pins; PAR = HOLE.par;
  APRON = 2 + (HOLE.high ?? 0) * .17; if (LAKES.some(l => hypot(l.x - GREEN.x, l.f - GREEN.f) < max(l.rx, l.rf) + max(GREEN.rx, GREEN.rf) * APRON)) APRON = HOLE.apron ?? 2; // 高い所のグリーンは、坂を長くして崖にしない。池が近ければ、池を埋めないよう短いまま
  road = smoothRoad();
  roadXs = Array.from({ length: LAND.f1 - LAND.f0 + 2 }, (_, k) => { let b = road[0]; for (const p of road) if (abs(p[1] - k - LAND.f0) < abs(b[1] - k - LAND.f0)) b = p; return b[0]; }); HILLS = hillOf(i);
  TREES = plant(); treeAt = new Map();
  for (const t of TREES) for (const c of new Set([-4.3, 0, 4.3].flatMap(dx => [-4.3, 0, 4.3].map(df => cell(t.x + dx, t.f + df))))) treeAt.set(c, [...treeAt.get(c) ?? [], t]);
  HOMES = homesOf(); SOLIDS = solidsOf();
}
// 町や村の家 [x, f, 番号, 向き]。土地のへりに並ぶ
let HOMES = [], SOLIDS = [];
function homesOf() {
  const n = HOLE.look.homes ?? 0, r = rngOf(21), homes = [];
  for (let i = 0; i < 900 && homes.length < n; i++) {
    const x = lerp(LAND.x0 + 9, LAND.x1 - 9, r()), f = lerp(5, LAND.f1 - 9, r()), e = min(x - LAND.x0, LAND.x1 - x, LAND.f1 - f);
    if (e > 24 || TREES.some(t => hypot(t.x - x, t.f - f) < 6) || homes.some(h => hypot(h[0] - x, h[1] - f) < 15)) continue;
    homes.push([x, f, i, atan2(roadX(f) - x, 60) * -.5]);
  }
  return homes;
}
// 飾りを置ける所か（道から d ヤードより外で、ティー・グリーン・砂・水から離れた所）と、道に沿って左右交互に並べた [x, f, 向き]
const openAt = (x, f, d) => abs(x - roadX(f)) > ROAD_W / 2 + d && x > LAND.x0 + 5 && x < LAND.x1 - 5 && f > LAND.f0 + 5 && f < LAND.f1 - 5 && nearTee(x, f) > 11 && rad(GREEN, x, f) > 1.9 && height(x, f) > SEA + 1.2 && !SANDS.some(s => rad(s, x, f) < 1.4);
const alongRoad = (n, d, f0 = 40) => Array.from({ length: n }, (_, k) => { const f = lerp(f0, GREEN.f - 10, k / (n - 1)); return [roadX(f) + (k % 2 ? 1 : -1) * (ROAD_W / 2 + d), f, k * 2.4 % 6.28]; }).filter(([x, f]) => openAt(x, f, d - 2));
// 球がはね返る建物。形と向きは props.js の納屋・塔・城と、world.js の家に合わせる（片方を直したら、もう片方も）。w・d は中心から壁まで、h は地面からの高さ、of はどの建物か
function solidsOf() {
  const out = [], put = (of, [x, f], turn, k, list) => { const c = cos(turn), s = sin(turn), y = height(x, f); for (const [X, Z, w, d, h] of list) out.push({ of, x: x + (X * c + Z * s) * k, f: f + (X * s - Z * c) * k, c, s, w: w * k, d: d * k, top: y + h * k }); };
  if (HOLE.barn) put('barn', HOLE.barn, HOLE.barn[0] > 0 ? -.7 : .7, 1, [[0, 0, 4.6, 6.2, 6], [7.2, -2, 1.7, 1.7, 11]]);
  if (HOLE.tower) put('tower', HOLE.tower, .3, 1.6, [[0, 0, 6, 6, 1], [0, 0, 4.4, 4.4, 21]]);
  if (HOLE.castle) put('castle', HOLE.castle, castleTurn(HOLE.castle), 1.6, [[0, 0, 12.4, 8, 8], [-1, -2, 5.5, 4.5, 15], [-12, 7, 2.5, 2.5, 13], [12, 7, 2.5, 2.5, 13], [-12, -7, 2.5, 2.5, 15], [12, -7, 2.8, 2.8, 19]]);
  if (HOLE.castle) alongRoad(9, 13, 70).forEach(([x, f, a], k) => put('ruin' + k, [x, f], a, 1, [[3.4, 0, 4.25, .6, 1.6]])); // くずれた石がき
  for (const h of HOMES) put('home', h, h[3], 1, [[0, 0, 4.6, 3.8, 6]]);
  return out;
}
const castleTurn = ([x]) => atan2(-x, 300) * .8;
const within = (o, x, y, f, gap) => { const dx = x - o.x, df = f - o.f; return y < o.top + gap && abs(dx * o.c + df * o.s) < o.w + gap && abs(dx * o.s - df * o.c) < o.d + gap; }, inSolid = (x, y, f, gap = 0) => SOLIDS.find(o => within(o, x, y, f, gap));
// 建物に当たった球は、いちばん近い面からはね返る。屋根に落ちた球は、外へ転げ落ちる
function hitSolid(s) {
  const o = SOLIDS.length && inSolid(s.x, s.y, s.f); if (!o) return; const dx = s.x - o.x, df = s.f - o.f, X = dx * o.c + df * o.s, Z = dx * o.s - df * o.c, gx = o.w - abs(X), gz = o.d - abs(Z), side = gx < gz, k = Math.sign(side ? X : Z) || 1;
  const n = side ? [o.c * k, o.s * k] : [o.s * k, -o.c * k], v = s.vx * n[0] + s.vf * n[1], up = o.top - s.y; s.w *= .3;
  if (s.air && up < min(gx, gz)) { s.y = o.top; s.vy = abs(s.vy) * .35; const out = max(0, 7 - v); s.vx += n[0] * out; s.vf += n[1] * out; return s.vy > 1; }
  const g = min(gx, gz); s.x += g * n[0]; s.f += g * n[1]; if (v < 0) { s.vx -= 1.35 * v * n[0]; s.vf -= 1.35 * v * n[1]; } return v < -3;
}
const cell = (x, f) => floor(x / 8) * 1000 + floor(f / 8);
const inTree = (x, y, f) => treeAt.get(cell(x, f))?.find(t => {
  const d = hypot(t.x - x, t.f - f), u = (y - t.y) / t.s;
  return d < 3 * t.s && (t.pine ? u > 1.4 && u < 9 && d < 2.3 * t.s * (9.4 - u) / 8 : hypot(d, (u - 4.8) * t.s) < 2.7 * t.s);
});

/* ---------- 球 ---------- */
const G = 10.7, CUP = .14, deg = PI / 180;
// d は、平らな所で風なしに、いっぱいに打ったとき宙を飛ぶ距離。th は打ち出しの角度、S は回転の強さ（球の表面の速さ÷球の速さ）
// 実際の決まりの上限と同じ14本。50度・54度・58度は、短い距離の打ち分けに使う
// 名前、距離、打ち出しの角度、回転（球の表面の速さ÷球の速さ）。角度と回転は、女子ツアーの平均の実測値（ドライバー13.2度・毎分2600回転、7番19度・6700、ピッチング25.6度・8400）に合わせてある
const CLUBS = [['ドライバー', 214, 13.2, 0.093], ['3番ウッド', 197, 11.4, 0.122], ['5番ウッド', 184, 12.3, 0.155], ['4番ユーティリティ', 173, 13.4, 0.19], ['5番アイアン', 163, 14.8, 0.227], ['6番アイアン', 153, 17.1, 0.273], ['7番アイアン', 142, 19, 0.322], ['8番アイアン', 131, 20.8, 0.37], ['9番アイアン', 119, 23.2, 0.42], ['ピッチング', 106, 25.6, 0.489], ['50度', 91, 28.5, 0.55], ['54度', 76, 31, 0.6], ['58度', 60, 34, 0.64], ['パター', 0, 0, 0]]
  .map(([name, d, th, S]) => ({ name, d, th: th * deg, S }));
const PUTT = 13, WEDGE = 9, FRICTION = { green: 1.75, fair: 6.5, rough: 13, sand: 40, water: 9 };
// 落ちた所。はね返り、芝がのみこんだあと残る前への速さ、こすれる強さ
const TURF = { green: [.3, .74, .34], fair: [.3, .86, .4], rough: [.2, .5, .25], sand: [.02, .08, .2] };
// 空もよう。fair・green は芝の抵抗、keep は落ちたあと残る速さの割合、blow・least は風の強さと、いちばん弱いときの割合
const WEATHER = { noon: {}, dawn: { fair: 1.35, green: 1.25, keep: .88 }, dusk: { fair: .72, green: .8, keep: 1.04 }, rain: { fair: 2, green: 1.4, keep: .68 }, wind: { blow: 1.7, least: .55 }, snow: { fair: .8, green: .78, keep: 1.04 } };
let KEEP = 1, WET = 1, BLOW = 1, LEAST = 0;
function setWeather(k) { const w = WEATHER[k]; FRICTION.fair = 6.5 * (w.fair ?? 1); FRICTION.green = 1.75 * (w.green ?? 1); KEEP = w.keep ?? 1; WET = min(1, KEEP); /* ぬれた芝は、球がすべって回転が効きにくい */ BLOW = w.blow ?? 1; LEAST = w.least ?? 0; }
const newWind = top => { const a = Math.random() * 6.3, w = lerp(LEAST, 1, Math.random()) * top * BLOW * (HOLE?.look.gust ?? 1); return [sin(a) * w, cos(a) * w]; };
/* 球の沈み。0 は上に浮いている、1 は埋まっている。b.sink に持ち、飛ぶ力・輪の広さ・回転・絵・札が、みな同じ値を使う */
const LIE = { // 浮いているとき → 埋まっているとき。far 飛ぶ力、out 短いクラブで砂から出すとき、tight 輪の合う間、bite 回転、luck 飛ぶ力のぶれ
  rough: { far: [.97, .6], tight: [.9, .58], bite: [.68, .15], luck: [.02, .13] },
  sand: { far: [.74, .34], out: [.96, .56], tight: [.82, .5], bite: [.85, .4], luck: [.03, .15] },
};
const lieAt = (lie, key, sink = .33) => LIE[lie] ? lerp(...LIE[lie][key], sink) : key === 'luck' ? 0 : 1;
// 止まった所での沈み。芝は深さしだい、砂は真上から強く落ちたほど深い（転がって入った球は、上に乗る）
function sinkOf(s) {
  const g = surf(s.x, s.f), n = sin(s.x * 91.7 + s.f * 47.3) * 43758.5, r = n - floor(n);
  if (g === 'rough') return clamp(deep(s.x, s.f) * .85 + (r - .5) * .5 + (s.hitOn === 'rough' && s.hops < 3 ? .06 : 0), .04, .95);
  return g === 'sand' ? clamp((s.hitOn === 'sand' ? smooth(9, 27, s.hit) * .75 : 0) + r * .22, .03, .95) : 0;
}
let LEAN = 1; // 足元の傾きが効く度合い。小さい子の年は弱くする

// 空気。AIR は 空気の重さ×球の断面÷2÷球の重さ（1ヤードあたり）。BALL は球の半径（ヤード）、WIND は m/秒 → ヤード/秒
const AIR = .01747, BALL = .02334, WIND = 1.094;
// 空気の抵抗と浮く力。男子・女子ツアーの平均16行（球の速さ・角度・回転 → 高さ・落ちる角度・距離）に合うように求めた係数。速い球ほど、抵抗の割合は少し小さい
const dragK = (S, v) => (.21 + .351 * min(S, .427)) * (1.139 - .00277 * v), liftK = S => { const k = min(S, .465); return .05 + 1.331 * k - 1.49 * k * k; };
// 風は上ほど強い。低い球は風の下を通る
const gust = y => clamp(.35 + y * .035, .35, 1.2);
// 1こまの空気の力を速さに足す。w は球の表面の速さ（逆回転）、thin は空気の薄さ（天越えだけ1より小さい）、tilt は回転の軸の傾き（右が正）
function air(s, dt, up) {
  const k = gust(up) * WIND, x = s.vx - s.wind[0] * k, f = s.vf - s.wind[1] * k, y = s.vy, v = hypot(x, y, f) || 1, h = hypot(x, f) || 1e-6, S = s.w / v, q = AIR * s.thin, D = q * dragK(S, v) * v * dt, L = q * liftK(S) * v * v * dt, u = L * cos(s.tilt), r = L * sin(s.tilt);
  s.vx += -x * D - x / h * y / v * u + f / h * r; s.vf += -f * D - f / h * y / v * u - x / h * r; s.vy += -y * D + h / v * u - G * dt; s.w *= 1 - .04 * dt;
}
// 飛ばしたい距離から、打ち出す速さを逆に求める。角度と回転ごとに、速さと距離の表を1度だけ作る
const speeds = new Map();
function speedFor(th, S, d, thin) {
  const key = [th.toFixed(3), S, thin].join(); let q = speeds.get(key);
  if (!q) speeds.set(key, q = Array.from({ length: 46 }, (_, i) => { const v = i * 3, s = { vx: 0, vf: v * cos(th), vy: v * sin(th), w: S * v, tilt: 0, thin, wind: [0, 0] }; let y = 0, f = 0; while (i) { const a = s.vf, b = s.vy; air(s, 1 / 60, y); const dy = (b + s.vy) / 120; if (y + dy < 0) { f += (a + s.vf) / 120 * y / -dy; break; } y += dy; f += (a + s.vf) / 120; } return f; }));
  let i = 1; while (i < q.length - 1 && q[i] < d) i++; return 3 * (i - 1 + clamp((d - q[i - 1]) / (q[i] - q[i - 1]), 0, 1));
}
// 力・打つ所・クラブの効き目が掛け算で重なっても、回転は少しずつしか増えない（全部そろって、クラブ本来の約1.2倍。毎分1万1千回転ほどで、実際の上限に近い）
const spinCap = (S, own) => S > own ? own * (S / own) ** .15 : S;
// a は向き（右が正）、p は強さ、k は飛ぶ割合、side は曲げ、back は球を打つ所（正が下：高く上がって逆回転、負が上：低く出て転がる）
// lean を小さくしても、のぼりで球が高く上がる分は残す（消すと、坂に強い人ほど損をする）
function launch(b, a, club, p, k, side, back, wind, lie = 'tee', high = 0, lean = LEAN, bite = lieAt(lie, 'bite', b.sink), lift = 0) {
  const c = CLUBS[club], ease = max(1, k), th0 = max(c.th * ease ** -.7, high), own = max(c.S * ease ** -.45, high && .2), S0 = own * bite, thin = high ? .5 : 1, v = speedFor(th0, spinCap(S0, own), max(1, c.d * k * p), thin); // ease：速く振る人ほど低く出て、回転は速さほどには増えない（男子ツアーの平均に近づく）
  // 足元。のぼりは高く、くだりは低く。つま先上がりは左、つま先下がりは右
  const [nx, nf] = lie === 'tee' || !lean ? [0, 0] : slope(b.x, b.f), rise = nx * sin(a) + nf * cos(a), toe = nx * cos(a) - nf * sin(a), e = clamp(back, -1, 1);
  const th = clamp(th0 + e * (e > 0 ? 6 * deg : th0 * .2) + rise * .8 * (lean && rise > 0 ? LEAN : lean) + lift, 5 * deg, 62 * deg), S = spinCap(S0 * (back > 0 ? 1 + .55 * back : 1 + .4 * e), own), vh = v * cos(th);
  return { x: b.x, y: b.y, f: b.f, vx: sin(a) * vh, vf: cos(a) * vh, vy: v * sin(th), w: S * v, tilt: clamp(side * .2 - toe * lean * .9, -.6, .6), thin, wind, hd: [sin(a), cos(a)], hops: 0, air: true, t: 0, v0: v, th, top: 0 };
}
// のぼりは強く、くだりは弱く。高さの差を、平らな所の何ヤード分かに直す
const HILL = G * .72, climb = (b, pin) => (height(...pin) - height(b.x, b.f)) * HILL / FRICTION.green;
const roll = (b, a, dist) => { const v = sqrt(2 * FRICTION.green * dist); return { x: b.x, y: b.y, f: b.f, vx: sin(a) * v, vf: cos(a) * v, vy: 0, putt: true, air: false, w: 0, hops: 0, t: 0 }; };

// 芝とのこすれ。逆回転で球の下の面が前へ滑るぶん、うしろへ引かれ、回転は減る
function scrub(s, most, cost) {
  const x = s.vx + s.w * s.hd[0], f = s.vf + s.w * s.hd[1], v = hypot(x, f) || 1, J = min(most, v * 2 / 7);
  s.vx -= x / v * J; s.vf -= f / v * J; s.w = max(0, s.w - cost * J * max(0, (x * s.hd[0] + f * s.hd[1]) / v));
}
// 滝と氷の壁（props.js の岩の面と同じ形）。gap は面から手前への距離（負なら岩の中。氷の面はでこぼこで、平均4ヤードほど手前に出ている）、n は手前への向き。壁の幅と高さの外なら null
const cliffTurn = ([x, f]) => atan2(-x + roadX(f) * .5, 170) * .9;
function cliffAt(x, y, f) {
  const c = HOLE.fall ?? HOLE.ice; if (!c) return null; const [cx, cf, high, wide] = c, t = cliffTurn(c), X = x - cx, Z = cf - f, e = (X * cos(t) - Z * sin(t)) / (wide * 3.5), Y = (y - SEA) / high;
  return abs(e) > 1 || Y > 1.1 * (1 - .55 * e * e) ? null : { gap: X * sin(t) + Z * cos(t) + Y * 9 - e * e * 16 - (HOLE.fall ? 0 : 4), n: [sin(t), -cos(t)] };
}
// 壁に当たった球は、手前へはね返る
function hitCliff(s) {
  const c = cliffAt(s.x, s.y, s.f); if (!c || c.gap > 0 || c.gap < -8) return; const { gap, n: [x, f] } = c, v = s.vx * x + s.vf * f; s.x -= gap * x; s.f -= gap * f; if (v < 0) { s.vx -= 1.3 * v * x; s.vf -= 1.3 * v * f; s.w *= .3; } return v < -3;
}
// 1こま進める。起きたことを返す（bounce・skip・water・tree・wall・house・pin・lip・cup・stop）
const rest = s => isOB(s.x, s.f) ? 'ob' : 'stop', ENDS = ['stop', 'ob', 'water', 'cup'];
function advance(s, dt, pin) {
  s.t += dt; if (obOn && min(s.x - LAND.x0, LAND.x1 - s.x, s.f - LAND.f0, LAND.f1 - s.f) < 6) return 'ob'; // 土地のへりから先は、絵が無い
  const dPin = hypot(s.x - pin[0], s.f - pin[1]);
  if (s.air) {
    const { vx, vf, vy } = s; air(s, dt, s.y - height(s.x, s.f));
    s.x += (vx + s.vx) / 2 * dt; s.y += (vy + s.vy) / 2 * dt; s.f += (vf + s.vf) / 2 * dt;
    if (hitCliff(s)) return 'wall'; if (hitSolid(s)) return 'house';
    if (!s.hitTree && !s.over && s.t > .25 && inTree(s.x, s.y, s.f)) { s.hitTree = true; s.vx *= -.12; s.vf *= -.12; s.vy = min(0, s.vy * .2); s.w = 0; return 'tree'; }
    if (dPin < .16 && s.y < height(s.x, s.f) + 2.6 && !s.hitPin) { s.hitPin = true; s.vx *= -.12; s.vf *= -.12; s.w = 0; return 'pin'; }
    const h = height(s.x, s.f);
    if (h < SEA) { if (s.y < SEA) { s.y = SEA; if (s.skip > 0) { s.skip--; s.vy = max(5, abs(s.vy) * .5); s.vx *= .85; s.vf *= .85; s.w = s.tilt = 0; return 'skip'; } return 'water'; } return; }
    if (s.y > h) return;
    const g = surf(s.x, s.f), [e, keep, rub] = TURF[g], [nx, nf] = s.line ? [0, 0] : slope(s.x, s.f), n = hypot(nx, nf, 1), vn = (-nx * s.vx - nf * s.vf + s.vy) / n;
    s.y = h; s.hit = -vn; s.hitOn = g; s.tilt = 0;
    if (s.grip && (g === 'green' || g === 'fair')) { s.air = false; s.vx *= .02; s.vf *= .02; s.vy = 0; s.hops++; return 'bounce'; }
    // 面にはね返す。前への速さは芝がのみこみ、逆回転は芝をこすって引き戻す
    s.vx = (s.vx + nx / n * vn) * keep * KEEP; s.vf = (s.vf + nf / n * vn) * keep * KEEP; scrub(s, rub * (s.bite ?? 1) * WET * (1 + e) * -vn, 1.1);
    const up = -vn * e; s.vx += -nx * up; s.vf += -nf * up; s.vy = up; s.hops++;
    if (up < 1.5 || g === 'sand') { s.air = false; s.vy = 0; }
    return 'bounce';
  }
  const g = surf(s.x, s.f), [nx, nf] = slope(s.x, s.f), v = hypot(s.vx, s.vf);
  if (g === 'water') { s.y = SEA; return 'water'; }
  if (dPin < CUP) {
    if (v < 2.6) return 'cup'; // これより強い球は、ふちではじかれる
    if (!s.lip) { s.lip = true; const k = (s.x - pin[0]) * s.vf - (s.f - pin[1]) * s.vx > 0 ? .55 : -.55;[s.vx, s.vf] = [s.vx * .45 + k * s.vf, s.vf * .45 - k * s.vx]; return 'lip'; }
  }
  const fr = s.smooth && g === 'fair' ? lerp(FRICTION.fair, FRICTION.green, s.smooth) : FRICTION[g] * (g === 'rough' ? .6 + deep(s.x, s.f) * .9 : 1), hill = s.line ? 0 : HILL, pull = hypot(nx, nf) * hill;
  if (v < .16 && pull < fr && !(s.w > 1)) return dPin < CUP + .07 ? 'cup' : rest(s); // ふちに乗って止まったら、コロンと落ちる
  s.vx -= nx * hill * dt; s.vf -= nf * hill * dt;
  if (s.w > .5) scrub(s, TURF[g]?.[2] * WET * G * dt || 0, 1.6);
  const w = hypot(s.vx, s.vf), nw = max(0, w - fr * dt);
  if (w > 0) { s.vx *= nw / w; s.vf *= nw / w; }
  s.x += s.vx * dt; s.f += s.vf * dt; hitCliff(s); hitSolid(s); s.y = height(s.x, s.f);
  if (s.t > 30) return rest(s);
}
// 旗の近くへ落ちる球は、下り始めたら旗の側から見る。先に落ちる所まで計算して、木や坂に隠れない場所 at（x・y・f）と、切り替える時 t（球の時計）を返す。無ければ null で、球を追うまま
function tvPlace(s, from, pin) {
  if (hypot(pin[0] - from.x, pin[1] - from.f) < 50) return null; const u = { ...s }, path = []; let land = null;
  for (let i = 0; i < 4000; i++) { const e = advance(u, .01, pin); if (!land) { path.push([u.x, u.y, u.f, u.t]); if (e === 'bounce' || e === 'water') land = path.at(-1); else if (e) return null; } if (ENDS.includes(e)) break; }
  if (!land || hypot(land[0] - pin[0], land[2] - pin[1]) > 24) return null; const [x, , f, t] = land, top = height(...pin);
  const a = atan2(pin[0] - from.x, pin[1] - from.f), high = path.reduce((m, p) => p[1] > m[1] ? p : m), cut = max(high[3], t - 2.4), see = path.filter((p, i) => p[3] > cut && i % 30 === 0);
  for (const up of [2.6, 4.5, 7]) for (const [turn, far] of [[.2, 15], [-.2, 15], [.35, 14], [-.35, 14], [.25, 10], [-.25, 10], [.7, 13], [-.7, 13]]) {
    const X = pin[0] + sin(a + turn) * far, F = pin[1] + cos(a + turn) * far, Y = max(SEA, height(X, F)) + up;
    const clear = ([x, y, f]) => { for (let i = 1; i < 16; i++) { const k = i / 16, px = lerp(X, x, k), py = lerp(Y, y, k), pf = lerp(F, f, k); if (py < height(px, pf) + .15 * (1 - k * k) || inTree(px, py, pf) || inSolid(px, py, pf)) return false; } return true; };
    if (min(hypot(X - x, F - f), hypot(X - u.x, F - u.f)) > 7 && !inTree(X, Y, F) && !inSolid(X, Y, F, 1) && clear([pin[0], top + .4, pin[1]]) && clear([x, max(SEA, height(x, f)) + .2, f]) && clear([u.x, max(SEA, height(u.x, u.f)) + .2, u.f]) && see.every(clear)) return { at: [X, Y, F], t: cut };
  }
  return null;
}
// 離した間合いのずれ（ミリ秒）から、当たりの良さ。tight は、芝や砂で狭くなる割合
const judge = (ms, tight = 1) => { const e = abs(ms) / tight; return e < 42 ? 0 : e < 105 ? 1 : e < 200 ? 2 : 3; };
const luckOf = q => (Math.random() * 2 - 1) * (q ? 1 : .35); // 会心なら、芝や砂でもぶれが小さい
const QUALITY = [{ name: '会心！', k: 1.03, a: 0 }, { name: 'ナイスショット', k: .985, a: 1.4 }, { name: 'まずまず', k: .93, a: 4 }, { name: 'ミスショット', k: .76, a: 9 }];

/* ---------- 打つ人の力と、氷室 ---------- */
// A は打つ人。pow・tight・spin・touch・read は成長（life.dart の growth）、gear はクラブ（ドライバー・長いクラブ・アイアン・ウェッジ・パター。中身は life.dart の _mods）、lv は力を伸ばした回数（飛距離・間合い・回転）
// ult は覚えた必殺技 { k, name, up }。k は 0 天越え、1 一本道、2 水切り。up は S に届いた形。on は、この1打で使う必殺技
// arts は持ってきた技 { 名前: 1 覚えた・2 極めた }。名前と説明は text.dart の wazaTexts。final は最後のホールから、sad は前のホールで打数を落としたあと
const art = (A, k) => A.arts?.[k] ?? 0, artOf = (A, k, one, two) => [1, one, two][art(A, k)];
// 技で輪の合う間が何倍か。p は引いた強さ、d は旗までの残り
const artTight = (A, i, lie, p = 1, d = 99) => min(1.8, (i !== PUTT && p <= .8 ? artOf(A, 'easy', 1.15, 1.3) : 1) * (lie === 'sand' ? artOf(A, 'sand', 1.3, 1.6) : 1) * (i === PUTT && d <= 3 ? artOf(A, 'short', 1.3, 1.6) : 1) * (A.sad ? artOf(A, 'back', 1.2, 1.4) : 1) * (A.final ? artOf(A, 'last', 1.2, 1.4) : 1));
const skill = (A, k) => (A.lv?.[k] ?? 0) >= 3; // C に届くと、いつも効く技
// 必殺技の使いどき（相手と measure.js が使う）
const ripe = (k, first, b, pin) => k ? surf(b.x, b.f) !== 'green' && hypot(pin[0] - b.x, pin[1] - b.f) < 160 : first && PAR > 3;
const groupOf = i => i < 3 ? 0 : i === PUTT ? 2 : 1, kitOf = i => i < 1 ? 0 : i < 4 ? 1 : i < WEDGE ? 2 : i < PUTT ? 3 : 4, gearOf = (A, i) => A.gear[kitOf(i)]; // groupOf は見た目と回転（木・鉄・パター）、kitOf は持ち物の枠
// 36の能力のうち、クラブの種類ごとに違う分。kinds は { d 飛ぶ割合, tight 輪の合う間, wild 散らばり } で、どれも [ドライバー, ウッド, ユーティリティ, 5〜7番, 8・9番, 100ヤード以内]。putts は [3ヤードまで, 6.5ヤード, 10ヤードから]
const kin = (A, k, i) => A.kinds?.[k][i === 0 ? 0 : i < 3 ? 1 : i < 4 ? 2 : i < 7 ? 3 : i < WEDGE ? 4 : 5] ?? 1, puttK = (A, d = 99) => A.putts ? d < 6.5 ? lerp(A.putts[0], A.putts[1], clamp((d - 3) / 3.5, 0, 1)) : lerp(A.putts[1], A.putts[2], clamp((d - 6.5) / 3.5, 0, 1)) : 1;
// 試合の流れ（-3〜3）。会心が2つ続くと輪が合いやすく、大きなミスが2つ続くと合いにくい。会心で前のミスは消え、ミスで前の会心は消える
const flowK = n => [.94, .97, 1, 1, 1, 1.04, 1.07][n + 3], flowOn = (n, q) => q > 1 ? max(-3, min(n, 0) - 1) : q ? n - Math.sign(n) : min(3, max(n, 0) + 1);
const mindK = A => flowK(A.flow ?? 0) * (A.final ? A.clutch ?? 1 : 1) * (A.sad ? A.rally ?? 1 : 1) * (A.lead > 0 ? A.hold ?? 1 : A.lead < 0 ? A.chase ?? 1 : 1) * (A.damp ?? 1); // 最後のホール・打数を落としたあと・首位にいるときと追うとき（lead）・ぬれた芝や雪と朝夕
// その場所だけのこと。のぼりとくだりのパット（1ヤード分より大きい差）と、木のそばの深い芝。pin は旗
const spotK = (A, i, lie, b, pin) => (A.final ? gearOf(A, i).last ?? 1 : 1) * (i === PUTT ? A.grade && abs(climb(b, pin)) > 1 ? A.grade : 1 : A.woods && lie === 'rough' && TREES.some(t => hypot(t.x - b.x, t.f - b.f) < 7) ? A.woods : 1); // last は、名前を付けた相棒の、最後のホール
// 力・クラブ・特性・技が重なったぶんは、1.2倍を超えるとゆるやかに伸び、1.36倍で頭打ち。飛距離の技の10ヤードは、その上に足す（ドライバーのキャリー約300ヤード、球の速さ約190mph＝男子ツアーでいちばん飛ばす人。life.dart の farOf と同じ式）。far は女子の0.9（いちばん飛ばす人で、キャリー約270ヤード）
const farOf = k => k < 1.2 ? k : 1.36 - .16 * Math.exp((1.2 - k) / .16);
const farK = (A, i, lie, sink) => (A.on?.k === 0 ? A.on.up ? 1.3 : 1.2 : 1) * (farOf(A.pow * kin(A, 'd', i) * (gearOf(A, i).d ?? 1)) * (A.far ?? 1) + (lie === 'tee' && skill(A, 0) ? 10 / CLUBS[i].d : 0)) * lieFar(A, i, lie, sink);
// 芝や砂で残る飛ぶ力（1がそのまま）と、いちばん弱いとき・強いとき
// touch は、芝や砂に負けない割合（0〜1）。sandy があれば、砂はそちら。深い芝も砂も、そのぶん短い芝に近づく
const touchOf = (A, i, lie) => min(.95, 1 - (1 - (gearOf(A, i).tough ?? 0)) * (1 - min(.95, ((lie === 'sand' ? A.sandy : null) ?? A.touch ?? 0) + (skill(A, 2) ? .15 : 0)))); // 物と能力は重なる（能力が育っても、深い芝に強い物の得は消えない）
const lieK = (A, i, lie, key, sink) => lerp(lieAt(lie, key, min(sink ?? .33, artOf(A, 'dig', .5, .25))), key === 'luck' ? 0 : 1, touchOf(A, i, lie)) * (key === 'luck' && lie === 'sand' ? artOf(A, 'sand', .5, .2) : 1);
const lieFar = (A, i, lie, sink) => lieK(A, i, lie, lie === 'sand' && i >= WEDGE ? 'out' : 'far', sink);
const lieRange = (A, i, lie, sink) => [-1, 1].map(k => min(1, lieFar(A, i, lie, sink) * (1 + k * lieK(A, i, lie, 'luck', sink))));
const tightK = (A, i, lie, sink, p, d) => (A.on?.k === 1 && A.on.up ? 1.5 : 1) * A.tight * (i === PUTT ? puttK(A, d) : kin(A, 'tight', i)) * mindK(A) * (gearOf(A, i).tight ?? 1) * lieK(A, i, lie, 'tight', sink) * artTight(A, i, lie, p, d);
// 球を打ち出す。必殺技はここで効く
function shot(b, a, club, p, A, lie, side, back, wind) {
  const g = gearOf(A, club), blow = (g.wind ?? 1) * (back < -.3 ? artOf(A, 'low', .5, .2) : 1), up = back > .3 ? art(A, 'high') : 0; wind = wind.map(w => w * blow); // 風の効き目はここ1か所。狙いを探す plan も、キャディのすすめも、同じものを読む
  const high = !groupOf(club) ? 0 : (club < WEDGE ? A.loft : A.lob ?? A.loft) ?? 0;
  const k = A.on?.k, s = launch(b, a, club, p, farK(A, club, lie, b.sink), k === 1 ? 0 : side, back, k === 1 ? [0, 0] : wind, lie, k === 0 ? 24 * deg : 0, k === 1 ? 0 : LEAN * (A.lean ?? 1) * artOf(A, 'slope', .5, .2), lieK(A, club, lie, 'bite', b.sink) * (groupOf(club) ? A.spin : 1), (up * 4 + high + (g.loft ?? 0)) * deg); // 回転の力は、鉄のクラブならどこを打っても効く
  if (groupOf(club)) s.bite = (1 + .5 * (A.spin - 1)) * (1 + .08 * high); // 回転の力は、数字に出るほどには回転を増やさず、落ちてからの止まりやすさで効く
  if (up) s.bite = (s.bite ?? 1) * (1 + .25 * up); if (g.bite) s.bite = (s.bite ?? 1) * g.bite;
  if (k === 0) s.over = true; if (k === 1) s.line = true; if (k === 2) { s.grip = true; s.skip = A.on.up ? 3 : 1; } return s;
}
// 当たりの良さ q を入れて打つ
// wild は、腕の若さによる散らばり（主人公。1で、横に2度・距離に4%ほど）。会心なら半分。パットには無い
const bell = () => (Math.random() + Math.random() + Math.random() - 1.5) * 2, WILD = [2 * deg, .04], TIDY = [.5, .8, 1, 1.2];
const smoothOf = A => [0, .6, .9][art(A, 'fringe')]; // 外の短い芝を、パターの球がどれだけグリーンのように転がるか
function fire(b, { club, a, p, q, sign, side = 0, back = 0, reach, luck = 0 }, A, lie, wind) { // luck は芝や砂での飛ぶ力のぶれ（-1〜1）
  const Q = QUALITY[q], g = gearOf(A, club), sp = [1, .8, .4, 0][q] * A.spin, off = A.on?.k === 1 ? 0 : sign * Q.a * deg * (skill(A, 1) ? .5 : 1) * (A.miss ?? 1);
  if (club === PUTT) return Object.assign(roll(b, a + off * .5 * (.5 + Math.random() * .5), reach * p * (1 - [0, .05, .12, .25][q] * (A.pace ?? 1))), { line: A.on?.k === 1, smooth: smoothOf(A) });
  const w = A.on?.k === 1 ? 0 : (A.wild ?? 0) * kin(A, 'wild', club) * (g.wild ?? 1) * TIDY[q] * (club >= WEDGE ? A.near ?? 1 : 1); // near は、寄せの細かさと年の功で、散らばらなくなる分
  return shot(b, a + off * (.5 + Math.random() * .5) + bell() * w * WILD[0], club, p * Q.k * (1 + bell() * w * WILD[1]) * (1 + luck * lieK(A, club, lie, 'luck', b.sink)), A, lie, side * sp * (g.side ?? 1) * (A.curve ?? 1) + (q > 1 ? sign * (q - 1) * (skill(A, 1) ? .35 : .7) : 0), back * [1, .8, .4, 0][q] + (g.back ?? 0) * [1, .8, .4, 0][q], wind);
}
const settle = (s, pin, dt = 1 / 60) => { let e; while (!ENDS.includes(e = advance(s, dt, pin))); return e; };
// 難しいホールでは、水ぎわを狙わない。まわり8か所のうち、水の数
const wetBy = (x, f, r) => { let n = 0; for (let k = 0; k < 8; k++) n += height(x + sin(k * PI / 4) * r, f + cos(k * PI / 4) * r) < SEA; return n; };
// 止まる所を何通りか試して、いちばん良い打ち方を選ぶ
function plan(b, tee, pin, wind, A) {
  const lie = tee ? 'tee' : surf(b.x, b.f), d = hypot(pin[0] - b.x, pin[1] - b.f), dir = atan2(pin[0] - b.x, pin[1] - b.f); let best = { score: 1e9 };
  if (lie === 'green') {
    const D = max(d * .35, d + climb(b, pin));
    const tryAt = (da, m) => {
      const s = roll(b, dir + da, D * m); let e, near = 99; while (!ENDS.includes(e = advance(s, 1 / 40, pin))) near = min(near, hypot(s.x - pin[0], s.f - pin[1]));
      const score = e === 'cup' ? abs(da) * .1 : near + hypot(s.x - pin[0], s.f - pin[1]) * .2 + (e === 'water' ? 90 : 0); if (score < best.score) best = { score, club: PUTT, a: dir + da, dir, p: 1, reach: D * m, da, m };
    };
    for (let da = -.6; da <= .61; da += .05) for (const m of [1.08, 1.3]) tryAt(da, m);
    // カップが小さいので、いちばん近かった線のまわりを細かく探し直す
    if (best.score >= .1) { const { da, m } = best; for (let u = -.045; u <= .046; u += .01) for (const k of [.92, 1, 1.1]) tryAt(da + u, m * k); }
    return best;
  }
  const first = tee ? 0 : lie === 'sand' ? 4 : 1, full = i => CLUBS[i].d * farK(A, i, lie, b.sink), goals = [pin];
  for (const u of [.6, .8, 1, 1.15]) goals.push(road.reduce((m, p) => p[1] > b.f && abs(hypot(p[0] - b.x, p[1] - b.f) - full(first) * u) < abs(hypot(m[0] - b.x, m[1] - b.f) - full(first) * u) ? p : m, road.at(-1)));
  for (const g of goals) {
    const D = hypot(g[0] - b.x, g[1] - b.f), to = atan2(g[0] - b.x, g[1] - b.f); let a = to, dist = D;
    for (let i = 0; i < 4; i++) {
      let club = PUTT - 1; while (club > first && full(club) < dist) club--;
      const p = clamp(dist / full(club), .05, 1), s = shot(b, a, club, p, A, lie, 0, gearOf(A, club).back ?? 0, wind), e = settle(s, pin), g2 = e === 'water' || e === 'ob' ? e : surf(s.x, s.f);
      const score = e === 'cup' ? 0 : hypot(s.x - pin[0], s.f - pin[1]) + { ob: 230, water: HOLE.name ? 230 : 90, sand: 16, rough: 12, fair: 3, green: 0 }[g2] + (s.hitTree ? 40 : 0) + (HOLE.name && g2 !== 'water' ? wetBy(s.x, s.f, g2 === 'green' ? 4 : max(5, D * .075)) * 9 : 0);
      if (score < best.score) best = { score, club, a, dir: a, p };
      const x = s.x - b.x, f = s.f - b.f; dist = clamp(dist + (D - (x * sin(to) + f * cos(to))) * .8, 3, 400); a -= (x * cos(to) - f * sin(to)) / max(D, 5) * .8;
    }
  }
  return best;
}
// sd は、離す間合いのばらつき（ミリ秒）。小さいほど上手い。A.slip は、相手の寄せとパットの散らばり（プロが1くらい、休みの日に打つ父が2くらい）
function aiShot(b, tee, pin, wind, A, sd) {
  const o = plan(b, tee, pin, wind, A), lie = tee ? 'tee' : surf(b.x, b.f), d = hypot(pin[0] - b.x, pin[1] - b.f), lag = d > 10 || (d > 5 && art(A, 'lag') > 1) ? artOf(A, 'lag', .7, .5) : 1, n = bell, ms = n() * sd, slip = A.on?.k === 1 ? 0 : A.slip ?? 0;
  o.q = judge(ms, tightK(A, o.club, lie, b.sink, o.p, d) * spotK(A, o.club, lie, b, pin)); o.luck = luckOf(o.q); o.sign = ms < 0 ? -1 : 1;
  if (o.club === PUTT) { o.a = o.dir + (o.a - o.dir) * (1 - Math.random() * min(.8, sd / 170) * (1 - min(1, A.read ?? 0))); o.reach *= 1 + n() * sd * .0007 * lag * (A.pace ?? 1); } else { o.p = min(1, o.p * (1 + n() * sd * .0004)); o.a += n() * sd * .00012; }
 if (o.club === PUTT) { const k = A.slipPutt ?? slip; o.a += n() * 4.5 * deg * sqrt(k); o.reach *= 1 + n() * .06 * k; } else { o.a += n() * 1.8 * deg * slip; o.p = min(1, o.p * (1 + n() * .035 * slip)); }
  return o;
}
/* ---------- 順位 ---------- */
// 打数は、どれもパーとの差をホール順に並べたもの。ほかの選手の s は、1ホールの平均
const playField = (rivals, holes) => rivals.map(r => holes.map(h => clamp(round(r.s + (HOLES[h].hard ?? 0) + (Math.random() + Math.random() + Math.random() - 1.5) * 1.5), HOLES[h].par > 4 ? -2 : -1, 3)));
const total = a => a.reduce((x, y) => x + y, 0);
// 良い順に並べる。同じ打数なら、うしろのホールが良い人が上。i は 0 が自分、1 が相手、2からほかの選手
// base は、この3ホールに入る前までの、パーとの差（同じ並び）
const ranking = (all, base = []) => all.map((over, i) => ({ i, over, sum: total(over) + (base[i] ?? 0) })).sort((a, b) => a.sum - b.sum || (a.over.length === b.over.length ? [...a.over.keys()].reverse().map(k => a.over[k] - b.over[k]).find(d => d) : 0) || a.i - b.i);
// 3ホールを終えたあとの結果。自分と相手が首位で並んでいるあいだは null（延長戦）
function verdict(me, foe, field, base) {
  const r = ranking([me.slice(0, 3), foe.slice(0, 3), ...field], base), first = r[0].i, [a, z] = [0, 1].map(i => r.find(o => o.i === i).sum);
  if (first > 1 || a !== z) return { place: first ? max(2, 1 + r.filter(o => o.sum < a).length) : 1, champ: first }; // 同じ打数は、同じ順位
  const d = total(me.slice(3)) - total(foe.slice(3)); return d ? { place: d < 0 ? 1 : 2, champ: +(d > 0) } : null;
}
// 練習場で、i 球目を置く所（パー4と5だけ。パー3は短い芝が足りない）。near は短い芝（1球ごとに遠く）、out は深い芝と砂を交互に、putt はグリーンの 3・6・10ヤード、tee は打ち出す所
function drillSpot(kind, i, pin, A) {
  if (kind === 'tee') return { x: 0, f: 0, y: height(0, 0) };
  if (kind === 'putt') { for (let n = 0; ; n++) { const a = Math.random() * 2 * PI, d = [3, 6, 10][i] * (n > 200 ? .6 : 1), x = pin[0] + sin(a) * d, f = pin[1] + cos(a) * d; if (n > 400 || surf(x, f) === 'green') return { x, f, y: height(x, f) }; } }
  const far = CLUBS[3].d * farK(A, 3, 'fair') * (.34 + .15 * i), sand = kind === 'out' && i % 2, sink = kind === 'near' ? 0 : [.45, .4, .75, .95, 1][i]; let best = null, gap = 1e9;
  for (let n = 0; n < 4000; n++) {
    const z = SANDS[n % SANDS.length], [u, w] = [Math.random(), Math.random()], [x, f] = sand ? [z.x + (u * 2 - 1) * z.rx, z.f + (w * 2 - 1) * z.rf] : [lerp(LAND.x0 + 16, LAND.x1 - 16, u), lerp(LAND.f0 + 16, LAND.f1 - 16, w)], g = surf(x, f), d = hypot(x - pin[0], f - pin[1]);
    if (g !== (kind === 'near' ? 'fair' : sand ? 'sand' : 'rough') || isOB(x, f)) continue;
    if (hypot(...slope(x, f)) > .3 || TREES.some(t => hypot(t.x - x, t.f - f) < 5)) continue;
    let e = kind === 'near' ? abs(d - far) : abs(d - 26) * .3 + (sand ? 0 : abs(deep(x, f) - sink) * 40); if (e >= gap) continue;
    for (let k = 1; k < 9; k++) { const u = k * 5 / max(40, d); if (inTree(lerp(x, pin[0], u), height(x, f) + k * 2.4, lerp(f, pin[1], u))) e += 60; } // 目の前が木なら避ける
    if (e < gap) { gap = e; best = { x, f, y: height(x, f), sink }; }
  }
  return best;
}
// 練習の1球の出来（0〜3）。d は旗までの残り、run は進んだ距離、g は止まった所、wet は池
const markOf = (kind, d, g, wet, run, full) => wet ? 0 : kind === 'tee' ? g === 'fair' || g === 'green' ? run > full * .93 ? 3 : 2 : g === 'rough' ? 1 : 0 : ({ near: [3, 8, 18], out: [2, 5, 11], putt: [0, .8, 1.8] })[kind].filter(v => d <= v).length;
const plain = { gear: [{}, {}, {}, {}, {}], pow: 1, tight: 1, spin: 1 };
