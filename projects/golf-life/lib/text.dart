/// 画面に出る文は、全部このファイルに置く。英語版はこのファイルだけを訳して作る。
/// ほかのファイルに日本語の文を書くと test/text_test.dart が落ちる。
library;

const appTitle = 'ゴルフ人生';
const appSubtitle = '親から子へ、一打の物語';
const prototypeNote = '1つの大会だけの試作です。4日間を戦い、勝負どころで攻め方を選びます。';
const chooseHero = 'あなたの選手';
const chooseEvent = '出る大会';
const startEvent = '大会を始める';
const skipAhead = '勝負どころまで進める';
const continueLabel = '続ける';
const playAgain = '同じ大会をもう一度';
const chooseAgain = '選手と大会を選び直す';
const decisionsHeading = '勝負どころ';
const leaderboardHeading = '順位表';
const strengths = '得意';
const you = 'あなた';
const success = '狙いどおり';
const failure = '失敗';
const separator = '・';

const abilityLabels = [
  'ドライバーの飛距離', 'ドライバーの正確さ', 'フェアウェイウッド',
  '長いアイアン', '中くらいのアイアン', '短いアイアン',
  'ウェッジ', 'バンカー', '深い草から',
  '長いパット', '短いパット', '心の強さ',
];

const oddsLabels = ['有利', '五分', 'きびしい'];

/// 名前、ひとこと。
const heroTexts = [
  ('飛ばし屋・22歳', '遠くへ飛ばすが、よく曲がる'),
  ('アイアンの名手・28歳', '正確にグリーンへ乗せる'),
  ('寄せの達人・41歳', '飛ばないが、小技で粘る'),
  ('穴のない選手・30歳', '全部がそこそこにできる'),
];

/// 大会名、段階、コースの説明。
const eventTexts = [
  ('白樺クラシック', '国内ツアー', '林に囲まれた狭いコース。曲げると苦しい。'),
  ('潮見オープン', '国内ツアー', '海沿いで風が強い。深い草と砂が待つ。'),
  ('グランドレイク選手権', '海外メジャー', '長くて池が多い。世界の強豪がそろう。'),
];

const rivalNames = [
  '沢渡', '羽柴', '氷室', '柏木', '真壁', '水無瀬', '鳴海', '早瀬', '久世', '名取', '相馬', '榊',
  '深町', '高遠', '蓮見', '冬木', '八代', '綾部', '宇津木', '鹿島', '葉山', '日向', '不破', '御子柴',
  'ハルトン', 'ヴェスター', 'オルソ', 'カレッド', 'リンデル', 'ブレイム', 'サリヴェ', 'テイラン', 'ノックス', 'エルワン', 'ガルド',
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
String windLabel(int wind) => '風 ${const ['なし', '弱い', '強い', 'とても強い'][wind]}';
String formLabel(double form) => '調子 ${form > 2 ? '良い' : form < -2 ? '悪い' : 'ふつう'}';
String dayLabel(int day, int hole) => hole == 0 ? '$day日目' : '$day日目 $hole番';
const playoffLabel = 'プレーオフ';
String rankLabel(int rank, bool tied) => rank == 1 ? (tied ? '首位タイ' : '首位') : '$rank位${tied ? 'タイ' : ''}';
String scoreLabel(int score) => score == 0 ? 'E' : score > 0 ? '+$score' : '$score';
String gapLabel(int gap) => gap == 0 ? '首位に並んでいる' : gap < 0 ? '${-gap}打リード' : '首位まで$gap打';

const titleDay1 = '初日の流れを作りたい';
String titleCut(int margin) => margin > 0
    ? '予選通過まであと$margin打'
    : margin == 0
        ? '予選通過ラインの上にいる'
        : '予選通過まで${-margin}打の余裕';
String titleDay3(int gap) => gap < 0 ? '3日目。${-gap}打リードしている' : gap == 0 ? '3日目。首位に並んでいる' : '3日目。首位まで$gap打';
String titleFinal(int gap) => gap < 0 ? '最終日。${-gap}打リードしている' : gap == 0 ? '最終日。首位に並んでいる' : '最終日。首位まで$gap打';
String titleLastHole(int winDelta) => winDelta <= -3 ? '最終ホール。イーグルでプレーオフ' : '最終ホール。${resultName(winDelta)}${winDelta <= -2 ? '' : '以上'}で優勝';
const titlePlayoff = 'プレーオフ。この1ホールで決まる';

String cutPassed(int rank) => '予選通過。$rank位で残り2日へ。';
String cutMissed(int by) => '$by打足りず、予選落ち。';
String dayEnd(int day, int round) => '$day日目を${scoreLabel(round)}で終えた。';
const playoffStart = '首位に並んで4日間が終わった。プレーオフへ。';
const eventStart = '1日目が始まる。';

const callsGood = ['バーディー。いい流れが来た。', '長いパットが決まった。', 'ぴたりと寄せて、1打縮めた。'];
const callsGreat = ['続けて縮めた。歓声が追いかけてくる。', '止まらない。順位表の名前が上がっていく。'];
const callsEven = ['パーを重ねる。', 'がまんのゴルフが続く。', '危ない場面をしのいだ。', '取って、取られて、もとのまま。'];
const callsBad = ['1打目を曲げて、ボギー。', '短いパットがふちに嫌われた。', '砂につかまり、1打失った。'];
const callsAwful = ['立て続けに落とした。', '歯車がかみ合わない。'];

const wonHeadline = '優勝';
const missedHeadline = '予選落ち';
const wonLine = '最後のパットを沈め、空を見上げた。';
const playoffLostLine = 'プレーオフで敗れた。あと1打が遠かった。';
const topTenLine = '優勝には届かなかったが、名前を覚えてもらえた。';
const alsoRanLine = '4日間を戦い抜いた。次がある。';
const missedLine = '週末のコースに、自分の名前はなかった。';
