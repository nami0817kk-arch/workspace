// 立体の試合を、アプリと同じ順（裏で用意 → 試合 → 次へ）で最後まで回す。画面なしの Chrome か Edge を使い、CI でも回る。
// node tool/golf/app.js [回数] [種] [何番目/いくつに分けて] [設定の json]   設定は cups.dart の出力（省けば、下の CASES）。分け方の後ろに ! を付けると、1度も描かない
// 時計はにせもので、絵は描かないので、1大会が数秒。でたらめな操作（続けて押す・指を取り消す・クラブを替える）を混ぜ、止まったら落とす。途中で抜けて開き直し、同じ打数・旗・風から続くかも見る。
const fs = require('fs'), os = require('os'), http = require('http'), path = require('path'), { spawn, execFileSync } = require('child_process');
const root = path.join(__dirname, '../../assets/golf'), [times = 1, seed = 1, part = '0/1', file] = process.argv.slice(2), given = file ? fs.readFileSync(file, 'utf8') : 'null';

// ページの中で、最初に動くもの。時計を差し替える
function before() {
  window.msgs = []; window.errs = []; onerror = (m, s, l) => { errs.push(`${m} ${s}:${l}`); }; onunhandledrejection = e => errs.push(String(e.reason?.stack ?? e.reason));
  window.Golf = { postMessage: m => msgs.push(JSON.parse(m)) };
  let now = 1000, id = 0, due = new Map(), frames = new Map(); const real = setTimeout.bind(window);
  performance.now = () => now; window.setTimeout = (f, ms = 0) => { due.set(++id, [now + ms, f]); return id; }; window.clearTimeout = i => due.delete(i);
  window.requestAnimationFrame = f => { frames.set(++id, f); return id; }; window.cancelAnimationFrame = i => frames.delete(i);
  window.wipe = () => due.clear();
  window.realBeat = () => new Promise(r => real(r)); // 本物の1拍（絵や声の読み込みを進める）
  window.goOn = ms => { now += ms; for (const [i, [at, f]] of [...due]) if (at <= now && due.delete(i)) f(); const all = [...frames.values()]; frames.clear(); for (const f of all) f(now); };
}
// 最後に動くもの
async function after(times, seed, part, given) {
  const out = [], rnd = () => (seed = (seed * 48271) % 2147483647) / 2147483647, pick = a => a[Math.floor(rnd() * a.length)], copy = o => JSON.parse(JSON.stringify(o));
  Math.random = rnd; post.draw = () => { }; gl.setPixelRatio(.2); if (part.endsWith('!')) gl.render = () => { };
  let says = [], limit = ''; const tellSay = say; say = (a, ...r) => { says.push(a); if (a.includes('ここまで') && shots < PAR + 5) limit = `${shots}打で「ここまで」`; tellSay(a, ...r); };
  const rivals = ['三枝', '日下', '柏木', '真鍋'].map((name, i) => ({ name, s: -.4 + i * .2, start: -6 + i })), big = { rivals, start: [-5, -5], sky: 'noon', skyText: ['晴れ', ''], caddie: { name: '健太', trust: .6 }, talk: { good: 'いいね', bad: 'おっと', own: 'よし', oops: 'まずい', last: '最後だ' }, wind: 6, lean: 1, crowd: 1 };
  const month = (tired, t = 0) => { const keys = (rAims + '').match(/'[a-z]+'/g).map(k => k.slice(1, -1)); return { month: 5, sky: '晴れ', unit: 3, tired, traits: Object.keys(R_TRAIT).filter((k, i) => i % 3 === t).map((id, i) => ({ id, up: i % 2 > 0, rate: .4, name: id, grow: '', rule: '' })), room: 300, first: !tired, at: null, hits: {}, waza: {}, need: [2, 4], fresh: [0], arts: Object.fromEntries(Object.keys(R_ART).map(k => [k, ['技', '', '']])), names: Object.fromEntries(keys.map(k => [k, k])), cost: Object.fromEntries(keys.map(k => [k, 2])) }; };
  const guest = (kind, place, need = 2) => ({ name: '客', kind, place, need, level: 2, ask: 'お題', says: 'やあ', win: '勝ち', lose: '負け', prize: '勝つと、伸びる', rolls: [-.9, .2, 1], orders: [2, 0, 1], balls: ['高い球', '低い球', '曲がる球'] });
  const CASES = { // それぞれ、用意してから始める
    親子: {}, 大会: big, 難所: { ...big, holes: [60, 61, 62] }, 途中: { ...big, card: [[4, 5]], field: rivals.map(() => [0, 1, 0]) }, 最後: { ...big, card: [[4, 4], [5, 4]], field: rivals.map(() => [1, 1, 1]) },
    延長: { ...big, card: [[3, 3], [4, 4], [4, 4]], start: [-9, -9], field: rivals.map(() => [1, 1, 1]) }, 延長2: { ...big, card: [[3, 3], [4, 4], [4, 4], [4, 4]], start: [-9, -9], field: rivals.map(() => [1, 1, 1]) },
    終わり: { ...big, card: [[3, 3], [4, 4], [4, 5]], start: [-9, -9], field: rivals.map(() => [1, 1, 1]) }, 予選: { ...big, cut: -4 },
    ...Object.fromEntries([...['near', 'out'].map(k => [k, { drill: k }]), ...[0, 1, 3].map((t, i) => ['月の練習' + t, { drill: 'near', range: month(t, i) }]), ...[['duel', 'tee'], ['duel', 'putt'], ['good', 'deep', 3], ['order', 'near'], ['save']].map((g, i) => ['来た人' + g[0] + (g[1] ?? ''), { drill: 'near', range: { ...month(1, i % 3), guest: guest(...g) } }])]),
  };
  const list = given ? Object.entries(given).map(([k, v]) => [k, Array.isArray(v) ? v[0] : v]) : Object.entries(CASES).map(([k, v]) => [k, { ...copy(cfg), card: [], field: [], marks: {}, ...v }]);
  for (let i = 0; i < 2000 && !msgs.some(m => m.kind === 'ready'); i++) { goOn(16); await realBeat(); }
  const [at0, of0] = part.replace('!', '').split('/').map(Number), mine = list.filter((_, i) => i % of0 === at0);
  const jobs = []; for (let t = 0; t < times; t++) for (const j of given ? [pick(list)] : mine) jobs.push([t, ...j]);
  const back = JSON.parse(sessionStorage.back ?? 'null'); if (back) { seed = back.seed; out.push(...back.out); gl.render = () => { }; } // 途中で抜けて、読み直したところ
  for (let j = back?.j ?? 0; j < jobs.length; j++) {
    const [t, name, plan0] = jobs[j], re = back?.j === j ? back : null, began = Date.now();
    const c = re?.again ?? { quiet: true, best: {}, bottom: 34, marks: {}, gauge: 0, day: [0, 0, 0], ...copy(plan0) }, wild = t % 2, warm = !c.drill && rnd() < .8, ult = rnd() < .5; if (ult) c.me.ult ??= { k: pick([0, 1, 2]), name: '必殺', up: rnd() < .5 };
    msgs.length = 0; says = []; limit = ''; cup.on = false; mode = 'title'; s = sw = reel = null; $('card').hidden = true; const from = { i: c.card.length }; let bad = '', idle = 0, last = '', n = 0, moved = false; run(false);
    if (warm) { golf.prep(copy(c)); for (let i = 0; i < pick([0, 3, 60]); i++) { goOn(16); await realBeat(); } }
    golf.play(c); const t0 = clock;
    const state = (pin, wind, turn, n, s) => JSON.stringify([pin, wind, turn, n, !!s, !!s?.air && !s.hops]);
    let left = re?.left ?? 0; if (re) { for (let i = 0; i < 90 && cfg.mid !== null; i++) { goOn(16); await realBeat(); } const now = state(pin, wind, turn, P.map((p, i) => i === turn ? shots : p.shots), mode === 'fly' && s); if (now !== re.was) bad = `開き直すと変わった ${re.was} → ${now}`; }
    const over = m => m.kind === 'done' || m.kind === 'quit' || m.end;
    const key = () => [mode, shots, turn, cup.i, drill?.length, $('card').hidden, !!reel].join();
    const swipe = (type, x, y, id = 1, first = true) => cv.dispatchEvent(new PointerEvent(type, { pointerId: id, isPrimary: first, clientX: x, clientY: y, buttons: 1, bubbles: true }));
    while (!bad && ++n < 60000 && !msgs.some(over)) {
      goOn(mode === 'fly' ? 45 : 60); if (n % 20 === 0) await realBeat(); if (clock > t0) moved = true;
      const k = key(); idle = k === last ? idle + 1 : 0; last = k;
      if (errs.length) bad = errs[0]; else if (limit) bad = limit; else if (idle > 1500) bad = '止まった'; else if (b && ![b.x, b.f, b.y].every(Number.isFinite)) bad = '球の場所が数でない'; else if (shots > PAR + 5) bad = '打数が上限を越えた';
      const went = cfg.range && msgs.findLast(m => m.kind === 'range'); if (!bad && went && !went.end && went.at.marks.length === R.marks.length && left < 3 && rnd() < .004) { left++; const was = went.at.marks.length; wipe(); run(false); mode = 'title'; s = sw = null; golf.play({ ...copy(plan0), quiet: true, best: {}, range: { ...copy(plan0.range), at: copy(went.at) } }); for (let i = 0; i < 40; i++) { goOn(16); await realBeat(); } if (R.marks.length !== was) bad = '練習を開き直すと、球の数が変わった'; idle = 0; continue; }
      const kept = msgs.findLast(m => m.kind === 'shot')?.mid;
      if (!bad && kept?.i === cup.i && mode !== 'title' && !cfg.drill && left < 3 && rnd() < .004) { // 抜けて、開き直す
        left++; const was = state(kept.pin, kept.wind, kept.turn, kept.P.map(p => p.shots), kept.fly?.s), h = msgs.findLast(m => m.kind === 'hole');
        const again = { ...copy(c), ...(h && { card: h.card, field: h.field, marks: h.marks, gauge: h.gauge, day: h.day }), mid: kept };
        sessionStorage.back = JSON.stringify({ j, seed, out, left, was, again }); location.reload(); await new Promise(() => { }); // アプリと同じに、新しいページから続ける
      }
      if (wild && rnd() < .25) { // でたらめな操作
        const [x, y] = [rnd() * W, rnd() * H]; pick([() => swipe('pointerdown', x, y), () => swipe('pointermove', x, y), () => swipe('pointerup', x, y), () => swipe('pointercancel', x, y), () => swipe('pointerdown', x, y, 2, false), () => swipe('pointerup', x, y, 2, false), ...['prev', 'next', 'ult', 'cad', 'calm', 'mute', 'spin'].map(i => () => { const e = $(i); if (!e.hidden && !e.disabled && !$('bar').hidden) e.click(); }), ...['go', 'quit'].map(i => () => $(i) && i !== 'quit' && !$('card').hidden && ($(i).click(), $(i)?.click()))])();
      }
      if (!$('card').hidden && $('go') && idle > 3 && cfg.range) { pick([...document.querySelectorAll('[data-p]'), $('go')]).click(); $('card').hidden || (rnd() < .3 && $('stop') || $('go')).click(); }
      else if (!$('card').hidden && $('go') && idle > 3) ($('quit') ?? $('go')).click();
      else if (mode === 'aim' && !turn && idle > (wild ? 12 : 3)) { // 上手い人の打ち方で打つ
        swipe('pointercancel', 0, 0); if (rnd() < .3 && !$('ult').hidden && !$('ult').disabled) $('ult').click();
        const o = aiShot(b, teeing(), pin, wind, A(), pick([40, 90, 200])), dy = min(H * .24, 200); club = o.club; base = o.a; const now = performance.now(); swipe('pointerdown', 200, 300); if (drag) { drag.x = 200; drag.y = 300 + 14 + max(.1, o.p) * dy; drag.t0 = now - LOOP * HIT + (rnd() - .5) * 260; swipe('pointerup', 200, drag.y); }
      }
    }
    if (!bad && !msgs.some(over)) bad = '終わらない'; if (!bad && !moved && from.i < 3) bad = '絵が動かない'; if (!bad && from.i < 3 && !msgs.some(m => m.kind === 'start')) bad = 'start が届かない';
    const holes = msgs.filter(m => m.kind === 'hole'), end = msgs.find(m => m.kind === 'done');
    if (!bad && end) { const h = holes.at(-1), all = h ? h.card.length : from.i; if (holes.length !== all - from.i || all < 3) bad = `ホールの数が合わない（${from.i}→${all}、届いたのは${holes.length}）`; if (h && c.cut == null && h.sum[0] === h.sum[1] && end.champ < 2) bad = '並んだまま終わった'; if (!(end.place > 0)) bad = '順位が無い'; }
    if (!bad && c.range && !(msgs.findLast(m => m.end)?.at.marks.length > 2)) bad = '練習の球の数が合わない';
    if (!bad && c.range?.guest && c.range.guest.kind !== 'save' && typeof msgs.findLast(m => m.end)?.at.won !== 'boolean') bad = 'お題の勝ち負けが無い';
    for (let i = 0; i < 60; i++) goOn(60); // 残った時計を流す
    const one = { name, t, warm, wild, ok: !bad, bad, n, left, state: bad ? { key: last, holes: c.holes, hole: HOLES.indexOf(HOLE), club, lie: lie(), b, drag: !!drag, says: says.slice(-6) } : undefined, ms: Date.now() - began }; out.push(one); errs.length = 0; gl.render = () => { }; /* 描くのは、はじめの1試合だけ */ await fetch('/one', { method: 'POST', body: JSON.stringify(one) });
  }
  return out;
}

const page = () => fs.readFileSync(path.join(root, 'index.html'), 'utf8').replace('<script', `<script>(${before})()</script><script`).replace('</body>', `<script>(${after})(${+times},${+seed},${JSON.stringify(part)},${given}).then(o=>o,e=>[{name:'検査',ok:false,bad:String(e.stack)}]).then(o=>fetch('/end',{method:'POST',body:JSON.stringify(o)}))</script></body>`);
const chrome = process.env.CHROME ?? ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', '/usr/bin/google-chrome', '/usr/bin/chromium'].find(fs.existsSync), dir = fs.mkdtempSync(path.join(os.tmpdir(), 'golf-app-'));
let kid; const stop = code => { try { if (process.platform === 'win32') execFileSync('taskkill', ['/T', '/F', '/PID', String(kid.pid)], { stdio: 'ignore' }); else kid.kill('SIGKILL'); } catch { } setTimeout(() => { try { fs.rmSync(dir, { recursive: true, force: true }); } catch { } process.exit(code); }, 500); };
const server = http.createServer((q, r) => {
  const at = q.url.split('?')[0];
  if (at === '/one') { let s = ''; q.on('data', d => s += d); q.on('end', () => { r.end(); if (process.env.SHOW) console.log(s.slice(0, 160)); }); return; }
  if (at === '/end') { let s = ''; q.on('data', d => s += d); q.on('end', () => { r.end(); const all = JSON.parse(s), ng = all.filter(o => !o.ok); for (const o of ng) console.log(JSON.stringify(o)); console.log(`${all.length}試合、おかしなもの${ng.length}`); stop(ng.length ? 1 : 0); }); return; }
  if (at === '/') { r.setHeader('content-type', 'text/html; charset=utf-8'); return r.end(page()); }
  const f = path.join(root, path.basename(at)); if (!fs.existsSync(f)) { r.statusCode = 404; return r.end(); } r.setHeader('content-type', f.endsWith('.js') ? 'text/javascript; charset=utf-8' : 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1', () => {
  kid = spawn(chrome, ['--headless=new', '--no-sandbox', '--no-first-run', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=402,874', `--user-data-dir=${dir}`, `http://127.0.0.1:${server.address().port}/`], { stdio: 'ignore' });
  setTimeout(() => { console.log('時間切れ'); stop(1); }, (process.env.LIMIT ?? 540) * 1000);
});
