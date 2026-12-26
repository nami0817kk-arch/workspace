// 走り方30種・コツ・くせの中身。決まりは core.js の look（区間）・lookEnd（最後の5km）・finish（覚える）
// f(c, S) は1区間の効き目を返す：pace=縮む秒 pull・tail=引く人と後ろの人の脚の減り（「ふつう」の何倍か） heal=後ろの全員に戻る脚
//   S=★の強さ。c={ ab next prev=場面 i=何区間目か sign=相手の様子 rain wind late first=初めての登り front=すぐ前の集団の学校の数 rank bond=隣の人との仲 gone=離れた人の数 empty=脚が尽きる used=これまで引いた脚 star }
// on(c)=使いどき（ここで引かせると目覚める） end=最後の5kmだけの技(ace=エースのとき mate=エースと行くとき) to=相手を選ぶ(men=走っている人 gone=離れた人) rare=まれ
(function (root, make) { if (typeof module === 'object') module.exports = make(); else root.Skills = make(); })(this, function () {
  'use strict';
  const up = c => c.ab === 'climb', flat = c => c.ab === 'flat', tech = c => c.ab === 'tech', any = () => true;
  const STYLE = {
    heart: { n: '不動心拍', y: 'アイアンハート', t: '登りで引いても、脚があまり減らない', w: '相手が速い時は離される', on: up, f: (c, S) => up(c) ? { pace: c.sign > 0 ? 0 : 10 * S, pull: .3 / S, tail: .5 } : {} },
    guide: { n: '天空の先導者', y: 'スカイガイド', t: '登りで少し縮め、次に引く人の脚が減りにくい', w: '自分の脚は多く減る', on: up, f: (c, S) => up(c) ? { pace: 15 * S, pull: 1.3, tail: .5, ease: .5 / S } : { pull: 1.3 } },
    impact: { n: '初撃の坂', y: 'ファーストインパクト', t: 'その大会で最初の登りで、大きく縮める', w: '2回目からの登りでは、効き目が半分', on: up, f: (c, S) => up(c) ? { pace: (c.first ? 25 : 12) * S } : {} },
    ridge: { n: '稜線飛翔', y: 'リッジダイブ', t: '登りのあとが登りでないとき、大きく縮める', w: '登りが続く所では、縮まない', on: c => up(c) && c.next !== 'climb', f: (c, S) => up(c) && c.next !== 'climb' ? { pace: 27 * S } : c.prev === 'climb' && !up(c) ? { pace: 20 * S } : {} },
    summit: { n: '孤高の絶頂', y: 'ロンリーサミット', rare: 1, t: '登りで、とても大きく縮める', w: '後ろの4人の脚も、大きく減る', on: up, f: (c, S) => up(c) ? { pace: 38 * S, pull: 1.3, tail: 2 } : { tail: 2 } },
    wall: { n: '絶対防風', y: 'ゼロウィンド', t: '後ろの4人の脚が、減らない', w: '自分の脚は、大きく減る', on: any, f: (c, S) => ({ pace: 12 * S, pull: 1.4, tail: 0 }) },
    cruise: { n: '永久巡航', y: 'エターナルクルーズ', t: '平地で引いても、脚がほとんど減らない', w: '大きくは縮まない', on: flat, f: (c, S) => flat(c) ? { pace: 10 * S, pull: .12 / S, tail: .6 } : {} },
    twin: { n: '双輪共鳴', y: 'ツインレゾナンス', t: '隣の子と仲がいいほど、縮む', w: '仲が35より低いと、効かない', on: c => c.bond >= 45, f: (c, S) => ({ pace: Math.min(24, Math.max(0, (c.bond - 35) * .75)) * S }) },
    storm: { n: '風神の眼', y: 'ストームアイ', t: '風の区間で縮み、脚も減りにくい', w: '風のない区間では、効かない', on: c => c.wind, f: (c, S) => c.wind ? { pace: 19 * S, pull: .6 } : {} },
    drive: { n: '限界崩壊', y: 'オーバードライブ', rare: 1, t: '続けて2区間を引き、大きく縮める', w: 'そのあと、必ず列を離れる', on: c => c.i < 5, f: (c, S) => c.i < 5 ? { pace: 26 * S, pull: .8, chain: 1 } : {} },
    line: { n: '一閃の軌跡', y: 'ライトニングライン', t: '下りで、大きく縮める', w: '下りのほかでは、少しだけ', on: tech, f: (c, S) => ({ pace: (tech(c) ? 30 : up(c) ? 0 : 8) * S, pull: tech(c) ? .7 : 1 }) },
    rain: { n: '嵐の覚醒者', y: 'レインブレイカー', t: '雨の大会では、どの区間でも大きく縮む', w: '晴れでは、少しだけ', on: any, f: (c, S) => ({ pace: (c.rain ? 30 : 11) * S }) },
    calm: { n: '静寂領域', y: 'サイレントゾーン', t: '下りと雨で少し縮み、全員の脚が少し戻る', w: '晴れた日の登りと平地では、効かない', on: c => tech(c) || c.rain, f: (c, S) => tech(c) || c.rain ? { pace: 14 * S, pull: .5, tail: 0, heal: Math.round(4 * S) } : {} },
    gale: { n: '疾風貫通', y: 'ゲイルスラスト', t: 'すぐ前の集団が大きいほど、縮む', w: '前が1校だけだと、効かない', on: c => c.front > 1, f: (c, S) => ({ pace: c.front > 1 ? Math.min(26, 8 + c.front * 6) * S : 0 }) },
    echo: { n: '残響加速', y: 'エコーブースト', t: '下りで縮み、次の区間も縮む', w: '下りのほかでは、効き目が半分', on: tech, f: (c, S) => { const x = (tech(c) ? 16 : 8) * S; return { pace: x, echo: c.i < 5 ? x : 0 }; } },
    king: { n: '王者狩り', y: 'キングハント', t: 'いちばん強い学校に、ぐっと詰める', w: '脚を、とても多く使う', on: any, f: (c, S) => ({ pace: 25 * S, pull: 1.7 }) },
    allin: { n: '運命の一撃', y: 'オールイン', t: '当たると、とても大きく縮む', w: '外れると、脚だけ減る', on: any, odds: S => .4 + .2 * S, f: (c, S, hit = 1) => ({ pace: hit ? 36 : -8, pull: 1.2 }) },
    roar: { n: '不退の咆哮', y: 'ノーリターン', t: '相手が速くなる時に、離されない', w: '相手がゆるむ時は、効かない', on: c => c.sign > 0, f: (c, S) => ({ pace: c.sign > 0 ? 25 * S : c.sign ? 0 : 9 * S }) },
    bolt: { n: '雷光終幕', y: 'ラストボルト', end: 'ace', t: 'エースのとき、ゴール前で大きく縮める', w: 'エースのほかでは、使えない', on: c => c.end === 'ace', last: S => 13 * S },
    chase: { n: '追撃の翼', y: 'チェイスウィング', t: '相手がゆるんだ時に、大きく縮む', w: '相手が速い時は、脚を損する', on: c => c.sign < 0, f: (c, S) => ({ pace: c.sign < 0 ? 34 * S : c.sign ? 0 : 11 * S, pull: c.sign > 0 ? 1.5 : 1 }) },
    phoenix: { n: '不死鳥の一踏', y: 'フェニックスペダル', t: '脚が尽きても、もう1度だけ引ける', w: '脚が残っている間は、使えない', on: c => c.empty, f: (c, S) => ({ pace: 14 * S, pull: 1, tail: .5 }) },
    late: { n: '遅咲きの業火', y: 'レイトブレイズ', t: '4区間目から、大きく縮める', w: '前半は、少しだけ', on: c => c.i > 2, f: (c, S) => ({ pace: (c.i > 2 ? 24 : 6) * S }) },
    engine: { n: '無限機関', y: 'インフィニティエンジン', t: 'これまで引いて減った脚が、半分戻る', w: '縮む秒は、小さい', on: c => c.used > 20, f: (c, S) => ({ pace: 9 * S, back: Math.round(c.used * .5 * S) }) },
    abyss: { n: '奈落の逆襲', y: 'アビスリベンジ', rare: 1, t: '順位が低いほど、大きく縮める', w: '3位より上では、効かない', on: c => c.rank > 4, f: (c, S) => ({ pace: Math.min(40, Math.max(0, c.rank - 3) * 9) * S }) },
    cannon: { n: '魂の発射台', y: 'ソウルカタパルト', rare: 1, end: 'mate', t: '残りの脚を全部使い、エースをゴール前で大きく縮める', w: '途中で引くほど、効き目が小さくなる', on: c => c.end === 'mate', last: (S, legs) => legs * .2 * S },
    cry: { n: '魂の号令', y: 'バトルクライ', t: '走っている全員の脚が、少し戻る', w: '差は、縮まらない', on: any, f: (c, S) => ({ tail: 0, pull: .7, heal: Math.round(9 * S) }) },
    drop: { n: '命の一滴', y: 'ライフドロップ', to: 'men', t: '選んだ1人の脚が、大きく戻る', w: '差は縮まらず、自分の脚は減る', on: any, f: (c, S) => ({ pull: 1.1, tail: .5, gift: Math.round(32 * S) }) },
    sight: { n: '未来視の瞳', y: 'フューチャーサイト', t: '次の2区間の、相手の様子が先に分かる', w: '縮む秒は、小さい', on: c => c.i < 5, f: (c, S) => ({ pace: 13 * S, tail: .5, fore: 1 }) },
    baton: { n: '戦場の指揮者', y: 'マエストロ', t: 'この区間と次の区間、指示が必ず届く', w: '縮む秒は、小さい', on: any, f: (c, S) => ({ pace: 14 * S, pull: .8, sure: 1 }) },
    shield: { n: '身代わりの盾', y: 'ラストシールド', rare: 1, to: 'gone', t: '離れた1人を、列に戻す', w: '自分が代わりに、列を離れる', on: c => c.gone > 0, f: (c, S) => ({ pace: 10 * S, back1: Math.round(48 * S) }) },
  };
  /* コツ。いつも自動で少し効く。ab・rain・how・final=効く所 cut=脚の減り add=秒の足し do=大会での覚え方 up=特訓で伸びる力 menu=特訓が合う役割 */
  const KNACK = {
    foot: { n: '登りの足運び', t: '登りで引いても、脚が減りにくい', do: '登りで2回引いて、列に残る', ab: 'climb', cut: .8, up: ['power', 'stam'], aim: ['climb'] },
    wind: { n: '風の受け方', t: '平地で引いても、脚が減りにくい', do: '平地で2回引く', ab: 'flat', cut: .8, up: ['speed', 'stam'], aim: ['flat', 'brk'] },
    wet: { n: '濡れた道の勘', t: '下りと雨の区間で、速い', do: '雨の大会を、離れずに走りきる', ab: 'tech', rain: 1, add: 5, up: ['tech', 'mind'], aim: ['tech'] },
    dash: { n: '仕掛けどころ', t: '「攻める」が、少し強い', do: '「攻める」で、差を縮める', how: 'go', add: 5, up: ['speed', 'judge'], aim: ['sprint', 'brk'] },
    hold: { n: 'がまん強さ', t: '「守る」で、遅れにくい', do: '「守る」で引き、4位以内に入る', how: 'save', add: 5, up: ['mind', 'stam'], aim: ['flat', 'tech'] },
    part: { n: '置き土産', t: '最後のひと引きが、強い', do: '最後のひと引きをする', last: 7, up: ['power', 'mind'], aim: ['climb', 'flat'] },
    sync: { n: '息の合わせ方', t: '隣の人と仲がいいとき、速い', do: '合わせ技で、エースを送り出す', bond: 1, add: 4, up: ['judge', 'tech'], aim: ['tech', 'brk'] },
    nerve: { n: '負けない気持ち', t: '最後の5kmで、伸びる', do: 'いちばん強い学校に勝つ', final: 1, add: 5, up: ['mind', 'power'], aim: ['climb', 'sprint'] },
  };
  /* 悪いくせ。good=3回結果を出したあとに変わる持ち味 say=付いたときの場面（{P}=本人） */
  const HABIT = {
    over: { n: '飛ばしすぎ', t: '引くと、脚が余分に減る', cost: 1.2, good: { n: 'だれも追えない飛び出し', t: '「攻める」が、とても強い', how: 'go', add: 9 }, say: '{P}は、まだ肩で息をしている。「…止まれなかったんです。前に出ると、いつも」' },
    rain: { n: 'すべる道がこわい', t: '下りと雨の区間で、遅れる', ab: 'tech', rain: 1, add: -7, good: { n: '雨上がりの目', t: '下りと雨の区間で、とても速い', ab: 'tech', rain: 1, add: 8 }, say: '{P}の指が、ブレーキの形のまま固まっていた。「…あの角、まだ目の前にあるんです」' },
    end: { n: 'あと少しが遠い', t: '最後の5kmで、力が落ちる', final: 1, add: -7, good: { n: '最後の1歩', t: '最後の5kmで、とても伸びる', final: 1, add: 8 }, say: '{P}は、ゴールの線をずっと見ていた。「…あと少しって、こんなに遠いんですね」' },
    hide: { n: '無理をかくす', t: '本当の疲れより、元気に見える', good: { n: '底なしの根性', t: '練習で、疲れにくい', tire: .8 }, say: '森下が、記録帳の数字を2度見た。「{P}さん、平気って言うんです。…本当でしょうか」' },
    alone: { n: 'ひとりよがり', t: '「守る」を聞きにくい', hear: -.25, good: { n: '背中で語る', t: 'どの指示も、聞きやすい', hear: .12 }, say: '{P}は、だれとも目を合わせなかった。「…おれのやり方で、走っただけです」' },
  };
  /* 特訓に失敗したとき・走り方が目覚めたときの、本人のひと言 */
  const SAY = {
    ace: ['「…簡単には、くれませんね。もう1本」', '「3年間で、初めてです。…こんな脚、あったのか」'], iguchi: ['「うーん、惜しかったなあ」', '「あれ。…おれ、いま、すごくないですか？」'], hayase: ['「くそっ！　次！　次は絶対いける！」', '「これだ…！　これが、おれの走りだ！」'], togawa: ['「…まだ、足りない」', '「…見えた。全部」'],
    kusunoki: ['「すみません。もう少しなんです」', '「監督！　おれ、みんなを連れて行けます！」'], asahina: ['「失敗も、データです。…くやしいですけど」', '「計算を、超えました。…こんなの、初めてです」'], kijima: ['「もう1回！　もう1回だけ、お願いします！」', '「監督！　おれにも、ありました！　おれの走り方！」'], ashida: ['「いまのは、ナシで！　ノーカンっす！」', '「きたきたきたーっ！　これ、おれの時代っす！」'] };
  return { STYLE, KNACK, HABIT, SAY };
});
