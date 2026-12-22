// 「峠の向こうへ」のゲームの決まり（画面を持たない。tool/core_test.mjs から試す）
(function (root, make) { if (typeof module === 'object') module.exports = make(); else root.Core = make(); })(this, function () {
  'use strict';
  const AB = { climb: '登り', flat: '平地', sprint: 'スプリント', stam: 'スタミナ', tech: '技術', read: '読み' };
  const TYPES = {
    climb: { name: '山の選手', text: '登りで勝負する', ab: 'climb' },
    sprint: { name: 'ゴール前の選手', text: '最後の直線で勝負する', ab: 'sprint' },
    flat: { name: '逃げの選手', text: '1人で風を切って進む', ab: 'flat' },
    stam: { name: '総合の選手', text: '何でもこなし、最後まで落ちない', ab: 'stam' },
  };
  const GIFTS = {
    rain: { name: '下りの度胸', text: '下りや曲がり道で、脚を使わずに進める' },
    heal: { name: '回復が早い', text: '毎月、疲れがよく抜ける' },
    clutch: { name: 'ここ一番に強い', text: 'ゴール前の勝負で力が出る' },
    wind: { name: '風を読む', text: '仲間を引く仕事で、脚が長持ちする' },
    calm: { name: 'あわてない', text: '調子が悪い日でも崩れにくい' },
  };
  const HINT = {
    climb: '坂の途中で気づいた。みんなの息は荒いのに、自分だけ乱れていない。',
    flat: '向かい風の直線で、後ろの先輩が離れていった。速さは変えていないのに。',
    sprint: '最後の50メートル、体が勝手に前へ出た。森下が時計を二度見している。',
    stam: '100キロ走った帰り道。まだ走れると言ったら、早瀬に変な顔をされた。',
    tech: '濡れた下りで、線が一本だけ光って見えた。そこを通ると、ブレーキが要らない。',
    read: '集団の中で、誰が次に動くかが先に分かった。3回続けて当たった。',
  };
  const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
  const sig = x => 1 / (1 + Math.exp(-x));
  const pickOf = (r, a) => a[Math.floor(r() * a.length)];

  function newGame(name, type, rng) {
    const s = { name: (name || '').trim().slice(0, 12) || '青木', type, gift: pickOf(rng, Object.keys(GIFTS)), month: 4,
      ab: {}, talent: [], known: [], fatigue: 15, form: 55, trust: 30, bond: { hayase: 20, ace: 20, mori: 20, rival: 0 },
      knee: 0, results: [], qualified: false };
    for (const k in AB) s.ab[k] = 24 + Math.floor(rng() * 8);
    s.ab[TYPES[type].ab] += 6;
    const pool = Object.keys(AB);
    while (s.talent.length < 2) { const k = pickOf(rng, pool); if (!s.talent.includes(k)) s.talent.push(k); }
    s.start = { ...s.ab };
    return s;
  }

  const POWER = { low: { name: '軽め', gain: 2.2, tire: 6 }, mid: { name: '普通', gain: 3.8, tire: 15 }, high: { name: '追い込む', gain: 5.8, tire: 28 } };
  const injuryRisk = f => clamp((f - 62) / 75, 0, .5);
  function train(s, focus, power, rng, times = 1) {
    const out = { gains: {}, hint: null, hurt: false, rest: focus === 'rest' };
    s.fatigue = clamp(s.fatigue - (s.gift === 'heal' ? 20 : 13), 0, 100);
    if (out.rest) s.fatigue = clamp(s.fatigue - 32, 0, 100);
    else {
      const p = POWER[power];
      s.fatigue = clamp(s.fatigue + p.tire * (times > 1 ? 1.3 : 1), 0, 100);
      out.hurt = rng() < injuryRisk(s.fatigue);
      const up = (k, v) => { v = Math.round(v * 10) / 10; s.ab[k] = clamp(Math.round((s.ab[k] + v) * 10) / 10, 0, 100); out.gains[k] = v; };
      const g = p.gain * times * (s.talent.includes(focus) ? 1.55 : 1) * (TYPES[s.type].ab === focus ? 1.2 : 1) * (.85 + rng() * .3) * (out.hurt ? .4 : 1);
      up(focus, g);
      if (focus !== 'stam' && focus !== 'read') up('stam', p.gain * .22);
      if (s.talent.includes(focus) && !s.known.includes(focus) && rng() < .5) out.hint = reveal(s, focus);
    }
    if (out.hurt) s.fatigue = clamp(s.fatigue - 15, 0, 100);
    s.form = clamp(Math.round(82 - s.fatigue * .72 + (out.rest ? 8 : 0) - (out.hurt ? 18 : 0) + (rng() - .5) * 16), 5, 100);
    return out;
  }
  function reveal(s, k) { s.known.push(k); return { ab: k, text: HINT[k] }; }
  const formWord = f => f >= 80 ? '絶好調' : f >= 62 ? '好調' : f >= 44 ? 'ふつう' : f >= 26 ? '不調' : '絶不調';

  /* 出来事の結果を当てる。値は足し算、ab.* は能力 */
  function apply(s, fx) {
    for (const k in fx || {}) {
      const v = fx[k];
      if (k in s.ab) s.ab[k] = clamp(Math.round((s.ab[k] + v) * 10) / 10, 0, 100);
      else if (k in s.bond) s.bond[k] = clamp(s.bond[k] + v, 0, 100);
      else if (k === 'knee') s.knee = v;
      else s[k] = clamp(s[k] + v, 0, 100);
    }
  }

  const EVENTS = {
    4: [
      { bg: 'school', who: 'hayase', lines: ['「おい新入り。次の電柱まで、どっちが速いか決めようぜ」', '早瀬は返事を待たずに、もう腰を浮かせている。'],
        opts: [
          { t: '受けて立つ', fx: { sprint: 2, hayase: 12, fatigue: 5 }, r: '負けた。でも差は車輪ひとつ。「…お前、やるじゃん」と早瀬が笑った。' },
          { t: '坂の上までなら受ける', fx: { climb: 2, hayase: 9, fatigue: 6 }, r: '坂に入ったとたん、早瀬の足が止まった。「坂はずるいだろ！」' },
          { t: '今日はやめておく', fx: { fatigue: -6, read: 1 }, r: '後ろから早瀬の走りを見た。飛び出す前に、必ず左肩が下がる。' }] },
      { bg: 'school', who: 'ace', lines: ['部室の奥で、三枝先輩が古い自転車を磨いている。', '「歴代の1年が乗ってきたやつだ。今日から、お前の相棒」'],
        opts: [
          { t: '整備のやり方を教わる', fx: { tech: 3, ace: 10 }, r: '日が暮れるまで、先輩は同じネジを3回締め直させた。' },
          { t: 'さっそく乗りに行く', fx: { flat: 2, fatigue: 5 }, r: '古い車体は重い。でも川沿いの道で、風の音が変わった。' }] },
    ],
    5: [
      { bg: 'pass', who: 'mori', lines: ['峠の途中でパンクした。車で追ってきた森下が、工具を持って降りてくる。', '「3分で直せたら合格。はい、計るよ」'],
        opts: [
          { t: '自分で直す', fx: { tech: 3, mori: 8 }, r: '4分12秒。「不合格。でも手つきは悪くない」と、記録帳に書かれた。' },
          { t: '走りの記録を見せてもらう', fx: { read: 3, mori: 11 }, r: '「登りの後半、毎回ここで遅れてる」。森下の字は、びっしり細かい。' }] },
      { bg: 'school', who: 'coach', lines: ['久保寺監督が、めずらしく声をかけてきた。', '「お前、なぜ自転車を選んだ」'],
        opts: [
          { t: '「遠くへ行きたいからです」', fx: { stam: 2, trust: 6 }, r: '監督は少し黙って、「なら、長く踏める脚を作れ」とだけ言った。' },
          { t: '「勝ちたいからです」', fx: { sprint: 1, climb: 1, trust: 4 }, r: '「全員そう言う。6月に、もう一度聞く」。' },
          { t: '「まだ、分かりません」', fx: { read: 2, trust: 7 }, r: '「正直だな」。監督が笑ったのを、初めて見た。' }] },
    ],
    6: [
      { bg: 'school', who: 'ace', lines: ['練習のあと、三枝先輩が膝を氷で冷やしていた。目が合う。', '「…監督には言うな。来週が、最後の県予選なんだ」'],
        opts: [
          { t: '監督に伝える', fx: { ace: -8, trust: 14, knee: 1 }, r: '先輩は3日間休まされた。口はきいてくれない。でも、膝の腫れは引いた。' },
          { t: '黙っている', fx: { ace: 14, knee: 3 }, r: '「恩に着る」。先輩は笑ったが、階段を下りる足は引きずっていた。' },
          { t: '「自分が前を引きます」', fx: { ace: 10, trust: 6, knee: 2, fatigue: 8 }, r: 'その週、先輩の前をずっと走った。背中の向こうで、息の音が少し軽くなった。' }] },
    ],
    7: [
      { bg: 'camp', who: 'rival', lines: ['合宿所の裏の坂に、紫のジャージがいた。強豪・北稜高の桐生 蓮だ。', '「予選で見た顔だな。…一本、付き合えよ」'],
        opts: [
          { t: '最後まで食らいつく', fx: { climb: 3, rival: 15, fatigue: 9 }, r: '頂上で吐きそうになった。桐生は息も乱さず、「名前は？」と聞いた。' },
          { t: '後ろについて観察する', fx: { read: 4, rival: 8, fatigue: 4 }, r: '桐生は仕掛ける直前、一度だけ振り返る。小さな癖を、頭に刻んだ。' },
          { t: '断って休む', fx: { fatigue: -12, rival: -3 }, r: '「そうか」。遠ざかる紫の背中を、宿の窓から見ていた。' }] },
    ],
    8: [
      { bg: 'pass', who: 'ace', lines: ['レース前日の夜。三枝先輩が、宿の外で空を見ている。', '「明日で終わりだ。お前には、来年も再来年もある」'],
        opts: [
          { t: '「先輩を勝たせます」', fx: { ace: 14, trust: 6 }, r: '「重いこと言うなよ」。先輩は鼻をすすって、先に部屋へ戻った。' },
          { t: '「自分も、勝ちたいです」', fx: { ace: 5, form: 8 }, r: '「それでいい。遠慮されるほうが、よっぽど嫌だ」。' }] },
    ],
  };

  /* 選択肢: ab=使う能力 dif=難しさ cost=使う脚 / ok・ng = {ace:エースの力 pos:自分の位置 trust fame text scene} */
  const RACES = {
    may: { name: '春の市民ヒルクライム', km: 8, big: false, solo: true, dif: 0, field: 60, target: '目標は20位以内',
      prof: [.05, .12, .22, .3, .42, .5, .64, .72, .86, 1], intro: ['初めてのゼッケン。針を刺す指が、少し震える。', '大人にまじって、坂だけの8キロを走る。'],
      beats: [
        { km: 3, say: ['号砲。いっせいに坂へなだれこむ。', '周りが速い。つられて踏めば、すぐに終わる。'], q: '序盤の入り方は？', opts: [
          { t: '自分の速さを守る', ab: 'stam', dif: 24, cost: 14, ok: { pos: 14, text: '1人、また1人と落ちてくる。息はまだ深い。' }, ng: { pos: 5, text: '守ったつもりが、少し遅すぎた。' } },
          { t: '先頭についていく', ab: 'climb', dif: 36, cost: 30, ok: { pos: 24, text: '先頭の背中が見える。心臓は破れそうだ。' }, ng: { pos: 4, text: '2キロで脚が固まった。抜かれる一方だ。' } }] },
        { km: 7, say: ['残り1キロ。勾配が、壁のように立ち上がる。', '沿道で森下が叫ぶ。「前、8秒！」'], q: '最後の1キロ', opts: [
          { t: '立って踏む', ab: 'climb', dif: 32, cost: 26, ok: { pos: 22, text: '8秒が、5秒、2秒。背中をとらえた！' }, ng: { pos: 6, text: '立ったとたん、膝が笑った。' } },
          { t: '最後の100メートルに賭ける', ab: 'sprint', dif: 30, cost: 18, ok: { pos: 18, text: 'ゴール線の手前で、3人まとめて抜いた！' }, ng: { pos: 5, text: '仕掛けが遅い。差は縮まらなかった。' } }] },
      ] },
    pref: { name: '県予選　夏の全国をかけて', km: 72, big: true, dif: 0, base: 26, need: 84, field: 80, target: '3位以内の学校が、夏の全国へ',
      prof: [.1, .12, .1, .16, .3, .48, .4, .2, .16, .2, .18, .3, .5, .72, 1],
      intro: ['朝5時。森下が8人分のおにぎりを配っている。', '監督「エースは三枝。1年は風よけだ。先輩の脚を、最後まで残せ」', '紫の列が横切る。先頭にいるのは、去年の優勝者・桐生 蓮。'],
      beats: [
        { km: 12, say: ['田んぼの中の直線。横から風が吹きつける。', '三枝先輩が、後ろの位置で少し苦しそうにしている。'], q: '風の中で、どう走る？', opts: [
          { t: '三枝の前で風よけになる', job: 1, ab: 'flat', dif: 30, cost: 18, ok: { ace: 16, trust: 6, text: '背中に先輩の気配。「助かる」と、短い声が届いた。' }, ng: { ace: 7, trust: 3, text: '風に負けて列が切れかけた。それでも前は譲らなかった。' } },
          { t: '集団の中で脚をためる', ab: 'read', dif: 18, cost: 5, ok: { pos: 6, trust: -2, text: '人の壁の中は静かだ。脚は残した。' }, ng: { pos: 0, trust: -3, text: '後ろに下がりすぎた。前へ戻るのに脚を使った。' } },
          { t: '横風の列を仲間に作らせる', job: 1, need: { read: 38 }, ab: 'read', dif: 34, cost: 11, ok: { ace: 20, trust: 9, text: '斜めに並んだ緑の列が、風を切り裂いた。後ろの集団が割れる！' }, ng: { ace: 5, text: '声が風に消えた。列は組めなかった。' } }] },
        { km: 30, say: ['最初の峠を越えて、曲がりくねった下りへ。', '前の選手がふくらんだ。路面に、うっすら砂が浮いている。'], q: '下りの走り方は？', opts: [
          { t: '先に下って、道を示す', job: 1, ab: 'tech', dif: 32, cost: 9, ok: { ace: 14, trust: 5, pos: 5, text: '線をなぞるように、先輩がついてくる。5人抜いた。' }, ng: { ace: 0, pos: -8, text: '曲がりきれず草むらへ。転ばなかったが、追うのに脚を使った。', cost: 12 } },
          { t: '安全に下る', ab: 'tech', dif: 12, cost: 4, ok: { ace: 5, text: '無理はしない。下りきって、先輩と目が合った。' }, ng: { pos: -4, text: '慎重すぎて、前と離れた。' } }] },
        { km: 48, say: ['気温33度。先輩のボトルが空になっている。', '補給の車は、集団のずっと後ろだ。'], q: '水がない', opts: [
          { t: '下がって水を取りに行く', job: 1, ab: 'stam', dif: 30, cost: 20, ok: { ace: 18, trust: 8, text: 'ボトルを4本背中に入れて、集団の前まで戻った。先輩が一気に飲み干す。' }, ng: { ace: 9, trust: 5, text: '水は届けた。でも、戻る坂で脚が空になりかけた。' } },
          { t: '自分の水を渡す', job: 1, ab: 'stam', dif: 38, cost: 12, ok: { ace: 12, trust: 6, text: '「お前の分は」「大丈夫です」。のどは焼けるが、脚は動く。' }, ng: { ace: 11, trust: 5, text: '水は渡せた。30分後、指先がしびれ始めた。', cost: 14 } },
          { t: '前にとどまる', ab: 'flat', dif: 22, cost: 6, ok: { pos: 8, trust: -4, text: '前の位置は守った。先輩は何も言わなかった。' }, ng: { pos: 2, trust: -4, text: '前の位置も、少しずつ下がっていく。' } }] },
        { km: 63, say: ['最後の峠。集団は20人にしぼられた。', '桐生が、一度だけ振り返った。――来る。'], q: '桐生が仕掛けた！', opts: [
          { t: '三枝を引いて追う', job: 1, ab: 'climb', dif: 34, cost: 24, ok: { ace: 20, trust: 8, text: '先輩を後ろにつけて、紫の背中まで引き上げた！', scene: 'follow1' }, ng: { ace: 8, trust: 5, text: '差は開いた。それでも、先輩の前を最後まで引き続けた。', scene: 'follow0' } },
          { t: '自分だけついて行く', disobey: 1, ab: 'climb', dif: 42, cost: 28, ok: { pos: 24, trust: -10, text: '紫の後輪に食らいついた。後ろで、先輩の姿が小さくなる。', scene: 'follow1' }, ng: { pos: 4, trust: -12, text: '500メートルでちぎれた。先輩も、もういない。', scene: 'follow0' } },
          { t: '同じ速さで登り続ける', ab: 'stam', dif: 28, cost: 12, ok: { ace: 9, pos: 5, text: '飛び出した選手が、1人ずつ落ちてくる。あわてなかった分、脚は残った。' }, ng: { ace: 2, text: '守っているうちに、前はもう見えなくなった。' } }] },
      ],
      final: { say: ['残り500メートル。山頂の旗が見えた。', '監督の声が無線に入る。「三枝で行け。お前は、全部使い切れ」'], q: '最後の登り', opts: [
        { t: '三枝を引いて送り出す', job: 1, mode: 'lead', ab: 'climb', dif: 32, cost: 30 },
        { t: '自分で勝ちに行く', disobey: 1, mode: 'self', ab: 'climb', dif: 60, cost: 34 }] } },
    nat: { name: '夏の全国　高校日本一の日', km: 96, big: true, wide: 2, dif: 5, base: 20, need: 98, field: 120, target: '8位以内で入賞',
      prof: [.2, .15, .25, .4, .3, .2, .15, .3, .55, .45, .25, .3, .5, .75, 1],
      intro: ['47の県から、120人。スタート地点は、知らない色のジャージで埋まっている。', '監督「三枝の最後のレースだ。悔いを残させるな」', '桐生が隣に並んだ。「来たな。…忘れてないぞ、その顔」'],
      beats: [
        { km: 9, say: ['号砲と同時に、120人が細い橋へなだれこむ。', '前方で金属の音。誰かが落車した！'], q: '落車が迫る', opts: [
          { t: '声を出して仲間をよける側へ導く', job: 1, ab: 'read', dif: 36, cost: 8, ok: { ace: 14, trust: 8, text: '「右！」。緑の8人が、右の隙間をすり抜けた。' }, ng: { ace: 2, text: '声が間に合わない。先輩が足をつき、1分失った。', cost: 10 } },
          { t: 'とっさにすり抜ける', ab: 'tech', dif: 34, cost: 6, ok: { pos: 12, ace: 4, text: '倒れた車輪の横を、10センチで抜けた。' }, ng: { pos: -8, text: '止まるしかなかった。先頭は、もう橋の向こうだ。', cost: 12 } }] },
        { km: 34, say: ['湖ぞいの平らな道。35度の向かい風。', '桐生の北稜高が、全員で前を固めて速度を上げた。'], q: '集団が伸びる', opts: [
          { t: '三枝の前で、風を全部受ける', job: 1, ab: 'flat', dif: 36, cost: 22, ok: { ace: 18, trust: 7, text: '10キロ、一度も交代しなかった。先輩の呼吸は、静かなままだ。' }, ng: { ace: 9, trust: 5, text: '7キロで列が切れた。早瀬が黙って前を代わってくれた。' } },
          { t: '早瀬と交代しながら引く', job: 1, need: { hayase: 40 }, ab: 'flat', dif: 26, cost: 13, ok: { ace: 17, trust: 6, text: '「次、おれな！」。負けず嫌いの背中が、今日は頼もしい。' }, ng: { ace: 8, trust: 3, text: '交代の呼吸が合わず、そのたびに速度が落ちた。' } },
          { t: '桐生の列の後ろに入る', ab: 'read', dif: 34, cost: 7, ok: { pos: 12, ace: 6, text: '紫の列の真後ろは、風がない。桐生が横目で見て、少し笑った。' }, ng: { pos: 0, text: '割りこめず、道の端へ押し出された。' } }] },
        { km: 60, say: ['2つ目の峠で、三枝先輩の顔がゆがんだ。', '右の膝を、かばっている。'], q: '先輩が遅れ始めた', opts: [
          { t: '背中を押して登る', job: 1, ab: 'stam', dif: 36, cost: 22, ok: { ace: 20, trust: 8, text: '「行けます、先輩」。手のひらに、先輩の汗と熱。頂上で、集団に戻った！' }, ng: { ace: 10, trust: 5, text: '2人でふらつきながら、どうにか頂上を越えた。' } },
          { t: '先に行って、下りで待つ', ab: 'tech', dif: 34, cost: 11, ok: { ace: 11, pos: 6, text: '下りの入り口で待ち、線を作って先輩を集団まで運んだ。' }, ng: { ace: 2, pos: 4, text: '待った時間が長すぎた。2人とも、集団の尾しか見えない。' } }] },
        { km: 84, say: ['最後の峠。生き残りは11人。', '桐生が振り返る。合宿の、あの坂と同じ癖。'], q: '桐生が仕掛けた！', opts: [
          { t: '三枝を引いて追う', job: 1, ab: 'climb', dif: 39, cost: 25, ok: { ace: 20, trust: 8, text: '紫まで、あと車輪ひとつ。先輩は、まだ後ろにいる！', scene: 'follow1' }, ng: { ace: 9, trust: 5, text: 'じりじり離される。それでも、踏むのをやめなかった。', scene: 'follow0' } },
          { t: '振り返る直前に動く', need: { read: 42 }, job: 1, ab: 'read', dif: 38, cost: 15, ok: { ace: 20, trust: 9, pos: 8, text: '桐生より先に加速した。驚いた顔を、初めて見た。', scene: 'follow1' }, ng: { ace: 6, text: '早すぎた。桐生は逆の側から抜けていった。', scene: 'follow0' } },
          { t: '自分だけついて行く', disobey: 1, ab: 'climb', dif: 47, cost: 28, ok: { pos: 26, trust: -8, text: '紫の後輪に食らいつく。11人が、2人になった。', scene: 'follow1' }, ng: { pos: 4, trust: -10, text: '桐生の背中が、かげろうの中に消えた。', scene: 'follow0' } }] },
      ],
      final: { say: ['残り500メートル。日本一の旗が、入道雲の下で揺れている。'], q: '最後の登り', opts: [
        { t: '三枝を引いて送り出す', job: 1, mode: 'lead', ab: 'climb', dif: 36, cost: 30 },
        { t: '自分で勝ちに行く', disobey: 1, mode: 'self', ab: 'climb', dif: 63, cost: 34 }] } },
  };
  /* 予選で敗れた年の8月。全国と同じ流れを、小さな大会として走る */
  RACES.last = { ...RACES.nat, name: '高原ロード　三枝の最後のレース', km: 64, dif: -1, need: 84, field: 70, target: '先輩に、最後の表彰台を', noRival: true, wide: 1,
    intro: ['全国の日と同じ日曜。テレビでは、桐生の走る中継が流れているはずだ。', '監督「客は少ない。だが、レースはレースだ」', '三枝先輩は、いつもより丁寧に靴のひもを結んだ。'],
    beats: [
      { ...RACES.nat.beats[0], km: 6, say: ['70人が、細い橋へなだれこむ。', '前方で金属の音。誰かが落車した！'] },
      { ...RACES.pref.beats[0], km: 24, say: ['高原の一本道。さえぎるもののない横風。'] },
      { ...RACES.nat.beats[2], km: 40 },
      { ...RACES.pref.beats[3], km: 55, say: ['最後の峠。生き残りは9人。', '隣の県の強豪、黄緑のジャージが腰を浮かせた。'], q: '黄緑が仕掛けた！',
        opts: RACES.pref.beats[3].opts.map(o => ({ ...o, ok: { ...o.ok, text: o.ok.text.replace(/紫/g, '黄緑') }, ng: { ...o.ng, text: o.ng.text } })) }],
    final: { ...RACES.nat.final, say: ['残り500メートル。小さな山頂の、手作りの旗が見えた。'] } };

  const SPEND = { low: { name: '控えめ', cost: .6, up: -7 }, mid: { name: 'ふつう', cost: 1, up: 0 }, high: { name: '全力', cost: 1.5, up: 8 } };
  function startRace(s, id) {
    return { id, legs: Math.round(clamp(78 + s.ab.stam * .35 - s.fatigue * .25 + (s.form - 50) * .15, 45, 110)), ace: (RACES[id].base || 0) - s.knee * 5 + Math.round(s.bond.ace * .12), pos: 0, trust: s.trust, jobs: 0, disobey: 0 };
  }
  const able = (s, o) => Object.entries(o.need || {}).every(([k, v]) => (k in s.ab ? s.ab[k] : s.bond[k]) >= v);
  /* 先輩から「お前が行け」と言われるか（信頼と絆） */
  const blessed = (s, r) => r.id !== 'pref' && s.trust + r.jobs * 4 >= 62 && s.bond.ace >= 40;
  function costOf(s, o, sp) {
    let c = o.cost * SPEND[sp].cost * (1 - (s.ab.stam - 30) * .006);
    if (o.job && s.gift === 'wind') c *= .85; if (o.ab === 'tech' && s.gift === 'rain') c *= .5;
    return Math.max(1, Math.round(c));
  }
  function chance(s, r, o, sp) {
    const race = RACES[r.id], left = r.legs - costOf(s, o, sp), form = (s.form - 50) * .1;
    let x = s.ab[o.ab] - o.dif - race.dif + 5 + SPEND[sp].up + (s.gift === 'calm' ? Math.max(form, 0) : form);
    if (left < 20) x -= (20 - left) * .5;
    if (o.mode) x += r.legs * .06 + (s.gift === 'clutch' ? 6 : 0) + (o.mode === 'self' ? r.pos * .22 : 0);
    return clamp(sig(x / 7), .02, .97);
  }
  const word = p => p >= .75 ? '自信あり' : p >= .5 ? 'いけそう' : p >= .28 ? 'きびしい' : '無謀';
  function decide(s, r, o, sp, rng) {
    const p = chance(s, r, o, sp), ok = rng() < p;
    r.legs = Math.max(0, r.legs - costOf(s, o, sp));
    if (o.job) r.jobs++;
    if (o.disobey) r.disobey++;
    if (o.mode) return { ok, p };
    const e = ok ? o.ok : o.ng;
    r.ace += e.ace || 0; r.pos += e.pos || 0;
    s.trust = clamp(s.trust + (e.trust || 0), 0, 100);
    if (e.cost) r.legs = Math.max(0, r.legs - e.cost);
    return { ok, p, text: e.text, scene: e.scene };
  }
  function finish(s, r, o, ok, rng) {
    const race = RACES[r.id], out = { id: r.id, name: race.name, field: race.field };
    if (race.solo) {
      out.me = clamp(Math.round(46 - r.pos * .85 - r.legs * .06 + (rng() - .5) * 8), 1, race.field);
      out.good = out.me <= 20; s.trust = clamp(s.trust + (out.good ? 8 : 2), 0, 100);
    } else if (o.mode === 'lead') {
      const power = r.ace + (ok ? 20 : 6), x = (power - race.need) / 9;
      out.ace = rng() < sig(x) ? 1 : clamp(2 + Math.floor(((race.need + 8 - power) / 9 + rng() * 2) * (race.wide || 1)), 2, 30);
      out.me = clamp(Math.round(18 + rng() * 16 - r.legs * .1 - r.pos * .2), out.ace + 1, race.field);
      s.trust = clamp(s.trust + 8, 0, 100); s.bond.ace = clamp(s.bond.ace + 12, 0, 100); out.mode = 'lead';
    } else {
      out.ok = ok; out.me = ok ? 1 : clamp(2 + Math.floor(((40 - r.pos) / 7 + rng() * 5) * (race.wide || 1)), 2, 40);
      out.ace = clamp(Math.floor(5 + (race.need - r.ace) / 8 + rng() * 5), ok ? 2 : 1, 40); if (out.ace === out.me) out.ace++;
      out.mode = 'self'; out.blessed = blessed(s, r);
      if (!out.blessed) { s.trust = clamp(s.trust - (ok ? 10 : 22), 0, 100); s.bond.ace = clamp(s.bond.ace - (ok ? 12 : 22), 0, 100); }
      s.bond.rival = clamp(s.bond.rival + (ok ? 25 : 8), 0, 100);
    }
    out.best = Math.min(out.me, out.ace || 999);
    if (r.id === 'pref') { s.qualified = out.best <= 3; out.good = s.qualified; }
    if (r.id === 'nat') out.good = out.best <= 8;
    if (r.id === 'last') out.good = out.best <= 3;
    s.fatigue = clamp(s.fatigue + (race.big ? 22 : 10), 0, 100);
    s.results.push(out); return out;
  }
  const raceOf = s => s.month === 5 ? 'may' : s.month === 6 ? 'pref' : s.month === 8 ? (s.qualified ? 'nat' : 'last') : null;
  return { AB, TYPES, GIFTS, HINT, POWER, SPEND, EVENTS, RACES, newGame, train, injuryRisk, reveal, formWord, apply, startRace, able, blessed, costOf, chance, word, decide, finish, raceOf, clamp, pickOf };
});
