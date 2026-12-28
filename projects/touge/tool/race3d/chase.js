// 大会で走っている間の「抜き合い」。前の人の後ろについて、「行け！」で横に出て抜く。押した時（just・early・late・none）で、だれが前にいて終わるかが変わる。
//   scene.chase(o) → { how }。o の中身：
//   team 前から順に部員  kind 景色（world.js の PLACE）  env 天気  ab 坂（climb・tech・ほか）  crowd 沿道の人  autumn 秋
//   foes [{ id?, name, color, up, end: { just, early, late, none } }]  up=いま前にいるか、end=その押し方だと最後に前にいるか、loose=遅れた1人（順位に数えない）
//   far 遠くに見える人数  rank いまの順位  to { 押し方: 順位 }  legs [前, 後]  cost { 押し方: 脚 }  gap [前, { 押し方: 秒 }]  open すきの長さ（秒）
//   quiet 仕掛けなし（引ききるだけ）  tired 前の人が苦しい  skip 短くする  rng
//   hud は毎コマ { rank, gap, legs, sign: '' | 'look' | 'open' | 'surge', can, cut, tags }。pass(順位, 上がった) は順位が変わった時
//   scene.go() 「行け！」。1回だけ
import * as THREE from 'three';
import { V, clamp, ease, mix } from './look.js';
import { P, heading, grade } from './world.js';

const HOLD = 1.7, LATE = 1.2, SLOPE = .085; // 後ろについた時の間（m）、すきが閉じてからも押せる秒、作ってある道の坂
export function makeChase({ who, pack, cam, world, view, render, calm }) {
  let o, team, foes, far, lead0, t, clock, lead, s0, v, T0, tgo, how, rank, done, total, legs, gap, end, slow, slowed, cut, eye, tilt; const sh = new THREE.Matrix4(), un = new THREE.Matrix4();
  const put = (r, dt, more) => { const s = s0 + lead + r.x; r.s = s; r.root.position.copy(P(s, r.u)); r.root.rotation.set(-grade(s), heading(s), 0, 'YXZ'); r.root.visible = true; Object.assign(r, { speed: v, cad: 1.4, stand: 0, push: .5, yaw: 0, pitch: .03, lean: 0, sweat: 1, win: 0, thr: 0, tuck: 0, mood: { focus: .8 } }, more); r.update(dt); };
  function start(opt) {
    o = opt; const rng = o.rng || Math.random, few = k => (o.foes.filter(f => f.up === k)); let full = 0, low = 0;
    team = o.team.map(who); lead0 = !few(true).length; // lead0=自分たちが先頭。後ろを引き離す
    /* 前にいる人は、抜けない人ほど前に並べる。後ろの人は、来る順 */
    const n = f => Object.values(f.end).filter(Boolean).length, up = few(true).sort((a, b) => n(b) - n(a)), dn = few(false).sort((a, b) => n(b) - n(a));
    foes = [...up.map((f, i) => ({ f, x: 12 + (up.length - 1 - i) * 2.1, u: [.35, .15, .4][i % 3] })), ...dn.map((f, i) => ({ f, x: lead0 ? -1.7 - i * 2.2 : -12 - i * 3, u: lead0 ? [1.15, .95, 1.2][i % 3] : 1.75, back: !lead0, i }))];
    for (const e of foes) { e.r = e.f.id ? who(e.f.id) : full < 4 ? who('foe' + full++) : pack[3 + low++ % 3]; if (!e.f.id || !['kiryu', 'kamishiro'].includes(e.f.id)) e.r.dye(e.f.color); e.r.ph = foes.indexOf(e) * 1.9; }
    far = pack.slice(0, Math.min(3, o.far)); far.forEach((r, i) => { r.x = 42 + i * 2.2; r.u = [.2, -.5, .4][i]; }); team.forEach((r, i) => { r.x = -2.05 * i; r.u = lead0 ? -.55 : -.1; r.ph = i * 1.3; });
    t = clock = lead = slow = slowed = done = 0; v = 10; tgo = 99; how = 'none'; legs = o.legs[0]; gap = o.gap[0]; rank = o.rank; cut = ''; eye = null; tilt = { climb: 0, tech: .125 }[o.ab] ?? SLOPE;
    if (o.skip && !lead0) foes.forEach(e => { if (!e.back) e.x -= 5; }); T0 = o.quiet ? 1e9 : (o.skip ? 2.4 : 3.8) + rng() * (o.skip ? 1 : 2); end = o.quiet ? 4.2 : T0 + o.open + (o.skip ? 2.6 : 3.4); s0 = o.at; count();
  }
  const count = () => { total = foes.filter(e => !e.f.loose && e.f.up !== e.f.end[how]).length; };
  const shut = () => o.quiet ? t > .6 : tgo < 99 || t > T0 + o.open + LATE, can = () => !!o && !o.quiet && tgo === 99 && t < T0 + o.open + LATE; // 相手が離れてからは、もう押せない
  const sign = () => o.quiet || tgo < 99 ? '' : t > T0 - 2 && t < T0 - .9 ? 'look' : t >= T0 && t < T0 + o.open ? 'open' : t >= T0 + o.open ? 'surge' : '';
  function go() { if (!can()) return null; tgo = t; how = t < T0 ? 'early' : t < T0 + o.open ? 'just' : 'late'; end = t + (o.skip ? 3.4 : 4.6); slow = .45; count(); return how; }
  function step(raw) {
    clock += raw; slow = Math.max(0, slow - raw); const dt = raw * (slow > 0 && !calm ? .35 : 1); t += dt; const g = t - tgo, sg = sign(), hit = how === 'just', burst = o.quiet ? t > .4 : g > 0 && g < (hit ? 3 : 1.9), left = end - t;
    v += ((burst ? 14 : 10.5) - v) * dt * 2.5; lead += v * dt;
    { const to = tgo < 99 || o.quiet ? o.legs[1] - (o.cost[how] || 0) : o.legs[1]; legs += (to - legs) * Math.min(1, dt / Math.max(.4, left - 1.2)); gap += (o.gap[1][how] - gap) * Math.min(1, dt / Math.max(.4, left - 1.2)); }
    const ups = foes.filter(e => !e.back && !lead0), tail = ups.at(-1);
    for (const e of foes) {
      const stay = e.f.end[how], z = foes.indexOf(e), dead = sg === 'open' || hit && g > 0 && !stay, wob = dead ? Math.sin(clock * 3.1 + z * 2) : 0; let d = 0, surge = false, pose = null;
      if (e.back) { const go_ = left < 3.7 - e.i * .5 && stay; if (go_) { d = 6 * ease((3.7 - e.i * .5 - left) / .4) * (e.x > 3.5 ? .2 : 1); surge = true; } }
      else if (lead0) { if (!shut()) d = clamp((-1.1 - z * 2.1 - e.x) * .8, -1, 1); else if (stay) { d = e.x < 3 + (2 - z) * 1.5 ? 3.6 : .4; surge = true; } else d = hit ? -4 * ease(g / .6) : -1.2; }
      else if (!shut()) { d = sg === 'surge' ? stay ? 3.4 * ease((t - T0 - o.open) / .5) : 0 : -clamp((tail.x - HOLD) * .6, 0, 3); surge = sg === 'surge'; }
      else if (stay) { const chase = g > 0 && g < (hit ? 2 : 1.2) && e.x > 1.3; d = chase ? hit ? -2.6 : -3 : 2.8; surge = !chase; }
      else d = (hit ? -4.3 : -3.4) * ease((tgo < 99 ? g : t) / .5) * (e.x < -3.2 ? .3 : 1);
      e.x += d * dt; e.r.x = e.x; e.r.u = e.u + wob * .16;
      if (sg === 'look' && (lead0 ? z < 2 : e === tail || z === 1)) pose = lead0 ? { mood: { calm: 1 }, push: .3 } : { yaw: (e === tail ? -1 : 1) * 1.15 * ease((t - T0 + 2) / .25) * (1 - ease((t - T0 + 1.2) / .3)), mood: { calm: 1 } };
      put(e.r, dt, pose || (dead ? { pitch: .5, cad: 1.0, lean: wob * .07, push: .1, mood: { gasp: 1.2, sad: .6 } } : surge ? { stand: 1, push: 1, cad: 1.8, mood: { grit: 1 } } : { stand: ease(Math.sin(clock * .6 + z * 2) * 3 - 1.8) * (1 - ease(t / 3)) }));
      if (!e.f.loose && shut() && !e.did && e.f.up !== stay && (e.x > 0) === stay) { e.did = 1; done++; turn(Math.round(o.rank + (o.to[how] - o.rank) * done / total)); }
    }
    if (shut() && left < 1.2) turn(o.to[how]); // 画面に写っていない学校のぶん
    far.forEach((r, i) => put(r, dt, { stand: ease(Math.sin(clock * .5 + i * 2.1) * 3 - 1.6) }));
    const busy = foes.some(e => !e.back && e.x > -3.2 && !e.f.end[how]) || !hit && g < 2.4, out = lead0 ? -.55 : g > 0 && busy ? -1.45 : hit ? -.95 : -.1, beat = o.tired || !hit && g > 2 && tgo < 99, hard = o.ab === 'climb';
    team.forEach((r, i) => { r.u += ((i ? team[i - 1].u : out) - r.u) * dt * (i ? 5 : 3.2); r.x += (-(2.05 + (burst ? .25 : 0)) * i - r.x) * dt * 2; put(r, dt, burst && !(o.quiet && i) ? { stand: ease((Math.min(g, t) - i * .1) / .3), push: 1, cad: 1.95, mood: i ? { grit: 1 } : beat ? { gasp: 1.2, grit: .6 } : { shout: .7, grit: .7 } } : beat ? { pitch: .3, push: .2, mood: { gasp: 1.2, sad: .5 } } : tgo < 99 ? { mood: { gasp: .8, focus: .6 } } : hard ? { stand: i ? 0 : ease(Math.sin(clock * .8) * 3), push: .7 } : { tuck: o.ab === 'tech' ? 1 : .5 }); });
  }
  function turn(n) { if (n === rank) return; const up = n < rank; rank = n; if (up && n === o.to[how] && !slowed) { slowed = 1; slow = .5; } o.pass(n, up); }
  /* カメラ：後ろから追う → 押した瞬間だけ正面の顔 → 2列のあいだ → 抜いたら正面。同じ見せ方の中ではなめらかに寄る。先頭の時は、前から後ろの相手ごと写す */
  function shoot(dt) {
    const g = t - tgo, L = team[0], hit = how === 'just', near = foes.length ? ease((13 - (foes.filter(e => !e.back).at(-1)?.x ?? 13)) / 10) : .5, clear = !foes.some(e => !e.back && !e.f.end[how] && e.x > -1.2);
    const m = g > 0 && g < .75 || !hit && g > 2.3 && g < 3.3 || o.quiet && t < 1.3 ? 'face' : lead0 ? 'front' : g > 0 && hit && (clear && g > 1.6 || g > 3) && !foes.some(e => e.f.end.just && !e.back) ? 'front' : g > 0 && (hit || g < 2.3) ? 'pass' : 'back';
    const [ds, u, h, as, au, ah, f, roll] = m === 'face' ? [2.15, L.u - .95, 1.18, .1, L.u + .1, 1.22, 40, -.10] : m === 'front' ? [4.3, L.u + 1.0, .85, -2.2, L.u + .28, 1.0, 54, .04] : m === 'pass' ? [-4.6, -.42, 1.42, 6, -.1, .95, 66, .035] : [mix(-5.2, -3.3, near), mix(1.1, 1.0, near), mix(1.95, 1.5, near), mix(8, 4, near), .1, .95, mix(52, 56, near), 0];
    const next = [ds, u, h, as, au, ah, f, roll]; if (m !== cut || m === 'face') { cut = m; eye = next; } else eye = eye.map((x, i) => x + (next[i] - x) * Math.min(1, dt * (m === 'front' ? 9 : 3))); const [a, b, c, d, e, i, fov, ro] = eye, S0 = s0 + lead, p = P(S0 + a, b, c), at = P(S0 + d, e, i), [W, H] = view(), k = calm ? 0 : m === 'pass' ? .022 : .009;
    p.add(V(Math.sin(clock * 31) * k, Math.sin(clock * 43 + 1) * k, 0));
    // 道は坂で作ってあるので、平地と下りでは、見る側で縦にずらして平らにする
    sh.set(1, 0, 0, 0, 0, 1, tilt, 0, 0, 0, 1, 0, 0, 0, 0, 1); un.copy(sh).invert(); cam.matrixWorldAutoUpdate = false; cam.up.set(Math.sin(ro), Math.cos(ro), 0); cam.fov = W < H ? fov : fov * .72; cam.aspect = W / H; cam.clearViewOffset(); cam.updateProjectionMatrix(); cam.position.copy(p).applyMatrix4(sh); cam.updateMatrix(); cam.matrixWorld.copy(cam.matrix); /* lookAt は matrixWorld の位置から見る */ cam.lookAt(at.clone().applyMatrix4(sh)); cam.updateMatrix(); cam.matrixWorld.copy(cam.matrix); cam.matrixWorldInverse.copy(cam.matrix).invert().multiply(sh); cam.matrixWorld.copy(un).multiply(cam.matrix); world.follow(cam, P(S0, 0), un);
    // 目の前をふさぐ人と、カメラの後ろにいる人は描かない（後ろは重さのため）
    const fw = at.sub(p).normalize(); for (const r of [...foes.map(e => e.r), ...far, ...team]) { const q = r.root.position.clone().sub(p); if (r !== L && Math.hypot(q.x, q.z) < .75 || q.dot(fw) < -.9) r.root.visible = false; }
    return calm ? 0 : m === 'face' ? (g < 1 || o.quiet ? .9 : 0) : m === 'pass' && g < 3 || o.quiet ? .7 : .22;
  }
  const spot = e => { const [W, H] = view(), r = e.r, away = r.root.position.distanceTo(V().setFromMatrixPosition(cam.matrixWorld)), q = r.head().clone().add(V(0, .42, 0)).project(cam), lastUp = e === foes.filter(x => !x.back).at(lead0 ? 0 : -1), sg = lastUp ? sign() : ''; return { name: e.f.name, color: e.f.color, loose: !!e.f.loose, sign: sg, x: (q.x + 1) / 2 * W, y: (1 - q.y) / 2 * H, on: r.root.visible && q.z < 1 && Math.abs(q.x) < 1.05 && cut !== 'face' && (!!sg || (cut === 'front' ? lead0 && lastUp : tgo < 99 || e.back ? away < 8 : lastUp)), far: away }; };
  /* 1こま。終わったら true */
  function frame(dt) { step(dt); const n = shoot(dt); render(n, dt, [...team, ...foes.map(e => e.r)]); o.hud({ t, rank, gap: Math.round(gap), legs: Math.round(Math.max(0, legs)), sign: sign(), lead: lead0, can: can(), cut, tags: foes.map(spot) }); return t >= end; }
  function close() { cam.matrixWorldAutoUpdate = true; world.follow(cam, cam.position); }
  return { start, go, frame, close, result: () => ({ how }), get at() { return { t, T0, open: o?.open, quiet: !!o?.quiet, end, x: foes.map(e => +e.x.toFixed(1)) }; } };
}
