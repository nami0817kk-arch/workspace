/// 画面に出る文は、全部このファイルに置く。英語版はこのファイルだけを訳して作る。
/// ほかのファイルに日本語の文を書くと test/text_test.dart が落ちる。
library;

const appTitle = 'ゴルフ人生';
const appSubtitle = '親から子へ、一打の物語';
const prototypeNote = '高校1年の1年間を過ごす試作';
const startLife = 'はじめる';
const chooseHero = 'あなたは、どんな子？';
const chooseHeroNote = '球筋と性格は、始めるたびに変わります';
const beginYear = 'この子で始める';
const skipAhead = '勝負どころまで進める';
const continueLabel = '続ける';
const nextShot = '次の一打へ';
const decisionsHeading = '勝負どころ';
const leaderboardHeading = '順位表';
const strengths = '得意';
const shapeHeading = '球筋';
const natureHeading = '性格';
const traitsHeading = '特性';
const abilitiesHeading = '力';
const noTraits = 'まだありません。大会での経験、練習、人との付き合いで身につきます。';
const you = 'あなた';
const success = '狙いどおり';
const failure = '失敗';
const separator = '・';
const closeLabel = '閉じる';
const myself = '自分を見る';

const rivalName = '氷室 蓮';
const coachName = '柴田コーチ';
const fatherName = '父';

const abilityLabels = [
  'ドライバーの飛距離', 'ドライバーの正確さ', 'フェアウェイウッド',
  '長いアイアン', '中くらいのアイアン', '短いアイアン',
  'ウェッジ', 'バンカー', '深い草から',
  '長いパット', '短いパット', '心の強さ',
];

const oddsLabels = ['有利', '五分', 'きびしい'];

/// 名前、ひとこと。
const heroTexts = [
  ('遠くへ飛ばす子', '1打目の飛距離なら誰にも負けない'),
  ('まっすぐ打つ子', '狙った所へ運ぶのがうまい'),
  ('寄せのうまい子', '飛ばないが、旗のまわりで粘る'),
];

const shapeTexts = [
  ('右へ曲がる球', '左に危ない所があれば強い。右は怖い'),
  ('左へ曲がる球', '右に危ない所があれば強い。左は怖い'),
  ('低くまっすぐな球', '低い球が得意。高く上げるのは苦手'),
];

const natureTexts = [
  ('負けずぎらい', '追いかけるほど強い。リードすると固くなる'),
  ('おだやか', 'どんな場面でも重圧を受けにくい'),
  ('考えこむ', '風を読むのがうまい。大事な場面で迷う'),
  ('明るい', '失敗した次の一打に強い'),
];

const traitTexts = [
  ('風に強い', '風の強い日の、風を受ける一打が成功しやすい'),
  ('追い上げ', '最終日に追いかけるとき、攻めの一打が成功しやすい'),
  ('守り切る', '最終日に首位なら、どの一打も成功しやすい'),
  ('立て直し', '林や深い草、埋まった砂からの一打が成功しやすい'),
  ('振り切る', 'ドライバーで飛ばす一打が成功しやすい'),
  ('低く抜く球', '低い球の一打が成功しやすい'),
  ('高く止める球', '高い球の一打が成功しやすい'),
  ('転がす寄せ', '転がす一打が成功しやすい'),
  ('線が見える', '短いパットが成功しやすい'),
  ('いつもの朝', '大会の日の調子が悪くならない'),
  ('父の読み', '長いパットが成功しやすい'),
  ('負けるもんか', '氷室より下の順位のとき、攻めの一打が成功しやすい'),
  ('肩の力を抜く', '最終日の、攻めの一打が成功しやすい'),
];

const planHeading = '今日の作戦';
const planTexts = [
  ('攻める', '伸ばしやすいが、落としやすい'),
  ('いつもどおり', '自分のゴルフをする'),
  ('守る', '落としにくいが、伸びにくい'),
];

const eventTexts = [
  ('春の記録会', '林に囲まれた、狭いコース。'),
  ('県ジュニア夏季大会', '林に囲まれた、狭いコース。曲げると苦しい。'),
  ('秋の新人戦', '坂の多い山のコース。グリーンが大きい。'),
  ('全国大会の予選', '海沿いのコース。風が強く、草が深い。'),
  ('全国ジュニア春季大会', '崖の上の、海沿いのコース。全国から強い子が集まる。'),
  ('県ジュニア春季大会', '夏と同じ、林のコース。'),
];

const fieldNames = [
  '沢渡', '羽柴', '柏木', '真壁', '水無瀬', '鳴海', '早瀬', '久世', '名取', '相馬', '榊', '深町',
  '高遠', '蓮見', '冬木', '八代', '綾部', '宇津木', '鹿島', '葉山', '日向', '不破', '御子柴', '小鳥遊', '三雲', '瀬名', '千早', '長峰',
];

/// 場面の説明と、選択肢の名前（順番は game/scenes.dart の表と同じ）。
const sceneTexts = <String, (String, List<String>)>{
  'lakeCarry': ('残り190ヤード。グリーンの手前に池がある。', ['池を越えて旗を狙う', 'グリーンの右へ逃がす', '手前の広い所へ刻む']),
  'dogleg': ('左へ曲がるホールの1打目。角に高い木がある。', ['木の上を越えて近道する', '角ぎりぎりへ運ぶ', '広い所へ軽く打つ']),
  'narrowTee': ('両側が林の狭いホール。1打目を打つ。', ['思いきり飛ばす', '真ん中へ置きにいく', 'ウッドで確実に']),
  'pondPar3': ('池に浮かぶようなグリーン。1打で乗せたい。', ['池ぎわの旗を狙う', 'グリーンの真ん中へ', '奥の広い側へ']),
  'reachPar5': ('長いホールの2打目。届けばイーグルもある。', ['ウッドで一気に乗せる', 'グリーンの横まで運ぶ', '得意な距離を残して刻む']),
  'deepRough': ('球が深い草に沈んでいる。グリーンまで150ヤード。', ['力ずくで旗を狙う', 'グリーンの手前まで転がす', '短く出して立て直す']),
  'buriedBunker': ('グリーン脇の砂に、球が半分埋まっている。', ['旗のそばに落とす', '広い側へ大きく出す', '後ろへ出して寄せ直す']),
  'lobOverBunker': ('旗は砂のすぐ向こう。止める場所がほとんどない。', ['高く上げて止める', '横から転がして回す', '長いパットで寄せる所へ']),
  'shortPutt': ('下りの2メートル。入ればバーディー。', ['曲がる前に強く入れる', '曲がりを読んで、そっと打つ']),
  'longPutt': ('15メートルの長いパット。大きな坂を越える。', ['入れにいく', '近くに寄せる']),
  'slopePutt': ('5メートルのバーディーパット。外すと坂で大きく離れる。', ['強気に入れにいく', '坂を計算して近くに寄せる']),
  'treeTrouble': ('林の中。木と木のあいだに、細いすき間が見える。', ['すき間を低く抜いて乗せる', '木の上を高く越える', '横のフェアウェイへ出す']),
  'headwind': ('風に向かって打つ2打目。球が押し戻される。', ['長めを持ち、低く旗へ', '力いっぱい高く打つ', '手前から転がす']),
  'divot': ('フェアウェイの真ん中。でも球は、削れた跡の中にある。', ['旗をまっすぐ狙う', '低く打って真ん中へ', '手前の花道へ運ぶ']),
  'shortPar4': ('短いホール。1打でグリーンに届くかもしれない。', ['直接グリーンを狙う', '砂の手前まで飛ばす', 'アイアンで得意な距離を残す']),
  'pondTee': ('左に池が続くホールの1打目。右の奥には砂がある。', ['池のふちを越えて飛ばす', '池と砂のあいだへ運ぶ', '広い右側へ軽く打つ']),
  'windTee': ('さえぎる木のない1打目。横から風が吹き抜ける。', ['風に乗せて飛ばす', 'アイアンで低く運ぶ', 'ウッドで手前に置く']),
  'wedgeChance': ('残り90ヤード。旗がよく見える。', ['高く上げて旗のそばへ', '手前から転がして寄せる', 'グリーンの広い所へ']),
  'flagChance': ('残り140ヤード。平らな所から打てる。', ['旗をまっすぐ狙う', '低く打って傾きに乗せる', 'グリーンの手前側へ']),
};

/// -3 から +3。
String resultName(int delta) => switch (delta) {
      <= -2 => 'イーグル',
      -1 => 'バーディー',
      0 => 'パー',
      1 => 'ボギー',
      2 => 'ダブルボギー',
      _ => 'トリプルボギー',
    };

String stakes(int good, int bad) => '成功 ${resultName(good)}／失敗 ${resultName(bad)}';
String firstStakes(int good, int bad) => '成功 ${lieName(true, good, bad)}／失敗 ${lieName(false, good, bad)}';

/// 続きの1打目の結果。
String lieName(bool ok, int good, int bad) => ok
    ? (good < 0 ? (bad == 2 ? '絶好の位置' : '良い位置') : 'ふつうの位置')
    : (bad == 2 ? '林や草の奥' : '林や深い草');
const markBendGood = '球筋が味方';
const markBendBad = '曲がる先が危ない';
const markLowGood = '低い球が得意';
const markLowBad = '高い球は苦手';

const focusHeading = '集中力';
const focusUse = '使う';
const focusHint = 'ここぞの一打に使うと、成功しやすくなる';
const focusOut = '使い切った';
const focusBack = '集中力が1つ戻った';

String windLabel(int wind) => '風 ${const ['なし', '弱い', '強い', 'とても強い'][wind]}';
String formLabel(double form) => '調子 ${form > 2 ? '良い' : form < -2 ? '悪い' : 'ふつう'}';
String dayLabel(int day, int hole) => hole == 0 ? '$day日目の朝' : '$day日目 $hole番';
const playoffLabel = 'プレーオフ';
String rankLabel(int rank, bool tied) => rank == 1 ? (tied ? '首位タイ' : '首位') : '$rank位${tied ? 'タイ' : ''}';
String scoreLabel(int score) => score == 0 ? 'E' : score > 0 ? '+$score' : '$score';
String gapLabel(int gap) => gap == 0 ? '首位に並んでいる' : gap < 0 ? '${-gap}打リード' : '首位まで$gap打';

const titleDay1 = '初日の流れを作りたい';
const titleSecond = '続きの一打';
String titleFinal(int gap) => gap < 0 ? '最終日。${-gap}打リードしている' : gap == 0 ? '最終日。首位に並んでいる' : '最終日。首位まで$gap打';
String titleLastHole(int winDelta) => winDelta <= -3 ? '最終ホール。イーグルでプレーオフ' : '最終ホール。${resultName(winDelta)}${winDelta <= -2 ? '' : '以上'}で優勝';
const titlePlayoff = 'プレーオフ。この1ホールで決まる';

String rivalHole(int score) => switch (score) {
      <= -1 => '先に打った氷室が、このホールを1つ縮めた。',
      0 => '先に打った氷室は、ここをパーで終えた。',
      _ => '先に打った氷室が、林へ曲げて1つ落とした。',
    };

const eventStart = '1日目の朝。スタートの名前が呼ばれる。';
String dayStart(int gap) => '最終日の朝。${gapLabel(gap)}。';
String dayEnd(int day, int round) => '$day日目を${scoreLabel(round)}で終えた。';
const playoffStart = '首位に並んで2日間が終わった。プレーオフへ。';

const callsGood = ['バーディー。いい流れが来た。', '長いパットが決まった。', 'ぴたりと寄せて、1打縮めた。'];
const callsGreat = ['続けて縮めた。拍手が追いかけてくる。', '止まらない。順位表の名前が上がっていく。'];
const callsEven = ['パーを重ねる。', 'がまんのゴルフが続く。', '危ない場面をしのいだ。', '取って、取られて、もとのまま。'];
const callsBad = ['1打目を曲げて、ボギー。', '短いパットがふちに嫌われた。', '砂につかまり、1打失った。'];
const callsAwful = ['立て続けに落とした。', '歯車がかみ合わない。'];

const wonHeadline = '優勝';
const wonLine = '最後のパットを沈め、空を見上げた。';
const playoffLostLine = 'プレーオフで敗れた。あと1打が遠かった。';
const topLine = '優勝には届かなかった。でも、名前を覚えてもらえた。';
const alsoRanLine = '2日間を回り切った。悔しさが、まだ手に残っている。';
String rivalFinished(int rank, bool above) => '氷室は$rank位。${above ? 'あなたが上に立った。' : 'まだ、あの背中は先にある。'}';

// ここから、月ごとの暮らし

String monthLabel(int m) => '$m月';
const gradeLabel = '高校1年';
const nextEventHeading = '次の大会';
String monthsLeft(int n) => n == 0 ? '今月' : 'あと$nか月';
const demandsLabel = '効く力';
const prepLabel = '備え';
const fatigueLabels = ['元気', 'ふつう', '疲れぎみ', '疲れている'];
String fatigueLabel(int f) => '体調 ${fatigueLabels[f <= 1 ? 0 : f <= 3 ? 1 : f == 4 ? 2 : 3]}';
const practiceHeading = '今月の練習';
const spendHeading = '今月の過ごし方';
const moreAbilities = 'ほかの力を鍛える';
const moreTraits = '新しい打ち方を覚える';
const prepTag = '備え';
const issueTag = '課題';
const traitTag = '打ち方';
String issueProgress(int n, int goal) => 'あと${goal - n}回で乗り越える';
String trainProgress(int n, int goal) => n == 0 ? '$goalか月かかる' : 'あと${goal - n}か月';
const goMonth = 'この月を過ごす';
const pickBoth = '練習と過ごし方を選ぶ';

const spendTexts = [
  ('休む', '疲れが取れる'),
  ('氷室と回る', '心が強くなる'),
  ('コーチ', '弱い所を見てもらう'),
  ('父と話す', '少し休まる'),
];

const openingTitle = '四月';
String openingText(String hero) => '高校のゴルフ部に入った。部員は9人、練習場は校舎の裏の古い打席だけ。\n\n隣で打っている同じ1年が、こちらを見ずに言った。\n「氷室。中学の県大会で優勝した。お前は？」\n\n父に初めてクラブを握らせてもらってから、6年になる。';

String practiceTitle(String a) => '$aを鍛えた';
String practiceText(int ability) => const [
      '日が落ちるまで、1番遠い網を狙って振り続けた。',
      '2本の旗を立て、そのあいだだけを通す。外れたら最初から。',
      '芝の上の球を、払うように打つ。今月だけで何百球になったか。',
      'いちばん難しいクラブを、いちばん多く打った。',
      '同じ距離を、同じ高さで。地味な反復が続いた。',
      '旗の根元に落とす練習。最後の10球は全部そろった。',
      '30ヤード、50ヤード、70ヤード。体に距離を覚えさせた。',
      '砂を打つ音が変わってきた。球がやわらかく上がる。',
      '草むらに球を投げ込んでは、力の入れ方を探した。',
      '遠くの坂を越えて、球が旗のそばで止まるようになった。',
      '1メートルを100球続けて入れるまで帰らない、と決めた。',
      '本番と同じ手順で、1球ずつ。失敗しても顔に出さない。',
    ][ability];
String grewText(String a, int by) => '$a ＋$by';
const prepText = '次の大会への備えが進んだ';
const tiredText = '疲れていて、あまり伸びなかった';
const restedText = '疲れが取れた';

String issueTitle(String a) => '課題：$a';
const issueSteps = [
  'なぜ失敗したのか、あの一打を何度も思い出して打ち直した。まだ分からない。',
  '構えを少し変えたら、球が落ち着いた。もう少しで、つかめそうだ。',
];
const overcameTitle = '課題を乗り越えた';
String overcameText(String a) => 'ある朝、急に手ごたえが変わった。$aが、もう怖くない。\n\nこの感覚を、どう自分のものにする？';
String overcameGrow(String a) => '体に刻む：$aが大きく伸びる';
String overcameTrait(String t, String note) => '技にする：特性「$t」\n$note';
String newIssueTitle(String a) => '見つかった課題：$a';
const newIssueText = '帰りの電車で、外した一打ばかり思い出す。\n\nここから逃げずに向き合えば、大きく変われる気がした。';
const newIssueWeak = '大きな失敗はなかった。でも、このコースで勝つには足りないものがある。';

String traitHalf(String t) => '「$t」の練習を始めた。10球に1球、狙った球が出る。来月も続ければ、ものになりそうだ。';
String traitLearned(String t) => '10球のうち8球が、思い描いたとおりに飛んだ。「$t」はもう、試合で使える。';
String traitGot(String t) => '特性「$t」';
String traitFull(String note) => '$note\n\n特性は6つまで。どれを手放す？';
String dropTrait(String t) => '「$t」を手放す';
const deedTitle = '戦いの中で';
const deedTexts = [
  '風の日に打った球を、体が覚えていた。もう風を怖いとは思わない。',
  '追いかける日のほうが、足が軽い。そのことに気づいた。',
  '首位を守るのは、苦しい。その苦しさに、慣れてきた。',
  '林の中でも、あわてなくなった。必ず出口はある。',
];

const restTexts = [
  'クラブに触らない日を作った。昼まで寝て、起きたら体が軽かった。',
  '友だちと映画を見に行った。ゴルフを知らない友だちは、いい。',
  '川べりを、あてもなく歩いた。頭の中が静かになった。',
];

/// 文と、2つの答え（近づく・突き放す）。
const rivalTexts = [
  ('帰り道、氷室と2人になった。\n「お前の球、変な曲がり方するな」\nけなされたのか、ほめられたのか分からない。', '「お前の球は、きれいだな」', '「試合で分からせてやる」'),
  ('日曜、2人で町のコースを回った。最後のホールで並んだ。\n「負けたほうが、ジュースな」', '笑って受ける', '「絶対に負けない」とにらむ'),
  ('氷室が、めずらしく自分の話をした。\n「うちの親は、2位だと口をきかない」', '黙って最後まで聞く', '「だから何だ。次は俺が勝つ」'),
  ('「来年も、ここで一緒にやるんだろ」\n氷室は前を向いたまま言った。', '「当たり前だ」', '「全国で会おう。敵として」'),
];
const rivalTeach = '日が暮れて、球が見えなくなるまで2人で打った。\n氷室が、初めて自分から教えてくれた。';
const rivalTeachAsk = 'その言葉を覚えておく';
const coachTexts = [
  '「あなた、打つ前に息を止めるわね」\n1球見ただけで、そう言われた。',
  '「直すのは1つだけ。2つ直そうとすると、全部なくなるの」',
  '「もう、私の言うことを半分は聞かなくていいわ。残りの半分を選ぶのが、あなたの仕事」',
  '柴田コーチは昔、プロだった。大会の朝の過ごし方を、紙に書いて渡してくれた。\n「毎回、同じことをしなさい」',
];
const fatherTexts = [
  '父は何も言わず、パターのマットを居間に敷いた。\n「見ててもいいか」',
  '「俺は、100を切ったことがない」\n父が笑った。その父が、毎晩つき合ってくれる。',
  '「お前が打つ音を聞くと、よく眠れる」\n父は先に寝てしまった。',
  '父は、下手だが読みだけは当たる。\n「足の裏で坂を感じるんだ」\nやってみると、本当に曲がりが見えた。',
];

const injuryText = '年明けの練習に、氷室が来なかった。手首を痛めたらしい。\n誰にも言うなと、口止めされた。';
const injuryOptions = ['見舞いに行く', '自分の練習に集中する'];
const injuryAfter = [
  '「なんで来たんだよ」\nそう言いながら、氷室は少し笑った。\n「3月までに治す。逃げるなよ」',
  '練習場に、自分の球の音だけが響いた。\n静かすぎて、少し打ちにくかった。',
];

const campTitle = '夏の合宿';
const campText = '8月は山の合宿。朝から晩まで球を打つ。\n\nこの月の練習は、いつもより大きく伸びる。';

/// 隠れた素質の、最初の手がかり。
const talentClues = [
  '「不思議ね。風が出てきたら、あなただけ顔つきが変わった。気づいてた？」\n\n柴田コーチは、それ以上言わなかった。',
  '「最後の数ホール、あなたの手は震えていなかった。教えて身につくことじゃないのよ」\n\n柴田コーチは、それ以上言わなかった。',
  '「グリーンの上の足音が、静かなの。昔、そういう人が1人だけいたわ」\n\n柴田コーチは、それ以上言わなかった。',
];

String eventIntro(String course, int prep, bool last, bool qualified) =>
    '$course\n\n${last ? '${qualified ? '予選を勝ち抜いた者だけの大会だ。' : '全国には行けなかった。だからこそ、ここで終われない。'}\n家を出るとき、父が言った。\n「楽しんでこい」\n\n' : ''}${const ['備えはできなかった。その場で考えるしかない。', '少しは備えてきた。', '備えはできている。', 'やれることは、全部やってきた。'][prep]}';
String briefTitle(String event, int rank) => '$event ${rank == 1 ? wonHeadline : '$rank位'}';
String briefText(int rank, int rival) => '${rank == 1 ? '一番上に、自分の名前があった。' : rank <= 5 ? '上のほうに名前が載った。悔しさのほうが大きい。' : rank <= 15 ? '真ん中あたり。通用した所と、しなかった所がある。' : '何もできないまま終わった。'}\n\n氷室は$rival位だった。${rank < rival ? '\n氷室が、結果の紙の前で動かない。' : ''}';
const qualifiedText = '10位以内。3月の全国大会へ';
const notQualifiedText = '10位に届かず。3月は県の大会へ';

const yearEndTitle = '高校1年が終わった';
const yearGrowth = '1年で伸びた力';
const yearRecords = '出た大会';
const yearShot = 'この年の一打';
const yearPeople = '人';
const yearTraits = '身についた特性';
String bestShotText(String event, String when, String label, String odds) => '$event $when\n「$label」を、$oddsの中で決めた。';
String recordLine(int month, String event) => '$month月 $event';
String recordRank(int rank, int rival) => '${rank == 1 ? wonHeadline : '$rank位'}（氷室 $rival位）';
String rivalEnding(int friendship) => friendship >= 2
    ? '氷室とは、何でも話せる仲になった。試合の日だけは、目を合わせない。'
    : friendship <= -2
        ? '氷室とは、ほとんど口をきかない。順位表でだけ、互いの名前を探す。'
        : '氷室との距離は、まだ決まっていない。';
const talentEnding = 'まだ名前のない何かが、自分の中にある。それが何か分かるのは、もう少し先のことだ。';
const playAnother = '別の子で、もう一度';
