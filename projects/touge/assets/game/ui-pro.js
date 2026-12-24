// 卒業後と2周目の画面。部品と進行の土台は ui.js（X で受け取る）、決まりは career.js、文章は prostory.js
window.ProUI = function (X) {
  'use strict';
  const { C, K, P, say, el, button, card, img, input, show, nums, replay, Snd } = X, T = K.T, $ = i => document.getElementById(i), yen = n => n.toLocaleString() + '万円', name = id => C.RACES[id].name;
  const boss = () => K.abroad(X.s) ? 'boss' : X.s.pro.tier === 'home' ? 'soma' : 'ogochi', at = () => K.abroad(X.s) ? 'euro' : 'town', room = () => K.abroad(X.s) ? 'hotel' : 'town', log = t => X.s.log.push({ y: X.s.year, m: X.s.month, t });
  const TRAIN = {
    dom: [['誰もいない海沿いの道で、1日150キロ。息が、白い。'], ['桜の並木を、青い列が抜けていく。去年より、息が静かだ。', '練習のあと、商店街の人が水をくれた。名前を、覚えてくれている。'], ['日の出の前に走り出し、暑くなる前に帰る。夏は、朝が勝負だ。'], ['紅葉の峠を3本。落ち葉の匂いで、1年の終わりが近いと分かる。']],
    eu: [['雪の残る高い山で、薄い空気に体を慣らす。', '島の合宿。毎日6時間、同じ坂を、ちがう速さで登る。'], ['麦畑の間の道を、風の角度だけ考えて走る。', '雨。石畳。また雨。洗った靴が、乾く日がない。'], ['森が切れて、岩だけになる。その先に、まだ道がある。', '教会の鐘を4つ聞くと、1周が終わる。'], ['ぶどう畑が赤くなった。1年分の疲れが、脚の底にたまっている。']],
  };
  const pick = a => C.pickOf(X.rng, a), bgOf = () => K.abroad(X.s) ? ['alps', 'euro', 'alps', 'euro'][X.s.pro.q] : ['winter', 'spring', 'pass', 'autumn'][X.s.pro.q];

  /* ---------- 1つの季節 ---------- */
  const ARRIVE = {
    univ: ['大学の部室は、高校より少し広くて、少し汚い。いちばん奥で、聞き覚えのある大声がした。', '「お前もここか！　最高だ！　うるさくなるぞ！」。大河内 豪。高校の県大会で、何度も競り合った相手だ。'],
    home: ['朝5時。工場の駐車場に、青いジャージの列ができる。', '「相馬だ。ここでは、早く来たやつがえらい」。いちばん年上の選手が、もう汗をかいていた。'],
    young: ['知らない言葉の、知らない匂いの町。部屋は、ベッドと自転車でいっぱいだ。', '「たぶん、は言わないで」。エルザ監督が、時計を見ながら言った。「明日、5時。坂の下」'],
    euro: ['本物の大きなバス。自分の名前が、座席の横に貼ってある。', '金髪の大きな男が、手を差し出した。「ヴィクトルだ。おれの前を、走る覚悟はあるか」'],
    top: ['世界でいちばん強い8人のうちの、1人になる。青いジャージに、余計な字は1つもない。', '見知った顔が、もう座っていた。エルザ監督。「引き抜かれたのは、あなただけじゃないの」'],
  };
  const arrive = async () => { const s = X.s, p = s.pro; if (!replay()) Snd.se('skill'); await say(at(), { univ: 'ogochi', home: 'soma' }[p.tier] || (p.tier === 'euro' ? 'victor' : 'boss'), [s.year + '歳。「' + p.team + '」での日々が始まる。', ...ARRIVE[p.tier]]); log('「' + p.team + '」に入る'); };
  async function season() {
    const s = X.s, p = s.pro; if (s.f.retire) return farewell();
    if (!p.n) { K.open(s); await say('winter', null, ['ここからは、1年が4つの季節で進む。冬に1年の計画を立て、春・夏・秋に1つずつ大会がある。', '練習は、季節に1回。顔ぶれを見て選ぶのは、高校のときと同じだ。']); await arrive(); }
    if (!p.q) await winter();
    K.open(s); const was = p.role, { t } = await X.practice(bgOf(), () => pick(TRAIN[K.abroad(s) ? 'eu' : 'dom'][p.q]));
    p.role = C.standing(s).role; if (p.role !== was) await say(at(), boss(), [p.role === 'ace' ? '「次の大会のエースは、{me}だ」。バスの中が、一瞬しんとして、それから拍手になった。' : p.role === 'sub' ? '「次の大会のメンバーから、外れた」。名前のない紙を、2回読み返した。' : was === 'sub' ? '「走ってもらう。{A}の前だ」。メンバー表に、自分の名前があった。' : '「エースは、{A}に戻す」。…風の前が、また自分の場所になる。']);
    if (t.hurt && await hurt('練習の途中で、膝の奥がずきりと鳴った。')) return;
    let told = t.hurt; if (K.low(s)) { await slump(); told = true; }
    const f = told ? null : K.fate(s); if (f) { if (!replay()) Snd.se('skill'); await say(['ace', 'kijima', 'coach'].includes(f.who) ? 'school' : at(), f.who, f.lines); C.meet(s, f.who, 'それからの、' + P[f.who].call); told = true; }
    const l = told ? null : K.lover(s); if (l) { await love(l); told = true; } else if (!told && K.baby(s)) { await X.event(T.CHILD, null); s.pro.child = s.year; log('家族が増える'); told = true; }
    if (!told) { const e = K.event(s, X.rng); if (e) await X.event(e, e.who || null); }
    if (p.race) await race();
    if (p.q === 3 && !s.f.retire) await autumn(); if (!s.f.retire) K.next(s);
  }
  async function race() {
    const s = X.s, p = s.pro;
    if (X.rng() < .1 && ['euro', 'top'].includes(p.tier)) { const list = K.choices(s, p.q, p.peak).filter(k => k !== p.race); if (list.length) { const old = p.race; p.race = pick(list); await say('hotel', 'boss', ['出発の3日前、電話が鳴った。「予定を変える。' + name(old) + 'じゃなくて、' + name(p.race) + '。1人、熱を出したの」', '荷物を、もう一度詰め直す。']); } }
    await X.runRace(p.race, p.short); const o = s.results[s.results.length - 1], prize = K.gainFrom(s, o), lines = [];
    if (o.stages) lines.push('この大会で、区間優勝を' + (o.stages > 1 ? o.stages + '回' : '') + 'した。1日だけでも、世界でいちばん速かった日だ。'); o.prizes.forEach(k => { lines.push('「' + C.PRIZE[k] + '」に選ばれた！'); log(C.PRIZE[k] + 'を取る（' + name(o.id) + '）'); }); if (prize) lines.push('賞金はチームで分けて、' + yen(prize) + 'が入った。');
    if (lines.length) { if (!replay()) Snd.se('good'); await say(C.RACES[o.id].bg, null, lines); }
    if (o.dnf) await hurt('落車のあとの検査で、骨にひびが見つかった。', true);
  }

  /* ---------- 冬 ---------- */
  async function winter() {
    const s = X.s, p = s.pro, w = K.winter(s); K.open(s); const ks = Object.keys(w.fall), role = { ace: 'エース', mate: '{A}を支える役', sub: '補欠' }[p.role];
    await say(K.abroad(s) ? 'alps' : 'winter', null, [s.year + '歳の冬。「' + p.team + '」での立場は、「' + role + '」。', ...(ks.length ? ['冬の測定。' + ks.map(k => C.BASE[k] + 'が' + w.fall[k]).join('、') + '落ちていた。' + (s.year < 33 ? '体は、正直だ。' : 'でも、技術と判断力は落ちない。')] : []), '年俸は' + yen(p.deal.pay) + '。暮らしの分を引いて、' + yen(w.net) + 'を自由に使える。']);
    const list = (q, pk) => K.choices(s, q, pk).map(name).join('・'), pk = await say(room(), boss(), ['「1年じゅう、強いままの人間はいない。調子の山は、2回だけだ」', '山を合わせた大会は、じっくり戦う。合わせない大会は、短い勝負になる。どこに合わせる？'], K.PEAKS.map(a => ({ a, t: a.map(q => K.SEASON[q]).join('と'), note: a.map(q => K.SEASON[q] + '：' + list(q, true)).join('　') })));
    const got = {}; for (const q of pk.a) { const c = K.choices(s, q, true); if (c.length > 1 && p.role !== 'sub') got[q] = (await say(room(), boss(), [K.SEASON[q] + 'は、どの大会をねらう？'], c.map(id => ({ id, t: name(id), note: C.RACES[id].target })))).id; }
    K.schedule(s, pk.a, got, X.rng); const cal = [1, 2, 3].map(q => K.SEASON[q] + '：' + name(p.cal[q]) + (p.peaks.includes(q) ? '（山）' : '')).join('　');
    const G = K.GOALS[p.role], lv = await say(room(), boss(), [...(p.role === 'sub' ? ['出る大会は、チームが決めた。'] : []), '今年の予定。' + cal, '「今年の目標を、聞いておく」'], G.map((g, i) => ({ i, t: ['控えめに：', '高く：'][i] + g.t, note: '届けば ' + yen(g.pay) + '・信頼・心の元気' })));
    K.setGoal(s, lv.i); if (K.shop(s).some(k => T.SHOP[k].cost <= s.money)) K.spend(s, await input(shop)); if (!replay()) Snd.se('grow');
  }
  /* お金の使い道。いくつでも選べる。返すのは選んだものの列 */
  function shop() {
    return new Promise(res => {
      const s = X.s, on = new Set(), rest = () => s.money - [...on].reduce((a, k) => a + T.SHOP[k].cost, 0), head = el('div', 'purse'), box = el('div', 'shop'), cells = {}, go = button('', 'go push', () => res([...on]));
      const draw = () => { head.replaceChildren('使えるお金', el('b', '', yen(rest()))); for (const k in cells) { cells[k].setAttribute('aria-pressed', on.has(k)); cells[k].disabled = !on.has(k) && T.SHOP[k].cost > rest(); } go.textContent = on.size ? 'これで1年を始める' : '使わずに1年を始める'; };
      K.shop(s).forEach(k => { const x = T.SHOP[k], b = cells[k] = button('', '', () => { on.has(k) ? on.delete(k) : on.add(k); draw(); }), d = el('span', '', x.t); d.append(el('small', '', x.text)); b.append(d, el('b', '', yen(x.cost))); box.append(b); });
      draw(); $('result').replaceChildren(el('h2', '', s.year + '歳の、お金の使い道'), head, box, go); show('result');
    });
  }

  /* ---------- けが・心・恋 ---------- */
  /* 選手生命が終わったときだけ true */
  async function hurt(text, later) {
    const s = X.s, p = s.pro, o = await say('hotel', null, [text, '「' + (p.scar ? '前の傷の、すぐそばです。' : '') + '治しきるなら、' + (later ? '次' : 'こ') + 'の季節は休み。早く戻るなら、古傷が残るかもしれません」'], [{ heal: true, t: '治しきる', note: (later ? '次' : 'こ') + 'の季節の大会は休む。古傷は残らない' }, { heal: false, t: '早く戻る', note: '大会に出られる。半分近くは、古傷になる' }]), v = K.mend(s, o.heal, X.rng, later);
    if (v.over) { await say('hotel', null, ['医師は、写真を机に置いた。5つ目の、古傷だった。', '「…歩くことは、できます。走ることも。でも、レースは、もう」', '長い沈黙のあと、「ありがとうございました」と言った。自分の声では、ないようだった。']); s.f.retire = true; log('けがで、選手生活を終える'); return true; }
    await say('hotel', null, [o.heal ? '窓の外を、仲間の列が過ぎていく。3か月、天井の模様を全部覚えた。' : v.ok ? '痛みは、10日で消えた。運が、よかった。' : '走れる。でも、雨の日の朝だけ、膝が先に起きるようになった。（古傷 ' + p.scar + '。レースの力が少し落ち、けがもしやすくなる）']); return false;
  }
  async function slump() {
    const s = X.s, ks = Object.keys(s.bond).filter(k => k !== 'rival').sort((a, b) => s.bond[b] - s.bond[a]), k = ks[0], o = await say(T.SLUMP.bg, null, T.SLUMP.lines, [{ k: 'rest', t: '自転車から、離れてみる', note: 'この季節の大会を休む。心が大きく戻る' }, { k: 'talk', t: P[k].call + 'に、電話をする', note: '心が少し戻る' }, { k: 'ride', t: '誰にも言わず、走り続ける', bet: { ab: 'stam', dif: 66 } }]);
    const put = d => { s.mind = C.clamp(s.mind + d, 0, 100); };
    if (o.k === 'rest') { put(38); s.pro.race = null; s.pro.skip = true; await say('spring', null, ['3週間、一度もまたがらなかった。4週目の朝、体が勝手に靴を探していた。']); }
    else if (o.k === 'talk') { put(22); s.bond[k] = C.clamp(s.bond[k] + 6, 0, 100); await say(room(), k, ['何も言えないまま、2分が過ぎた。「…うん。聞いてるよ」。それだけで、少し眠れた。']); }
    else { const ok = X.rng() < C.odds(s, o); put(ok ? 24 : -4); if (ok) { s.pt.body += 80; s.pt.head += 60; } await say(bgOf(), null, [ok ? 'ある朝、坂の途中で、急に音が戻ってきた。鳥の声。車輪の音。自分の息。' : '脚は回る。景色だけが、ずっと灰色だ。']); }
  }
  async function love(k) {
    const s = X.s, o = await say('winter', k, T.LOVE[k], [{ y: 1, t: 'その手を、にぎる' }, { y: 0, t: '「これからも、いちばんの友だちで」' }]); s.pro.love = o.y ? k : ''; s.pro.since = s.year; s.mind = C.clamp(s.mind + (o.y ? 22 : 4), 0, 100); C.meet(s, k, o.y ? '2人になった日' : '友だちのままで');
    if (o.y) log(P[k].call + 'と、2人で暮らし始める'); await say('winter', k, [o.y ? '「…遠征の荷物、2人分になるね」。雪は、もうやんでいた。' : '「うん。…そう言うと思った」。笑った顔は、高校のときと同じだった。']);
  }

  /* ---------- 秋：目標と契約 ---------- */
  async function autumn() {
    const s = X.s, p = s.pro; if (p.goal) { const goal = K.goalOf(s).t, v = K.judge(s); if (!replay()) Snd.se(v.ok ? 'good' : 'bad'); await say(room(), boss(), ['1年が終わった。今年の目標は「' + goal + '」。', v.ok ? '達成！　' + yen(v.g.pay) + 'の賞与が出た。「言ったことを、やる。それがいちばん難しい」' : '届かなかった。「来年も、同じことを聞く」']); }
    const end = K.yearEnd(s);
    if (s.year >= 41) { await say('autumn', null, ['41歳の秋。集団の中で、いちばん年上になった。', '体が、「ありがとう」と言っている気がした。']); s.f.retire = true; return; }
    if (s.year >= 33) { const o = await say('autumn', null, [pick(['夕日の坂を、ゆっくり登る。来年も、ここにいるだろうか。', '冬の匂いがする。引き出しの奥の、最初のゼッケンを手に取った。', '「あと何年？」と、聞かれることが増えた。']), '来年のことを、決める時期だ。'], [{ go: 1, t: 'まだ走る' }, { go: 0, t: '自転車を降りる', note: '引退レースへ。選手としての人生を終える' }]); if (!o.go) { s.f.retire = true; return; } }
    if (end) await deal();
  }
  async function deal() {
    const s = X.s, p = s.pro, first = p.agent === null, pickAgent = async () => { p.agent = (await say(room(), null, [first ? '契約が切れる。チームと話をする、代理人を選ぶことになった。' : '契約が切れる。今回は、誰に任せよう。'], T.AGENTS.map((a, i) => ({ i, t: a.t, note: a.note })))).i; };
    await pickAgent(); const A = T.AGENTS[p.agent].k; let list = K.market(s, X.rng);
    for (;;) {
      if (!list.length) {
        const o = await say(room(), A, ['「…電話は、鳴りませんでした」', '「小さなチームなら、1つだけ。あなたの、生まれた町のチームです」'], [{ y: 1, t: 'その町で、もう一度走る', note: '年俸 ' + yen(150) + '・1年。強くなれば、また声がかかる' }, { y: 0, t: '自転車を降りる', note: '引退レースへ。選手としての人生を終える' }]);
        if (!o.y) { s.f.retire = true; return; } K.join(s, K.small(s)); return arrive();
      }
      const d = (await say(room(), A, [list.length > 1 ? '「声をかけてくれたのは、' + list.length + 'チームです」' : '「話が来ているのは、1チームだけです」'], list.map(d => ({ d, t: d.team + (d.team === p.team ? '（いまのチーム）' : ''), note: K.TIER[d.tier].name + '・年俸 ' + yen(d.pay) + '・' + d.years + '年・' + (d.ace ? 'エース' : '支える役') })))).d;
      const lost = await table(d, A); if (lost) { list = list.filter(x => x !== d); continue; }
      const move = d.team !== p.team, same = K.abroad(s); K.join(s, d); if (!replay()) Snd.se('good'); await say(room(), A, ['署名をした。年俸 ' + yen(d.pay) + '、' + d.years + '年' + (d.promise ? '、エースの約束つき' : '') + '。', '「では、また' + d.years + '年後に」']);
      if (move) { if (!same || !['euro', 'top'].includes(d.tier)) K.open(s); await arrive(); } else log('「' + d.team + '」と契約をのばす'); return;
    }
  }
  /* 交渉のテーブル。3往復まで。話が流れたら true */
  async function table(d, A) {
    const s = X.s; let text = '「条件は、年俸 ' + yen(d.pay) + '、' + d.years + '年。…何を求めますか」';
    for (let i = 0; i < 3; i++) {
      const o = await say(room(), A, [text], [...K.asks(s, d).map(k => ({ k, t: K.ASK[k].t, note: '通る見込み ' + Math.round(K.askOdds(s, d, k) * 100) + '％' + (d.miss ? '。もう1度断られると、話が流れるかもしれない' : '') })), { t: 'この条件で決める' }]); if (!o.k) return false;
      const v = K.haggle(s, d, o.k, X.rng); if (!replay()) Snd.se(v.ok ? 'good' : 'bad');
      if (v.lost) { await say(room(), A, ['相手は、書類をかばんにしまった。', '「…この話は、なかったことに。粘りすぎました」']); return true; }
      text = v.ok ? '「通りました。いまの条件は、年俸 ' + yen(d.pay) + '、' + d.years + '年' + (d.promise ? '、エースの約束つき' : '') + '」' : '「首を、横に振られました。年俸 ' + yen(d.pay) + '、' + d.years + '年のままです」';
    }
    return false;
  }

  /* ---------- レースのまわり（ui.js の runRace から呼ぶ） ---------- */
  const ORDER = { ace: '「エースは{me}。全員、{me}のために走る」', mate: '「エースは{A}。{me}は、', sub: '「今回は{A}がエースだ。{me}は、補給と下見を頼む」' };
  const lead = (race, r) => race.bye ? ['「作戦なんか、いるか？」。早瀬が笑った。誰も、返事をしなかった。'] : race.nation ? [r.role === 'ace' ? '「日本のエースは、{me}。…おれが前を引く」。桐生が、当たり前のように言った。' : '「日本のエースは、桐生。{me}は、最後まで一緒にいろ」'] : [(r.called ? '前の晩、1人が熱を出した。「{me}、出番だ」。' : '') + (r.role === 'mate' ? ORDER.mate + C.roleName(X.s) + 'だ。脚を、最後まで残させろ」' : ORDER[r.role])];
  const memo = (r, race) => { const best = r.road[0].tac || !r.road[0].opts[0].tac ? null : r.road[0].opts.reduce((a, o) => o.v > a.v ? o : a); return ['走り出す前に、森下からメッセージが1通。「' + C.ROAD.DAYS[r.day].memo + '」', ...(best && !race.bye ? ['「今日の{me}なら、“' + best.t + '”が合うと思う。…決めるのは、{me}だけど」'] : [])]; };
  const verdict = (o, race) => race.bye ? '順位の紙を、誰も見ていなかった。' : o.dnf ? 'ゴールの線を、越えられなかった。' : o.me === 1 ? (K.BIG.includes(o.id) ? '世界中の新聞に、名前が載った。綴りは、3通りあった。' : '優勝。青いジャージが、いちばん高い所に立った。') : o.ace === 1 && o.mode === 'lead' ? 'エースが勝った。引いた背中を、見ていた人は見ている。' : o.good ? '目標を果たした。来年の話が、少しだけ明るくなる。' : ['足りないものは、もう分かっている。', '数字だけなら、負けだ。でも、脚は去年より前にいた。', 'バスの中は静かだった。誰も、下を向いてはいない。'][(o.y + o.m) % 3];
  async function after(o, race) {
    const s = X.s, bg = race.bg, w = o.me === 1, A = o.A;
    if (race.bye) return; if (o.dnf) return say(bg, A, ['「…無事で、よかった」。{A}は、それだけ言って、隣に座った。']);
    if (o.role === 'sub') await say(bg, A, [o.ace <= 3 ? '「見えたぞ、沿道の声」。{A}が、ボトルを1本返してくれた。' : '「せっかく調べてくれたのに」。{A}は、紙を丁寧に折りたたんだ。']);
    else if (o.mode === 'lead') await say(bg, A, T.LEAD[A][o.ace === 1 ? 0 : 1]);
    else if (o.role === 'ace' || o.blessed) await say(bg, A, w ? ['いちばん先に抱きついてきたのは、{A}だった。', pick(['「やったな！」。何語だったかは、覚えていない。', '泣いているのか笑っているのか、2人とも分からなかった。'])] : [pick(['{A}が、黙って水をかけてくれた。', '「次だ」。{A}の声は、もう前を向いていた。', '「引くのが、早すぎたか」「いや。…おれの脚だ」'])]);
    else await say(room(), boss(), w ? ['「勝ったことは、認める。…でも、{A}の目を見られるか」'] : ['「指示を破って、負けた。次は、メンバーに入れるか分からない」']);
    if (race.foe === 'rival' && o.mode === 'self') await say(bg, 'rival', [w ? pick(['「何回目だ、これ」。桐生が、花束の花を1本、抜いていった。', '「次は勝つ」「それ、高校のときも聞いた」', '「…お前がいると、退屈しないな」']) : pick(['「まだ、おれのほうが前だ」。うれしそうに言うのが、くやしい。', '「待ってるぞ。…坂の上で」', '桐生は、ゴールの先で待っていた。「遅い」'])]);
    else if (race.foe === 'matteo' && o.mode === 'self') await say(bg, 'matteo', [w ? '「きみの勝ちだ！　だから、今日の夕食はきみのおごりだ！」' : '「ぼくの勝ち！　だから、今日の夕食はきみのおごりだ！」。どちらでも、同じらしい。']);
  }

  /* ---------- 引退 ---------- */
  async function farewell() {
    const s = X.s, p = s.pro; p.q = 3; K.open(s); s.fatigue = 15; s.form = 85; p.peak = true;
    await say('autumn', 'mother', ['「おかえり。…長かったね」', '引退レースの日。母が、弁当を持って立っていた。2つ、ある。']); p.race = 'bye'; await X.runRace('bye', false); log('自転車を降りる');
    await say('autumn', null, ['ゴールの線を、ゆっくり越えた。ブレーキの音が、やけに大きい。', 'ヘルメットを取ると、風が吹いた。いつもの、裏の峠の風だ。']);
    for (const v of K.voices(s)) await say('autumn', v.who, [v.line]);
    const t = K.titleOf(s); if (!replay()) Snd.se('skill'); await say('pass', null, ['いつからか、人は{me}を、こう呼ぶようになった。', '「' + t.name + '」――' + t.why + '選手。']);
    const o = await say('pass', null, ['坂の上で、自転車を停めた。向こう側の景色が、全部見える。', '…さて、これから何をしよう。'], T.AFTER.map((a, i) => ({ i, t: a.t }))); s.f.after = o.i; await say(['school', 'euro', 'town', 'alps'][o.i], null, [T.AFTER[o.i].r]); s.f.done = true;
  }
  /* 一生を1枚に描く */
  function poster() {
    const s = X.s, x = K.life(s), t = K.titleOf(s), c = el('canvas', 'poster'), g = c.getContext('2d'); c.width = 900; c.height = 1200; c.setAttribute('role', 'img'); c.setAttribute('aria-label', s.name + '「' + t.name + '」');
    const text = (v, x, y, size, col, al = 'left', w = 800) => { g.font = `800 ${size}px "Hiragino Kaku Gothic StdN","Yu Gothic",sans-serif`; g.textAlign = al; g.lineJoin = 'round'; if (col[0] === '!') { g.lineWidth = size / 5; g.strokeStyle = '#14323a'; g.strokeText(v, x, y, w); col = col.slice(1); } g.fillStyle = col; g.fillText(v, x, y, w); };
    const load = src => new Promise(r => { const i = new Image(); i.onload = () => r(i); i.onerror = () => r(null); i.src = src; });
    const done = Promise.all([load('bg_pass.jpg'), load('me_joy_p.webp')]).then(([bg, me]) => {
      g.fillStyle = '#dff0e8'; g.fillRect(0, 0, 900, 1200); if (bg) g.drawImage(bg, 0, 0, bg.width, bg.height * .72, 0, 0, 900, 650); if (me) g.drawImage(me, 350, 60, 590, 590 * me.height / me.width); g.fillStyle = '#fbfdf8'; g.fillRect(0, 640, 900, 560);
      text('峠の向こうへ', 40, 70, 34, '!#ffffff'); text(s.name, 40, 180, 74, '!#ffffff', 'left', 470); text('18歳から' + s.year + '歳まで', 40, 240, 32, '!#ffffff'); g.fillStyle = '#ff8a1f'; g.fillRect(0, 560, 900, 110); text('「' + t.name + '」', 450, 638, 62, '!#ffffff', 'center', 860);
      text(t.why, 450, 730, 32, '#14323a', 'center'); [['優勝', x.wins], ['区間優勝', x.stages], ['仲間を勝たせた', x.lead], ['走ったチーム', x.teams]].forEach(([n, v], i) => { text(String(v), 130 + i * 213, 850, 84, '#12806f', 'center'); text(n, 130 + i * 213, 895, 26, '#4c666c', 'center'); });
      const top = Object.keys(x.palm).sort((a, b) => C.RACES[b].w - C.RACES[a].w).slice(0, 5); (top.length ? top.map(k => name(k) + '　優勝' + (x.palm[k] > 1 ? ' ' + x.palm[k] + '回' : '')) : ['勝った数より、登った坂の数が多い']).forEach((v, i) => text(v, 450, 970 + i * 44, 32, '#14323a', 'center'));
    });
    return { c, done };
  }
  /* 最後の画面 */
  function finale() {
    return new Promise(res => {
      const s = X.s, { c, done } = poster(), share = el('div'), voices = K.voices(s);
      const file = () => new Promise(r => c.toBlob(b => r(b && new File([b], 'touge.png', { type: 'image/png' })))); // 絵を読んだ canvas は、file:// では書き出せないことがある
      done.then(file).then(f => { if (!f || !navigator.canShare || !navigator.canShare({ files: [f] })) throw 0; share.append(button('この1枚を共有する', 'sub2 wide', () => navigator.share({ files: [f] }).catch(() => {}))); }).catch(() => share.append(el('p', 'soft', 'この1枚は、画面を撮って残せます。')));
      $('result').replaceChildren(c, share, card('それからの、' + s.name, el('p', '', T.AFTER[s.f.after].r)), card('贈られた言葉', ...voices.map(v => { const d = el('p', 'fare'); d.append(el('b', '', P[v.who].call), el('span', '', X.fill(v.line))); return d; })), X.totals(), ...X.prizes(), ...X.years(), el('p', 'soft', '次の人生は、「母校の後輩」か「子ども」として、この続きから始められます。'), button('次の人生へ', 'go', res)); show('result');
    });
  }
  /* 呼び名と選手の一覧 */
  function hall(list) {
    return new Promise(res => {
      const g = el('div', 'names'), has = id => list.filter(h => h.title === id); T.TITLES.forEach(([id, n, why]) => { const h = has(id), d = el('div', h.length ? 'on' : ''); d.append(el('b', '', h.length ? n : '？？？'), el('small', '', why)); g.append(d); });
      const of = h => { const d = el('p', 'fare'), t = T.TITLES.find(t => t[0] === h.title); d.append(el('b', '', h.name + '「' + (t ? t[1] : '') + '」'), el('span', '', h.age + '歳まで・' + ({ univ: '大学', pro: '国内プロ', europe: '欧州の若手チーム' }[h.path]) + 'から' + (Object.keys(h.palm).filter(k => K.BIG.includes(k)).length ? '・優勝：' + Object.keys(h.palm).filter(k => K.BIG.includes(k)).map(name).join('、') : ''))); return d; };
      $('result').replaceChildren(el('h2', '', 'これまでの選手'), card('', ...[...list].reverse().map(of)), el('h2', '', '呼び名　' + T.TITLES.filter(t => has(t[0]).length).length + '／' + T.TITLES.length), g, button('もどる', 'go', res)); show('result');
    });
  }
  /* 「自分」の画面に足す、契約とお金 */
  function contract() {
    const s = X.s, p = s.pro, dl = el('dl', 'deal'), g = K.goalOf(s); [['チーム', p.team], ['契約', yen(p.deal.pay) + '・あと' + p.deal.left + '年'], ['使えるお金', yen(s.money)], ['名声', Math.round(p.fame)], ...(p.scar ? [['古傷', p.scar + 'つ']] : []), ...(p.cal.length ? [['今年の大会', [1, 2, 3].map(q => name(p.cal[q]) + (p.peaks.includes(q) ? '（山）' : '')).join('、')]] : []), ...(g ? [['今年の目標', X.fill(g.t)]] : [])].forEach(([a, b]) => dl.append(el('dt', '', a), el('dd', '', b))); return card('チームと契約', dl);
  }
  return { season, finale, hall, contract, lead, memo, verdict, after, room, boss };
};
