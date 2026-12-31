// 必殺16・特性46の中身。決まりは race.js（必殺の効き目）と core.js（覚える・目覚める）
// SPELL：t=効き目 w=代償 do=この必殺が身に付く練習 cmd=その区間の指示になるもの（無ければ、指示とは別に使える） say=本人のひと言
(function (root, make) { if (typeof module === 'object') module.exports = make(); else root.Skills = make(); })(this, function () {
  'use strict';
  const SPELL = {
    summit: { n: '孤高の絶頂', y: 'ロンリーサミット', t: '登りで、ほかの学校をまとめて引き離す', w: '仲間も置いて、1人になる', do: ['climb'], cmd: 'send', say: '「ここから先は、僕の道だ」' },
    cry: { n: '魂の号令', y: 'バトルクライ', t: '遅れた仲間の人数だけ、全員が速くなる', w: 'そろっている時は使えない', do: ['stam', 'read'], say: '「顔を上げろ。あいつの分まで、走るぞ」' },
    wall: { n: '絶対防風', y: 'ゼロウィンド', t: 'この区間、仲間の脚が減らない', w: '風は、1人で全部受ける', do: ['flat'], say: '「いいよ。風は、ぜんぶおれのところに来れば」' },
    calm: { n: '静寂領域', y: 'サイレントゾーン', t: '前を引く学校の脚を、倍減らす', w: 'この区間、うちは何もできない', do: ['tech', 'read'], cmd: 'wait', say: '「急がなくていいよ。向こうが、勝手に疲れるから」' },
    bolt: { n: '雷光終幕', y: 'ラストボルト', t: '残り200mで、前の2人まで抜く', w: '1度も前で働いていない時だけ', do: ['sprint'], say: '「ずっと、この200メートルを待ってた」' },
    gale: { n: '疾風貫通', y: 'ゲイルスラスト', t: 'どこからでも、一瞬で前へ出る', w: '次の区間は、力が半分になる', do: ['flat'], cmd: 'send', say: '「どけ！　まとめて抜く！」' },
    line: { n: '一閃の軌跡', y: 'ライトニングライン', t: '下りで、前の集団に追いつく', w: '仲間は、ついてこられない', do: ['tech'], cmd: 'send', say: '「……見えた。1本だけ、線がある」' },
    chase: { n: '追撃の翼', y: 'チェイスウィング', t: '逃げた学校を、必ずつかまえる', w: '脚が10しか残らない', do: ['stam', 'climb'], cmd: 'chase', say: '「……逃がさない」' },
    shield: { n: '身代わりの盾', y: 'ラストシールド', t: '遅れた仲間を1人、集団に戻す', w: '自分が、代わりに遅れる', do: ['flat'], say: '「おれが下がります。先に行ってください」' },
    engine: { n: '無限機関', y: 'インフィニティエンジン', t: '2区間続けて引き、弱い学校を落とす', w: 'その間、指示を変えられない', do: ['stam'], cmd: 'pull', say: '「止まりませんよ。後ろ、離れないで！」' },
    sight: { n: '未来視の瞳', y: 'フューチャーサイト', t: '次の区間まで、6校の動きが早く分かる', w: 'そのあと、この大会では読めない', do: ['read'], say: '「次も、その次も。全部見えています」' },
    baton: { n: '戦場の指揮者', y: 'マエストロ', t: '仕掛けてくる1校を止め、脚もむだに使わせる', w: 'そのあと、うちの逃げが狙われる', do: ['climb', 'tech'], say: '「そこは、通しません。計算済みです」' },
    phoenix: { n: '不死鳥の一踏', y: 'フェニックスペダル', t: 'どんなに離れても、集団に戻る', w: '遅れている時しか使えない', do: ['stam'], say: '「まだ…まだ終わってないです！」' },
    late: { n: '遅咲きの業火', y: 'レイトブレイズ', t: '脚が尽きても、もう1区間、前を引く', w: 'その大会は、そこで終わり', do: ['climb', 'flat'], cmd: 'pull', say: '「最後に1回だけ、前を引かせてください！」' },
    cruise: { n: '永久巡航', y: 'エターナルクルーズ', t: '前へ出て、2区間は絶対につかまらない', w: '3区間目に、必ずつかまる', do: ['flat', 'stam'], cmd: 'send', say: '「2区間だけ、だれにも渡さないっす！」' },
    mirage: { n: '蜃気楼', y: 'ミラージュ', t: '逃げたふりで、2校の脚を使わせる', w: '見破られると、自分だけ疲れる', do: ['read', 'tech'], say: '「はい、つられた！　おれ、ここでーす！」' },
  };
  /* 1人に2つの候補。どちらになるかは、それまでの練習で決まる。元の8人は名前で、2年目からの人は走りの型で引く */
  const MAY = { ace: ['summit', 'cry'], iguchi: ['wall', 'calm'], hayase: ['bolt', 'gale'], togawa: ['line', 'chase'], kusunoki: ['shield', 'engine'], asahina: ['sight', 'baton'], kijima: ['phoenix', 'late'], ashida: ['cruise', 'mirage'], climb: ['summit', 'phoenix'], sprint: ['bolt', 'gale'], flat: ['wall', 'engine'], brk: ['cruise', 'mirage'], tech: ['line', 'sight'] };
  /* 目覚め方。push=追い込まれて（大会） flash=突然（大会） calm=ふだんの練習で */
  const WAKE = { ace: 'push', kijima: 'push', kusunoki: 'push', togawa: 'push', hayase: 'flash', ashida: 'flash', asahina: 'calm', iguchi: 'calm', climb: 'push', flat: 'push', sprint: 'flash', brk: 'flash', tech: 'calm' };
  /* 1人で集団に戻った時のひと言（2年目からの人は BACK.any） */
  const BACK = { ace: '「…待たせたな」', iguchi: '「ただいま。まだ、席あいてる？」', hayase: '「だれが終わったって？」', togawa: '「……戻りました」', kusunoki: '「まだ、仕事が残ってますから」', asahina: '「計算どおりです。…ぎりぎりでしたけど」', kijima: '「監督！　もう1回、引けます！」', ashida: '「置いてくなんて、ひどいっすよ！」', any: '「まだ、走れます！」' };
  /* 特性46。いつも自動で効く。数の上限は無い。t=効き目 do=大会でのコツのつかみ方
     効く所：ab=場面 how=指示（lead は引く・追う・組む・逃がす） final=最後の5km rain=雨 dry=雨と霧でない日 wind・rough=区間の種類 early=はじめの2区間 summer=夏の大きな大会 bond=隣と仲がいい rec=遅れて追う時
     効き目：add=力の足し cut=脚の減り part=渡せる脚 hear=指示の聞きやすさ tire=練習の疲れ safe=けがのしにくさ teach=後輩の伸び hide=疲れを隠す
     up=特訓で伸びる力 aim=特訓が合う役割 */
  const BLUE = {
    climb: { n: '坂に強い', t: '登りの区間で、速い', do: '登りで前を引いて、遅れない', ab: 'climb', add: 4, up: ['climb', 'stam'], aim: ['climb'] },
    wind: { n: '風よけ上手', t: '平地で引いても、脚が減りにくい', do: '平地で前を引く', ab: 'flat', how: 'lead', cut: .8, up: ['flat', 'stam'], aim: ['flat'] },
    eco: { n: '省エネ走行', t: '集団の中で、脚が減りにくい', do: '前へ出ずに、最後まで遅れない', how: 'wait', cut: .85, up: ['tech', 'stam'], aim: ['sprint', 'climb'] },
    rest: { n: '休み上手', t: '練習で、疲れにくい', do: '疲れを抜いてスタートし、遅れない', tire: .9, up: ['rec', 'stam'], aim: ['flat', 'brk'] },
    sync: { n: '息を合わせる', t: '隣の人と仲がいいとき、速い', do: '仲がいい人と隣どうしで、遅れずに走りきる', bond: 1, add: 4, up: ['read', 'tech'], aim: ['flat', 'tech'] },
    dash: { n: '飛び出し上手', t: '前へ飛び出す時、強い', do: '前へ飛び出して、2区間つかまらない', how: 'send', add: 5, up: ['flat', 'sprint'], aim: ['brk'] },
    back: { n: '追い上げ', t: '遅れても、集団に戻りやすい', do: '遅れたあと、集団に戻る', rec: 1, add: 14, up: ['rec', 'flat'], aim: ['brk', 'flat'] },
    last: { n: '最後に強い', t: '最後の5kmで、伸びる', do: '最後の勝負をして、目標の順位に入る', final: 1, add: 5, up: ['stam', 'sprint'], aim: ['climb', 'sprint'] },
    rain: { n: '雨に強い', t: '雨の大会で、速い', do: '雨の大会を、遅れずに走りきる', rain: 1, add: 5, up: ['tech', 'rec'], aim: ['tech', 'brk'] },
    down: { n: '下り上手', t: '下りの区間で、速い', do: '下りで前へ出る', ab: 'tech', add: 5, up: ['tech', 'read'], aim: ['tech'] },
    nose: { n: '鼻がきく', t: '相手の狙いを、読みやすい', do: '走る中で、いちばん読みが高い', ab: 'read', add: 8, up: ['read', 'tech'], aim: ['tech', 'climb'] },
    stage: { n: '大舞台に強い', t: '夏の県予選と全国で、速い', do: '夏の県予選か全国で、目標の順位に入る', summer: 1, add: 3, up: ['climb', 'rec'], aim: ['climb', 'sprint', 'brk'] },
    flat: { n: '平地に強い', t: '平地の区間で、速い', do: '平地で前へ出る', ab: 'flat', add: 4, up: ['flat', 'sprint'], aim: ['flat', 'brk'] },
    head: { n: '向かい風に強い', t: '風の強い区間で、速い', do: '風の強い区間で前へ出る', wind: 1, add: 6, up: ['flat', 'stam'], aim: ['flat', 'brk'] },
    stone: { n: '石だたみに強い', t: '荒れた道の区間で、速い', do: '荒れた道の区間で、遅れない', rough: 1, add: 5, up: ['tech', 'climb'], aim: ['tech', 'flat'] },
    hot: { n: '暑さに強い', t: '晴れた夏の大会で、脚が減りにくい', do: '晴れた夏の大会を、遅れずに走りきる', summer: 1, dry: 1, cut: .87, up: ['stam', 'rec'], aim: ['climb', 'brk'] },
    quick: { n: '反応が早い', t: 'スプリントの区間と最後の直線で、速い', do: 'スプリントの区間で前へ出る', ab: 'sprint', add: 4, up: ['sprint', 'read'], aim: ['sprint'] },
    hunt: { n: '追い役', t: '前を追う時、強い', do: '前の学校を追う', how: 'chase', add: 6, up: ['flat', 'rec'], aim: ['flat', 'sprint'] },
    deal: { n: '交渉上手', t: 'ほかの学校といっしょに逃げる時、脚が減りにくい', do: 'ほかの学校といっしょに逃げる', how: 'ally', cut: .75, up: ['read', 'flat'], aim: ['tech', 'brk'] },
    start: { n: '出だしが良い', t: 'はじめの2区間で、速い', do: 'はじめの2区間で前へ出る', early: 1, add: 4, up: ['sprint', 'climb'], aim: ['brk', 'sprint'] },
    voice: { n: '声が通る', t: '監督の指示を、よく聞く', do: '指示どおりに、2回前へ出る', hear: .14, up: ['read', 'stam'], aim: ['climb', 'tech'] },
    water: { n: '水運び', t: '最後の5kmで、渡せる脚が増える', do: '最後の5kmで、残りの脚を渡す', part: 1, up: ['stam', 'climb'], aim: ['flat', 'climb'] },
    senpai: { n: '後輩思い', t: '同じ個人練習をする後輩が、1割よく伸びる', do: '2年生か3年生が、最後の脚を渡す', teach: 1.1, up: ['read', 'rec'], aim: ['flat', 'tech'] },
    tough: { n: 'けがに強い', t: '練習で、体を痛めにくい', do: '疲れが残っていても、遅れずに走りきる', safe: .4, up: ['stam', 'rec'], aim: ['climb', 'sprint'] },
  };
  /* 金。1人に1つだけ。of=もとの青（金になると、青は無くなる） way：stack=コツをさらに3つ trial=コツ3つのあと、大会で条件を満たす flash=もとの青のコツの条件を満たすたびに、見込みが上がる */
  const GOLD = {
    nowind: { n: '風の無い場所', of: 'wind', way: 'stack', t: '平地で引いても、脚がほとんど減らない', ab: 'flat', how: 'lead', cut: .5 },
    shadow: { n: '影の走り', of: 'eco', way: 'stack', t: '集団の中で、脚がほとんど減らない', how: 'wait', cut: .62 },
    deep: { n: '底なしの脚', of: 'rest', way: 'stack', t: '練習で、とても疲れにくい', tire: .75 },
    tandem: { n: '2人で1台', of: 'sync', way: 'stack', t: '隣の人と仲がいいとき、とても速い', bond: 1, add: 8 },
    peak: { n: '山の主', of: 'climb', way: 'trial', t: '登りの区間で、とても速い', do: '登りで前を引いて、3位以内に入る', ab: 'climb', add: 9 },
    ghost: { n: 'つかまらない背中', of: 'dash', way: 'trial', t: '前へ飛び出す時、とても強い', do: '前へ飛び出して、3区間つかまらない', how: 'send', add: 11 },
    home: { n: '必ず帰る', of: 'back', way: 'trial', t: '遅れても、すぐ集団に戻る', do: '集団に戻ったあと、最後の脚を渡す', rec: 1, add: 38 },
    clutch: { n: '勝負師', of: 'last', way: 'trial', t: '最後の5kmで、とても伸びる', do: '最後の勝負をして、いちばん強い学校に勝つ', final: 1, add: 10 },
    storm: { n: '嵐を呼ぶ脚', of: 'rain', way: 'flash', t: '雨の大会で、とても速い', rain: 1, add: 10 },
    path: { n: '道が見える', of: 'down', way: 'flash', t: '下りの区間で、とても速い', ab: 'tech', add: 11 },
    all: { n: '全部見えている', of: 'nose', way: 'flash', t: '相手の狙いが、はっきり分かる', ab: 'read', add: 20 },
    hero: { n: '夏の主役', of: 'stage', way: 'flash', t: '夏の県予選と全国で、とても速い', summer: 1, add: 7 },
  };
  /* 赤。of=ペアの青（乗りこえると変わる） say=付いた時の場面（{P}=本人） */
  const RED = {
    xclimb: { n: '坂ぎらい', of: 'climb', t: '登りの区間で、遅れやすい', ab: 'climb', add: -5, say: '{P}は、坂の途中の1点をずっと見ていた。「…あそこから、脚が、自分のじゃなくなったんです」' },
    xrain: { n: 'すべる道が苦手', of: 'rain', t: '雨の大会で、遅れやすい', rain: 1, add: -6, say: '{P}の指が、ブレーキの形のまま固まっていた。「…あの角、まだ目の前にあるんです」' },
    xsend: { n: '逃げると焦る', of: 'dash', t: '前へ飛び出すと、脚が余分に減る', how: 'send', cut: 1.3, say: '{P}は、まだ後ろを気にしている。「…足音が、ずっと聞こえてました。だれも、いないのに」' },
    xpos: { n: '位置取りが苦手', of: 'eco', t: '集団の中で、脚が余分に減る', how: 'wait', cut: 1.15, say: '{P}が、地面に集団の形をかいて、首をひねっている。「…おれ、いつも風の当たる所にいるんです」' },
    xlate: { n: '離れるとあきらめる', of: 'back', t: '遅れると、集団に戻りにくい', rec: 1, add: -20, say: '{P}は、だれもいない道をふり返った。「…背中が見えなくなったら、もう、こげなくて」' },
    xend: { n: 'あと少しが遠い', of: 'last', t: '最後の5kmで、力が落ちる', final: 1, add: -6, say: '{P}は、ゴールの線をずっと見ていた。「…あと少しって、こんなに遠いんですね」' },
    xover: { n: '飛ばしすぎ', of: 'wind', t: '前を引くと、脚が余分に減る', how: 'lead', cut: 1.2, say: '{P}は、まだ肩で息をしている。「…止まれなかったんです。前に出ると、いつも」' },
    xrest: { n: '休むのが下手', of: 'rest', t: '疲れがたまりやすく、本当の疲れより元気に見える', tire: 1.1, hide: 1, say: '森下が、記録帳の数字を2度見た。「{P}さん、平気って言うんです。…本当でしょうか」' },
    xstage: { n: '固くなる', of: 'stage', t: '夏の県予選と全国で、力が落ちる', summer: 1, add: -4, say: '{P}の手が、まだふるえている。「…人が、多かったんです。それだけで、息のしかたを忘れました」' },
    xear: { n: '聞く耳がない', of: 'voice', t: '監督の指示を、聞きにくい', hear: -.18, say: '{P}は、だれとも目を合わせなかった。「…おれのやり方で、走っただけです」' },
  };
  const TRAIT = { ...BLUE, ...GOLD, ...RED };
  /* 壁（力の上限）を、1段こえる条件。1人1回 */
  const WALL = { climb: '大きな大会の登りで、前へ出る', flat: '大きな大会の平地で、前へ出る', sprint: '大きな大会で、最後の勝負をする', stam: '大きな大会で、2回前へ出る', rec: '遅れたあと、集団に戻る', tech: '大きな大会の下りで、前へ出る', read: '大きな大会を、遅れずに走りきる' };
  /* 特訓に失敗したとき・必殺が目覚めたときの、本人のひと言 */
  const SAY = {
    ace: ['「…簡単には、くれませんね。もう1本」', '「3年間で、初めてです。…こんな脚、あったのか」'], iguchi: ['「うーん、惜しかったなあ」', '「あれ。…おれ、いま、すごくないですか？」'], hayase: ['「くそっ！　次！　次は絶対いける！」', '「これだ…！　これが、おれの走りだ！」'], togawa: ['「…まだ、足りない」', '「…見えた。全部」'],
    kusunoki: ['「すみません。もう少しなんです」', '「監督！　おれ、みんなを連れて行けます！」'], asahina: ['「失敗も、データです。…くやしいですけど」', '「計算を、超えました。…こんなの、初めてです」'], kijima: ['「もう1回！　もう1回だけ、お願いします！」', '「監督！　おれにも、ありました！　おれの走り方！」'], ashida: ['「いまのは、ナシで！　ノーカンっす！」', '「きたきたきたーっ！　これ、おれの時代っす！」'] };
  return { SPELL, MAY, WAKE, BACK, BLUE, GOLD, RED, TRAIT, WALL, SAY };
});
