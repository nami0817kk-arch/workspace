// 画面で使う選手の絵（背景なし・こぐ動き10こま）を作る。アプリには入らない。使い方は sprite.mjs の先頭
import * as THREE from 'three';
import { V, LIGHT } from './look.js';
import { Rider, loadKit } from './rider.js';
import { lookOf } from './main.js';

const VIEW = { // 目の位置・見る所・画角の高さ(m)・縦横
  side: [V(8, 1.25, .02), V(0, .93, .02), 2.08, 1], front: [V(-2.3, 1.45, 7.5), V(.02, .98, 0), 2.12, .62],
  face: [V(-3, 1.75, 7), V(0, 1.60, .30), .46, 1], cap: [V(4.6, 2.35, 6.6), V(0, 1.62, .30), .5, 1], bust: [V(-1.4, 1.55, 5), V(.02, 1.42, .30), .98, 1],
};
window.sprite = async (who, view, { stand = 0, tuck = 0, push = .4, win = 0, mood = { focus: .8 }, frames = 10, size = 720, pitch = .03, yaw = 0, look = {}, part = '' } = {}) => {
  if (!window.kitOk) { await loadKit(); window.kitOk = 1; }
  const [eye, to, tall, asp] = VIEW[view], w = Math.round(size * asp), c = document.createElement('canvas'), R = new THREE.WebGLRenderer({ canvas: c, antialias: true, alpha: true, preserveDrawingBuffer: true });
  R.outputColorSpace = THREE.LinearSRGBColorSpace; R.setSize(w, size, false); R.setClearColor(0, 0); LIGHT.uDapple.value = 0;
  const S = new THREE.Scene(), sun = new THREE.DirectionalLight(0xffffff, 1), cam = new THREE.OrthographicCamera(-tall * asp / 2, tall * asp / 2, tall / 2, -tall / 2, .1, 30); sun.position.set(3, 5, 4); LIGHT.uSunDir.value.copy(sun.position).normalize(); S.add(sun, sun.target); cam.position.copy(eye); cam.lookAt(to);
  const r = new Rider({ ...lookOf(who), ...look }); S.add(r.root); // part: 'body'=頭なし（tool/ride_art.py が会話の絵の顔を乗せる） 'cap'=ヘルメットだけ
  if (part) { const head = Object.entries(r.mesh).filter(([n]) => !['suit', 'collar', 'shoe'].includes(n)).map(([, o]) => o.geometry), own = new Set(); r.cap.children.slice(0, 2).forEach(o => own.add(o)); r.root.traverse(o => { if (o.isMesh) o.visible = part === 'cap' ? own.has(o) : !own.has(o) && o.parent !== r.cap && !head.includes(o.geometry); }); } Object.assign(r, { stand, tuck, push, win, mood, pitch, yaw, speed: 7, cad: 1, t: 3 });
  const at = sprite.at = [], out = document.createElement('canvas'); out.width = w * frames; out.height = size; const g = out.getContext('2d');
  for (let i = 0; i < frames; i++) { r.ph = i / frames * Math.PI * 2; r.t = 3 + i / frames * .4; r.blinkAt = 99; r.roll = i * .21; r.update(1e-6); R.render(S, cam); { const p = r.head().project(cam); at.push([(p.x + 1) / 2 * w, (1 - p.y) / 2 * size]); } g.drawImage(c, i * w, 0); }
  R.dispose(); return out;
};
