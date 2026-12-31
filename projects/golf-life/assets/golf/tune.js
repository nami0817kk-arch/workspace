'use strict';
// 曲と人の声。中身は bgm_*.js（tool/golf/music.py）と voice_*.js（tool/golf/voice.py）。鳴らす口（AC・out・wake）は game.js
const BGM = {}, VOICE = {}, TUNES = ['day', 'sea', 'calm', 'day', 'hill', 'hill', 'calm', 'sea', 'calm', 'day', 'sea', 'calm', 'hill', 'calm', 'hill', 'calm', 'hill', 'calm', 'day', 'sea', 'sea', 'calm', 'hill', 'sea', 'calm', 'hill', 'day', 'sea', 'hill', 'calm', 'calm', 'day', 'sea', 'hill', 'day', 'sea', 'day', 'hill', 'calm', 'hill', 'calm', 'day', 'sea', 'calm', 'hill', 'sea', 'day', 'calm', 'sea', 'hill']; // HOLES のコースの並び
const files = {}, grab = f => files[f] ??= new Promise(ok => { const s = document.createElement('script'); s.src = f + '.js'; s.onload = s.onerror = ok; document.head.append(s); });
const decode = d => new Promise((ok, no) => AC.decodeAudioData(Uint8Array.from(atob(d), c => c.charCodeAt(0)).buffer, ok, no));
let tune = null, talkTill = 0, soft_;
// 曲・声・歓声の通り道。重なって割れないよう、ここだけ山を抑える（打球音は頭がつぶれるので通さない）
function soft() { if (!soft_) { soft_ = AC.createDynamicsCompressor(); soft_.threshold.value = -12; soft_.ratio.value = 8; soft_.attack.value = .004; soft_.release.value = .2; soft_.connect(out()); } return soft_; }
function stopTune(t = .5) { if (tune?.g) { tune.g.gain.setTargetAtTime(0, AC.currentTime, t / 3); tune.n.stop(AC.currentTime + t * 2); } tune = null; }
async function playTune(name, once) {
  if (tune?.name === name) return; const my = { name, once }; try {
    if (AC) stopTune(); tune = my; await grab('bgm_' + (once ? 'end' : name)); if (tune !== my || !BGM[name]) return;
    wake(); const buf = await decode(BGM[name]); if (tune !== my) return;
    const n = my.n = AC.createBufferSource(), g = my.g = AC.createGain(); n.buffer = buf; g.gain.value = 0; n.connect(g).connect(soft());
    if (!once) { n.loop = true; n.loopStart = .1; n.loopEnd = .1 + +BGM[name + 'Len']; } n.start(0, once ? 0 : .1); // 前後に重ねてあるので、.1秒からちょうど1周で切れ目なく戻る
  } catch { }
}
// 毎こま。人が話すあいだは下げ、勝負の1打では消す
function mixTune(hush) { if (tune?.g) tune.g.gain.setTargetAtTime(hush ? 0 : (tune.once ? .5 : .3) * (AC.currentTime < talkTill ? .5 : 1), AC.currentTime, hush ? .3 : .15); }
const heard = {}; let talker = null;
// who：体の名前か 'crowd'。無い声は鳴らないだけ。人の声は1つずつ（次が来たら前を止める）
async function voice(who, key, v = .9, at = 0) {
  const d = VOICE[who]?.[key]; if (!d) return false; try {
    wake(); const t = AC.currentTime + at, buf = await (heard[who + key] ??= decode(d)), n = AC.createBufferSource(), g = AC.createGain(), one = who !== 'crowd';
    n.buffer = buf; g.gain.value = v; n.connect(g).connect(soft()); n.start(max(t, AC.currentTime));
    if (one) { try { talker?.stop(max(t, AC.currentTime)); } catch { } talker = n; } talkTill = max(talkTill, t + buf.duration); return true;
  } catch { return false; }
}
document.addEventListener('visibilitychange', () => { if (AC) document.hidden ? AC.suspend() : AC.resume(); });
