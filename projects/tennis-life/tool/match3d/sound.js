// 音。録音（CC0。出どころは sfx/README.md）を、打つ強さと場所で鳴らし分ける。
import hit1 from './sfx/hit1.mp3'; import hit2 from './sfx/hit2.mp3'; import hit3 from './sfx/hit3.mp3'; import big1 from './sfx/big1.mp3'; import big2 from './sfx/big2.mp3'; import smash from './sfx/smash.mp3';
import bounce1 from './sfx/bounce1.mp3'; import bounce2 from './sfx/bounce2.mp3'; import cheer from './sfx/cheer.mp3'; import murmur from './sfx/murmur.mp3'; import clap from './sfx/clap.mp3';

const RAW = { hit1, hit2, hit3, big1, big2, smash, bounce1, bounce2, cheer, murmur, clap }, BUF = {};
let ac, out, bed, mute = false, crowd = false;
function wake() {
  if (!ac) {
    ac = new AudioContext(); out = ac.createGain(); out.connect(ac.destination);
    for (const [k, v] of Object.entries(RAW)) ac.decodeAudioData(v.slice().buffer).then(b => { BUF[k] = b; if (k === 'murmur') ambience(crowd); }, () => {});
  }
  if (ac.state === 'suspended') ac.resume();
}
function play(name, vol, { rate = 1, pan = 0, tone = 0 } = {}) {
  if (mute) return; try {
    wake(); const b = BUF[name]; if (!b) return; const s = ac.createBufferSource(), g = ac.createGain(); s.buffer = b; s.playbackRate.value = rate; g.gain.value = vol; let end = s;
    // 遠い打球はこもらせる
    if (tone) { const f = ac.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = tone; end = end.connect(f); }
    if (pan && ac.createStereoPanner) { const p = ac.createStereoPanner(); p.pan.value = Math.max(-.7, Math.min(.7, pan)); end = end.connect(p); }
    end.connect(g).connect(out); s.start();
  } catch { /* 音が出せない環境 */ }
}
const any = (...a) => a[Math.floor(Math.random() * a.length)], wob = () => .95 + Math.random() * .1;
// far は奥（相手側）の打球か。x は画面の横位置
export const strike = (power = 0, far = false, x = 0) => play(power > 1 ? 'smash' : power ? any('big1', 'big2') : any('hit1', 'hit2', 'hit3'), (far ? .42 : .8) * (power > 1 ? .9 : 1), { rate: wob(), pan: -x / 8, tone: far ? 3800 : 0 });
export const bounce = (far = false, x = 0) => play(any('bounce1', 'bounce2'), far ? .25 : .5, { rate: wob(), pan: -x / 8, tone: far ? 4200 : 0 });
export const roar = (v = 1) => play(v > .6 ? 'cheer' : 'clap', v * .9, { rate: .97 + Math.random() * .06 });
// 必殺技の音。録音は使わず、その場で作る。level は 0〜2 の段階
let hiss;
function noise(at, len, vol, type, from, to, q = 1) {
  if (!hiss) { hiss = ac.createBuffer(1, ac.sampleRate * 2, ac.sampleRate); const d = hiss.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; }
  const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain(); s.buffer = hiss; s.loop = true; f.type = type; f.Q.value = q;
  f.frequency.setValueAtTime(from, at); f.frequency.exponentialRampToValueAtTime(to, at + len);
  g.gain.setValueAtTime(.0001, at); g.gain.exponentialRampToValueAtTime(vol, at + len * .35); g.gain.exponentialRampToValueAtTime(.0001, at + len);
  s.connect(f).connect(g).connect(out); s.start(at); s.stop(at + len);
}
function tone(at, len, vol, from, to = from, type = 'sine') {
  const o = ac.createOscillator(), g = ac.createGain(); o.type = type; o.frequency.setValueAtTime(from, at); o.frequency.exponentialRampToValueAtTime(to, at + len);
  g.gain.setValueAtTime(.0001, at); g.gain.exponentialRampToValueAtTime(vol, at + .012); g.gain.exponentialRampToValueAtTime(.0001, at + len); o.connect(g).connect(out); o.start(at); o.stop(at + len);
}
const ARTS = {
  runningWinner: (t, n) => { noise(t, 1.5, .5, 'lowpass', 300, 1800); for (let i = 0; i < 8 + n * 5; i++) noise(t + .2 + Math.random() * 1.1, .05, .3, 'highpass', 2500, 3500); },
  untouchable: (t, n) => { for (let i = 0; i < 5 + n * 3; i++) tone(t + i * .11, .55, .13, 2600 - i * 130, 1300 - i * 60); noise(t, .9, .18, 'bandpass', 5000, 900, 2); },
  stepIn: (t, n) => { for (let i = 0; i < 3 + n; i++) tone(t + .1 + i * .24, .4, .28 / (1 + i * .5), 420 + i * 90, 1150 + i * 120); noise(t + .35, 1, .12, 'lowpass', 900, 300); },
  backFlash: (t, n) => { for (let i = 0; i < 2 + n; i++) { noise(t + i * .17, .26, .6, 'bandpass', 900, 6500, 3); tone(t + .1 + i * .17, .7, .07, 3300 + i * 420); } },
  impossibleGet: (t, n) => { for (let i = 0; i < 3 + n; i++) noise(t + i * .28, .6, .5, 'bandpass', i % 2 ? 1500 : 450, i % 2 ? 500 : 1900, 5); },
  twentyBalls: (t, n) => { for (let i = 0; i < 2 + n; i++) noise(t + i * .42, 1.1, .6, 'lowpass', 160, 1300 + n * 300); tone(t, 1.6, .3, 62, 48); },
  fingertip: (t, n) => { [1760, 2217, 2637, 3520, 4435].slice(0, 3 + n).forEach((f, i) => tone(t + i * .16, 1.1, .11, f)); },
  deepBreath: (t, n) => { for (let i = 0; i < 2 + n; i++) { tone(t + i * .5, .2, .7, 72, 46); tone(t + .17 + i * .5, .18, .45, 62, 42); } },
};
export function art(shot, level = 0) {
  if (mute) return; try {
    wake(); const t = ac.currentTime + .03; ARTS[shot]?.(t, level);
    // 名前が出る瞬間のひと打ち。静かな技には付けない
    if (shot !== 'deepBreath' && shot !== 'fingertip') { tone(t + .42 + level * .05, .5, .8, 120, 38); noise(t + .42 + level * .05, .3, .3, 'lowpass', 2400, 200); }
  } catch { /* 音が出せない環境 */ }
}
// 必殺技の球が出る・落ちる音
export function boom() { if (mute) return; try { wake(); const t = ac.currentTime; tone(t, .55, .9, 130, 34); noise(t, .45, .5, 'lowpass', 2600, 140); } catch { /* 音が出せない環境 */ } }
export function ambience(on) {
  crowd = on; if (bed) { try { bed.stop(); } catch { /* 済み */ } bed = null; }
  if (!on || mute || !BUF.murmur) return; bed = ac.createBufferSource(); const g = ac.createGain(); g.gain.value = .16; bed.buffer = BUF.murmur; bed.loop = true; bed.loopStart = .3; bed.loopEnd = 6.6; bed.connect(g).connect(out); bed.start();
}
export function silence(m) { mute = m; if (m) ambience(false); }
// 客のざわめきなしで、打つ音だけ用意する
export function ready() { if (!mute) try { wake(); } catch { /* 音が出せない環境 */ } }
export function start() { if (!mute) try { wake(); ambience(true); } catch { /* 音が出せない環境 */ } }

// 確かめ用
export const loaded = () => ({ state: ac?.state, files: Object.fromEntries(Object.entries(BUF).map(([k, b]) => [k, { s: +b.duration.toFixed(2), peak: +b.getChannelData(0).reduce((m, x) => Math.max(m, Math.abs(x)), 0).toFixed(2) }])) });
