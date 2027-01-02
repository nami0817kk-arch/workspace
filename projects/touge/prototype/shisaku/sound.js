// 音。曲も効果音もその場で合成する（素材ファイルなし）。Sound.bgm('month'|'race'|'climb'|'result'|null) / Sound.se(名前) / Sound.ride({...})
// iPhone の消音スイッチに従い、ほかのアプリの音楽を止めない（audioSession を ambient にする）
(function () {
  'use strict';
  const hz = n => 440 * 2 ** ((n - 69) / 12);
  /* ---------- 曲：和音（下からの音の番号）と旋律（8分音符ごと。0は休み） ---------- */
  const SONGS = {
    month: { bpm: 88, vol: .5, chords: [[55, 59, 62, 67], [54, 57, 62, 66], [52, 55, 59, 64], [48, 55, 60, 64]], arp: [0, 1, 2, 3, 2, 1, 2, 1], drum: '',
      tune: [74, 0, 0, 71, 0, 0, 67, 0, 69, 0, 0, 66, 0, 0, 62, 0, 67, 0, 0, 71, 0, 0, 74, 0, 76, 0, 74, 0, 72, 0, 71, 0, 74, 0, 0, 79, 0, 0, 78, 0, 74, 0, 0, 69, 0, 0, 0, 0, 71, 0, 0, 67, 0, 0, 64, 0, 67, 0, 0, 0, 0, 0, 0, 0] },
    race: { bpm: 132, vol: .5, chords: [[52, 55, 59, 64], [48, 55, 60, 64], [55, 59, 62, 67], [50, 57, 62, 66]], arp: [0, 2, 1, 2, 3, 2, 1, 2], drum: 'k.h.s.h.', bass: 1,
      tune: [76, 0, 0, 74, 0, 0, 71, 0, 72, 0, 0, 0, 0, 0, 0, 0, 74, 0, 0, 71, 0, 0, 67, 0, 69, 0, 0, 0, 0, 0, 0, 0, 76, 0, 0, 79, 0, 0, 78, 0, 76, 0, 0, 0, 74, 0, 72, 0, 74, 0, 0, 71, 0, 0, 74, 0, 78, 0, 0, 0, 0, 0, 0, 0] },
    climb: { bpm: 152, vol: .6, chords: [[45, 57, 60, 64], [41, 57, 60, 65], [48, 55, 60, 64], [43, 55, 59, 62]], arp: [0, 1, 2, 3, 0, 1, 2, 3], drum: 'khshkhsh', bass: 1, pad: 1,
      tune: [81, 0, 0, 79, 0, 0, 76, 0, 77, 0, 0, 76, 0, 0, 72, 0, 79, 0, 0, 76, 0, 0, 79, 0, 83, 0, 0, 0, 81, 0, 79, 0, 84, 0, 0, 83, 0, 0, 81, 0, 81, 0, 0, 79, 0, 0, 77, 0, 79, 0, 0, 84, 0, 0, 88, 0, 86, 0, 0, 0, 0, 0, 83, 0] },
    result: { bpm: 96, vol: .5, chords: [[48, 55, 60, 64], [53, 57, 60, 65], [57, 60, 64, 69], [55, 59, 62, 67]], arp: [0, 1, 2, 3, 2, 3, 2, 1], drum: '', pad: 1,
      tune: [79, 0, 76, 0, 72, 0, 76, 0, 77, 0, 0, 0, 81, 0, 0, 0, 76, 0, 72, 0, 69, 0, 72, 0, 74, 0, 0, 0, 0, 0, 0, 0] },
  };
  /* ctx を渡すと音の出口一式を作る（点検では録音用の ctx を渡す） */
  function rig(ctx) {
    const out = ctx.createDynamicsCompressor(), music = ctx.createGain(), fx = ctx.createGain(); music.connect(out); fx.connect(out); out.connect(ctx.destination);
    const hiss = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate), h = hiss.getChannelData(0); for (let i = 0; i < h.length; i++) h[i] = Math.random() * 2 - 1;
    const env = (to, t, v, a, d) => { const g = ctx.createGain(); g.gain.setValueAtTime(.0001, t); g.gain.linearRampToValueAtTime(v, t + a); g.gain.exponentialRampToValueAtTime(.0001, t + a + d); g.connect(to); return g; };
    const tone = (to, t, f, v, d, type = 'triangle', a = .006, end = f) => { const o = ctx.createOscillator(); o.type = type; o.frequency.setValueAtTime(f, t); if (end !== f) o.frequency.exponentialRampToValueAtTime(end, t + a + d); o.connect(env(to, t, v, a, d)); o.start(t); o.stop(t + a + d + .02); };
    const noise = (to, t, v, d, type, f, q = 1, a = .003, end = f) => { const s = ctx.createBufferSource(), b = ctx.createBiquadFilter(); s.buffer = hiss; b.type = type; b.Q.value = q; b.frequency.setValueAtTime(f, t); if (end !== f) b.frequency.exponentialRampToValueAtTime(end, t + a + d); s.connect(b); b.connect(env(to, t, v, a, d)); s.start(t, Math.random()); s.stop(t + a + d + .02); };
    /* 8分音符1つぶんを鳴らす */
    function step(song, i, t, to) {
      const L = 30 / song.bpm, bar = Math.floor(i / 8), c = song.chords[bar % 4], k = i % 8;
      tone(to, t, hz(c[song.arp[k]] + 12), .1, .5); tone(to, t, hz(c[song.arp[k]] + 24), .025, .25, 'sine');
      if (k === 0) { tone(to, t, hz(c[0] - 12), .2, L * 7, 'sine', .02); if (song.pad) c.forEach(n => tone(to, t, hz(n), .035, L * 7.5, 'sawtooth', L * 1.5)); }
      if (song.bass) tone(to, t, hz(c[0] - 12 + (k === 6 ? 12 : 0)), .14, L * .8, 'triangle');
      const n = song.tune[i % song.tune.length]; if (n) { tone(to, t, hz(n), .13, .9, 'triangle', .012); tone(to, t + .004, hz(n) * 1.004, .05, .7, 'sine', .02); }
      const d = song.drum[k]; if (d === 'k') tone(to, t, 130, .5, .16, 'sine', .002, 42); if (d === 's') { noise(to, t, .16, .12, 'highpass', 1400); tone(to, t, 190, .14, .08); } if (d === 'h') noise(to, t, .05, .04, 'highpass', 7000);
      return L;
    }
    const SE = {
      tap: t => tone(fx, t, 620, .12, .05, 'triangle', .002, 880),
      grow: t => [72, 76, 79].forEach((n, i) => tone(fx, t + i * .06, hz(n), .13, .22)),
      good: t => [67, 72, 76, 79].forEach((n, i) => tone(fx, t + i * .075, hz(n), .16, .35)),
      bad: t => [60, 56, 51].forEach((n, i) => tone(fx, t + i * .13, hz(n), .16, .35)),
      kick: t => { tone(fx, t, 95, .7, .22, 'sine', .002, 38); noise(fx, t, .3, .3, 'bandpass', 500, .7, .004, 2600); },
      heart: t => { tone(fx, t, 62, .55, .11, 'sine', .004, 40); tone(fx, t + .19, 54, .4, .12, 'sine', .004, 36); },
      breath: t => { noise(fx, t, .13, .3, 'bandpass', 900, 1.2, .16, 1700); noise(fx, t + .5, .16, .36, 'bandpass', 1300, 1.1, .08, 500); },
      bell: t => [0, .11, .24, .33].forEach(d => [812, 1187, 1610].forEach((f, i) => tone(fx, t + d, f * (1 + Math.random() * .01), .045 / (i + 1), .16, 'square', .001))),
      skill: t => { [76, 83, 88, 95].forEach((n, i) => tone(fx, t + i * .05, hz(n), .15, .5)); noise(fx, t, .12, .5, 'highpass', 5000); },
      start: t => { tone(fx, t, 880, .16, .5, 'square', .002); },
    };
    return { music, fx, hiss, step, SE, noise };
  }

  let ctx = null, R = null, on = { bgm: 1, se: 1 }, now = null, idx = 0, next = 0, bus = null, loop = null, beat = 0, puff = 0, bell = 0;
  const buzz = k => { if (window.Haptic) window.Haptic.postMessage(k); };
  const live = () => ctx && ctx.state === 'running';
  function wake() { // 音は、最初に画面を触るまで出せない（iPhone の決まり）
    if (!ctx) {
      const A = window.AudioContext || window.webkitAudioContext; if (!A) return;
      try { if (navigator.audioSession) navigator.audioSession.type = 'ambient'; ctx = new A(); R = rig(ctx); } catch (e) { console.error(e); ctx = null; return; }
      level(); setInterval(tick, 60);
    }
    if (ctx.state !== 'running' && !document.hidden) ctx.resume();
  }
  const level = () => { if (R) { R.music.gain.setTargetAtTime(on.bgm ? 1 : 0, ctx.currentTime, .08); R.fx.gain.setTargetAtTime(on.se ? 1 : 0, ctx.currentTime, .03); } };
  function tick() {
    if (!live() || !now) return;
    if (!bus) { bus = ctx.createGain(); bus.gain.setValueAtTime(.0001, ctx.currentTime); bus.gain.linearRampToValueAtTime(SONGS[now].vol, ctx.currentTime + .7); bus.connect(R.music); idx = 0; next = ctx.currentTime + .08; }
    if (next < ctx.currentTime - .5) next = ctx.currentTime + .05;        // 裏に回って戻ったとき、たまった分を一度に鳴らさない
    while (next < ctx.currentTime + .22) next += R.step(SONGS[now], idx++, next, bus);
  }
  function bgm(name) {
    if (name === now) return; now = name;
    if (bus) { const b = bus; b.gain.cancelScheduledValues(ctx.currentTime); b.gain.setTargetAtTime(0, ctx.currentTime, .15); setTimeout(() => b.disconnect(), 1200); bus = null; }
  }
  /* 走っている音。v=速さ legs=残りの脚 left=ゴールまでの割合(0〜1、無ければ null)。null で止める */
  function ride(o) {
    if (!live()) return; const t = ctx.currentTime;
    if (!o) { if (loop) { loop.g.gain.setTargetAtTime(0, t, .12); loop.c.gain.setTargetAtTime(0, t, .2); const l = loop; setTimeout(() => { l.s.stop(); l.k.stop(); l.g.disconnect(); l.c.disconnect(); }, 1200); loop = null; } return; }
    if (!loop) {
      const mk = (type, f, q) => { const s = ctx.createBufferSource(), b = ctx.createBiquadFilter(), g = ctx.createGain(); s.buffer = R.hiss; s.loop = true; b.type = type; b.frequency.value = f; b.Q.value = q; g.gain.value = 0; s.connect(b); b.connect(g); g.connect(R.fx); s.start(); return { s, b, g }; };
      const w = mk('bandpass', 700, 1.6), c = mk('bandpass', 1100, .5); loop = { s: w.s, b: w.b, g: w.g, k: c.s, c: c.g }; beat = puff = t; bell = t + 1;
    }
    loop.b.frequency.setTargetAtTime(380 + o.v * 95, t, .2); loop.g.gain.setTargetAtTime(.05 + o.v * .008, t, .2);
    loop.c.gain.setTargetAtTime(o.left == null ? 0 : Math.max(0, .75 - o.left) * .26, t, .3);
    if (o.legs < 30 && t > beat) { R.SE.heart(t); beat = t + .55 + o.legs * .012; }
    if (o.legs < 55 && t > puff) { R.SE.breath(t); puff = t + 1.05 + o.legs * .012; }
    if (o.left != null && o.left < .45 && t > bell) { R.SE.bell(t); bell = t + .55 + Math.random() * .9; }
  }
  const HARD = { kick: 'heavy', good: 'medium', bad: 'medium', start: 'medium', grow: 'light' };
  function se(k) { if (on.se) buzz(HARD[k] || 'tap'); if (live()) R.SE[k](ctx.currentTime + .005); }
  /* 仕掛けた瞬間：曲が消えて、踏み込む音だけが鳴る */
  function hush() { se('kick'); if (!bus) return; const t = ctx.currentTime, g = bus.gain, v = SONGS[now].vol; g.cancelScheduledValues(t); g.setTargetAtTime(.0001, t, .03); g.setTargetAtTime(v, t + 1.1, .25); }
  /* 大事な一言の間だけ、曲を小さくする */
  function dim(low) { if (bus) bus.gain.setTargetAtTime(SONGS[now].vol * (low ? .25 : 1), ctx.currentTime, .12); }
  if (typeof document !== 'undefined') {
    ['touchend', 'click'].forEach(e => document.addEventListener(e, wake, true));
    document.addEventListener('visibilitychange', () => { if (!ctx) return; if (document.hidden) ctx.suspend(); else ctx.resume(); });
  }
  window.Sound = { set(o) { on = { bgm: o.bgm, se: o.se }; level(); }, bgm, se, ride, hush, dim, rig, SONGS, get state() { return { ctx: ctx && ctx.state, now, playing: !!bus, idx, riding: !!loop }; } };
})();
