// 大会で走っている間の「抜き合い」。前の学校の後ろについて、「行け！」で横に出て抜く。筋書きは無く、押した時で結果が変わる。
//   scene.chase({ team: [前から順に部員], foes: [{ id, name }]（前から3人）, back: { id, name }, ahead: 前の集団より上にいる人数, legs, env, rng, hud, pass, over })
//   scene.go()  「行け！」。1回だけ。すきの前＝early、すき＝just、相手が踏み直したあと＝late、押さない＝none
//   hud は毎コマ { rank, gap, legs, sign: '' | 'look' | 'open' | 'surge', tags }。pass(順位, 上がった) は順位が変わった時。over({ how, rank, legs })
import { V, clamp, ease, mix } from './look.js';
import { P, heading, grade } from './world.js';

const OPEN = 1.15, HOLD = 1.7; // すきの長さ（秒）、後ろについた時の間（m）
export function makeChase({ who, pack, cam, world, view, render, calm }) {
  let o, team, foes, back, far, t, clock, lead, s0, v, T0, tgo, how, rank, legs, end, slow, slowed, cut, eye;
  const X = r => r.x, put = (r, dt, more) => { const s = s0 + lead + r.x; r.root.position.copy(P(s, r.u)); r.root.rotation.set(-grade(s), heading(s), 0, 'YXZ'); r.root.visible = true; Object.assign(r, { speed: v, cad: 1.4, stand: 0, push: .5, yaw: 0, pitch: .03, lean: 0, sweat: 1, win: 0, thr: 0, tuck: 0, mood: { focus: .8 } }, more); r.update(dt); };
  function start(opt) {
    o = opt; const rng = o.rng || Math.random; team = o.team.map(who); foes = o.foes.map(f => who(f.id)); back = who(o.back.id); far = pack.slice(0, Math.min(3, o.ahead));
    team.forEach((r, i) => { r.x = -2.05 * i; r.u = -.1; r.ph = i * 1.3; }); foes.forEach((r, i) => { r.x = 12 + [4.2, 2.1, 0][i]; r.u = [.35, .15, .4][i]; r.ph = i * 1.9; }); back.x = -14; back.u = 1.75; far.forEach((r, i) => { r.x = 42 + i * 2.2; r.u = [.2, -.5, .4][i]; });
    t = clock = lead = slow = slowed = 0; v = 10; tgo = 99; how = 'none'; legs = o.legs; T0 = 4.3 + rng() * 2.2; end = T0 + OPEN + 3.8; s0 = 12 + Math.floor(rng() * 3) * 70; rank = o.ahead + 4; cut = ''; eye = null;
  }
  const sign = () => t > 2.5 && t < 3.6 && t < tgo ? 'look' : t >= T0 && t < T0 + OPEN && (tgo > t || how === 'just') ? 'open' : t >= T0 + OPEN && how !== 'just' || how === 'early' && t > tgo + .9 ? 'surge' : '';
  const can = () => !!o && tgo === 99 && t < T0 + OPEN + 1.2; // 相手が離れてからは、もう押せない
  function go() { if (!can()) return null; tgo = t; how = t < T0 ? 'early' : t < T0 + OPEN ? 'just' : 'late'; end = t + (how === 'just' ? 4.8 : 5.2); slow = .45; return how; }
  function step(raw) {
    clock += raw; slow = Math.max(0, slow - raw); const dt = raw * (slow > 0 && !calm ? .35 : 1); t += dt; const g = t - tgo, sg = sign(), burst = g > 0 && g < (how === 'just' ? 3 : 1.9);
    v += ((burst ? 14 : 10.5) - v) * dt * 2.5; lead += v * dt; legs -= dt * (burst ? { just: 5, early: 13, late: 9 }[how] : 1.2);
    // 前の3人との間。押す前は後ろにつくまで詰まり、押したあとは結果で変わる
    const tail = foes[2].x;
    foes.forEach((r, i) => {
      let d = -clamp((tail - HOLD) * .7, 0, 3); if (g > 0) d = how === 'just' ? -4.3 * ease(g / .5) * (foes[0].x < -3 ? .3 : 1) : how === 'early' ? g < 1.3 ? -4.4 * ease(g / .5) : i === 2 && r.x < 1.5 ? -1.6 : 2.8 : g < .9 ? -1.8 : 2.6; else if (sg === 'surge') d = 3.4 * ease((t - T0 - OPEN) / .5);
      r.x += d * dt; const near = 1 - ease(t / 3), dead = sg === 'open' || how === 'just' && g > 0, wob = dead ? Math.sin(clock * 3.1 + i * 2) : 0; r.u += (([.35, .15, .4][i] + wob * .16) - r.u) * dt * 3;
      put(r, dt, sg === 'look' && i ? { yaw: (i === 2 ? -1 : 1) * 1.15 * ease((t - 2.5) / .25) * (1 - ease((t - 3.3) / .3)), mood: { calm: 1 } } : dead ? { pitch: .5, cad: 1.0, lean: wob * .07, push: .1, mood: { gasp: 1.2, sad: .6 } } : sg === 'surge' ? { stand: 1, push: 1, cad: 1.8, mood: { grit: 1 } } : { stand: ease(Math.sin(clock * .6 + i * 2) * 3 - 1.8) * near });
    });
    // しくじると、後ろの学校に横から抜かれる
    const rush = how !== 'just' && t > end - 3.3; if (rush) back.x += 5.2 * ease((t - end + 3.3) / .5) * (back.x > 4 ? .2 : 1) * dt; put(back, dt, rush ? { stand: 1, push: 1, cad: 1.8, mood: { grit: 1 } } : {});
    far.forEach((r, i) => put(r, dt, { stand: ease(Math.sin(clock * .5 + i * 2.1) * 3 - 1.6) }));
    const out = g > 0 && foes[0].x > -3.2 && (how === 'just' || g < 2.4) ? -1.45 : how === 'just' ? -.95 : -.1; const beat = how !== 'just' && g > 2;
    team.forEach((r, i) => { r.u += ((i ? team[i - 1].u : out) - r.u) * dt * (i ? 5 : 3.2); r.x += (-(2.05 + (burst ? .25 : 0)) * i - r.x) * dt * 2; put(r, dt, burst ? { stand: ease((g - i * .1) / .3), push: 1, cad: 1.95, mood: i ? { grit: 1 } : { shout: .7, grit: .7 } } : beat ? { pitch: .3, push: .2, mood: { gasp: 1.2, sad: .5 } } : g > 0 ? { mood: { gasp: .8, focus: .6 } } : { push: .5 }); });
    const n = o.ahead + 1 + foes.filter(r => X(r) > 0).length + (back.x > 0 ? 1 : 0); if (n !== rank) { const up = n < rank; rank = n; if (up && n === o.ahead + 1 && !slowed) { slowed = 1; slow = .5; } o.pass(n, up); }
  }
  /* カメラ：後ろから追う → 押した瞬間だけ横顔 → 2列のあいだ → 抜いたら正面。同じ見せ方の中ではなめらかに寄る */
  function shoot(dt) {
    const g = t - tgo, L = team[0], near = ease((16 - foes[2].x) / 12), m = g > 0 && g < .75 || how !== 'just' && g > 2.3 && g < 3.3 ? 'face' : how === 'just' && foes[0].x < -1.2 ? 'front' : g > 0 && (how === 'just' || g < 2.3) ? 'pass' : 'back';
    const [ds, u, h, as, au, ah, f, roll] = m === 'face' ? [2.15, L.u - .95, 1.18, .1, L.u + .1, 1.22, 40, -.10] : m === 'front' ? [4.3, L.u + 1.0, .85, -2.2, L.u + .28, 1.0, 54, .04] : m === 'pass' ? [-4.6, -.42, 1.42, 6, -.1, .95, 66, .035] : [mix(-5.2, -3.3, near), mix(1.1, 1.0, near), mix(1.95, 1.5, near), mix(8, 4, near), .1, .95, mix(52, 56, near), 0];
    const go_ = [ds, u, h, as, au, ah, f, roll]; if (m !== cut || m === 'face') { cut = m; eye = go_; } else eye = eye.map((x, i) => x + (go_[i] - x) * Math.min(1, dt * (m === 'front' ? 9 : 3))); const [a, b, c, d, e, i, fov, ro] = eye, S0 = s0 + lead, p = P(S0 + a, b, c), k = calm ? 0 : m === 'pass' ? .022 : .009, q = clock;
    p.add(V(Math.sin(q * 31) * k, Math.sin(q * 43 + 1) * k, 0)); const at = P(S0 + d, e, i), [W, H] = view(); cam.position.copy(p); cam.up.set(Math.sin(ro), Math.cos(ro), 0); cam.fov = W < H ? fov : fov * .72; cam.aspect = W / H; cam.clearViewOffset(); cam.updateProjectionMatrix(); cam.lookAt(at); cam.updateMatrixWorld(true); world.follow(cam, P(S0, 0));
    // 目の前をふさぐ人と、カメラの後ろにいる人は描かない（後ろは重さのため）
    const fw = at.clone().sub(p).normalize(); for (const r of [...foes, back, ...far, ...team]) { const q = r.root.position.clone().sub(p); if (r !== L && Math.hypot(q.x, q.z) < .75 || q.dot(fw) < -.9) r.root.visible = false; }
    return calm ? 0 : m === 'face' ? (g < 1 ? .9 : 0) : m === 'pass' && g < 3 ? .7 : .22;
  }
  const spot = (r, name, sg = '') => { const [W, H] = view(), q = r.head().clone().add(V(0, .42, 0)).project(cam); return { name, sign: sg, x: (q.x + 1) / 2 * W, y: (1 - q.y) / 2 * H, on: r.root.visible && q.z < 1 && Math.abs(q.x) < 1.05, far: r.root.position.distanceTo(cam.position) }; };
  /* 1こま。終わったら true */
  function frame(dt) { step(dt); render(shoot(dt)); const sg = sign(), next = foes.map(X).filter(x => x > 0); o.hud({ t, rank, legs: Math.max(0, legs), sign: tgo < 99 ? '' : sg, how, pressed: tgo < 99, can: can(), gap: (next.length ? Math.min(...next) : 42) / 10, tags: [...foes.map((r, i) => { const e = spot(r, o.foes[i].name, i === 2 && tgo > t ? sg : ''); e.on &&= tgo < t ? e.far < 7 : i === 2; return e; }), spot(back, o.back.name)], cut }); return t >= end; }
  return { start, go, frame, result: () => ({ how, rank, legs: Math.round(Math.max(0, legs)) }), get at() { return { t, T0, x: foes.map(X), back: back.x }; } };
}
