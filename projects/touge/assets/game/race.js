// 集団のレースの決まり（部の大会の6区間と最後の5km）。画面も文章の表も持たない。仕様は docs/race-shudan.md
//   r は core.js の start() が組み立てる：men[部員]={legs 脚, x} sch[主役の6校]={legs, x, ab, style} rest=残りの学校[{n, c, out}] beats=6区間 end=最後に要る力
//     A(k, 力, 指示)=その場面の力 cost(k, 力, 指示)=脚の減りの倍率 call(k)=名前 S(学校)=「北稜の桐生」 mark(k, 力)=評価の文字 spell(k)=必殺の id
//   x=集団との秒差（0=集団の中、＋=前へ出た、−=遅れた）。力の数字は、大会の難しさをならしたもの（学校の平均が62くらい）
//   1区間：enter() 相手の狙い → report() 部員が読む → options() 3つから選ぶ → run() 動く。最後は final() を3回
(function (root, make) { if (typeof module === 'object') module.exports = make(); else root.Pack = make(); })(this, function () {
  'use strict';
  /* いる場所ごとの、1区間で減る脚。in=集団の中 share=組んで引く pull=先頭で引く solo=1人 */
  const FLAT = { in: 7, share: 12, pull: 24, solo: 20 }, COST = { flat: FLAT, stam: FLAT, sprint: FLAT, read: FLAT, climb: { in: 14, share: 20, pull: 28, solo: 23 }, tech: { in: 3, share: 8, pull: 14, solo: 9 } };
  const MAX = 3, clamp = (x, a = 0, b = 100) => Math.max(a, Math.min(b, x)), best = (l, f) => l.reduce((a, x) => a === '' || f(x) > f(a) ? x : a, '');
  const men = r => Object.keys(r.men), live = r => men(r).filter(k => r.men[k].legs > 0 && !r.men[k].done), inn = r => live(r).filter(k => r.men[k].x === 0), ahead = r => men(r).filter(k => r.men[k].x > 0), late = r => men(r).filter(k => r.men[k].x < 0 && !r.men[k].done);
  const rivals = r => Object.keys(r.sch), front = r => rivals(r).filter(n => r.sch[n].x > 0), packed = r => rivals(r).filter(n => r.sch[n].x === 0), sec = r => r.beats[Math.min(r.i, r.beats.length - 1)], last = r => r.beats.length - 1;
  /* 6校の狙い。attack=飛び出す pull=速く引く chase=前を追う sit=待つ run=前で逃げ続ける back=遅れて追う。性格 style ごとに、動きやすい場面がちがう */
  const WANT = { climb: a => a === 'climb' ? .8 : 0, away: a => a !== 'climb' ? .6 : 0, down: a => a === 'tech' ? .7 : 0, tail: (a, i, n) => i === n - 2 ? .25 : 0 }, HUNT = { grind: () => .8, sit: a => a === 'climb' ? .15 : .75, climb: () => .35 };
  const TIRE = { grind: .4, away: .45 }; // 得意な動き（引く・追う・逃げる）は5人で交代するので、脚の減りが軽い
  function plans(r, i) {
    const g = r.g, a = r.beats[i].ab, out = {}, any = front(r).length || ahead(r).length; let hot = 0, chase = 0;
    for (const [n] of rivals(r).map(n => [n, g()]).sort((x, y) => x[1] - y[1])) {
      const q = r.sch[n], can = q.legs > 40; if (q.x) { out[n] = q.x > 0 ? 'run' : 'back'; continue; }
      let k = 'sit'; if (can && hot < 2 && g() < (WANT[q.style]?.(a, i, r.beats.length) || 0) * (any ? .6 : 1)) { k = 'attack'; hot++; } else if (can && any && chase < 2 && g() < (HUNT[q.style]?.(a) || .15) + ahead(r).length * (r.marked ? .3 : .12)) { k = 'chase'; chase++; } else if (q.style === 'grind' && can && a !== 'tech' && g() < .65) k = 'pull'; out[n] = k;
    }
    return out;
  }
  function enter(r) { r.plan = plans(r, r.i); r.eye = r.seen >= r.i; }
  /* 場面の頭で、本当に起きる事。エース（集団にいなければ、集団のだれか）の車輪がパンクして遅れる・水が切れる */
  function hap(r) { const k = sec(r).hap, l = inn(r); if (r.hap?.i === r.i) return; r.hap = { i: r.i, k, who: k ? l.find(x => r.men[x].ace) || l[0] : '' }; if (k === 'wheel' && l.length) { const m = r.men[r.hap.who]; m.x = -14; m.fell = r.i - 1; } }
  /* 1人下げて助けられる相手。パンクした人、遅れたエース、水の切れた人 */
  function aid(r) { const h = r.hap || {}, k = h.k === 'wheel' ? h.who : men(r).find(x => r.men[x].ace); return h.k === 'water' && r.men[h.who]?.x === 0 ? { k: 'water', to: h.who } : k && r.men[k].x < 0 && r.men[k].legs > 0 && !r.men[k].done ? { k: 'wheel', to: k } : null; }
  /* いちばん読める部員と、その段階（2=はっきり 1=だいたい 0=しぐさだけ）。遅れた人と、未来視のあとの人は数えない */
  function reader(r) { const v = k => r.A(k, 'read'), k = best(live(r).filter(k => r.men[k].x >= 0 && !r.men[k].blind), v); return { k, lv: r.eye ? 2 : !k ? -1 : v(k) >= (r.step ? 47 : 60) ? 2 : v(k) >= (r.step ? 38 : 44) ? 1 : 0 }; }
  const HINT = { attack: ['の人が、水を捨てました', 'が、前のほうへ上がっています', 'が、この区間で飛び出します'], pull: ['が、ずっとうなずき合っています', 'の列が、そろってきました', 'が、速く引きます'], chase: ['が、前ばかり見ています', 'が、追いたそうです', 'が、前を追います'] };
  function report(r) {
    const { k, lv } = reader(r), l = rivals(r).filter(n => HINT[r.plan[n]]); if (lv < 0) return { k: 'mori', lv, l: [], text: '前の様子を、だれも伝えられません。' }; const show = l.slice(0, r.eye ? 6 : lv ? 2 : 1), tired = lv > 1 && packed(r).find(n => r.sch[n].legs < 45);
    return { k: k || 'mori', lv, l: show, text: (Object.keys(HINT).map(p => [p, show.filter(n => r.plan[n] === p)]).filter(x => x[1].length).map(([p, l]) => l.join('と') + HINT[p][lv]).join('。') || (lv ? 'どこも、動きそうにありません' : 'えっと…みんな、普通に走ってます')) + '。' + (tired ? tired + 'は、もう脚がありません。' : '') };
  }
  /* おすすめの1人。エースの脚は、できるだけ残す */
  const fitFor = (r, k) => { const a = sec(r).ab, keep = x => r.men[x].ace ? 40 : 0; return x => (k === 'send' ? r.A(x, a, k) * .7 + r.A(x, 'sprint') * .5 : r.A(x, a, k)) + r.men[x].legs * .4 - keep(x); };
  /* 場面に合う3つ。学校の名前が入る */
  function options(r, p = r.pos) {
    if (r.lock) return [{ k: 'pull', n: r.call(r.lock) + 'が引き続ける', t: 'もう1区間、同じ速さで引く。止められない', who: r.lock, men: [r.lock] }];
    const F = front(r), M = ahead(r), I = inn(r), rep = report(r), know = rep.lv > 0 ? rep.l.filter(n => r.plan[n] === 'chase') : [], a = sec(r).ab, out = [], add = (k, n, t, more) => { const l = more?.men || I, who = best(l, fitFor(r, k)); if (who) out.push({ k, n, t, who, men: l, ...more }); }, wait = (n, t) => out.push({ k: 'wait', n, t: t + rest, who: '', men: [] }), rest = p < 2 && r.i > last(r) - 2 && !placed(r) ? 'うちが前に出ないまま終わると、最後は後ろから' : a === 'climb' ? '登りなので、脚は戻らない' : p > 1 ? '前にいるので、脚はほとんど戻らない' : p ? '脚が、少し戻る' : '後ろなので、脚がよく戻る';
    const pal = packed(r).filter(n => r.sch[n].legs > 35 && r.plan[n] !== 'attack').sort((x, y) => (r.plan[y] === 'chase') - (r.plan[x] === 'chase') || r.sch[y].legs - r.sch[x].legs)[0];
    if (!I.length && !M.length) wait('追い上げを信じる', '集団に、もう仲間はいない。'); else if (F.length && !M.length) {
      wait(know.length ? know[0] + 'に追わせる' : '待つ', know.length ? 'うちは後ろで休む。' : 'だれかが追うのを待つ。'); if (pal) add('ally', pal + 'と組んで追う', '交代で引く。脚の減りは半分、相手も楽になる', { with: pal }); add('chase', 'うちだけで追う', F.join('と') + 'をつかまえる。引いた人の脚が大きく減る');
    } else if (M.length) {
      wait('集団で、ふたをする', '前の' + r.call(M[0]) + 'のために、追う学校のじゃまをする。'); if (F.length) add('ally', '前で' + F[0] + 'と組む', '交代で引く。つかまりにくくなる', { with: F[0], men: M, at: 'front' });
      if (M.length < 2) add('send', 'もう1人、前へ送る', '前で2人になれば、逃げ切りやすい'); if (out.length < 3) out.push({ k: 'home', n: r.call(M[0]) + 'を戻す', t: '集団に戻して、休ませる', who: M[0], men: M });
    } else { const S = sec(r); wait('待つ', jams(S) ? '道がつまりやすい。' : '集団の中にいる。'); add('pull', '引く', a === 'climb' ? '速さを上げて、登れない学校を落とす' : '速さを上げて、疲れた学校を落とす');
      /* 場面ごとの、その場だけの一手。横風＝斜めの列（引くの仲間）／にらみ合い＝すきをつく（逃がすの仲間） */
      if (S.wind && I.length > 2) { add('pull', '斜めの列を組む', '', { fan: 1 }); const o = out[out.length - 1]; if (o.fan) { const d = fanOdds(r, o.who, p); o.t = (d >= 8 ? '決まりそう' : d >= 2 ? '五分五分' : 'むずかしい') + '。決まれば、風に弱い学校が切れる。失敗すると、うちの1人が切れる'; } }
      else if (S.stare) add('send', 'すきをついて逃がす', 'にらみ合いの間は、だれも追ってこない', { sly: 1 }); else add('send', '1人、逃がす', 'ほかの学校が、追うしかなくなる'); }
    const h = aid(r), hands = h && I.filter(k => k !== h.to); if (h && hands.length) { const w = out.find(o => o.k === 'wait'), c = r.call(h.to), dry = h.k === 'water'; if (w) w.t = dry ? c + 'は、水なしで走る。脚が大きく減る' : c + 'が、自分の脚で戻るのを待つ'; out.splice(2);
      add('fetch', dry ? '1人下げて、水を運ばせる' : '1人下げて、' + c + 'を連れ戻す', dry ? '後ろの車から、' + c + 'に水を届ける' : '風よけになって、集団まで引き上げる', { men: hands, to: h.to }); }
    if (r.C?.house) for (const o of out) o.t = o.t.replace('ほかの学校', 'ほかの3人').replace(/学校/g, '人');
    return out.slice(0, 3);
  }
  /* 集団の中の位置 r.pos（0 後ろ・1 中・2 前。集団にいる全員がいっしょに動く。指示とは別に、毎区間選べる）。
     move=この区間に1人が使う脚（前へ上がるのと、前に居続けるのに要る）。後ろは風が来ないので脚がたまるが、速くなると切れやすく、足止めに遭う */
  const POS = [{ n: '後ろ', t: '脚がたまる。でも、速くなると切れやすく、足止めにも遭いやすい', lack: 5, jam: .7, go: -4, end: -5 }, { n: '中', t: '脚は、ふつうに減る。たまに足止めに遭う', lack: 0, jam: .35, go: 0, end: 0 }, { n: '前', t: '脚はほとんど戻らない。でも、足止めに遭わず、切れにくい。逃がす時も速い', lack: -4, jam: 0, go: 4, end: 3 }];
  const step = (r, p = r.pos) => Math.min(p, r.pos + 1); // 前へ上がれるのは、1区間に1段まで。下がるのは何段でも
  const move = (r, p = r.pos) => (Math.max(0, p - r.pos) + (p === 2 ? 1 : 0)) * r.rate;
  /* 足止めが起きる場面（荒れた道・細い道・下り）。斜めの列の見込み＝引く人の力と読み − 集団の学校の平均（+8 でほぼ決まる、-4 より下は決まらない） */
  const jams = S => !!S.rough || S.ab === 'tech', fanOdds = (r, k, p = r.pos) => { const a = sec(r).ab, pk = packed(r); return (p - 1) * 4 + r.A(k, a, 'pull') + (r.A(reader(r).k || k, 'read') - 50) * .3 - pk.reduce((s, n) => s + r.sch[n].ab[a], 0) / (pk.length || 1); };
  /* 必殺を使える場面。cmd のあるもの（skills.js）は、その区間の指示になる */
  const CAN = { summit: (r, m, a) => m.x === 0 && m.legs > 25 && a === 'climb', cry: (r, m) => m.x === 0 && late(r).length > 0 && !r.boost, wall: (r, m) => m.x === 0 && m.legs > 30 && inn(r).length > 1 && !r.wall, calm: (r, m) => m.x === 0 && rivals(r).some(n => ['pull', 'chase', 'attack', 'run'].includes(r.plan[n])),
    gale: (r, m) => m.x <= 0 && m.legs > 20, line: (r, m, a) => m.x <= 0 && m.legs > 15 && a === 'tech', chase: (r, m) => m.x === 0 && m.legs > 25 && front(r).length > 0, shield: (r, m, a, k) => m.x === 0 && late(r).some(x => x !== k), engine: (r, m) => m.x === 0 && m.legs > 40 && r.i < last(r),
    sight: (r, m) => m.x >= 0 && r.i < last(r) && !r.eye, baton: (r, m) => m.x >= 0 && rivals(r).some(n => r.plan[n] === 'attack'), phoenix: (r, m) => m.x < 0, late: (r, m) => m.legs < 25 || m.x < 0, cruise: (r, m) => m.x === 0 && m.legs > 25 && r.i < last(r), mirage: (r, m) => m.x === 0 && m.legs > 30 };
  const ready = (r, k) => r.left > 0 && !r.used[k] && !r.men[k].done && !!r.spell(k), spells = r => r.step || r.lock ? [] : men(r).filter(k => ready(r, k) && CAN[r.spell(k)]?.(r, r.men[k], sec(r).ab, k)).map(k => ({ who: k, id: r.spell(k) }));
  const spend = (r, k) => { r.used[k] = 1; r.left--; return { t: 'spell', who: k, id: r.spell(k) }; }, rejoin = m => { m.x = 0; m.legs = Math.max(30, m.legs); m.back = 1; };
  /* 指示とは別に使う必殺 */
  function cast(r, k) {
    const id = r.spell(k), m = r.men[k], ev = spend(r, k);
    if (id === 'sight') { r.eye = true; r.seen = r.i + 1; m.blind = 1; } if (id === 'phoenix') rejoin(m); if (id === 'cry') r.boost = late(r).length * 7; if (id === 'wall') r.wall = k;
    if (id === 'shield') { ev.to = best(late(r).filter(x => x !== k), x => r.men[x].ace ? 199 : r.A(x, r.end)); rejoin(r.men[ev.to]); m.x = -14; m.fell = r.i - 1; r.work[k].fell = 1; }
    if (id === 'baton') { ev.to = best(rivals(r).filter(n => r.plan[n] === 'attack'), n => r.sch[n].ab[sec(r).ab]); r.plan[ev.to] = 'sit'; r.sch[ev.to].legs = clamp(r.sch[ev.to].legs - 25); r.marked = 1; }
    if (id === 'mirage') { ev.ok = r.g() < .75; if (ev.ok) { ev.l = packed(r).sort((a, b) => r.sch[b].legs - r.sch[a].legs).slice(0, 2); for (const n of ev.l) r.sch[n].legs = clamp(r.sch[n].legs - 26); m.legs = clamp(m.legs - 8, 1); } else m.legs = clamp(m.legs - 26, 1); }
    return tell(r, ev);
  }
  /* 集団についていくのに要る力。up=速さの足し rub=力が足りない時の、脚の余分な減り */
  const need = (r, up) => (sec(r).ab === 'climb' ? 50 + r.i : 42) + up * (sec(r).ab === 'climb' ? 1 : .55), rub = a => a === 'climb' ? .75 : a === 'tech' ? .5 : .3;
  /* 選ぶ前に見せる、脚の減りの見込み（マイナス=戻る）。相手の動きで変わるので「約」と出す */
  /* 区間の数がちがっても、1大会で減る脚が同じくらいになるようにする */
  const costs = r => { const H = COST[sec(r).ab]; return Object.fromEntries(Object.keys(H).map(k => [k, H[k] * r.rate])); };
  function toll(r, o) {
    const a = sec(r).ab, H = costs(r), k = o.who, p = step(r, o.pos), out = o.k === 'send' || o.at === 'front', help = o.k === 'fetch', mv = o.k === 'send' || o.at === 'front' ? 0 : move(r, p); if (o.k === 'home') return 0; if (!k) { const I = inn(r); return I.reduce((s, x) => s + mv + Math.max(0, need(r, 0) - r.A(x, a, 'wait')) * rub(a) * r.cost(x, a, 'wait') + (a === 'climb' ? H.in * (p ? 1 : .8) * (1.3 - r.A(x, 'stam') * .006) * (1.25 - r.A(x, 'tech') * .005) * r.cost(x, a, 'wait') : -[4, 2, 0][p] - r.A(x, 'rec') * .1), 0) / (I.length || 1); } // 待つ時は、集団にいる人の平均。マイナスは、脚が戻る
    return mv + (o.k === 'ally' ? H.share : out || help ? H.solo : H.pull) * (1.3 - r.A(k, 'stam') * .006) * r.cost(k, a, o.k) + (out ? 0 : Math.max(0, need(r, o.k === 'pull' ? 13 + (r.A(k, a, 'pull') - 50) * .4 : 0) - r.A(k, a, o.k)) * rub(a) * r.cost(k, a, 'wait'));
  }
  /* 起きた事を、1行の文にする。大事なものは r.log にも残す（結果の画面で読む） */
  function tell(r, e) {
    const c = e.who && r.call(e.who); let t = '', keep = ['shed', 'back', 'fell', 'send', 'spell'].includes(e.t);
    if (e.t === 'spell') t = c + 'の「' + r.title(e.id) + '」' + (e.to ? '。' + (r.men[e.to] ? r.call(e.to) + 'が、集団に戻った' : e.to + 'の動きを止めた') : e.l ? '。' + e.l.join('と') + 'が、いない相手を追った' : e.ok === false ? '。でも、見破られた' : ''); if (e.t === 'attack') t = r.S(e.n) + 'が、集団から飛び出した！'; if (e.t === 'got') { keep = e.by.length; t = keep ? e.by.join('と') + 'が追って、' + e.n + 'をつかまえた' : e.n + 'は力を使い切り、集団に戻った'; }
    if (e.t === 'pull') t = c + 'が先頭へ。集団の速さが上がった'; if (e.t === 'fan') { t = e.ok ? c + 'が、斜めの列を作った。風下の学校が、ついてこられない' : '斜めの列が、そろわない。風が、すき間に入ってきた'; keep = 1; } if (e.t === 'pos') t = e.p > 1 ? 'うちの全員が、集団の前へ上がった' : e.p ? 'うちは、集団のまんなかへ' : 'うちは、集団の後ろへ下がった'; if (e.t === 'jam') { t = e.n ? '前がつまって、' + e.n + 'が足止めされた' : c + 'が、前のつまりに巻き込まれた！'; keep = !e.n; } if (e.t === 'shed') t = r.S(e.n) + 'が、集団から遅れた！'; if (e.t === 'thin') t = '速さについていけず、' + e.n + '校が後ろへ消えた'; if (e.t === 'send') t = (e.sly ? 'にらみ合いのすきに、' : '') + c + (e.sly ? 'が飛び出した！' : 'が前へ飛び出した！'); if (e.t === 'home') t = c + 'が、集団に戻って脚を休める'; if (e.t === 'caught') t = c + 'は、集団につかまった';
    if (e.t === 'fetch') { t = c + 'が下がって、' + r.call(e.to) + (e.k === 'water' ? 'に水を届けた' : 'を集団まで連れ戻した！'); keep = 1; } if (e.t === 'dry') t = c + 'の脚が、重い。水が、最後まで足りなかった';
    if (e.t === 'fell') t = c + (e.last ? 'は、最後のひと引きを終えて下がった' : 'が、集団から離れた'); if (e.t === 'alone') t = c + 'が、' + e.x + '秒後ろを1人で走っている'; if (e.t === 'back') t = c + 'が、集団に戻ってきた！'; if (e.t === 'join') t = e.n + 'が、集団に戻った'; if (e.t === 'deaf') { t = c + 'は、指示を聞かなかった！'; keep = 1; }
    e.text = t; if (keep) r.log.push([e.end ? '最後の5km' : sec(r).ti, t.replace(/！$/, '')]); return e;
  }
  /* 1区間を走る。o={ k, who, with, at, spell, deaf }。返すのは、起きた事の並び */
  function run(r, o) {
    const g = r.g, S = sec(r), a = S.ab, H = costs(r), p = step(r, o.pos), L = POS[p], ev = [], M = r.men, Q = r.sch, climb = a === 'climb', by = { ...r.plan }, role = {}, help = o.k === 'fetch' ? aid(r) : null, push = e => { ev.push(tell(r, e)); }, sp = o.spell, W = r.work, f0 = front(r), hunted = Object.values(by).includes('chase');
    const A = (k, how) => (r.A(k, a, how) + (r.boost || 0)) * (M[k].weak === r.i ? .5 : 1), stam = k => 1.3 - r.A(k, 'stam') * .006, pay = (k, n, how) => { const m = M[k], was = m.legs; m.legs = clamp(m.legs - n * r.cost(k, a, how)); W[k].spent += was - m.legs; }, lose = (n, x, own) => { Q[n].legs = clamp(Q[n].legs - x * (own && TIRE[Q[n].style] || 1) * (.9 + g() * .2) * (sp === 'calm' && by[n] !== 'sit' ? 2 : 1)); };
    if (o.deaf) push({ t: 'deaf', who: o.deaf }); if (sp) push(spend(r, o.who)); if (o.who && !['home', 'wait'].includes(o.k)) { W[o.who].acts.push({ ti: S.ti, ab: a, k: o.k, i: r.i, wind: S.wind }); role[o.who] = o.k; }
    const chasers = Object.keys(by).filter(n => by[n] === 'chase'); let up = Object.values(by).includes('pull') ? 9 : 0; // up=集団の速さの足し
    if (o.k === 'pull') { up += 13 + (A(o.who, 'pull') - 50) * .4 + (sp === 'engine' || r.lock ? 6 : 0) + (sp === 'late' ? 8 : 0); if (!o.fan) push({ t: 'pull', who: o.who }); }
    let cut = [], bad = ''; // 斜めの列：決まれば風に弱い学校が切れ、失敗すると、うちのいちばん弱い1人が切れる
    if (o.fan) { const d = fanOdds(r, o.who, p), ok = d > -4 + g() * 12; if (ok) { const P = A(o.who, 'pull'); cut = packed(r).filter(n => Q[n].ab[a] < P - 2).sort((x, y) => Q[x].ab[a] - Q[y].ab[a]).slice(0, 3); up += 5; } else bad = best(inn(r).filter(k => k !== o.who && !M[k].ace), k => -A(k, 'wait')); push({ t: 'fan', who: o.who, ok }); }
    if (p !== r.pos && inn(r).length) push({ t: 'pos', p }); const mv = move(r, p); r.pos = p; if (p === 2 && inn(r).length) r.fronted = r.i;
    r.lock = sp === 'engine' ? o.who : null; if (sp === 'late') { M[o.who].x = 0; M[o.who].legs = Math.max(1, M[o.who].legs); }
    /* 追う力。前にいる全員に同じだけ効く */
    let hunt = chasers.reduce((s, n) => s + 8 + Q[n].legs * .06, 0); if (o.k === 'chase') hunt += 15 + (A(o.who, 'chase') - 50) * .3 + (sp === 'chase' ? 99 : 0); if (o.k === 'ally' && o.at !== 'front') { hunt += 20 + (A(o.who, 'ally') - 50) * .15; by[o.with] = 'chase'; } if (ahead(r).length && o.k === 'wait' && hunt) hunt *= .7; if (o.sly) hunt *= .3;
    if (o.k === 'home') { M[o.who].x = 0; push({ t: 'home', who: o.who }); }
    /* 前で逃げている人と学校 */
    const many = ahead(r).length + f0.length > 1, deal = o.at === 'front', base = climb || a === 'tech' ? 11 : 9;
    for (const k of ahead(r)) { const m = M[k]; m.x = Math.max(0, m.x + base + (A(k, 'send') - 58) * .3 + (many ? 4 : 0) + (deal ? 5 : 0) - hunt); pay(k, (many ? H.share : H.solo) * stam(k), 'send'); role[k] = 'send'; if (m.hold) { m.x = Math.max(m.x, 6); if (!--m.hold) m.end = 1; } else if (m.end) { m.x = 0; m.end = 0; } if (!m.legs) m.x = 0; if (!m.x) push({ t: 'caught', who: k }); else W[k].ahead++; }
    for (const n of f0) { const q = Q[n]; q.x = Math.max(0, q.x + base + (q.ab[a] - 58) * .3 + (many ? 4 : 0) + (deal && o.with === n ? 5 : 0) - hunt); lose(n, many ? H.share : H.solo, 1); if (q.legs < 8) q.x = 0; if (!q.x) push({ t: 'got', n, by: [...(['chase', 'ally'].includes(o.k) && !deal ? ['うち'] : []), ...Object.keys(by).filter(x => by[x] === 'chase')] }); }
    /* 新しく飛び出す */
    for (const n in by) if (by[n] === 'attack') { Q[n].x = Math.max(5, 11 + (Q[n].ab[a] - 58) * .35 - up * .2 + g() * 4); lose(n, H.solo, 1); push({ t: 'attack', n }); }
    if (o.k === 'send') { const m = M[o.who], top = Math.max(0, ...rivals(r).map(n => Q[n].x)); m.x = Math.max(5, 10 + (A(o.who, 'send') - 58) * .3 + (r.A(o.who, 'sprint') - 50) * .25 - up * .2 + L.go); if (sp === 'cruise') m.hold = 1; if (sp === 'line') m.x = Math.max(m.x, top, 12); if (sp === 'gale') { m.x = 16; m.weak = r.i + 1; }
      if (sp === 'summit') { for (const n of front(r)) if (Q[n].ab.climb < 70) Q[n].x = 0; m.x = 1 + m.legs * .1; up += 4; } pay(o.who, sp === 'summit' ? 40 : H.solo * stam(o.who), 'send'); if (!m.legs) m.legs = 1; if (!sp) push({ t: 'send', who: o.who, sly: o.sly }); if (o.sly) m.x += 5; W[o.who].ahead++; }
    /* 集団の中。登りで速さに合わない人は、脚が残っていても遅れる */
    const want = need(r, up), tear = (q, lack) => climb && lack > 13 + q.legs * .12, drop = (q, x) => { q.x = -Math.round(10 + x * .4); q.fell = r.i; }, seg = { ti: S.ti, ab: a, k: o.k, id: o.who || o.deaf || '', heard: !o.deaf, hunted, fell: [], lack: 0, leg: 0 }, I = inn(r);
    for (const k of I) { if (role[k] === 'send') continue; const m = M[k], lead = role[k] && k === o.who, lack = want - A(k, lead ? o.k : 'wait'); if (mv) m.legs = clamp(m.legs - mv, 1); seg.lack += Math.max(0, lack) / I.length; seg.leg += m.legs / I.length;
      const safe = r.wall && r.wall !== k; if (sp === 'chase' && lead) m.legs = Math.min(m.legs, 10); else if (lead) pay(k, (o.k === 'ally' ? H.share : help ? H.solo : H.pull) * stam(k) * (sp === 'engine' ? .75 : 1), o.k); else if (r.wall === k) pay(k, 34 * stam(k), 'pull'); else if (o.k === 'wait' && !climb) m.legs = clamp(m.legs + [4, 2, 0][p] + r.A(k, 'rec') * .1); else if (!safe) pay(k, H.in * (p ? 1 : .8) * stam(k) * (1.25 - r.A(k, 'tech') * .005), 'wait');
      if (lack > 0 && !safe) pay(k, lack * rub(a), 'wait'); if (!m.legs || (tear(m, lack + L.lack) && !safe) || (sp === 'late' && lead) || k === bad) { drop(m, Math.max(0, lack)); seg.fell.push(k); W[k].fell = 1; if (sp === 'late' && lead) { m.done = 1; m.legs = 0; } push({ t: 'fell', who: k, last: lead }); if (lead) W[k].last = 1; } }
    for (const n of packed(r)) { const q = Q[n], lack = want - q.ab[a], w = by[n]; if (w === 'pull') lose(n, H.pull, 1); else if (w === 'chase') lose(n, o.k === 'ally' && o.with === n ? H.share : H.pull * .85, 1); else if (w === 'sit' && !climb) q.legs = clamp(q.legs + 4); else lose(n, H.in); if (lack > 0) lose(n, lack * (climb ? 2 : 1.4)); if (q.legs < 8 || tear(q, lack) || cut.includes(n)) { drop(q, Math.max(0, lack)); push({ t: 'shed', n }); } }
    /* 足止め：待っている学校と、うちの2人（後ろにいるほど遭いやすい。引いている間は前なので遭わない） */
    if (jams(S)) { let n = 0; for (const x of packed(r)) if (by[x] === 'sit' && n < 2 && g() < .3) { Q[x].x = -6; Q[x].fell = r.i; n++; push({ t: 'jam', n: x }); }
      if (o.k !== 'pull' && g() < L.jam) for (const k of inn(r).map(k => [k, g()]).sort((x, y) => x[1] - y[1]).slice(0, p ? 2 : 4).map(x => x[0])) { M[k].x = p ? -9 : -14; M[k].legs = clamp(M[k].legs - 10 * r.rate, 1); M[k].fell = r.i; W[k].fell = 1; seg.fell.push(k); push({ t: 'jam', who: k }); } }
    { const l = r.rest.filter(x => !x.out).sort((x, y) => x.c - y.c), n = up > 11 ? Math.min(l.length, Math.ceil(r.rest.length * (climb ? .3 : .15))) : 0; if (n) { l.slice(0, n).forEach(x => { x.out = 1; }); push({ t: 'thin', n }); } }
    /* 助けに下がった人と、水 */
    if (help) { const m = M[help.to]; if (help.k === 'wheel') { m.x = 0; m.back = 1; } else m.legs = clamp(m.legs + 10); push({ t: 'fetch', who: o.who, to: help.to, k: help.k }); } else if (r.hap?.k === 'water' && M[r.hap.who]?.x >= 0) { M[r.hap.who].legs = clamp(M[r.hap.who].legs - 14, 1); push({ t: 'dry', who: r.hap.who }); }
    /* 遅れた人の追い上げ */
    for (const k of late(r)) { const m = M[k]; if (m.fell === r.i) continue; m.legs = clamp(m.legs + (3 + r.A(k, 'rec') * .12) * (climb ? .6 : 1)); m.x = Math.min(0, m.x + 5 + r.A(k, 'rec') * .09 + (A(k, 'wait') - 50) * .1 + (a === 'tech' ? 5 : climb ? -2 : 1) - up * .35 - hunt * .1); if (m.x > -1) { m.x = 0; m.back = 1; W[k].back = 1; push({ t: 'back', who: k }); } else push({ t: 'alone', who: k, x: Math.ceil(-m.x) }); }
    for (const n of rivals(r)) { const q = Q[n]; if (q.x < 0 && q.fell !== r.i) { q.legs = clamp(q.legs + 8); q.x = Math.min(0, q.x + 5 - up * .3); if (q.x > -1) { q.x = 0; push({ t: 'join', n }); } } }
    r.segs.push(seg); r.boost = 0; r.wall = null; r.i++; if (r.i <= last(r)) enter(r); else { r.step = 1; r.lock = null; // 最後の区間で遅れた人も、残り5kmまでにもう1度だけ追う
      for (const k of late(r)) { const m = M[k]; m.x = Math.min(0, m.x + 8 + r.A(k, 'rec') * .16); if (m.x > -1) { rejoin(m); W[k].back = 1; push({ t: 'back', who: k, end: 1 }); } } } return ev;
  }
  /* ---------- 最後の5km ---------- */
  const worth = (q, c, s) => q.x * 1.6 + (c - 55) * .4 * (.4 + q.legs / 150) + q.legs * .2 + (s - 50) * .14, mine = (r, k) => worth(r.men[k], r.A(k, r.end, 'final'), r.A(k, 'sprint', 'final')), foes = r => rivals(r).filter(n => r.sch[n].x > -12).sort((a, b) => r.sch[b].v - r.sch[a].v).slice(0, 2);
  /* 場所取り：終わりの2区間で、だれかが1度でも前で動いたか。動いていないと、集団の後ろから最後の勝負になる */
  const placed = r => r.fronted > last(r) - 2 || Object.values(r.work).some(w => w.acts.some(p => p.i > last(r) - 2));
  const NAME = { climb: '登り', sprint: 'スプリント', flat: '平地' };
  /* 最後の読み合い。相手も同じ3つから先に決めている（r.mind）。3つは三すくみで、BEAT[手]＝その手が勝つ相手の手。相手の手は性格 style と脚でかたよる */
  const BEAT = { go: 'hold', hold: 'tail', tail: 'go', kick: 'side', side: 'jump', jump: 'kick' }, HAND = { go: '出る', hold: '待つ', tail: 'つく', kick: '踏み切る', side: '並ぶ', jump: '差す' };
  const HABIT = { climb: [[4, 1, 2], [4, 1, 1]], away: [[4, 1, 1], [4, 2, 1]], grind: [[3, 2, 1], [1, 4, 1]], down: [[2, 1, 3], [1, 3, 2]], tail: [[1, 1, 5], [1, 1, 5]], sit: [[1, 4, 1], [1, 1, 3]] }; // [出る 待つ つく] [踏み切る 並ぶ 差す]
  const odds = (r, n) => { const last = r.step === 3, q = r.sch[n], w = [...HABIT[q.style][last ? 1 : 0]]; if (q.legs < 35) { w[0] *= .3; if (last) w[1] *= .5; } return (last ? ['kick', 'side', 'jump'] : ['go', 'hold', 'tail']).map((k, i) => [k, w[i]]); };
  function think(r) { const n = r.duel[0]; if (!n) { r.mind = null; return; } const l = odds(r, n); let x = r.g() * l.reduce((s, o) => s + o[1], 0); const k = (l.find(o => (x -= o[1]) < 0) || l[0])[0], no = l.map(o => o[0]).filter(o => o !== k); r.mind = { n, k, no: no[Math.floor(r.g() * 2)] }; }
  /* 相手の手を、いちばん読める部員が伝える。2=手が分かる 1=しない手が1つ分かる 0=いつもの走り方だけ。うそは言わない */
  const WILL = { go: 'が、先に出ます', hold: 'は、まだ待つ気です', tail: 'は、後ろにつく気です', kick: 'は、先に踏み切ります', side: 'は、並んできます', jump: 'は、後ろから差す気です' }, WONT = { go: 'は、まだ出ません', hold: 'は、待ちません', tail: 'は、後ろにはつきません', kick: 'は、先には踏み切りません', side: 'は、並んできません', jump: 'は、差しにはきません' };
  function sign(r) {
    const m = r.mind; if (!m) return null; const { k, lv } = reader(r), q = r.sch[m.n], x = q.x - r.men[r.hero].x, at = (x > 0 ? '前の' : x < 0 ? '後ろの' : '横の') + m.n, l = odds(r, m.n), top = best(l.map(o => o[0]), k => l.find(o => o[0] === k)[1]);
    return lv > 1 ? { k, lv, will: m.k, text: at + WILL[m.k] } : lv > 0 ? { k, lv, wont: m.no, text: at + WONT[m.no] } : { k: k || 'mori', lv: 0, top, text: at + 'の動きは、読めません。いつもなら「' + HAND[top] + '」です' };
  }
  /* 読み合いの結果。1=読み勝ち 0=互角 -1=読まれた。勝つと前へ、相手は少し下がる */
  function clash(r, k) { const m = r.mind; if (!m || !BEAT[k]) return null; const w = BEAT[k] === m.k ? 1 : BEAT[m.k] === k ? -1 : 0; r.v += w * 3.5; r.sch[m.n].v -= w * 1.5; r.reads = [...(r.reads || []), w]; r.log.push([r.step === 2 ? '残り1km' : '残り200m', w ? m.n + (w > 0 ? 'の動きを、読み切った' : 'に、動きを読まれた') : m.n + 'と、互角の動きだった']); return { n: m.n, k: m.k, w }; }
  /* 選べる札。いないときは空 */
  function cards(r) {
    const M = r.men, a = NAME[r.end], sorted = l => l.sort((x, y) => mine(r, y) - mine(r, x)).slice(0, 3);
    if (r.step === 1) { const l = live(r), near = l.filter(k => M[k].x > -6); return sorted(near.length ? near : l).map(k => ({ k: 'who', who: k, n: r.call(k) + 'で勝負する', t: (M[k].x > 0 ? '前に' + Math.ceil(M[k].x) + '秒。' : M[k].x < 0 ? Math.ceil(-M[k].x) + '秒後ろから。' : M[k].back ? '戻ってきた脚で。' : placed(r) ? ['集団の後ろから。', '集団から。', '集団の前から。'][r.pos] : '集団の後ろから。') + '脚 ' + Math.round(M[k].legs) + '・' + a + ' ' + r.mark(k, r.end) })); }
    const t = r.duel[0]; if (r.step === 2) return [{ k: 'go', n: 'いま出る', t: a + 'が強いほど得。脚を大きく使う' }, ...(t ? [{ k: 'tail', n: t + 'の後ろにつく', t: '脚が残る。最後に差しやすくなる' }] : []), { k: 'hold', n: 'まだ待つ', t: 'スプリントが強いほど、あとで得' }];
    const b = live(r).find(k => r.spell(k) === 'bolt' && ready(r, k) && M[k].x > -6 && !r.work[k].acts.length); return [...(b ? [{ k: 'bolt', who: b, n: '必殺「' + r.title('bolt') + '」', t: r.call(b) + 'が、前の2人まで抜く' }] : []), { k: 'kick', n: '踏み切る', t: '残った脚を、全部出す' }, { k: 'side', n: (t || '前') + 'と並んで競る', t: '脚が相手より残っていれば得' }, { k: 'jump', n: '後ろから差す', t: r.tail ? '後ろにいたので、差しやすい' : 'スプリントが強い時に得' }];
  }
  function final(r, c) {
    const M = r.men, g = r.g, Q = r.sch, sp = 'sprint';
    if (r.step === 1) {
      const up = r.C?.up ?? 8; for (const n of rivals(r)) Q[n].v = worth(Q[n], Q[n].ab[r.end], Q[n].ab.sprint) + g() * 6 + up + Q[n].legs * .2; for (const x of r.rest) x.v = worth({ x: x.out ? -30 : 0, legs: 50 }, x.c, x.c) + g() * 6 + up; r.duel = foes(r); r.n = live(r).filter(k => M[k].x > -6).length; if (!c) { r.v = -99; r.hero = ''; r.step = 4; return finish(r); }
      r.hero = c.who; r.work[c.who].duel = 1; const h = M[c.who], give = k => M[k].legs * .22 * (r.work[k].part ? 1.35 : 1) * (r.slot[k] === 'lead' ? 1.6 : 1), gave = live(r).filter(k => k !== c.who && M[k].x === h.x).sort((a, b) => give(b) - give(a)).slice(0, 3); r.leg = h.legs; for (const k of gave) { h.legs = clamp(h.legs + give(k)); // 最後の列車は3人まで。発射台は多く渡せる
        r.work[k].gave = c.who; if (!(r.spell(k) === 'bolt' && ready(r, k))) M[k].legs = Math.min(M[k].legs, 5); } // 渡した人の脚は、もう残っていない
      r.v = mine(r, c.who) - (placed(r) ? 0 : 5) + (h.x > 0 ? POS[2].end : h.x === 0 ? POS[r.pos].end : 0); r.step = 2; think(r); r.log.push(['最後の5km', r.call(r.hero) + 'で勝負に出た']); return { gave };
    }
    const h = M[r.hero], A = k => r.A(r.hero, k, 'final'), top = r.duel[0];
    if (r.step === 2) {
      const duel = clash(r, c.k), his = duel?.k; let said = ''; if (c.k === 'go') { r.v += 1 + (A(r.end) - 58) * .2; h.legs = clamp(h.legs - 18, 5); } else if (c.k === 'tail') { h.legs = clamp(h.legs - 8, 5); r.tail = top; } else { r.v += 1.5 + (A(sp) - 56) * .12; h.legs = clamp(h.legs - 4, 5); }
      for (const n of rivals(r)) { const q = Q[n]; if (duel?.n === n) { if (his === 'go') { q.v += 4; q.legs = clamp(q.legs - 22, 5); } else q.legs = clamp(q.legs - 6, 5); } else if (q.style === 'climb' && r.end === 'climb' && q.legs > 40 && q.x > -12) { q.v += 4; q.legs -= 22; said = n; } else q.legs = clamp(q.legs - 8, 5); } r.duel = foes(r); r.step = 3; think(r); return { said, duel };
    }
    const duel = clash(r, c.k); for (const n of rivals(r)) { const q = Q[n]; q.v += (q.ab.sprint - 56) * .14 + (q.legs - 40) * .04 + g() * 2; }
    if (c.k === 'bolt') { spend(r, c.who); r.hero = c.who; r.v = Math.max(r.v, mine(r, c.who)); const over = [...Object.values(Q), ...r.rest].map(q => q.v).filter(v => v > r.v).sort((a, b) => a - b); if (over.length) r.v = over[Math.min(1, over.length - 1)] + .3; r.log.push(['残り200m', r.call(c.who) + 'の「' + r.title('bolt') + '」']); }
    else r.v += c.k === 'kick' ? h.legs * .05 + (A(sp) - 50) * .06 : c.k === 'side' ? (top && h.legs > Q[top].legs ? 4 : 1) : (A(sp) - 52) * .15 + (r.tail ? 3 : 1);
    r.step = 4; const o = best(ahead(r).filter(k => k !== r.hero && !r.work[k].gave), k => mine(r, k)); if (o && mine(r, o) * .8 > r.v) { r.log.push(['残り200m', '前にいた' + r.call(o) + 'が、' + r.call(r.hero) + 'より先に来た']); r.v = mine(r, o) * .8; r.held = r.hero; r.hero = o; r.work[o].held = 1; } return { ...finish(r), duel }; // 前で逃げていた人が、そのまま先に着くこともある
  }
  /* 順位は、5人のうちいちばん先に着いた人。order=着いた順の学校 */
  function finish(r) { const l = [...rivals(r).map(n => [n, r.sch[n].v]), ...r.rest.map(x => [x.n, x.v])], up = l.filter(x => x[1] >= r.v); return r.out = { rank: up.length + 1, order: [...l, [r.us, r.v]].sort((a, b) => b[1] - a[1] || (a[0] === r.us) - (b[0] === r.us)) }; }
  return { COST, MAX, men, live, inn, ahead, late, front, packed, rivals, sec, enter, hap, reader, report, options, toll, POS, step, fanOdds, jams, spells, cast, run, cards, sign, BEAT, HAND, final, mine, placed };
});
