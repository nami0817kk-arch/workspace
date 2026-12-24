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
