// 集団のレース（見本）。決まりと数字だけで、画面は持たない。仕様は docs/race-shudan.md
//   x=大きな集団との秒差（0=集団の中、＋=前へ出た、−=遅れた） legs=脚（0〜100）
//   1区間の流れ：enter() 相手の狙いが決まる → report() 部員が読む → options() 3つから選ぶ → run() 動く。最後は final() を3回
(function (root, make) { if (typeof module === 'object') module.exports = make(); else root.Race = make(); })(this, function () {
  'use strict';
  const AB = { climb: '登り', flat: '平地', sprint: 'スプリント', stam: 'スタミナ', rec: '回復力', tech: 'テクニック', read: '読み' };
  const TEAM = {
    ace: { call: '三枝', grade: 3, ab: { climb: 74, flat: 55, sprint: 46, stam: 70, rec: 52, tech: 56, read: 58 }, trait: '坂に強い', spell: 'summit' },
    asahina: { call: '朝比奈', grade: 1, ab: { climb: 62, flat: 44, sprint: 45, stam: 52, rec: 50, tech: 55, read: 74 }, trait: '鼻がきく', spell: 'sight' },
    kusunoki: { call: '楠', grade: 2, ab: { climb: 52, flat: 70, sprint: 42, stam: 68, rec: 48, tech: 50, read: 52 }, trait: '風よけ上手', spell: 'shield' },
    ashida: { call: '芦田', grade: 1, ab: { climb: 45, flat: 66, sprint: 60, stam: 54, rec: 64, tech: 56, read: 44 }, trait: '飛び出し上手', spell: 'cruise' },
    kijima: { call: '木島', grade: 1, ab: { climb: 50, flat: 48, sprint: 40, stam: 58, rec: 72, tech: 38, read: 34 }, trait: '追い上げ', spell: 'phoenix' },
  };
  /* 主役の6校。style=いつも見える性格 */
  const SCHOOL = {
    北稜: { ace: '桐生', style: '登りで仕掛ける', ab: { climb: 78, flat: 60, sprint: 52, tech: 50 } },
    港南: { ace: '瀬尾', style: '直線まで待つ', ab: { climb: 52, flat: 66, sprint: 82, tech: 60 } },
    霧ヶ峰: { ace: '鳥羽', style: '速く引いて削る', ab: { climb: 66, flat: 72, sprint: 46, tech: 50 } },
    東岬: { ace: '和泉', style: '早くから逃げる', ab: { climb: 54, flat: 72, sprint: 56, tech: 62 } },
    鳴瀬川: { ace: '', style: '下りで差をつける', ab: { climb: 60, flat: 52, sprint: 58, tech: 78 } },
    石花: { ace: '', style: '強い学校の後ろ', ab: { climb: 64, flat: 62, sprint: 66, tech: 60 } },
  };
  const COURSE = [
    { ti: '川沿いの横風', ab: 'flat', kind: 'river', say: '川沿いに出たとたん、横風が集団を押した。' }, { ti: '曲がりくねった下り', ab: 'tech', kind: 'down', say: '細い下り。集団が、長い1本の列になる。' },
    { ti: '1つ目の峠', ab: 'climb', kind: 'forest', say: '勾配が増えて、集団から話し声が消えた。' }, { ti: '峠からの下り', ab: 'tech', kind: 'down', say: '峠を越えた。風の音だけが、耳に残る。' },
    { ti: '田んぼの一本道', ab: 'flat', kind: 'paddy', say: 'さえぎる物がない。向かい風が、正面から来る。' }, { ti: '最後の峠', ab: 'climb', kind: 'last', say: '見上げると、道が空へ続いていた。' }];
  /* いる場所ごとの、1区間で減る脚 */
  const COST = { flat: { in: 5, share: 14, pull: 28, solo: 24 }, climb: { in: 14, share: 20, pull: 30, solo: 26 }, tech: { in: 3, share: 8, pull: 14, solo: 12 } };
  const SPELL = {
    summit: { n: '孤高の絶頂', t: '登りで、ほかの学校をまとめて引き離す', w: '仲間も置いて、1人になる' }, sight: { n: '未来視の瞳', t: '次の区間まで、6校の動きが全部見える', w: 'そのあと、朝比奈は読めない' },
    shield: { n: '身代わりの盾', t: '遅れた仲間を1人、集団に戻す', w: '楠が、代わりに遅れる' }, cruise: { n: '永久巡航', t: '前へ出て、2区間は絶対につかまらない', w: '3区間目に、必ずつかまる' }, phoenix: { n: '不死鳥の一踏', t: 'どんなに離れても、集団に戻る', w: '遅れている時しか使えない' } };
  const MAX = 3, clamp = (x, a = 0, b = 100) => Math.max(a, Math.min(b, x)), pick = (g, l) => l[Math.floor(g() * l.length)];
  const men = r => Object.keys(r.men), inn = r => men(r).filter(k => r.men[k].x === 0 && r.men[k].legs > 0), ahead = r => men(r).filter(k => r.men[k].x > 0), late = r => men(r).filter(k => r.men[k].x < 0);
  const rivals = r => Object.keys(r.sch), front = r => rivals(r).filter(n => r.sch[n].x > 0), packed = r => rivals(r).filter(n => r.sch[n].x === 0), sec = r => COURSE[r.i];
  const A = (k, a) => TEAM[k].ab[a] + (k === 'ace' && a === 'climb' || k === 'ashida' && a === 'sprint' ? 6 : 0);
  function start(g) {
    const r = { i: 0, men: {}, sch: {}, rest: 5, left: MAX, used: {}, step: 0, g }; for (const k in TEAM) r.men[k] = { legs: 100, x: 0 }; for (const n in SCHOOL) r.sch[n] = { legs: 100, x: 0 };
    r.awake = { ace: 0, asahina: 1, kusunoki: 1, ashida: 1, kijima: 1 }; enter(r); return r;
  }
  /* 6校の狙い。attack=飛び出す pull=速く引く chase=前を追う sit=待つ run=前で逃げ続ける back=遅れて追う */
  function plans(r, i) {
    const g = r.g, a = COURSE[i].ab, out = {}, any = front(r).length || ahead(r).length; let hot = 0, chase = 0;
    for (const n of rivals(r).sort(() => g() - .5)) {
      const q = r.sch[n], can = q.legs > 40; let k = 'sit'; if (q.x > 0) { out[n] = 'run'; continue; } if (q.x < 0) { out[n] = 'back'; continue; }
      const want = { 北稜: a === 'climb' ? .8 : 0, 東岬: a !== 'climb' && i !== 3 ? .75 : 0, 鳴瀬川: a === 'tech' ? .7 : 0, 石花: i === 4 ? .25 : 0 }[n] || 0, hunt = { 霧ヶ峰: .8, 港南: a === 'climb' ? .15 : .75, 北稜: a === 'climb' ? .3 : .35 }[n] || .15;
      if (can && hot < 2 && g() < want * (any ? .6 : 1)) { k = 'attack'; hot++; } else if (can && any && chase < 2 && g() < hunt) { k = 'chase'; chase++; } else if (n === '霧ヶ峰' && can && a !== 'tech' && g() < .65) k = 'pull'; out[n] = k;
    }
    return out;
  }
  function enter(r) { r.plan = plans(r, r.i); r.eye = r.seen === r.i ? 'all' : 0; }
  /* いちばん読める部員と、その段階（2=はっきり 1=だいたい 0=しぐさだけ）。遅れた人と、読みを使い切った人は数えない */
  function reader(r) { const l = men(r).filter(k => r.men[k].x >= 0 && r.men[k].legs > 0 && !(k === 'asahina' && r.blind)); const k = l.reduce((a, x) => !a || TEAM[x].ab.read > TEAM[a].ab.read ? x : a, ''); return { k, lv: r.eye ? 2 : !k ? -1 : TEAM[k].ab.read >= 70 ? 2 : TEAM[k].ab.read >= 50 ? 1 : 0 }; }
  const HINT = { attack: ['の人が、水を捨てました', 'が、前のほうへ上がっています', 'が、この区間で飛び出します'], pull: ['が、ずっとうなずき合っています', 'の列が、そろってきました', 'が、速く引きます'], chase: ['が、前ばかり見ています', 'が、追いたそうです', 'が、前を追います'] };
  function report(r) {
    const { k, lv } = reader(r), l = rivals(r).filter(n => HINT[r.plan[n]]); if (lv < 0) return { k: 'mori', l: [], text: '前の様子を、だれも伝えられない。' }; const show = l.slice(0, r.eye ? 6 : lv ? 2 : 1);
    const body = show.map(n => n + HINT[r.plan[n]][lv]).join('。'), tired = lv > 1 && packed(r).filter(n => r.sch[n].legs < 45)[0];
    return { k, lv, l: show, text: (body || (lv ? 'どこも、動きそうにありません' : 'えっと…みんな、普通に走ってます')) + '。' + (tired ? tired + 'は、もう脚がありません。' : '') };
  }
  const best = (l, f) => l.reduce((a, x) => a === '' || f(x) > f(a) ? x : a, '');
  const fitFor = (r, k) => { const a = sec(r).ab; return { pull: x => A(x, a) + r.men[x].legs * .4 - (x === 'ace' ? 40 : 0), chase: x => A(x, a) + r.men[x].legs * .4 - (x === 'ace' ? 40 : 0), ally: x => A(x, a) + r.men[x].legs * .3 - (x === 'ace' ? 40 : 0), send: x => A(x, a) * .7 + A(x, 'sprint') * .5 + r.men[x].legs * .4 - (x === 'ace' ? 40 : 0) }[k]; };
  /* 場面に合う3つ。学校の名前が入る */
  function options(r) {
    const F = front(r), M = ahead(r), I = inn(r), rep = report(r), know = rep.lv > 0 ? rep.l.filter(n => r.plan[n] === 'chase') : [], a = sec(r).ab, out = [], add = (k, n, t, more) => { const who = k === 'wait' ? '' : best(more?.men || I, fitFor(r, k)); if (k === 'wait' || who) out.push({ k, n, t, who, men: more?.men || I, ...more }); }, rest = a === 'climb' ? '登りなので、脚は戻らない' : '脚が、少し戻る';
    const pal = packed(r).filter(n => r.sch[n].legs > 35 && r.plan[n] !== 'attack').sort((x, y) => (r.plan[y] === 'chase') - (r.plan[x] === 'chase') || r.sch[y].legs - r.sch[x].legs)[0];
    if (F.length && !M.length) {
      add('wait', know.length ? know[0] + 'に追わせる' : '待つ', know.length ? 'うちは後ろで休む。' + rest : 'だれかが追うのを待つ。' + rest); if (pal) add('ally', pal + 'と組んで追う', '交代で引く。脚の減りは半分、相手も楽になる', { with: pal }); add('chase', 'うちだけで追う', F.join('と') + 'をつかまえる。引いた人の脚が大きく減る');
    } else if (M.length) {
      add('wait', '集団で、ふたをする', '前の' + TEAM[M[0]].call + 'のために、追う学校のじゃまをする。' + rest); if (F.length) add('ally', '前で' + F[0] + 'と組む', '交代で引く。つかまりにくくなる', { with: F[0], men: M, at: 'front' });
      if (M.length < 2) add('send', 'もう1人、前へ送る', '前で2人になれば、逃げ切りやすい'); if (out.length < 3) out.push({ k: 'home', n: TEAM[M[0]].call + 'を戻す', t: '集団に戻して、休ませる', who: M[0], men: M });
    } else { add('wait', '待つ', '集団の中にいる。' + rest); add('pull', '引く', a === 'climb' ? '速さを上げて、登れない学校を落とす' : '速さを上げて、疲れた学校を落とす'); add('send', '1人、逃がす', 'ほかの学校が、追うしかなくなる'); }
    return out.slice(0, 3);
  }
  /* いま使える必殺。free=指示とは別に使える */
  function spells(r) {
    if (!r.left || r.step) return []; const a = sec(r).ab, L = late(r), ok = { summit: r.men.ace.x === 0 && r.men.ace.legs > 25 && a === 'climb', sight: r.i < 5 && r.men.asahina.x === 0 && !r.eye, shield: L.some(k => k !== 'kusunoki') && r.men.kusunoki.x === 0, cruise: r.men.ashida.x === 0 && r.men.ashida.legs > 25 && r.i < 5, phoenix: r.men.kijima.x < 0 };
    return men(r).filter(k => r.awake[k] && !r.used[k] && ok[TEAM[k].spell]).map(k => ({ who: k, id: TEAM[k].spell, ...SPELL[TEAM[k].spell], free: !['summit', 'cruise'].includes(TEAM[k].spell) }));
  }
  /* 指示とは別に使う必殺 */
  function cast(r, id) {
    const who = men(r).find(k => TEAM[k].spell === id), m = r.men; r.used[who] = 1; r.left--; const ev = { t: 'spell', who, id };
    if (id === 'sight') { r.eye = 'all'; r.seen = r.i + 1; r.blind = 1; } if (id === 'phoenix') { m.kijima.x = 0; m.kijima.legs = Math.max(30, m.kijima.legs); m.kijima.back = 1; }
    if (id === 'shield') { const k = best(late(r).filter(k => k !== 'kusunoki'), k => k === 'ace' ? 99 : TEAM[k].ab.climb); m[k].x = 0; m[k].legs = Math.max(30, m[k].legs); m[k].back = 1; m.kusunoki.x = -14; ev.to = k; } return ev;
  }
  /* 1区間を走る。o={ k, who, with, at, spell }。返すのは、起きた事の並び */
  function run(r, o) {
    const g = r.g, S = sec(r), a = S.ab, K = COST[a], ev = [], M = r.men, Q = r.sch, was = { men: ahead(r), sch: front(r), pack: inn(r) }, by = { ...r.plan }, climb = a === 'climb', role = {};
    const stam = k => 1.3 - TEAM[k].ab.stam * .006, pay = (k, n) => { M[k].legs = clamp(M[k].legs - n); }, lose = (n, x) => { Q[n].legs = clamp(Q[n].legs - x * (.9 + g() * .2)); };
    let up = 0; /* 集団の速さの足し */ const chasers = Object.keys(by).filter(n => by[n] === 'chase');
    if (o.spell) { r.used[o.who] = 1; r.left--; ev.push({ t: 'spell', who: o.who, id: o.spell }); }
    if (Object.values(by).includes('pull')) up += 9; if (o.k === 'pull') { up += 13 + (A(o.who, a) - 50) * .4; ev.push({ t: 'pull', who: o.who }); }
    /* 追う力。前にいる全員に同じだけ効く */
    let hunt = chasers.reduce((s, n) => s + 8 + Q[n].legs * .06, 0); if (o.k === 'chase') hunt += 15 + (A(o.who, a) - 50) * .3; if (o.k === 'ally' && o.at !== 'front') { hunt += 20 + (A(o.who, a) - 50) * .15; by[o.with] = 'chase'; } if (was.men.length && o.k === 'wait' && hunt) hunt *= .7;
    if (o.k === 'home') { M[o.who].x = 0; ev.push({ t: 'home', who: o.who }); }
    /* 前で逃げている人と学校 */
    const F = [...ahead(r), ...front(r)], many = F.length > 1, deal = o.at === 'front', base = { flat: 6, climb: 9, tech: 9 }[a];
    for (const k of ahead(r)) { const m = M[k]; m.x = Math.max(0, m.x + base + (A(k, a) - 58) * .3 + (many ? 4 : 0) + (deal ? 5 : 0) - hunt); pay(k, (many ? K.share : K.solo) * stam(k)); role[k] = 1; if (m.hold) { m.x = Math.max(m.x, 6); if (!--m.hold) m.end = 1; } else if (m.end) { m.x = 0; m.end = 0; } if (!m.legs) m.x = 0; if (!m.x) ev.push({ t: 'caught', who: k }); }
    for (const n of front(r)) { const q = Q[n]; q.x = Math.max(0, q.x + base + (SCHOOL[n].ab[a] - 58) * .3 + (many ? 4 : 0) + (deal && o.with === n ? 5 : 0) - hunt); lose(n, (many ? K.share : K.solo)); if (q.legs < 8) q.x = 0; if (!q.x) ev.push({ t: 'got', n, by: [...(['chase', 'ally'].includes(o.k) && o.at !== 'front' ? ['うち'] : []), ...Object.keys(by).filter(x => by[x] === 'chase')] }); }
    /* 新しく飛び出す */
    for (const n in by) if (by[n] === 'attack') { Q[n].x = Math.max(5, 11 + (SCHOOL[n].ab[a] - 58) * .35 - up * .2 + g() * 4); lose(n, K.solo); ev.push({ t: 'attack', n }); }
    if (o.k === 'send') { M[o.who].x = Math.max(5, 10 + (A(o.who, a) - 58) * .3 + (A(o.who, 'sprint') - 50) * .25 - up * .2); pay(o.who, K.solo * stam(o.who)); role[o.who] = 1; if (o.spell) M[o.who].hold = 1; ev.push({ t: 'send', who: o.who }); }
    if (o.spell === 'summit') { M.ace.x = Math.max(12, 6 + Math.max(0, ...front(r).map(n => Q[n].x))); pay('ace', 40); role.ace = 1; for (const n of front(r)) if (SCHOOL[n].ab.climb < 70) Q[n].x = 0; up += 14; }
    /* 集団の中 */
    const need = (climb ? 50 + r.i : 42) + up * (climb ? 1 : .55), tear = (q, lack) => climb && lack > 13 + q.legs * .12, /* 登りで速さに合わない人は、脚が残っていても遅れる */ wind = o.k === 'pull' && o.who === 'kusunoki' ? .5 : 1, drop = (q, x) => { q.x = -Math.round(10 + x * .4); };
    for (const k of inn(r)) { if (role[k]) continue; const m = M[k];
      if (o.who === k && ['pull', 'chase', 'ally'].includes(o.k)) pay(k, (o.k === 'ally' ? K.share : K.pull) * stam(k) * (k === 'kusunoki' ? .85 : 1)); else if (o.k === 'wait' && !climb) m.legs = clamp(m.legs + 2 + TEAM[k].ab.rec * .1); else pay(k, K.in * stam(k) * (1.25 - TEAM[k].ab.tech * .005) * wind);
      const lack = need - A(k, a); if (lack > 0) pay(k, lack * (climb ? .75 : a === 'tech' ? .5 : .3)); if (!m.legs || tear(m, lack)) { drop(m, Math.max(0, lack)); m.fell = r.i; ev.push({ t: 'fell', who: k, last: o.who === k }); } }
    for (const n of packed(r)) { const q = Q[n], lack = need - SCHOOL[n].ab[a], w = by[n]; if (w === 'pull') lose(n, K.pull); else if (w === 'chase') lose(n, o.k === 'ally' && o.with === n ? K.share : K.pull * .85); else if (w === 'sit' && !climb) q.legs = clamp(q.legs + 4); else lose(n, K.in); if (lack > 0) lose(n, lack * (climb ? .9 : .5)); if (q.legs < 8 || tear(q, lack)) { drop(q, Math.max(0, lack)); q.fell = r.i; ev.push({ t: 'shed', n }); } }
    if (up > 11 && r.rest) { const n = Math.min(r.rest, climb ? 2 : 1); r.rest -= n; ev.push({ t: 'thin', n }); }
    /* 遅れた人の追い上げ */
    for (const k of late(r)) { const m = M[k]; if (m.fell === r.i) continue; m.legs = clamp(m.legs + (3 + TEAM[k].ab.rec * .12) * (climb ? .6 : 1)); m.x = Math.min(0, m.x + 5 + TEAM[k].ab.rec * .09 + (A(k, a) - 50) * .1 + (a === 'tech' ? 5 : climb ? -2 : 1) + (k === 'kijima' ? 4 : 0) - up * .35 - hunt * .1); if (m.x > -1) { m.x = 0; m.back = 1; ev.push({ t: 'back', who: k }); } else ev.push({ t: 'alone', who: k, x: Math.round(-m.x) }); }
    for (const n of rivals(r)) { const q = Q[n]; if (q.x < 0 && q.fell !== r.i) { q.legs = clamp(q.legs + 8); q.x = Math.min(0, q.x + 5 - up * .3); if (q.x > -1) { q.x = 0; ev.push({ t: 'join', n }); } } }
    r.i++; if (r.i < COURSE.length) { enter(r); if (r.i === 5 && !r.awake.ace && r.men.ace.x === 0) r.near = 1; } else { r.step = 1; /* 最後の峠で遅れた人も、入り口までにもう1度だけ追う */
      for (const k of late(r)) { const m = M[k]; m.x = Math.min(0, m.x + 8 + TEAM[k].ab.rec * .16 + (k === 'kijima' ? 4 : 0)); if (m.x > -1) { m.x = 0; m.legs = Math.max(20, m.legs); m.back = 1; ev.push({ t: 'back', who: k, end: 1 }); } } } return ev;
  }
  /* 最後の峠の入り口で、三枝が必ず目覚める。回数に入れず、その場で使える */
  function wake(r) { if (!r.near) return false; r.near = 0; r.awake.ace = 1; r.left++; r.men.ace.legs = Math.max(45, r.men.ace.legs); return true; }
  /* ---------- 最後の5km ---------- */
  const worth = (q, c, s) => q.x * .8 + (c - 55) * .4 * (.4 + q.legs / 150) + q.legs * .13 + (s - 50) * .14;
  function cards(r) {
    const M = r.men, l = men(r).filter(k => M[k].x > -6 && M[k].legs > 0);
    if (r.step === 1) return l.sort((a, b) => worth(M[b], A(b, 'climb'), A(b, 'sprint')) - worth(M[a], A(a, 'climb'), A(a, 'sprint'))).slice(0, 3).map(k => ({ k: 'who', who: k, n: TEAM[k].call + 'で勝負する', t: (M[k].x > 0 ? '前に' + Math.round(M[k].x) + '秒。' : M[k].back ? '戻ってきた脚で。' : '集団から。') + '脚 ' + Math.round(M[k].legs) + '・登り ' + TEAM[k].ab.climb }));
    const t = r.duel[0]?.n; if (r.step === 2) return [{ k: 'go', n: 'いま出る', t: '登りが強いほど得。脚を大きく使う' }, ...(t ? [{ k: 'tail', n: t + 'の後ろにつく', t: t + 'に風を受けさせる。脚が残る' }] : []), { k: 'hold', n: 'まだ待つ', t: 'スプリントが強いほど、あとで得' }];
    return [{ k: 'kick', n: '踏み切る', t: '残った脚を、全部出す' }, { k: 'side', n: (t || '前') + 'と並んで競る', t: '脚が相手より残っていれば勝てる' }, { k: 'jump', n: '後ろから差す', t: '後ろについていた時と、スプリントが強い時に得' }];
  }
  const foes = r => rivals(r).filter(n => r.sch[n].x > -12).map(n => ({ n, v: r.sch[n].v })).sort((a, b) => b.v - a.v);
  function final(r, c) {
    const M = r.men, g = r.g;
    if (r.step === 1) {
      r.hero = c.who; const h = M[c.who], gave = men(r).filter(k => k !== c.who && M[k].x === h.x && M[k].legs > 0); for (const k of gave) { h.legs = clamp(h.legs + M[k].legs * .22); M[k].gave = 1; }
      r.v = worth(h, A(c.who, 'climb'), A(c.who, 'sprint')); for (const n of rivals(r)) r.sch[n].v = worth(r.sch[n], SCHOOL[n].ab.climb, SCHOOL[n].ab.sprint) + g() * 11 + 9; r.duel = foes(r).slice(0, 2); r.step = 2; return { gave };
    }
    const h = M[r.hero], top = r.duel[0]; let said = '';
    if (r.step === 2) {
      if (c.k === 'go') { r.v += (A(r.hero, 'climb') - 58) * .35 + (h.legs - 45) * .07; h.legs = clamp(h.legs - 30, 5); } else if (c.k === 'tail') { r.v = top.v - r.v < 9 ? Math.max(r.v + .5, top.v - 1.5) : r.v; h.legs = clamp(h.legs - 9, 5); r.tail = top.n; } else { r.v += (A(r.hero, 'sprint') - 56) * .2; h.legs = clamp(h.legs - 4, 5); }
      for (const n of rivals(r)) { const q = r.sch[n]; if (n === '北稜' && q.legs > 40) { q.v += 4; q.legs -= 22; said = '桐生が、先に腰を上げた！'; } else q.legs = clamp(q.legs - 8, 5); } r.duel = foes(r).slice(0, 2); r.step = 3; return { said };
    }
    for (const n of rivals(r)) { const q = r.sch[n]; q.v += (SCHOOL[n].ab.sprint - 56) * .14 + (q.legs - 40) * .04 + g() * 2; }
    r.v += c.k === 'kick' ? h.legs * .07 + (A(r.hero, 'sprint') - 50) * .06 : c.k === 'side' ? (top && h.legs > r.sch[top.n].legs ? 5 : -2) : (A(r.hero, 'sprint') - 52) * .22 + (r.tail ? 4.5 : 0);
    const mine = Math.max(r.v, ...men(r).filter(k => k !== r.hero && M[k].x > 0 && !M[k].gave).map(k => worth(M[k], A(k, 'climb'), A(k, 'sprint')) * .8)), hi = rivals(r).filter(n => r.sch[n].v > mine).sort((a, b) => r.sch[b].v - r.sch[a].v); let rank = 1 + hi.length; if (h.x < -5 || h.legs <= 0) rank = Math.min(12, rank + Math.min(3, r.rest)); r.step = 4;
    r.out = { rank, hero: mine > r.v ? men(r).find(k => k !== r.hero && M[k].x > 0) : r.hero, before: hi.at(-1), next: rivals(r).filter(n => !hi.includes(n)).sort((a, b) => r.sch[b].v - r.sch[a].v)[0], order: [...hi, 'うち', ...rivals(r).filter(n => !hi.includes(n)).sort((a, b) => r.sch[b].v - r.sch[a].v)] }; return r.out;
  }
  return { COST, AB, TEAM, SCHOOL, COURSE, SPELL, MAX, start, report, reader, options, spells, cast, run, wake, cards, final, men, inn, ahead, late, front, packed, rivals, sec, A };
});
