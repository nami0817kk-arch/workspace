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
      const q = r.sch[n], can = q.legs > 40; if (q.x) { out[n] = q.x > 0 ? 'run' : 'back'; continue; } if (q.numb === i) { out[n] = 'sit'; continue; } if (q.wise === i && can) { out[n] = 'chase'; chase++; continue; }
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
  /* アシスト：エースの前で働く人 crew（0〜3人）。star=守る相手（エース。集団にいなければ、いちばん先に着きそうな人）
     WORK=人数ごとの1人ぶんの減り。交代で走るほど軽い。shade=守りの強さ 0〜1（その場面の力と、エースとの仲で決まる）*/
  const WORK = [1, .68, .54], LINE = 3, TUG = ['pull', 'chase'], star = r => inn(r).find(k => r.men[k].ace) || best(inn(r), k => mine(r, k)), helpers = (r, who) => inn(r).filter(k => k !== star(r) && k !== who && r.men[k].legs > 8);
  const shade = (r, crew) => { const a = sec(r).ab, e = star(r); return !e ? 0 : Math.min(1, crew.filter(k => k !== e).map(k => clamp(.8 + (r.A(k, a, 'pull') - 50) * .012 + (r.near ? r.near(k, e) : 0) * .003, .4, 1.25)).sort((x, y) => y - x).slice(0, LINE).reduce((s, q, i) => s + q * [.5, .3, .2][i], 0)); };
  /* はじめに選んである2人。発射台は、最後のために残す */
  const suggest = (r, who) => helpers(r, who).filter(k => r.men[k].legs > 25 && r.slot[k] !== 'lead').sort((x, y) => fitFor(r, 'pull')(y) - fitFor(r, 'pull')(x)).slice(0, 2);
  /* 指示 o で働く人。引く・追うは、who が先頭で crew と交代する。ほかは crew がエースを守る */
  const gang = (r, o) => { const ok = helpers(r, o.who), c = [...new Set(o.crew || [])].filter(k => ok.includes(k)), tug = TUG.includes(o.k) && !o.spell; return { tug, crew: tug ? [o.who, ...c].slice(0, LINE) : o.duo === 'bait' ? [] : c.filter(k => k !== o.mate).slice(0, LINE) }; };
  /* 場面に合う3つ。学校の名前が入る */
  function options(r, p = r.pos) {
    if (r.lock) return [{ k: 'pull', n: r.call(r.lock) + 'が引き続ける', t: 'もう1区間、同じ速さで引く。止められない', who: r.lock, men: [r.lock], crew: [] }];
    const F = front(r), M = ahead(r), I = inn(r), rep = report(r), know = rep.lv > 0 ? rep.l.filter(n => r.plan[n] === 'chase') : [], a = sec(r).ab, out = [], add = (k, n, t, more) => { const l = more?.men || I, who = best(l, fitFor(r, k)); if (who) out.push({ k, n, t, who, men: l, ...more }); }, wait = (n, t) => out.push({ k: 'wait', n, t: t + rest, who: '', men: [] }), rest = p < 2 && r.i > last(r) - 2 && !placed(r) ? 'うちが前に出ないまま終わると、最後は後ろから' : a === 'climb' ? '登りなので、脚は戻らない' : p > 1 ? '前にいるので、脚はほとんど戻らない' : p ? '脚が、少し戻る' : '後ろなので、脚がよく戻る';
    const pal = packed(r).filter(n => r.sch[n].legs > 35 && r.plan[n] !== 'attack').sort((x, y) => (r.plan[y] === 'chase') - (r.plan[x] === 'chase') || r.sch[y].legs - r.sch[x].legs)[0];
    if (!I.length && !M.length) wait('追い上げを信じる', '集団に、もう仲間はいない。'); else if (F.length && !M.length) {
      wait(know.length ? know[0] + 'に追わせる' : '待つ', know.length ? 'うちは後ろで休む。' : 'だれかが追うのを待つ。'); if (pal) add('ally', pal + 'と組んで追う', '交代で引く。脚の減りは半分、相手も楽になる', { with: pal }); add('chase', 'うちだけで追う', F.join('と') + 'をつかまえる。引いた人の脚が大きく減る');
    } else if (M.length) {
      wait('集団で、ふたをする', '前の' + r.call(M[0]) + 'のために、追う学校のじゃまをする。'); if (F.length) add('ally', '前で' + F[0] + 'と組む', '交代で引く。つかまりにくくなる', { with: F[0], men: M, at: 'front' });
      if (M.length < 2) { add('send', 'もう1人、前へ送る', '前で2人になれば、逃げ切りやすい'); const o = out[out.length - 1], q = r.men[M[0]]; if (o?.k === 'send' && r.i > 1 && !q.hold && (q.x < 9 || q.legs < 30)) Object.assign(o, { duo: 'wave', mate: M[0], n: '波状攻撃' }); } if (out.length < 3) out.push({ k: 'home', n: r.call(M[0]) + 'を戻す', t: '集団に戻して、休ませる', who: M[0], men: M });
    } else { const S = sec(r); wait('待つ', jams(S) ? '道がつまりやすい。' : '集団の中にいる。'); const weak = keen(r).find(n => r.sch[n].x === 0 && r.sch[n].men === 1); add('pull', '引く', weak ? weak + 'の守りは、あと1人。引けば、はがせる' : a === 'climb' ? '速さを上げて、登れない学校を落とす' : '速さを上げて、疲れた学校を落とす');
      /* 場面ごとの、その場だけの一手。横風＝斜めの列（引くの仲間）／にらみ合い＝すきをつく（逃がすの仲間） */
      if (S.wind && I.length > 2) { add('pull', '斜めの列を組む', '', { fan: 1 }); const o = out[out.length - 1]; if (o.fan) { const d = fanOdds(r, o.who, p); o.t = (d >= 8 ? '決まりそう' : d >= 2 ? '五分五分' : 'むずかしい') + '。決まれば、風に弱い学校が切れる。失敗すると、うちの1人が切れる'; } }
      else if (S.stare) add('send', 'すきをついて逃がす', 'にらみ合いの間は、だれも追ってこない', { sly: 1 }); else {
        add('send', '1人、逃がす', 'ほかの学校が、追うしかなくなる'); const o = out[out.length - 1], e = star(r), able = I.filter(k => k !== e && r.men[k].legs > 32).sort((x, y) => fitFor(r, 'send')(y) - fitFor(r, 'send')(x));
        if (o?.k === 'send' && r.i > 0 && !r.C?.house && able.length > 1) { if (r.i > last(r) - 2 && r.men[e]?.ace && r.men[e].legs > 45) Object.assign(o, { duo: 'bait', who: e, mate: able[0], n: 'おとり攻撃' }); else { const up = a === 'climb', pull = up ? best(able.filter(k => k !== able[0]), k => r.A(k, a, 'pull') + r.men[k].legs * .3) : able[1]; Object.assign(o, { duo: up ? 'launch' : 'pair', who: able[0], mate: pull, n: up ? '発射' : '2人で逃げる' }); } } } }
    const h = aid(r), hands = h && I.filter(k => k !== h.to); if (h && hands.length) { const w = out.find(o => o.k === 'wait'), c = r.call(h.to), dry = h.k === 'water'; if (w) w.t = dry ? c + 'は、水なしで走る。脚が大きく減る' : c + 'が、自分の脚で戻るのを待つ'; out.splice(2);
      add('fetch', dry ? '1人下げて、水を運ばせる' : '1人下げて、' + c + 'を連れ戻す', dry ? '後ろの車から、' + c + 'に水を届ける' : '風よけになって、集団まで引き上げる', { men: hands, to: h.to }); }
    if (r.C?.house) for (const o of out) o.t = o.t.replace('ほかの学校', 'ほかの3人').replace(/学校/g, '人');
    for (const o of out) if (o.duo) o.t = duoText(r, o);
    for (const o of out) o.crew = o.duo === 'bait' ? [] : suggest(r, o.who).filter(k => k !== o.mate).slice(0, TUG.includes(o.k) ? 1 : 2);
    return out.slice(0, 3);
  }
  /* ---------- かんたんな札（0.52.0）---------- */
  /* 森下のおすすめ。hot=前の区間とつながる時か、相手に効く連携。ほかは、登りは強い人が引き、最後の区間までだれも前に出ていなければ出て、あとは休ませる */
  function tip(r, l) {
    const c = link(r), h = l.findIndex(o => o.k === 'send' && r.men[o.who].legs > 30 && (c || (o.duo && o.duo !== 'pair' && suit(r, o.duo).v > 0))); if (h >= 0) return { i: h, hot: 1 };
    const at = k => l.findIndex(o => o.k === k), a = sec(r).ab, e = star(r), able = k => { const o = l[at(k)]; return o && o.who !== e && r.men[o.who].legs > 25; }, late = r.i > last(r) - 1 && !placed(r);
    const go = at('fetch') >= 0 && r.men[aid(r)?.to]?.ace ? 'fetch' : a === 'climb' && able('pull') && r.A(l[at('pull')].who, a, 'pull') > 48 ? 'pull' : late ? ['ally', 'send', 'pull', 'chase'].find(able) : ''; return { i: Math.max(0, at(go || 'wait')), hot: 0 };
  }
  /* 位置と働く人を、道に合わせて決める。つまる道と最後の区間は前、その手前と登りと速い時は中、ほかは後ろで脚をためる。登りは3人・ほかは2人で守る */
  const seat = r => step(r, r.i === last(r) || jams(sec(r)) ? 2 : r.i === last(r) - 1 || sec(r).ab === 'climb' || Object.values(r.plan).includes('pull') ? 1 : 0);
  const team = (r, o) => o.duo === 'bait' ? [] : helpers(r, o.who).filter(k => k !== o.mate && r.men[k].legs > 22 && r.slot[k] !== 'lead').sort((x, y) => r.A(y, sec(r).ab, 'pull') + r.men[y].legs * .5 - r.A(x, sec(r).ab, 'pull') - r.men[x].legs * .5).slice(0, TUG.includes(o.k) || sec(r).ab !== 'climb' ? 2 : 3);
  /* 流れが変わる瞬間のおすすめ。飛び出し・遅れは、序盤は動かず、終盤は動く */
  const tipTurn = (r, l) => { const t = r.turn, f = (...k) => l.findIndex(x => k.includes(x.k)), i = ['go', 'drop'].includes(t.kind) && t.i < 4 ? l.length - 1 : f('push', 'cover', 'lift', 'front', 'block'); return i >= 0 ? i : Math.max(0, f(r.men[t.star].legs > 65 ? 'go' : 'chase')); };
  /* 最後の3回のおすすめ。相手の手が分かれば勝つ手、しない手が分かれば負けない手、分からなければ、いつもの手に勝つ手。hot=手が分かっている */
  function tipLast(r, l) { const g = r.step > 1 && r.duel?.[0] && sign(r), beat = k => Object.keys(BEAT).find(x => BEAT[x] === k), k = g && (g.wont ? BEAT[g.wont] : beat(g.will || g.top)), b = l.findIndex(o => o.k === 'bolt'); return { i: Math.max(0, b >= 0 ? b : k ? l.findIndex(o => o.k === k) : 0), hot: b >= 0 || !!g?.will }; }
  /* 送り出しの3人と順番。場所ごとに要る力と残りの脚が、いちばん合う並び */
  function bestTrain(r, c) {
    const l = pals(r, c.who), P = PART[r.end]; let top = c.train, max = 0; for (const a of l) for (const b of l) for (const d of l) if (a !== b && b !== d && a !== d) { const v = [a, b, d].reduce((x, k, i) => x + r.men[k].legs * clamp(.85 + (r.A(k, P[i], 'pull') - 52) * .035, .2, 1.8) * (r.slot[k] === 'lead' && i > 1 ? 1.6 : 1), 0); if (v > max) { max = v; top = [a, b, d]; } } return top;
  }
  /* 札に書く3つ：n だれが何をする g 良いこと b 代わりに減るもの。q は働く人まで決めた指示。数字は toll() と同じ */
  function deal(r, q) {
    const c = k => r.call(k), e = star(r), M = ahead(r), F = front(r), w = q.who && c(q.who), m = q.mate && c(q.mate), n = Math.round(toll(r, q)), T = [q.who, ...(q.crew || [])].slice(0, LINE), all = T.map(k => k && c(k)).join('と'), few = T.length > 2 ? T.length + '人' : all, cut = (x, n, z = '') => x + 'の脚が、約' + n + z + '減る', climb = sec(r).ab === 'climb', L = q.k === 'send' && link(r), f = q.duo ? suit(r, q.duo) : null; let o;
    if (q.k === 'wait') o = !e ? { n: q.n, g: '脚を残す', b: '前との差は、縮まらない' } : { n: M.length ? '集団で待って、' + c(M[0]) + 'を助ける' : c(e) + (climb ? 'を守って登る' : 'を休ませる'), g: n > 0 ? c(e) + 'の脚の減りが、約' + n + 'ですむ' : n ? c(e) + 'の脚が、約' + -n + '戻る' : c(e) + 'の脚は、減らない', b: r.i > last(r) - 2 && !placed(r) ? '前に出ないと、最後は後ろから始まる' : F.length && !M.length ? '前の' + F[0] + 'は、逃げつづける' : '相手も、休める' };
    else if (q.fan) o = { n: '横風で、斜めの列を組む', g: '決まれば、風に弱い学校が切れる', b: '失敗で、うちの1人が切れる（' + q.t.split('。')[0] + '）' };
    else if (q.k === 'pull') { const x = keen(r).find(n => r.sch[n].x === 0 && r.sch[n].men === 1); o = { n: all + (T.length > 1 ? 'で、速く引く' : 'が、速く引く'), g: x ? x + 'を守る人が、いなくなる' : climb ? '登れない学校が、遅れる' : '相手の脚が、減る', b: cut(few, n, T.length > 1 ? 'ずつ' : '') }; }
    else if (q.k === 'chase') o = { n: all + (T.length > 1 ? 'で' : 'が') + '、前を追う', g: F.join('と') + 'との差が、縮まる', b: cut(few, n, T.length > 1 ? 'ずつ' : '') };
    else if (q.k === 'ally') o = q.at ? { n: w + 'が、' + q.with + 'と組む', g: '交代で引いて、つかまりにくい', b: cut(w, n) } : { n: w + 'が、' + q.with + 'と組んで追う', g: '1人で追うより、脚が減らない', b: cut(w, n) + '。' + q.with + 'も楽' };
    else if (q.k === 'home') o = { n: w + 'を、集団に戻す', g: w + 'が休める', b: '前へ出た差が、なくなる' };
    else if (q.k === 'fetch') o = { n: w + 'が下がって、' + c(q.to) + 'を助ける', g: r.hap?.k === 'water' ? c(q.to) + 'に、水が届く' : c(q.to) + 'が、集団に戻れる', b: cut(w, n) };
    else { const p = m && Math.round(toll(r, q, q.mate)); o = !q.duo ? { n: w + 'を、前へ出す', g: q.sly ? 'にらみ合いで、だれも追えない' : M.length ? '前が2人になり、逃げやすい' : 'ほかの学校が、追って疲れる', b: cut(w, n) } : { pair: { n: w + 'と' + m + 'で、逃げる', g: '交代で引いて、つかまりにくい', b: cut(w + 'と' + m, n, 'ずつ') }, launch: { n: m + 'が引いて、' + w + 'を放つ', g: '一気に、差がつく', b: cut(w, n) + '。' + m + 'は約' + p }, bait: { n: m + 'をおとりに、' + w + 'が出る', g: '追わせたすきに、前へ出られる', b: cut(w, n) + '。' + m + 'は約' + p }, wave: { n: w + 'が、' + m + 'と入れ替わる', g: '追う学校は、休めない', b: cut(w, n) } }[q.duo]; if (f && f.old) o.b = 'もう見せた手で、見破られやすい'; else if (f?.v < 0) o.b = f.n + 'に、見破られやすい'; else if (f?.v > 0) o.g = f.n + 'に、よく効く'; if (L) o.g = L.l.length > 2 ? 'ばらばらの相手は、追えない' : L.l.join('と') + 'は、追ってこられない'; }
    if (r.C?.house) for (const k in o) o[k] = o[k].replace(/ほかの学校|追う学校/g, 'ほかの3人').replace(/学校/g, '人'); return o;
  }
  /* 区間の結果。was=走る前の snap()。v 1 うまくいった・0 変わらない・-1 失敗。why は、起きた事の文からいちばん効いたものを選ぶ */
  const snap = r => ({ men: Object.fromEntries(men(r).map(k => [k, { ...r.men[k] }])), sch: Object.fromEntries(rivals(r).map(n => [n, { x: r.sch[n].x, legs: r.sch[n].legs }])), e: men(r).find(k => r.men[k].ace && r.men[k].legs > 0 && !r.men[k].done) || star(r) || best(men(r), k => r.men[k].legs), n: keen(r).find(n => r.sch[n].x > -12) || rivals(r)[0] });
  function judge(r, o, ev, was) {
    const M = r.men, W = was.men, is = (...t) => ev.find(e => t.includes(e.t)), of = (t, f) => ev.find(e => e.t === t && f(e)), e = was.e, deaf = is('deaf'), down = W[e].x === 0 && M[e].x < 0, who = o.who, shed = is('shed', 'bare', 'thin'), gone = rivals(r).some(n => r.sch[n].x > 0 && was.sch[n].x === 0), k = o.spell ? '' : o.k; let v = 0, t = '';
    if (deaf) [v, t] = [-1, '指示が、届かなかった']; else if (down) [v, t] = [-1, r.call(e) + 'が、遅れた…']; else if (!k) [v, t] = [1, '必殺を使った！']; else if (is('fan')) [v, t] = is('fan').ok ? [1, '列が、決まった！'] : [-1, '列が、くずれた…'];
    else if (k === 'send') [v, t] = M[who].x > 0 ? [1, '前へ出た！'] : [-1, 'つかまった…']; else if (k === 'pull') [v, t] = shed ? [1, '相手が、くずれた！'] : [0, '相手は、まだ平気だ']; else if (k === 'chase' || (k === 'ally' && !o.at)) [v, t] = !front(r).length ? [1, 'つかまえた！'] : [0, 'まだ、追いつかない'];
    else if (k === 'ally') [v, t] = M[who].x > W[who].x ? [1, '差が、開いた！'] : M[who].x > 0 ? [0, 'まだ、前にいる'] : [-1, 'つかまった…']; else if (k === 'fetch') [v, t] = r.hap?.k === 'water' || M[o.to]?.x === 0 ? [1, '助けられた！'] : [-1, '間に合わなかった…']; else if (k === 'home') t = '集団に戻った';
    else [v, t] = gone ? [0, '相手が、前へ出た'] : M[e].legs > W[e].legs ? [1, '脚をためられた！'] : [1, 'ついていけた！'];
    const hit = deaf || is('fan') || (down && ev.find(x => x.who === e && ['fell', 'jam', 'spent'].includes(x.t))) || (v > 0 && is('link')) || of('duo', x => x.v) || (k === 'pull' && shed) || is('got') || is('caught') || (k === 'fetch' && is('fetch')) || is('attack') || is('shed') || is('jam', 'dry');
    return { v, t, e, n: was.n, why: hit ? hit.text : k === 'wait' ? r.call(e) + 'は、集団の中で風をよけていた' : k === 'pull' ? '相手の守りが、まだ残っている' : '' };
  }
  /* 大会の前に決める作戦 r.scheme。毎区間の、はじめの選び方（指示・位置・働く人）だけを決める。力は足さない。変えたい時は押せばいい */
  const PLAN = { climb: { n: '登りで決める', t: '登りで引いて、相手の守りをはがす。登りの強いコース向き' }, away: { n: '逃げ切る', t: '途中で1人を前へ出して、ほかの学校に追わせる' }, sprint: { n: '最後の直線で勝つ', t: 'エースを3人で守って、脚をためる。飛び出した学校だけを追う' } };
  function lead(r, l = options(r)) {
    const a = sec(r).ab, fin = r.i > last(r) - 2, F = front(r).length, M = ahead(r).length, e = r.scheme, pos = step(r, fin ? 2 : e === 'sprint' && !jams(sec(r)) ? 0 : 1);
    const k = l.some(o => o.k === 'fetch') && r.men[aid(r)?.to]?.ace ? 'fetch' : M ? 'wait' : e === 'climb' ? a === 'climb' && r.i > last(r) - 3 ? 'pull' : F && fin ? 'chase' : 'wait' : e === 'away' ? F ? fin ? 'chase' : 'wait' : r.i > last(r) - 3 ? 'send' : 'wait' : F && r.i > last(r) - 3 ? 'chase' : 'wait', i = Math.max(0, l.findIndex(o => o.k === k));
    return { i, pos, crew: TUG.includes(l[i].k) ? [l[i].who, ...l[i].crew] : helpers(r, l[i].who).filter(k => r.men[k].legs > 25 && r.slot[k] !== 'lead').sort((x, y) => fitFor(r, 'pull')(y) - fitFor(r, 'pull')(x)).slice(0, e === 'sprint' ? 3 : 2) };
  }
  /* 集団の中の位置 r.pos（0 後ろ・1 中・2 前。集団にいる全員がいっしょに動く。指示とは別に、毎区間選べる）。
     move=この区間に1人が使う脚（前へ上がるのと、前に居続けるのに要る）。後ろは風が来ないので脚がたまるが、速くなると切れやすく、足止めに遭う */
  const POS = [{ n: '後ろ', t: '脚がたまる。でも、速くなると切れやすく、足止めにも遭いやすい', lack: 5, jam: .7, go: -4, end: -5 }, { n: '中', t: '脚は、ふつうに減る。たまに足止めに遭う', lack: 0, jam: .35, go: 0, end: 0 }, { n: '前', t: '脚はほとんど戻らない。でも、足止めに遭わず、切れにくい。逃がす時も速い', lack: -4, jam: 0, go: 4, end: 6 }];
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
  const REST = [6, 2, 0]; // 後ろ・中・前にいる時、1区間に戻る脚
  /* 相手の守り q.men（はじめは3人。部内の競走には無い）。速く引かれるほど・自分で引いたり追ったりするほど、1人ずつ減る。いなくなると、脚が休まらず、最後に弱い */
  const peel = (r, n, x) => { const q = r.sch[n]; if (!q.men) return false; q.wear = (q.wear || 0) + x; if (q.wear < 1) return false; q.wear--; return !--q.men; }, alone = q => q.men === 0;
  const BARE = 1.9; // だれも前にいない時、エースが風を受けて減る脚の倍率
  /* 集団についていくのに要る力。up=速さの足し rub=力が足りない時の、脚の余分な減り */
  const need = (r, up) => (sec(r).ab === 'climb' ? 50 + r.i : 42) + up * (sec(r).ab === 'climb' ? 1 : .55), rub = a => a === 'climb' ? .75 : a === 'tech' ? .5 : .3;
  /* 2人の連携 o.duo（0.51.0。逃がす send の仲間。o.mate=もう1人）。own・pal=2人の脚の減り x=前へ出る秒の足し
     pair=交代で逃げる bait=mate が飛び出して追わせ、who（エース）が出る launch=mate が全力で引いて who を放つ wave=前の mate が下がるのと入れ替わりに who が出る */
  const DUO = { pair: { n: '2人で逃げる', own: .5, pal: .5, x: 4 }, bait: { n: 'おとり', own: 1.3, pal: 1, x: -6 }, launch: { n: '発射', own: .7, pal: .9, x: 3 }, wave: { n: '波状攻撃', own: .9, pal: 0, x: 3 } };
  /* 向き不向き：いちばん手ごわい、集団の学校 n に効くか v（1 効く・0 ふつう・-1 効きにくい）。性格 style と守り men で決まり、同じ大会で見せた手は1つずつ効かなくなる */
  const SUIT = { pair: { climb: 1, down: 1, grind: -1 }, bait: { grind: 1, sit: 1, tail: -1, down: -1 }, launch: { sit: 1, tail: 1, down: 1, grind: -1, away: -1 }, wave: {} };
  function suit(r, duo) { const n = keen(r).find(n => r.sch[n].x === 0) || packed(r)[0]; if (!n || !duo) return { n: '', v: 0, old: 0 }; const q = r.sch[n], old = r.shown?.[duo] || 0; return { n, old, v: clamp((SUIT[duo][q.style] || 0) + (q.men === undefined ? 0 : duo === 'wave' ? (q.men > 1 ? 1 : 0) : duo === 'pair' && q.men < 2 ? 1 : 0), -1, 1) - old }; }
  /* つながり：前の区間でした事が、次に前へ出る時に効く。l=動けない学校（次の区間は追ってこない） */
  const LINK = { peel: { n: 'はがして、飛ぶ', t: '守りをはがした' }, tire: { n: '追わせて、出る', t: 'さっき追った' }, fan: { n: '風で割って、逃げる', t: '風で割れた' } };
  function link(r) { const d = r.did, l = f => packed(r).filter(n => f(r.sch[n])); if (!d || d.i !== r.i - 1) return null; const x = [['fan', d.fan ? packed(r) : []], ['tire', d.out ? l(q => q.hunt === d.i) : []], ['peel', d.pull ? l(q => q.bare === d.i) : []]].filter(x => x[1].length).sort((a, b) => b[1].length - a[1].length)[0]; return x ? { k: x[0], ...LINK[x[0]], l: x[1] } : null; }
  /* 札の説明。人を選びなおすたびに作り直す */
  function duoText(r, o) {
    const w = r.call(o.who), m = r.call(o.mate); return { pair: w + 'と' + m + 'が、交代で引いて逃げる', bait: m + 'を追わせて、' + w + 'が出る', launch: m + 'が全力で引いて、' + w + 'を放つ', wave: m + 'が下がり、' + w + 'が入れ替わりに出る' }[o.duo];
  }
  /* 選ぶ前に見せる、脚の減りの見込み（マイナス=戻る）。相手の動きで変わるので「約」と出す */
  /* 区間の数がちがっても、1大会で減る脚が同じくらいになるようにする */
  const costs = r => { const H = COST[sec(r).ab]; return Object.fromEntries(Object.keys(H).map(k => [k, H[k] * r.rate])); };
  function toll(r, o, k = o.who) {
    const a = sec(r).ab, H = costs(r), p = step(r, o.pos), { tug, crew } = gang(r, o), out = k && k === o.who && (o.k === 'send' || o.at === 'front'), mv = out ? 0 : move(r, p), climb = a === 'climb', S = x => 1.3 - r.A(x, 'stam') * .006; if (o.k === 'home') return 0; k = k || star(r); if (!k) return 0;
    const n = WORK[Math.max(0, crew.length - 1)], D = DUO[o.duo], up = o.k === 'pull' ? 13 + (r.A(o.who, a, 'pull') - 50) * .4 + (crew.length - 1) * 3 : 0, how = k === o.who ? o.k : 'wait', sh = k === star(r) ? shade(r, crew) : 0, rubs = out ? 0 : Math.max(0, need(r, up) - sh * 6 * climb - r.A(k, a, how)) * rub(a) * r.cost(k, a, 'wait');
    if (D && k === o.mate) return H.solo * D.pal * S(k) * r.cost(k, a, 'send');
    if (k === o.who || crew.includes(k)) return mv + (k === o.who ? (o.k === 'ally' ? H.share : out || o.k === 'fetch' ? H.solo * (D ? D.own : 1) : H.pull * n) : (tug ? H.pull : H.solo * .8) * n) * S(k) * r.cost(k, a, k === o.who ? o.k : 'pull') + rubs;
    const rest = REST[p] + r.A(k, 'rec') * .1, sit = H.in * (p ? 1 : .8) * S(k) * (1.25 - r.A(k, 'tech') * .005) * r.cost(k, a, 'wait'); return mv + rubs + (o.k === 'wait' && !climb ? k === star(r) ? BARE * H.in * (1 - sh) - rest * sh : -rest : sit * (k === star(r) ? 1.6 - .9 * sh : 1)); // マイナスは、脚が戻る
  }
  /* 起きた事を、1行の文にする。大事なものは r.log にも残す（結果の画面で読む） */
  function tell(r, e) {
    const c = e.who && r.call(e.who); let t = '', keep = ['shed', 'back', 'fell', 'send', 'spell'].includes(e.t);
    if (e.t === 'spell') t = c + 'の「' + r.title(e.id) + '」' + (e.to ? '。' + (r.men[e.to] ? r.call(e.to) + 'が、集団に戻った' : e.to + 'の動きを止めた') : e.l ? '。' + e.l.join('と') + 'が、いない相手を追った' : e.ok === false ? '。でも、見破られた' : ''); if (e.t === 'attack') t = r.S(e.n) + 'が、集団から飛び出した！'; if (e.t === 'got') { keep = e.by.length; t = keep ? e.by.join('と') + 'が追って、' + e.n + 'をつかまえた' : e.n + 'は力を使い切り、集団に戻った'; }
    const all = (e.crew || []).map(k => r.call(k)).join('・'), ace = e.star && r.call(e.star); if (e.t === 'guard') t = all ? all + 'が、' + ace + 'の前に入って、守る' : ace + 'の前に、だれもいない。1人で風を受けている'; if (e.t === 'spent') { t = c + 'は、脚を使い切って下がった。「あとは、頼む」'; keep = 1; }
    if (e.t === 'duo') { const m = r.call(e.mate); t = { pair: c + 'と' + m + 'が、2人で飛び出した', bait: m + 'が飛び出し、' + (e.took.length ? e.took.join('と') + 'が追った。その横を、' + c + 'が抜けていく' : 'だれも追わない。それでも' + c + 'は、前へ出た'), launch: m + 'が全力で引き、' + c + 'を前へ放った', wave: m + 'が下がると同時に、' + c + 'が飛び出した' }[e.k] + (e.v < 0 && e.n ? '。でも、' + e.n + 'は見破っていた' : e.v > 0 && e.n ? '。' + e.n + 'は、動けない' : '') + '！'; keep = 1; } if (e.t === 'link') { t = 'つながった！「' + e.n + '」。' + e.l.join('と') + 'は、' + (e.l.length > 3 ? 'ばらばらで、' : e.why + 'ばかりで、') + '追えない'; keep = 1; }
    if (e.t === 'after') { t = e.say; keep = e.keep; } if (e.t === 'bare') { t = r.S(e.n) + 'の前に、もう守る人がいない！'; keep = 1; }
    if (e.t === 'pull') t = e.crew?.length > 1 ? all + 'が、交代で引く。集団の速さが上がった' : c + 'が先頭へ。集団の速さが上がった'; if (e.t === 'fan') { t = e.ok ? c + 'が、斜めの列を作った。風下の学校が、ついてこられない' : '斜めの列が、そろわない。風が、すき間に入ってきた'; keep = 1; } if (e.t === 'pos') t = e.p > 1 ? 'うちの全員が、集団の前へ上がった' : e.p ? 'うちは、集団のまんなかへ' : 'うちは、集団の後ろへ下がった'; if (e.t === 'jam') { t = e.n ? '前がつまって、' + e.n + 'が足止めされた' : c + 'が、前のつまりに巻き込まれた！'; keep = !e.n; } if (e.t === 'shed') t = r.S(e.n) + 'が、集団から遅れた！'; if (e.t === 'thin') t = '速さについていけず、' + e.n + '校が後ろへ消えた'; if (e.t === 'send') t = (e.sly ? 'にらみ合いのすきに、' : '') + c + (e.sly ? 'が飛び出した！' : 'が前へ飛び出した！'); if (e.t === 'home') t = c + 'が、集団に戻って脚を休める'; if (e.t === 'caught') t = c + 'は、集団につかまった';
    if (e.t === 'fetch') { t = c + 'が下がって、' + r.call(e.to) + (e.k === 'water' ? 'に水を届けた' : 'を集団まで連れ戻した！'); keep = 1; } if (e.t === 'dry') t = c + 'の脚が、重い。水が、最後まで足りなかった';
    if (e.t === 'fell') t = c + (e.last ? 'は、最後のひと引きを終えて下がった' : 'が、集団から離れた'); if (e.t === 'alone') t = c + 'が、' + e.x + '秒後ろを1人で走っている'; if (e.t === 'back') t = c + 'が、集団に戻ってきた！'; if (e.t === 'join') t = e.n + 'が、集団に戻った'; if (e.t === 'deaf') { t = c + 'は、指示を聞かなかった！'; keep = 1; }
    e.text = t; if (keep) r.log.push([e.end ? '最後の5km' : e.ti || sec(r).ti, t.replace(/！$/, '')]); return e;
  }
  /* 1区間を走る。o={ k, who, with, at, spell, deaf }。返すのは、起きた事の並び */
  function run(r, o) {
    const g = r.g, S = sec(r), a = S.ab, H = costs(r), p = step(r, o.pos), L = POS[p], ev = [], M = r.men, Q = r.sch, climb = a === 'climb', { tug, crew } = gang(r, o), each = WORK[Math.max(0, crew.length - 1)], cap = star(r), sh = shade(r, crew), D = o.k === 'send' && !o.spell && r.men[o.mate] ? DUO[o.duo] : null, fit = D && suit(r, o.duo), chain = o.k === 'send' && !o.spell ? link(r) : null, stuck = chain ? chain.l.filter(n => r.plan[n] !== 'attack') : [], had = ahead(r).length, by = { ...r.plan }, role = {}, help = o.k === 'fetch' ? aid(r) : null, push = e => { ev.push(tell(r, e)); }, sp = o.spell, W = r.work, f0 = front(r), hunted = Object.values(by).includes('chase');
    const A = (k, how) => (r.A(k, a, how) + (r.boost || 0)) * (M[k].weak === r.i ? .5 : 1), stam = k => 1.3 - r.A(k, 'stam') * .006, pay = (k, n, how) => { const m = M[k], was = m.legs; m.legs = clamp(m.legs - n * r.cost(k, a, how)); W[k].spent += was - m.legs; }, lose = (n, x, own) => { Q[n].legs = clamp(Q[n].legs - x * (own && TIRE[Q[n].style] || 1) * (.9 + g() * .2) * (sp === 'calm' && by[n] !== 'sit' ? 2 : 1)); };
    if (o.deaf) push({ t: 'deaf', who: o.deaf }); if (sp) push(spend(r, o.who)); if (o.who && !['home', 'wait'].includes(o.k)) { W[o.who].acts.push({ ti: S.ti, ab: a, k: o.k, i: r.i, wind: S.wind }); role[o.who] = o.k; }
    if (D) { const how = o.duo === 'launch' ? 'pull' : 'send'; if (o.duo !== 'wave') { W[o.mate].acts.push({ ti: S.ti, ab: a, k: how, i: r.i, as: o.duo + '2' }); role[o.mate] = 'mate'; } W[o.who].acts.at(-1).as = o.duo; }
    for (const k of crew) if (k !== o.who) { role[k] = 'help'; W[k].guard = (W[k].guard || 0) + 1; if (tug) W[k].acts.push({ ti: S.ti, ab: a, k: o.k, i: r.i, wind: S.wind }); } else if (cap) W[k].guard = (W[k].guard || 0) + 1;
    if (cap && !tug && cap !== o.who && (crew.length || o.k === 'wait')) push({ t: 'guard', crew, star: cap });
    const chasers = Object.keys(by).filter(n => by[n] === 'chase'); let up = Object.values(by).includes('pull') ? 9 : 0; // up=集団の速さの足し
    if (o.k === 'pull') { up += 13 + (A(o.who, 'pull') - 50) * .4 + (sp === 'engine' || r.lock ? 6 : 0) + (sp === 'late' ? 8 : 0) + (tug ? (crew.length - 1) * 3 : 0); if (!o.fan) push({ t: 'pull', who: o.who, crew: tug ? crew : [] }); }
    let cut = [], bad = ''; // 斜めの列：決まれば風に弱い学校が切れ、失敗すると、うちのいちばん弱い1人が切れる
    if (o.fan) { const d = fanOdds(r, o.who, p), ok = d > -4 + g() * 12; if (ok) { const P = A(o.who, 'pull'); cut = packed(r).filter(n => Q[n].ab[a] < P - 2).sort((x, y) => Q[x].ab[a] - Q[y].ab[a]).slice(0, 3); up += 5; } else bad = best(inn(r).filter(k => k !== o.who && !M[k].ace), k => -A(k, 'wait')); push({ t: 'fan', who: o.who, ok }); }
    if (p !== r.pos && inn(r).length) push({ t: 'pos', p }); const mv = move(r, p); r.pos = p; if (p === 2 && inn(r).length) r.fronted = r.i;
    r.lock = sp === 'engine' ? o.who : null; if (sp === 'late') { M[o.who].x = 0; M[o.who].legs = Math.max(1, M[o.who].legs); }
    /* 追う力。前にいる全員に同じだけ効く */
    let hunt = chasers.reduce((s, n) => s + 8 + Q[n].legs * .06, 0); if (o.k === 'chase') hunt += 15 + (A(o.who, 'chase') - 50) * .3 + (sp === 'chase' ? 99 : 0) + (tug ? (crew.length - 1) * 5 : 0); if (o.k === 'ally' && o.at !== 'front') { hunt += 20 + (A(o.who, 'ally') - 50) * .15; by[o.with] = 'chase'; } if (ahead(r).length && o.k === 'wait' && hunt) hunt *= .7; if (o.sly) hunt *= .3;
    if (o.k === 'home') { M[o.who].x = 0; push({ t: 'home', who: o.who }); }
    /* 前で逃げている人と学校 */
    const many = ahead(r).length + f0.length > 1, deal = o.at === 'front', base = climb || a === 'tech' ? 11 : 9;
    if (o.duo === 'wave' && D) { M[o.mate].x = 0; M[o.mate].hold = 0; role[o.mate] = 'mate'; }
    for (const k of ahead(r)) { const m = M[k]; m.x = Math.max(0, m.x + base + (A(k, 'send') - 58) * .3 + (many ? 4 : 0) + (deal ? 5 : 0) - hunt); pay(k, (many ? H.share * (m.duo ? .4 : 1) : H.solo) * stam(k), 'send'); role[k] = 'send'; if (m.hold) { m.x = Math.max(m.x, 6); if (!--m.hold) m.end = 1; } else if (m.end) { m.x = 0; m.end = 0; } if (!m.legs) m.x = 0; if (!m.x) { m.duo = 0; push({ t: 'caught', who: k }); } else W[k].ahead++; }
    for (const n of f0) { const q = Q[n]; q.x = Math.max(0, q.x + base + (q.ab[a] - 58) * .3 + (many ? 4 : 0) + (deal && o.with === n ? 5 : 0) - hunt * (q.free === r.i ? .4 : 1)); lose(n, many ? H.share : H.solo, 1); if (q.legs < 8) q.x = 0; if (!q.x) push({ t: 'got', n, by: [...(['chase', 'ally'].includes(o.k) && !deal ? ['うち'] : []), ...Object.keys(by).filter(x => by[x] === 'chase')] }); }
    /* 新しく飛び出す */
    for (const n in by) if (by[n] === 'attack') { Q[n].x = Math.max(5, 11 + (Q[n].ab[a] - 58) * .35 - up * .2 + g() * 4); lose(n, H.solo, 1); push({ t: 'attack', n }); }
    if (o.k === 'send') { const m = M[o.who], top = Math.max(0, ...rivals(r).map(n => Q[n].x)); m.x = Math.max(5, 10 + (A(o.who, 'send') - 58) * .3 + (r.A(o.who, 'sprint') - 50) * .25 - up * .2 + L.go); if (sp === 'cruise') m.hold = 1; if (sp === 'line') m.x = Math.max(m.x, top, 12); if (sp === 'gale') { m.x = 16; m.weak = r.i + 1; }
      if (sp === 'summit') { for (const n of front(r)) if (Q[n].ab.climb < 70) Q[n].x = 0; m.x = 1 + m.legs * .1; up += 4; } pay(o.who, sp === 'summit' ? 26 : H.solo * stam(o.who), 'send'); if (!m.legs) m.legs = 1; if (o.sly) m.x += 5; W[o.who].ahead++;
      if (D) { const b = M[o.mate], solo = H.solo * stam(o.who); m.legs = clamp(m.legs + solo * (1 - D.own) * r.cost(o.who, a, 'send'), 1); if (D.pal) { pay(o.mate, H.solo * D.pal * stam(o.mate), 'send'); b.legs = Math.max(1, b.legs); }
        m.x += D.x + fit.v * 5 + (o.duo === 'launch' ? (A(o.mate, 'pull') - 55) * .12 : 0); let took = []; if (o.duo === 'pair') { b.x = m.x = Math.max(5, m.x); b.duo = m.duo = 1; W[o.mate].ahead++; for (const n of packed(r)) if (HUNT[Q[n].style]) lose(n, 6 + fit.v * 4); }
        if (o.duo === 'bait') { took = packed(r).filter(n => by[n] !== 'attack' && (n === fit.n ? fit.v > 0 : (SUIT.bait[Q[n].style] || 0) > 0)).slice(0, 2); for (const n of took) { lose(n, H.solo * .6); Q[n].hunt = r.i; peel(r, n, .5); } m.x += took.length; }
        m.x = Math.max(2, m.x); if (fit.n) { if (fit.v > 0) { Q[fit.n].numb = r.i + 1; lose(fit.n, 10); } if (fit.v < 0) Q[fit.n].wise = r.i + 1; } (r.shown ??= {})[o.duo] = (r.shown[o.duo] || 0) + 1; push({ t: 'duo', k: o.duo, who: o.who, mate: o.mate, n: by[fit.n] === 'attack' ? '' : fit.n, v: Math.sign(fit.v), took }); } else if (!sp) push({ t: 'send', who: o.who, sly: o.sly });
      if (stuck.length) { for (const n of stuck) { Q[n].numb = r.i + 1; lose(n, chain.k === 'tire' ? 16 : 8); if (Q[n].wise) Q[n].wise = 0; } m.x += Math.min(6, 2 + stuck.length * 1.5); if (o.duo === 'pair' && D) M[o.mate].x = m.x; push({ t: 'link', k: chain.k, n: chain.n, why: chain.t, l: stuck, who: o.who }); r.chains = (r.chains || 0) + 1; } }
    /* 集団の中。登りで速さに合わない人は、脚が残っていても遅れる */
    const want = need(r, up), tear = (q, lack) => climb && lack > 13 + q.legs * .12, drop = (q, x) => { q.x = -Math.round(10 + x * .4); q.fell = r.i; }, seg = { ti: S.ti, ab: a, k: o.k, id: o.who || o.deaf || '', heard: !o.deaf, hunted, fell: [], lack: 0, leg: 0 }, I = inn(r);
    for (const k of I) { if (role[k] === 'send' || role[k] === 'mate') continue; const m = M[k], lead = role[k] && k === o.who, hand = role[k] === 'help', me = k === cap && !lead, lack = want - (me && climb ? sh * 6 : 0) - A(k, lead ? o.k : 'wait'); if (mv) m.legs = clamp(m.legs - mv, 1); seg.lack += Math.max(0, lack) / I.length; seg.leg += m.legs / I.length;
      const safe = r.wall && r.wall !== k; if (sp === 'chase' && lead) m.legs = Math.min(m.legs, 10); else if (lead) pay(k, (o.k === 'ally' ? H.share : help ? H.solo : H.pull * (tug ? each : 1)) * stam(k) * (sp === 'engine' ? .75 : 1), o.k); else if (hand && !safe) pay(k, (tug ? H.pull : H.solo * .8) * each * stam(k), 'pull'); else if (r.wall === k) pay(k, 34 * stam(k), 'pull'); else if (o.k === 'wait' && !climb) m.legs = clamp(m.legs + (REST[p] + r.A(k, 'rec') * .1) * (me && !safe ? sh : 1) - (me && !safe ? BARE * H.in * (1 - sh) : 0), me ? 1 : 0); else if (!safe) pay(k, H.in * (p ? 1 : .8) * stam(k) * (1.25 - r.A(k, 'tech') * .005) * (me ? 1.6 - .9 * sh : 1), 'wait');
      if (lack > 0 && !safe) pay(k, lack * rub(a), 'wait'); if (!m.legs || (tear(m, lack + L.lack) && !safe) || (sp === 'late' && lead) || k === bad) { drop(m, Math.max(0, lack)); seg.fell.push(k); W[k].fell = 1; if (sp === 'late' && lead) { m.done = 1; m.legs = 0; } if (hand && !m.legs) { m.done = 1; push({ t: 'spent', who: k }); } else push({ t: 'fell', who: k, last: lead }); if (lead) W[k].last = 1; } }
    const g0 = Object.fromEntries(rivals(r).map(n => [n, Q[n].men])); for (const n of packed(r)) { const q = Q[n], lack = want - q.ab[a], w = by[n]; if (w === 'pull') lose(n, H.pull, 1); else if (w === 'chase') lose(n, o.k === 'ally' && o.with === n ? H.share : H.pull * .85, 1); else if (w === 'sit' && !climb && !alone(q)) q.legs = clamp(q.legs + 4); else lose(n, H.in * (alone(q) ? climb ? 1.4 : .6 : 1)); if (peel(r, n, Math.max(0, up - 4) * .026 + (['pull', 'chase'].includes(w) ? TIRE[q.style] ? .25 : .4 : .06))) push({ t: 'bare', n }); if (q.men < g0[n]) q.bare = r.i; if (w === 'chase') q.hunt = r.i; if (lack > 0) lose(n, lack * (climb ? 2 : 1.4)); if (q.legs < 8 || tear(q, lack) || cut.includes(n)) { drop(q, Math.max(0, lack)); push({ t: 'shed', n }); } }
    /* 足止め：待っている学校と、うちの2人（後ろにいるほど遭いやすい。引いている間は前なので遭わない） */
    if (jams(S)) { let n = 0; for (const x of packed(r)) if (by[x] === 'sit' && n < 2 && g() < (r.env === 'rain' ? .4 : .3)) { Q[x].x = -6; Q[x].fell = r.i; n++; push({ t: 'jam', n: x }); }
      if (o.k !== 'pull' && g() < L.jam * (r.env === 'rain' ? 1.4 : 1)) for (const k of inn(r).map(k => [k, g()]).sort((x, y) => x[1] - y[1]).slice(0, p ? 2 : 4).map(x => x[0] === cap && inn(r).includes(crew[0]) ? crew[0] : x[0]).filter((k, i, l) => l.indexOf(k) === i)) { M[k].x = p ? -9 : -14; M[k].legs = clamp(M[k].legs - 10 * r.rate, 1); M[k].fell = r.i; W[k].fell = 1; seg.fell.push(k); push({ t: 'jam', who: k }); } }
    { const l = r.rest.filter(x => !x.out).sort((x, y) => x.c - y.c), n = up > 11 ? Math.min(l.length, Math.ceil(r.rest.length * (climb ? .3 : .15))) : 0; if (n) { l.slice(0, n).forEach(x => { x.out = 1; }); push({ t: 'thin', n }); } }
    /* 助けに下がった人と、水 */
    if (help) { const m = M[help.to]; if (help.k === 'wheel') { m.x = 0; m.back = 1; } else m.legs = clamp(m.legs + 10); push({ t: 'fetch', who: o.who, to: help.to, k: help.k }); } else if (r.hap?.k === 'water' && M[r.hap.who]?.x >= 0) { M[r.hap.who].legs = clamp(M[r.hap.who].legs - 14, 1); push({ t: 'dry', who: r.hap.who }); }
    /* 遅れた人の追い上げ */
    for (const k of late(r)) { const m = M[k]; if (m.fell === r.i) continue; m.legs = clamp(m.legs + (3 + r.A(k, 'rec') * .12) * (climb ? .6 : 1)); m.x = Math.min(0, m.x + 5 + r.A(k, 'rec') * .09 + (A(k, 'wait') - 50) * .1 + (a === 'tech' ? 5 : climb ? -2 : 1) - up * .35 - hunt * .1); if (m.x > -1) { m.x = 0; m.back = 1; W[k].back = 1; push({ t: 'back', who: k }); } else push({ t: 'alone', who: k, x: Math.ceil(-m.x) }); }
    for (const n of rivals(r)) { const q = Q[n]; if (q.x < 0 && q.fell !== r.i) { q.legs = clamp(q.legs + 8); q.x = Math.min(0, q.x + 5 - up * .3); if (q.x > -1) { q.x = 0; push({ t: 'join', n }); } } }
    r.did = { i: r.i, pull: o.k === 'pull', out: had || (D && o.duo === 'bait'), fan: !!o.fan && ev.some(e => e.t === 'fan' && e.ok) };
    r.turn = turnOf(r, ev, hunted); r.crew = crew; r.segs.push(seg); r.boost = 0; r.wall = null; r.i++; if (r.i <= last(r)) enter(r); else { r.step = 1; r.lock = null; // 最後の区間で遅れた人も、残り5kmまでにもう1度だけ追う
      for (const k of late(r)) { const m = M[k]; m.x = Math.min(0, m.x + 8 + r.A(k, 'rec') * .16); if (m.x > -1) { rejoin(m); W[k].back = 1; push({ t: 'back', who: k, end: 1 }); } } } return ev;
  }
  /* 流れが変わる瞬間。区間のあとに1度だけ選ぶ。1つの大会で2回まで、同じ種類は1回だけ。めずらしいものを先に出す
     near=逃げた仲間がつかまりそう weary=エースが苦しい crash=仲間がつまりに巻き込まれた rain=雨が降り出した go=手ごわい学校が飛び出した drop=手ごわい学校が遅れた */
  const TURNS = 2, keen = r => { const l = rivals(r).sort((x, y) => r.sch[y].ab[r.end] - r.sch[x].ab[r.end]); return [...new Set([r.C?.foe?.school, l[0], l[1]])].filter(n => r.sch[n]); };
  const spare = (r, n = 2) => helpers(r).filter(k => r.men[k].legs > 20 && r.slot[k] !== 'lead').sort((x, y) => r.men[y].legs - r.men[x].legs).slice(0, n);
  function turnOf(r, ev, hunted) {
    if (r.C?.house || r.lock || (r.turns || 0) >= TURNS || !star(r)) return null; const K = keen(r), M = r.men, e = star(r), men = spare(r), hit = (t, f) => ev.find(e => t.includes(e.t) && K.includes(e.n) && f(r.sch[e.n].x))?.n, l = [], add = (kind, n, more) => { if (!r.met?.includes(kind)) l.push({ kind, n, men, ...more }); };
    const run = ahead(r).find(k => M[k].x < 9 && !M[k].hold); if (run && hunted && men.length) add('near', run); if (M[e].ace && M[e].legs < 56 && r.i > 1 && r.i < last(r) && men.length) add('weary', e);
    const down = ev.find(x => x.t === 'jam' && x.who && M[x.who].x < 0 && !M[x.who].ace)?.who; if (down && men.length) add('crash', down);
    if (r.env !== 'rain' && r.C?.env?.includes('rain') && !r.sure && r.i > 0 && r.i < last(r) && !r.met?.includes('rain') && r.g() < .3) { r.env = 'rain'; add('rain', ''); }
    const go = !ahead(r).length && hit(['attack'], x => x > 0), off = hit(['shed', 'jam'], x => x < 0); if (go) add('go', go); if (off && men.length) add('drop', off);
    return l.length ? { ...l[0], ti: sec(r).ti, ab: sec(r).ab, i: r.i, star: e } : null;
  }
  /* 追う力 − 相手との差。プラスなら、つかまえる */
  const reach = (r, t) => t.men.reduce((s, k) => s + 9.5 + (r.A(k, t.ab, 'chase') - 50) * .25, 0) - r.sch[t.n].x, tuck = (r, t) => best(inn(r).filter(k => k !== t.star && r.men[k].legs > 35), k => r.A(k, 'tech') + r.men[k].legs * .3);
  function turns(r) {
    const t = r.turn, l = t.men.map(k => r.call(k)).join('と'), each = t.men.length > 1 ? 'ずつ' : '', cut = n => '脚が約' + Math.round(n * r.rate) + each + '減る', e = r.call(t.star), c = r.men[t.n] && r.call(t.n);
    if (t.kind === 'near') return [{ k: 'block', n: l + 'が、集団にふたをする', t: '追う学校の前に入る。' + cut(8) }, { k: 'home', n: c + 'を戻す', t: '集団で休ませる。脚が少し戻る' }, { k: 'stay', n: 'そのまま行かせる', t: '次の区間で、つかまるかもしれない' }];
    if (t.kind === 'weary') return [{ k: 'cover', n: l + 'が、前に入って休ませる', t: e + 'の脚が戻る。' + cut(9) }, { k: 'slow', n: '集団の速さを落とす', t: '全員の脚が少し戻る。相手も休める' }, { k: 'stay', n: '耐えさせる', t: 'ほかの人の脚を残す' }];
    if (t.kind === 'crash') return [{ k: 'lift', n: r.call(t.men[0]) + 'が下がって、連れ戻す', t: '脚が約' + Math.round(9 * r.rate) + '減る。' + c + 'は、集団に戻れる' }, { k: 'all', n: '全員で待つ', t: '集団の後ろまで下がる。全員の脚が少し減る' }, { k: 'stay', n: '先へ行く', t: c + 'は、自分の脚で追う' }];
    if (t.kind === 'rain') return [{ k: 'front', n: '全員で前へ上がる', t: 'つまりに遭わない。全員の脚が約' + Math.round(4 * r.rate) + '減る' }, ...(!ahead(r).length && tuck(r, t) ? [{ k: 'dash', n: r.call(tuck(r, t)) + 'が、雨の中を飛び出す', t: 'みんなが怖がる間に逃げる。脚が約' + Math.round(15 * r.rate) + '減る' }] : []), { k: 'stay', n: '集団の中で、ていねいに走る', t: '脚は減らない。道が、つまりやすくなる' }];
    return t.kind === 'go' ? [...(l ? [{ k: 'chase', n: l + 'に追わせる', t: (reach(r, t) >= 0 ? 'つかまえられそう' : '差は縮まる') + '。' + cut(11) }] : []), { k: 'go', n: e + 'が、自分でつく', t: '2人で前へ。脚が約' + Math.round(42 * r.rate) + '減り、守る人もいなくなる' }, { k: 'let', n: '見送る', t: '脚は減らない。' + t.n + 'は、もっと前へ行く' }]
      : [{ k: 'push', n: l + 'で引いて、突き放す', t: '戻ってこられなくする。' + cut(11) }, { k: 'stay', n: 'このまま進む', t: '脚を残す。' + r.S(t.n) + 'は、戻ってくるかもしれない' }];
  }
  function act(r, k) {
    const t = r.turn, q = r.sch[t.n], m = r.men[t.n], all = t.men.map(x => r.call(x)).join('・'), c = m && r.call(t.n), s = r.call(t.star), pay = (x, n, how = 'chase') => { const m = r.men[x], was = m.legs; m.legs = clamp(m.legs - n * r.rate * r.cost(x, t.ab, how), 1); r.work[x].spent += was - m.legs; }, work = (l, k) => { for (const x of l) r.work[x].acts.push({ ti: t.ti, ab: t.ab, k, i: t.i }); }, rest = (x, n) => { r.men[x].legs = clamp(r.men[x].legs + n * r.rate); };
    let who = t.star, text = 'いまの速さのまま、進む', keep = !['let', 'stay'].includes(k); r.turn = null; r.turns = (r.turns || 0) + 1; r.met = [...(r.met || []), t.kind];
    if (k === 'chase' || k === 'push') { for (const x of t.men) pay(x, 11); work(t.men, 'chase'); }
    if (k === 'chase') { q.x = Math.max(0, Math.ceil(-reach(r, t))); q.legs = clamp(q.legs - (q.x ? 8 : 22)); text = all + 'が追った。' + (q.x ? '差が、' + q.x + '秒まで縮まった' : t.n + 'を、つかまえた！'); }
    if (k === 'go') { r.men[t.star].x = Math.max(2, q.x); pay(t.star, 42); r.work[t.star].ahead++; work([t.star], 'send'); text = s + 'が、自分で' + t.n + 'の後ろについた！'; } if (k === 'let') { q.x += 6; q.free = r.i; text = t.n + 'の背中が、遠くなっていく'; } if (k === 'push') { q.x -= 22; q.legs = clamp(q.legs - 24); text = all + 'が一気に引いた。' + t.n + 'が、見えなくなった'; }
    if (k === 'block') { for (const x of t.men) { pay(x, 8, 'wait'); r.work[x].guard = (r.work[x].guard || 0) + .5; } m.x += 9; who = t.n; text = all + 'が、集団の前にふたをした。' + c + 'との差が、' + Math.ceil(m.x) + '秒に開いた'; } if (k === 'home') { m.x = 0; rest(t.n, 6); who = t.n; text = c + 'が、集団に戻って脚を休める'; }
    if (k === 'cover') { for (const x of t.men) { pay(x, 9, 'wait'); r.work[x].guard = (r.work[x].guard || 0) + .5; } rest(t.star, 6 * t.men.length + 1); text = all + 'の後ろで、' + s + 'が息を整えた'; } if (k === 'slow') { for (const x of inn(r)) rest(x, x === t.star ? 6 : 3); for (const n of packed(r)) r.sch[n].legs = clamp(r.sch[n].legs + 7); text = '集団の速さが、ゆるんだ。どの学校も、水を口にする'; }
    if (k === 'lift') { pay(t.men[0], 9); work([t.men[0]], 'fetch'); m.x = 0; m.back = 1; r.work[t.n].back = 1; who = t.men[0]; text = r.call(who) + 'が下がって、' + c + 'を集団まで連れ戻した！'; } if (k === 'all') { for (const x of inn(r)) pay(x, 3, 'wait'); m.x = 0; m.back = 1; r.pos = 0; r.work[t.n].back = 1; text = '全員が速さをゆるめた。' + c + 'が、集団の最後尾で追いついた'; }
    if (k === 'front') { for (const x of inn(r)) pay(x, 4, 'wait'); r.pos = 2; r.fronted = t.i; text = '雨の中、うちの全員が集団の前へ上がった'; } if (k === 'dash') { who = tuck(r, t); r.men[who].x = 12; pay(who, 15, 'send'); r.work[who].ahead++; work([who], 'send'); text = r.call(who) + 'が、雨の中へ飛び出した！'; }
    return tell(r, { t: 'after', k, n: t.n, ti: t.ti, ok: k === 'chase' && !q.x, crew: t.men, star: t.star, who, say: text, keep });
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
  /* 送り出し：残り5kmを3つに分け、1人ずつ前で引く。PART=その所で要る力。give=エースに残せる脚。発射台は、最後に引くと1.6倍 */
  const PART = { climb: ['flat', 'climb', 'climb'], flat: ['stam', 'flat', 'sprint'], sprint: ['flat', 'stam', 'sprint'] };
  const SPOT = { climb: ['平地', '登り', '最後の登り'], flat: ['長い道', '平地', '最後の直線'], sprint: ['平地', '長い道', '最後の直線'] };
  const pals = (r, who) => live(r).filter(k => k !== who && Math.abs(r.men[k].x - r.men[who].x) <= 6), give = (r, k, i, n) => r.men[k].legs * .24 * clamp(.85 + (r.A(k, PART[r.end][i], 'pull') - 52) * .035, .2, 1.8) * (r.work[k].part ? 1.35 : 1) * (r.slot[k] === 'lead' && i === n - 1 ? 1.6 : 1);
  const train = (r, who) => { const l = pals(r, who).sort((a, b) => r.men[b].legs - r.men[a].legs).slice(0, LINE), z = l.find(k => r.slot[k] === 'lead'); return z ? [...l.filter(k => k !== z), z] : l; };
  /* 選べる札。いないときは空 */
  function cards(r) {
    const M = r.men, a = NAME[r.end], sorted = l => l.sort((x, y) => mine(r, y) - mine(r, x)).slice(0, 3);
    if (r.step === 1) { const l = live(r), near = l.filter(k => M[k].x > -6); return sorted(near.length ? near : l).map(k => ({ k: 'who', who: k, train: train(r, k), n: r.call(k) + 'で勝負する', t: (M[k].x > 0 ? '前に' + Math.ceil(M[k].x) + '秒。' : M[k].x < 0 ? Math.ceil(-M[k].x) + '秒後ろから。' : M[k].back ? '戻ってきた脚で。' : placed(r) ? ['集団の後ろから。', '集団から。', '集団の前から。'][r.pos] : '集団の後ろから。') + '脚 ' + Math.round(M[k].legs) + '・' + a + ' ' + r.mark(k, r.end) })); }
    const t = r.duel[0]; if (r.step === 2) return [{ k: 'go', n: 'いま出る', t: a + 'が強いほど得。脚を大きく使う' }, ...(t ? [{ k: 'tail', n: t + 'の後ろにつく', t: '脚が残る。最後に差しやすくなる' }] : []), { k: 'hold', n: 'まだ待つ', t: 'スプリントが強いほど、あとで得' }];
    const b = live(r).find(k => r.spell(k) === 'bolt' && ready(r, k) && M[k].x > -6 && !r.work[k].acts.length); return [...(b ? [{ k: 'bolt', who: b, n: '必殺「' + r.title('bolt') + '」', t: r.call(b) + 'が、前の2人まで抜く' }] : []), { k: 'kick', n: '踏み切る', t: '残った脚を、全部出す' }, { k: 'side', n: (t || '前') + 'と並んで競る', t: '脚が相手より残っていれば得' }, { k: 'jump', n: '後ろから差す', t: r.tail ? '後ろにいたので、差しやすい' : 'スプリントが強い時に得' }];
  }
  function final(r, c) {
    const M = r.men, g = r.g, Q = r.sch, sp = 'sprint';
    if (r.step === 1) {
      const up = r.C?.up ?? 8; for (const n of rivals(r)) Q[n].v = worth(Q[n], Q[n].ab[r.end], Q[n].ab.sprint) + g() * 6 + up + Q[n].legs * .2 + (Q[n].men === undefined ? 0 : (Q[n].men - 1.5) * 2); for (const x of r.rest) x.v = worth({ x: x.out ? -30 : 0, legs: 50 }, x.c, x.c) + g() * 6 + up; r.duel = foes(r); r.n = live(r).filter(k => M[k].x > -6).length; if (!c) { r.v = -99; r.hero = ''; r.step = 4; return finish(r); }
      r.hero = c.who; r.work[c.who].duel = 1; const h = M[c.who], ok = pals(r, c.who), gave = [...new Set(c.train || train(r, c.who))].filter(k => ok.includes(k)).slice(0, LINE); r.leg = h.legs; let over = 0; gave.forEach((k, i) => { const n = h.legs + give(r, k, i, gave.length); h.legs = clamp(n); over += n - h.legs;
        r.work[k].gave = c.who; if (!(r.spell(k) === 'bolt' && ready(r, k))) M[k].legs = Math.min(M[k].legs, 5); }); // 引き終えた人の脚は、もう残っていない
      r.v = mine(r, c.who) + over * .3 - (placed(r) ? 0 : 5) + (h.x > 0 ? POS[2].end + h.x * .5 : h.x === 0 ? POS[r.pos].end : 0); r.step = 2; think(r); r.log.push(['最後の5km', r.call(r.hero) + 'で勝負に出た']); return { gave };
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
  return { PLAN, lead, tip, tipTurn, tipLast, bestTrain, seat, team, deal, snap, judge, DUO, suit, link, duoText, LINE, PART, SPOT, TUG, star, helpers, shade, gang, turns, act, train, pals, COST, MAX, men, live, inn, ahead, late, front, packed, rivals, sec, enter, hap, reader, report, options, toll, POS, step, fanOdds, jams, spells, cast, run, cards, sign, BEAT, HAND, final, mine, placed };
});
