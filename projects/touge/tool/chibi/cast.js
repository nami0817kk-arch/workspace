// ちび絵の登場人物。直したら bake.py で絵を作り直し、髪型・色を変えたら race3d/build.mjs も回す（3Dの新入生はここから色を取る）
import { make } from './chibi.js';
const track = (main, sub, o) => ({ kind: 'track', main, sub, ...o }), GREEN = '#20997f';
/* 部員。helm=ヘルメットの色（走る絵で見分ける） */
export const TEAM = {
  ace: { style: 'swept', hair: '#33323a', eye: 'sharp', mouth: 'smirk', iris: '#7d8a96', tilt: 7, open: 1, pose: 'hip', helm: '#3a4452' },
  hayase: { style: 'messy', hair: '#8a5a3c', eye: 'fierce', tilt: 9, mouth: 'teeth', iris: '#a05a34', open: 1, extra: ['shades'], pose: 'fist', helm: '#7cc6ec' },
  kusunoki: { style: 'buzz', hair: '#3a3533', eye: 'half', brow: 'thick', tilt: 3, build: 'big', mouth: 'smirk', skin: '#fbdcc4', iris: '#6a4c38', extra: ['towel'], pose: 'stand', helm: '#14956f' },
  togawa: { style: 'part', hair: '#3b4a68', eye: 'narrow', brow: 'thin', extra: ['glasses'], glassC: '#59636e', mouth: 'small', iris: '#4a86c4', pose: 'bottle', helm: '#2f62c4' },
  asahina: { style: 'center', back: 'nape', hair: '#e6e1dc', eye: 'sleepy', brow: 'thin', tilt: 0, mouth: 'small', iris: '#d08a22', build: 'slim', skin: '#fff1ea', browC: '#a8a2a0', lash: 1, pose: 'stand', helm: '#ffffff' },
  kijima: { style: 'up', hair: '#2f2e36', eye: 'big', brow: 'thick', mouth: 'open', iris: '#6a4c38', pose: 'thumb', helm: '#e0402f' },
  iguchi: { style: 'wave', hair: '#c19a6b', eye: 'droop', mouth: 'smirk', tilt: -3, iris: '#7f9450', extra: ['phones'], gear: '#c4504a', pose: 'walk', helm: '#f4c430' },
  ashida: { style: 'spiky', hair: '#e58a4a', eye: 'big', extra: ['band'], mouth: 'open', iris: '#5fa04f', tilt: 8, pose: 'fist', helm: '#ff8a1e' },
};
/* 新入生。同じ種から作るので、何度回しても同じ顔。増やす時は KIDS だけ上げる（folk.js の FACES と pubspec は、テストが数を見る） */
export const KIDS = 32;
{ let s = 11; const rng = () => (s = (s * 1664525 + 1013904223) >>> 0) / 4294967296, U = [], H = ['#8a5ac8', '#f27ea8', '#b7d63a', '#7a4a2c', '#9aa4ae', '#c4304a', '#2fc0c8', '#d8c08a', '#5c7034', '#ff8a1e', '#7cc6ec', '#ffffff', '#3a4452', '#f4c430', '#2f62c4', '#e0402f'];
  for (let i = 1; i <= KIDS; i++) { const p = make(rng, U); U.push(p); TEAM['n' + i] = { ...p, helm: H[i % 16] }; } }
/* 大人と、部の外の人 */
export const FOLK = {
  mori: { style: 'bowl', back: 'nape', hair: '#33323a', eye: 'big', lash: 1, brow: 'thin', tilt: 0, mouth: 'open', iris: '#6a5648', build: 'slim', pose: 'stand', wear: track('#20806f', '#ffffff', { pants: '#20806f' }) },
  coach: { style: 'slick', hair: '#c9c6c8', eye: 'narrow', brow: 'thick', browC: '#8f8c96', tilt: 5, mouth: 'flat', extra: ['lines', 'beard'], skin: '#fbdcc4', iris: '#5a453a', pose: 'cross', wear: track('#2f3d5c', '#ffffff', { pants: '#4a4f5e' }) },
  agent: { style: 'part', hair: '#33323a', eye: 'narrow', tilt: 4, mouth: 'smirk', extra: ['glasses', 'lines'], glassC: '#2a2c33', iris: '#5a453a', pose: 'hip', wear: { kind: 'suit', main: '#6b7078', sub: '#8a83b0', pants: '#565b64' } },
  mizuno: { style: 'curtain', back: 'tail', hair: '#8a5a3c', eye: 'big', lash: 1, brow: 'thin', tilt: -1, mouth: 'open', iris: '#8a5a38', build: 'slim', pose: 'stand', wear: { kind: 'suit', main: '#34406a', sub: '#5b8fd0', pants: '#4a5068' } },
  me: { style: 'messy', hair: '#33323a', eye: 'half', mouth: 'smirk', tilt: 5, iris: '#4a86c4', extra: ['cap'], skin: '#fbdcc4', pose: 'fist', wear: track('#2453b5', '#ffffff', { pants: '#33405e', cap2: '#ffffff' }) },
};
/* 相手のエース（races.js の ACES）。服は学校の色 */
export const ACES = {
  kiryu: { style: 'slick', hair: '#4a3230', eye: 'sharp', mouth: 'smirk', tilt: 9, iris: '#d9742c', pose: 'cross', wear: { main: '#6a3ab0', sub: '#ff9224' } },
  kai: { style: 'swept', hair: '#5d4034', eye: 'fierce', mouth: 'flat', tilt: 10, iris: '#d9742c', build: 'slim', pose: 'fist', wear: { main: '#6a3ab0', sub: '#ff9224' } },
  seo: { style: 'spiky', hair: '#b5653a', eye: 'big', mouth: 'teeth', tilt: 7, iris: '#8a5a38', skin: '#eec096', extra: ['tape'], pose: 'thumb', wear: { main: '#39a9e0', sub: '#ffffff' } },
  toba: { style: 'buzz', hair: '#2f2b30', eye: 'narrow', brow: 'thick', mouth: 'flat', tilt: 4, iris: '#3a3436', build: 'big', skin: '#fbdcc4', pose: 'cross', wear: { main: '#d8332f', sub: '#ffffff' } },
  izumi: { style: 'curtain', hair: '#2f2e36', eye: 'narrow', brow: 'thin', mouth: 'small', extra: ['glasses'], glassC: '#8d98a5', iris: '#5a6b8a', build: 'slim', pose: 'hip', wear: { main: '#2453b5', sub: '#ffffff' } },
  kamishiro: { style: 'center', back: 'nape', hair: '#36507f', eye: 'half', brow: 'thin', mouth: 'smirk', tilt: 0, iris: '#5fa04f', lash: 1, pose: 'stand', wear: { main: '#8fd0ee', sub: '#ffffff' } },
  oba: { style: 'curly', hair: '#2f2b30', eye: 'big', brow: 'thick', mouth: 'grin', tilt: 4, iris: '#6a4c38', skin: '#c98d62', extra: ['cheek'], pose: 'fist', wear: { main: '#e8743b', sub: '#ffffff' } },
  miyoshi: { style: 'part', back: 'tail', hair: '#a9a5a8', eye: 'sleepy', brow: 'thin', mouth: 'flat', tilt: -1, iris: '#6f7780', build: 'slim', pose: 'walk', wear: { main: '#f3d560', sub: '#4a4f5e' } },
  shirai: { style: 'ahoge', hair: '#efd58c', eye: 'sharp', brow: 'thin', mouth: 'small', tilt: 6, iris: '#6fb4e0', skin: '#fff1ea', pose: 'hip', wear: { main: '#e9eef2', sub: '#7fb6dc' } },
};
/* 道の絵の、ほかの学校の6人。服は way.js が学校の色に塗る */
export const PACK = [{ style: 'messy', hair: '#33323a' }, { style: 'spiky', hair: '#8a5a3c' }, { style: 'center', hair: '#36507f', eye: 'narrow' }, { style: 'buzz', hair: '#2f2b30', skin: '#eec096', brow: 'thick' }, { style: 'wave', hair: '#c19a6b', eye: 'sharp' }, { style: 'curly', hair: '#5a3a2c', skin: '#a86d49' }];
