// 画面で使う選手の絵（背景なし・こぐ動き10こま）を作る。アプリには入らない。使い方は sprite.mjs の先頭
import * as THREE from 'three';
import { V, LIGHT } from './look.js';
import { Rider, HEAD, loadKit } from './rider.js';
import { lookOf } from './main.js';

const VIEW = { // 目の位置・見る所・画角の高さ(m)・縦横
  side: [V(8, 1.25, .02), V(0, .93, .02), 2.08, 1], front: [V(-2.3, 1.45, 7.5), V(.02, .98, 0), 2.12, .62],
  face: [V(-3, 1.75, 7), V(0, 1.60, .30), .46, 1], bust: [V(-1.4, 1.55, 5), V(.02, 1.42, .30), .98, 1],
};
// 走る絵の姿勢と表情。await sheet(名前, 'ride'|'up'|'low'|'out') → 10こま。ride=ふつう up=立ちこぎ low=伏せる out=脚が尽きた。yaw で顔だけ少し手前へ向ける（真横だと表情が見えない）
// ほかの学校（tool/way_art.py の元。foeNu=up foeNl=low。look:{cap} で頭の色）: 0 kijima f7f7f4 ／ 1 iguchi 1f9a82 ／ 2 hayase 20262e ／ 3 asahina 1f9a82 hair 8a5a34 ／ 4 togawa f7f7f4 glasses 0 ／ 5 kusunoki 20262e
const HARD = { grit: 1.2, focus: .5 }, GRIN = { grit: .5, joy: .55, focus: .4 }, FIGHT = { hayase: GRIN, ashida: GRIN, iguchi: { focus: 1, grit: .6 }, togawa: { focus: .7, grit: .9 } };
window.sheet = (who, k, look = {}, more = {}) => sprite(who, 'side', { yaw: .45, look, loud: 1.3, ...{ ride: { push: .4, mood: { focus: 1 } }, up: { stand: 1, push: .7, mood: FIGHT[who] || HARD }, low: { push: .5, tuck: 1, pitch: -.05, mood: { focus: 1, grit: .5 } }, out: { push: .25, pitch: .16, sweat: 1, mood: { gasp: 1.4, sad: .8 } } }[k], ...more });
// 大写し kao_X.webp（low・up・out を横に3つ、1つ600x400）は sheet(名前, k, {}, { frames: 1, size: 2200, loud: 1.12 }) の頭のまわり（690x460）を左右に返して切る

window.sprite = async (who, view, { stand = 0, tuck = 0, push = .4, win = 0, mood = { focus: .8 }, frames = 10, size = 720, pitch = .03, yaw = 0, big = 1.3, loud = 1, sweat = 0, look = {} } = {}) => {
  if (!window.kitOk) { await loadKit(); window.kitOk = 1; }
  const [eye, to, tall, asp] = VIEW[view], w = Math.round(size * asp), c = document.createElement('canvas'), R = new THREE.WebGLRenderer({ canvas: c, antialias: true, alpha: true, preserveDrawingBuffer: true });
  R.outputColorSpace = THREE.LinearSRGBColorSpace; R.setSize(w, size, false); R.setClearColor(0, 0); LIGHT.uDapple.value = 0;
  const S = new THREE.Scene(), sun = new THREE.DirectionalLight(0xffffff, 1), cam = new THREE.OrthographicCamera(-tall * asp / 2, tall * asp / 2, tall / 2, -tall / 2, .1, 30); sun.position.set(3, 5, 4); LIGHT.uSunDir.value.copy(sun.position).normalize(); S.add(sun, sun.target); cam.position.copy(eye); cam.lookAt(to);
  const r = new Rider({ ...lookOf(who), ...look, shape: { ...lookOf(who).shape, loud } }); S.add(r.root); if (mood.gasp) r.mesh.mouth.material.color.set(0x8a3a3c); Object.assign(r, { stand, tuck, push, win, mood, pitch, yaw, sweat, speed: 7, cad: 1, t: 3 });
  const out = document.createElement('canvas'); out.width = w * frames; out.height = size; const g = out.getContext('2d');
  for (let i = 0; i < frames; i++) { r.ph = i / frames * Math.PI * 2; r.t = 3 + i / frames * .4; r.blinkAt = 99; r.B[HEAD].scale.setScalar(view === 'side' ? big : 1); /* 小さく出す絵なので頭を大きく */ r.roll = i * .21; r.update(1e-6); R.render(S, cam); g.drawImage(c, i * w, 0); }
  R.dispose(); return out;
};
