/// 画面に出る文は、全部このファイルに置く。英語版はこのファイルを訳して作る。
/// ほかのファイルに日本語の文を書くと test/text_test.dart が落ちる。
/// 立体の試合の中の文だけは assets/golf/game.js と index.html にある。
library;

import 'dart:math';

import 'game/deal.dart';
import 'game/flair.dart';
import 'game/gear.dart';
import 'game/notes.dart';
import 'game/peer.dart';
import 'game/life.dart' show Act, Area, Guide, Life, Part, Power, crowd, missedCut, rivalFoe, route, toolCut, years, Trait, kinPairs, kinParts;
import 'game/tour.dart';

const appTitle = 'ゴルフ人生';
const appSubtitle = '親から子へ、一打の物語';
const prototypeNote = '16歳から引退まで。そして、子へ';
const soundOn = '音あり', soundOff = '音なし', creditLabel = '声と権利の表記';
/// 声の規約で、書くことが決まっている。声を替えたら tool/golf/voice.py とそろえる
const voiceCredit = '声\nVOICEVOX:黒沢冴白\nVOICEVOX:春日部つむぎ\nVOICEVOX:玄野武宏\nVOICEVOX:白上虎太郎\nVOICEVOX:剣崎雌雄\nVOICEVOX:冥鳴ひまり\nVOICEVOX:九州そら\nVOICEVOX:雨晴はう';
const startLife = 'はじめる';
const resumeLife = '続きから';
const startOver = '新しい人生を始める';
const startOverAsk = '途中の人生は消えます。新しく始めますか？';
const startOverYes = '新しく始める';
const cancelLabel = 'やめる';
const separator = '・';

// 名前を決める
const nameTitle = 'どんな選手？';
const nameText = '16歳の春。明日から、高校2年になる。';
const genders = ['男子', '女子'];
const familyLabel = '名字', givenLabel = '名前';
const nameOther = 'ほかの名前';
const traitLabel = '生まれつきの特性', traitOther = 'ちがう特性';
/// 特性。名前、効き目、目覚めるための働き、目覚めたあとの名前と効き目。Trait.id で引く。
const traitTexts = {
  'spring': ('ばねのある体', '「飛ばす」が、はじめから少し高く、少ない点で上がる', '遠くへ飛ばして、2回道に残した', '鳥の背中', '少ない点で上がるまま、1打目がさらに遠くへ飛ぶ'),
  'clock': ('くるわない時計', '「正確さ」が、はじめから少し高く、少ない点で上がる', '会心が4回出た', '止まった時計', '少ない点で上がるまま、どの輪も合いやすい'),
  'wrist': ('やわらかい手首', '「寄せ」が、はじめから少し高く、少ない点で上がる', '旗のそばに2回寄せた', '水のような手', '少ない点で上がるまま、深い芝と砂にも負けない'),
  'wind': ('風読み', '球が、風に流されにくい', '池に入れず、1打目を遠くの道に残した', '風の友だち', '球が、風にほとんど流されない'),
  'mud': ('草むら育ち', '深い芝と砂から、力が落ちにくい', '深い芝か砂から、旗のそばに出した', '野原の王さま', '深い芝と砂でも、力がほとんど落ちない'),
  'calm': ('しずかな手', 'パットの輪が、合いやすい', '3回以上かかるパットが、1つも無い', '波のない湖', 'パットの輪が、とても合いやすい'),
  'stage': ('本番に強い', '最後のホールで、輪が合いやすい。必殺技は、1つたまって始まる', '最後のホールで、相手より少なかった', '大舞台の主', '最後のホールで、輪がとても合いやすい。必殺技は、2つたまって始まる'),
  'grudge': ('負けずぎらい', '優勝を逃した大会のあと、点が多く入る', '優勝を逃した次の大会で、順位を上げた', '折れない心', '優勝を逃した大会のあと、点がとても多く入る'),
  'late': ('遅咲き', '高校では伸びが小さいが、そのあとは練習でも大会でも、点が多く入る', '高校を出たあとに、3位までに入った', '満開', '練習でも大会でも、点がもっと多く入る'),
  'green': ('グリーン育ち', '「パット」が、はじめから少し高く、少ない点で上がる', '3回以上かかるパットが、1つも無い', '芝の守り人', '少ない点で上がるまま、パットの道筋も長く見える'),
  'wild': ('野山育ち', '「対応」が、はじめから少し高く、少ない点で上がる', '初めてのコースで、5位までに入った', '山の主', '少ない点で上がるまま、坂と初めてのコースにも強い'),
  'heart': ('どっしり', '「心と体」が、はじめから少し高く、少ない点で上がる', '落としたあとのホールで、取り返した', '大きな岩', '少ない点で上がるまま、苦しいときほど輪が合いやすい'),
  'ruler': ('まっすぐな目', 'ドライバーと長いクラブが、散らばりにくい', '池にもOBにも入れず、会心が3回出た', '一本の線', 'ドライバーと長いクラブが、ほとんど散らばらない'),
  'hawk': ('鷹の目', 'アイアンとウェッジが、散らばりにくい', '旗のそばに2回寄せた', '空の王さま', 'アイアンとウェッジが、とても散らばりにくい'),
  'sky': ('高い空', 'アイアンとウェッジの球が高く上がり、よく止まる', '旗のそばに2回寄せた', '雲の上', '球がさらに高く上がり、落ちた所で止まる'),
  'bend': ('曲げ上手', '球を大きく曲げられて、散らばりにくい', '1打目を遠くの道に残し、旗のそばにも寄せた', '虹をかける人', '球をとても大きく曲げられて、さらに散らばりにくい'),
  'thread': ('糸つきの球', 'アイアンとウェッジの球に、戻る回転がかかる', '旗のそばに2回寄せた', '見えない糸', '戻る回転が、とても強くかかる'),
  'swing': ('大ぶり', 'ドライバーと長いクラブが遠くへ飛ぶ。そのかわり、散らばりやすい', '遠くへ飛ばして、2回道に残した', '大砲', 'さらに遠くへ飛び、散らばりも小さくなる'),
  'finger': ('魔法の指先', '100ヤードより近くから、散らばりにくい', '深い芝か砂から、旗のそばに出した', '指先の魔法使い', '100ヤードより近くから、とても散らばりにくい'),
  'nail': ('くぎ打ち', '短いパットの輪が、合いやすい', '相手に、1つのホールも負けなかった', '外さない人', '短いパットの輪が、とても合いやすい'),
  'bell': ('遠くの鈴', '長いパットの輪が合いやすく、強さもずれにくい', '3回以上かかるパットが、1つも無い', '鈴を鳴らす人', '長いパットの輪がとても合いやすく、強さもほとんどずれない'),
  'voice': ('芝の声', 'パットの道筋が、長く見える', '3回以上かかるパットが、1つも無い', '芝の友だち', 'パットの道筋が、とても長く見える'),
  'rain': ('雨の子', '雨・雪・朝・夕方の大会で、輪が合いやすい', '雨・雪・朝・夕方の大会で、5位までに入った', 'あらしの子', '雨・雪・朝・夕方の大会で、輪がとても合いやすい'),
  'chase': ('追いかける足', '首位を追っているとき、輪が合いやすい', '最後の3ホールで、順位を上げた', '最後の風', '首位を追っているとき、輪がとても合いやすい'),
  'lead': ('逃げ足', '首位にいるとき、輪が合いやすい', '優勝した', 'つかまらない影', '首位にいるとき、輪がとても合いやすい'),
  'bounce': ('ころんでも', '打数を落とした次のホールで、輪が合いやすい', '落としたあとのホールで、取り返した', '七転び八起き', '打数を落とした次のホールで、輪がとても合いやすい'),
  'trip': ('旅がらす', '初めてのコースで、散らばりにくい', '初めてのコースで、5位までに入った', '世界が庭', '初めてのコースで、とても散らばりにくい'),
  'hill': ('坂の子', '足もとがぶれず、散らばりにくい。坂から打っても、曲がりにくい', '相手に、1つのホールも負けなかった', '平らな足', 'さらに散らばりにくく、坂から打っても、ほとんど曲がらない'),
  'early': ('早咲き', '高校で大きく伸びる。そのあとは、練習の点が少しだけ減る', '5位までに入った', '春いちばん', '高校でさらに大きく伸び、そのあとも練習の点が減らない'),
  'study': ('こつこつ型', '練習で入る点が多い', '大会の課題を果たした', '積み上げた山', '練習で入る点が、とても多い'),
  'battle': ('試合好き', '自分で打った大会で、点が多く入る', '5位までに入った', '戦いの虫', '自分で打った大会で、点がとても多く入る'),
  'ride': ('調子に乗る', '優勝した大会のあと、点が多く入る', '優勝した', '止まらない波', '優勝した大会のあと、点がとても多く入る'),
  'craft': ('道具の友だち', 'クラブの熟練度が、早く上がる', '会心が4回出た', '道具の声', 'クラブの熟練度が、2倍の早さで上がる'),
  'shop': ('顔がきく', '店の物が、2割安い', '5位までに入った', 'みんなの人気者', '店の物が、3割5分安い'),
  'tank': ('鉄の体', 'もう1球を続けても、疲れにくく、集中が切れにくい。1年に出られる大会も1つ増える', '5位までに入った', '止まらない体', 'もう1球を続けても、疲れにくく、集中が切れにくい。1年に出られる大会も2つ増える'),
};
/// 特性の、練習での顔。伸びやすい打ち方（「〜が伸びる」とつながる言葉）と、「もう1球」の決まり。中身は range.js の R_TRAIT。
const traitDrills = {
  'spring': ('ドライバー', 'ドライバーのもう1球は、疲れない'),
  'swing': ('ドライバーとウッド', '増え方が大きい。輪は合いにくい'),
  'ruler': ('まっすぐ打つ長いクラブ', '長いクラブは、輪が合いやすい'),
  'hawk': ('60ヤードより遠い球', '60ヤードより遠いと、輪が合いやすい'),
  'sky': ('高く上げた球', '高く上げると、増え方が大きい'),
  'bend': ('左右に曲げた球', '曲げると、増え方が大きい'),
  'calm': ('パット', 'パットは、輪が合いやすい'),
  'thread': ('ウェッジの球', 'ウェッジで外しても、半分残る'),
  'finger': ('35ヤードより近い球', '35ヤードより近いと、輪が合いやすい'),
  'nail': ('6ヤードまでのパット', 'パットのもう1球が、近くから始まる'),
  'bell': ('6ヤードより長いパット', '長いパットは、増え方が大きい'),
  'voice': ('のぼりくだりのパット', 'パットで外しても、半分残る'),
  'green': ('パット', 'パットのもう1球は、疲れない'),
  'hill': ('坂から打つ球', '坂で外しても、半分残る'),
  'mud': ('深い芝と砂', '深い芝と砂は、輪が合いやすい'),
  'wild': ('芝・砂・坂の球', '芝・砂・坂は、増え方が大きい'),
  'wrist': ('砂と、35ヤードより近い球', '深い芝と砂のもう1球は、疲れない'),
  'rain': ('雨・雪・朝・夕方の球', 'その空の月は、もう1球で疲れない'),
  'wind': ('低い球と、風の月の球', '低く打つと、増え方が大きい'),
  'trip': ('場所を替えた、最初の球', '場所を替えると、増え方が大きい'),
  'stage': ('はじめの「もう1球」', 'はじめのもう1球は、輪が合いやすい'),
  'grudge': ('まずまずか外した、次の球', '月に1度、外しても何も消えず続く'),
  'chase': ('3球でつまずいた月のもう1球', '3球でつまずくと、増え方が大きい'),
  'lead': ('3球とも決めた月のもう1球', '3球とも決めると、外しても半分残る'),
  'bounce': ('前より上手く打てた球', 'まずまずか外した次は、輪が合いやすい'),
  'ride': ('上手くいった、次の球', '増え方がとても大きい。輪は合いにくい'),
  'battle': ('1打目とパット', '1打目とパットは、増え方が大きい'),
  'late': ('5球目から先', '5球目から、輪が合いやすい'),
  'early': ('その月の1球目', 'はじめのもう1球は、増え方が大きい'),
  'study': ('同じ場所で続けた球', '3球でやめると、入る分が増える'),
  'tank': ('4球目から先', 'もう1球の疲れが、半分'),
  'heart': ('疲れている月の球', '疲れていても、輪の合いやすさが変わらない'),
  'clock': ('会心の球', '会心だと、増え方が大きい'),
  'craft': ('その月に初めて使うクラブ', '初めてのクラブは、増え方が大きい'),
  'shop': ('お見事！の球', 'お見事！なら、疲れない'),
};
/// 特性の組の名前と技。番号は life.dart の kinPairs。1つだけの人は「一途」。
const comboTexts = [
  ('天までの人', '雲をぬく球'), ('弧をえがく大砲', '虹の大砲'), ('道なき道の人', '森ごえの一振り'), ('嵐を裂く人', '風穴'), ('勝ちを急ぐ人', '一撃'), ('底なしの人', '二段のび'), //
  ('糸をひく人', '見えない糸'), ('岩場の細工師', '岩ぬいの球'), ('風に絵をかく人', '風まかせ'), ('針の穴を通す人', '針の穴'), ('指先の仙人', 'ふんわり落とし'), //
  ('荒れ地の王', '土けむり'), ('野分の人', 'ぬかるみ抜け'), ('がけっぷちの人', 'がけからの1打'), ('山を食う人', '山くだき'), //
  ('空とくらす人', '空だのみ'), ('嵐の勝負師', '逆風の1打'), ('四季の人', '季節の球'), ('負けを知らない人', 'とどめ'), ('倒れない人', 'あと1球'), ('大木の人', '年輪'), //
];
const soleName = '一途', soleHow = '1つを、深く早く伸ばす。合った打ち方で大きく伸び、早く目覚める';
const comboHow = '両方の特性が目覚めると、技がひらめく', comboPick = '名乗る名前を選ぶ';
const comboGot = '組の技がひらめいた';
List<Part> comboParts(int c) => {for (final k in [kinPairs[c].$1, kinPairs[c].$2]) ...[kinParts[k].$1, kinParts[k].$2]}.toList();
String comboUp(Life l, int c) => '${comboParts(c).map((p) => partTexts[p.index]).join('・')}が${kinPairs[c].$1 == kinPairs[c].$2 ? 2 * l.mixUp : l.mixUp}伸びた。伸ばせる量は、使わない';
String comboLine(Life l, int c) => l.mixes.contains(c) ? '技「${comboTexts[c].$2}」' : comboHow;
String drillHow(Trait t) => '練習：${traitDrills[t.id]!.$1}が伸びる。${traitDrills[t.id]!.$2}';
String mixedName(Life l) => l.sole ? soleName : l.combo == null ? '' : comboTexts[l.combo!].$1;
/// 日々の過ごし方で決まる、選手の型。飛距離・間合い・回転・どれでもない。
const styleTexts = ['飛ばし屋', '乱れない人', '寄せの職人', '何でも打つ人'];
const nameDone = 'この選手で始める';
const nameEmpty = '名字と名前を入れてください';
const familyNames = ['高橋', '藤原', '桐生', '小野寺', '神崎', '白石', '浅野', '森川', '結城', '橘', '風間', '速水', '桜井', '北条', '椎名', '片桐', '水野', '大友', '篠原', '星野'];

/// 男子、女子。
const givenNames = [
  ['大翔', '悠真', '颯太', '樹', '拓海', '隼人', '涼介', '健', '直樹', '翼', '蒼', '圭', '修平', '将', '一輝', '亮'],
  ['美咲', '結衣', '彩花', '凛', '千夏', '楓', '真央', '杏', '沙織', '琴音', '紗季', '舞', '七海', '優', '理子', '花'],
];

// 力とクラブ
/// 6つの分野。[Area] と同じ並び。
const areaTexts = ['飛ばす', '正確さ', '寄せ', 'パット', '対応', '心と体'];
/// 36の能力の名前。[Part] と同じ並び。
const partTexts = [
  'ドライバーの飛び', 'ウッドの飛び', 'ユーティリティの飛び', '長いアイアンの飛び', '短いアイアンの飛び', '球の高さ', //
  'ドライバーの正確さ', '長いクラブの正確さ', '長いアイアンの正確さ', '短いアイアンの正確さ', '100ヤード以内', 'ミスの小ささ', //
  '寄せ', '高く上げる寄せ', '砂', '深い芝', '止める回転', '球を曲げる力', //
  '短いパット', '中くらいのパット', '長いパット', '芝を読む', '強さの加減', 'のぼりとくだり', //
  '風', '坂', '雨とぬれた芝', '雪と朝夕', '林の中から', '初めてのコース', //
  '勝負強さ', '立て直し', '追い上げ', '逃げ切り', '体力', 'けがへの強さ',
];
const talentMarks = ['△', '○', '◎'];
const talentHow = '◎○△は、生まれつきの向き。◎ほど、早く伸びる。押すと、何が変わるかが出る';
const talentFull = '上限';

int _pc(double v) => (v * 100).round();
/// 輪の合う間などの、良し悪しの割合。
String _more(double v) => v >= 1 ? '${_pc(v - 1)}%合いやすい' : '${_pc(1 - v)}%合いにくい';
/// 横にずれる幅の目安（ヤード）。phys.js の WILD の、横に2度。
String _spread(int n, double yards) => (Life.wildAt(n) * yards * .035).toStringAsFixed(1);

String _signed(double v) => v >= 0 ? '${_pc(v)}%大きい' : '${_pc(-v)}%小さい';

/// 能力が [n] のとき、試合で何がどうなるか。[Life.match] と同じ式。
String partEffect(Life l, Part p, int n) => switch (p) {
      Part.driver => '1打目は、約${l.driveAt(n)}ヤード',
      Part.wood => '3番ウッドは、約${l.carryAt(197, n, 1).round()}ヤード',
      Part.hybrid => '4番ユーティリティは、約${l.carryAt(173, n, 1).round()}ヤード',
      Part.short => '9番アイアンは、約${l.carryAt(119, n, 2).round()}ヤード',
      Part.iron => '7番アイアンは、約${l.carryAt(142, n, 2).round()}ヤード',
      Part.high => 'アイアンが${Life.loftAt(n).toStringAsFixed(1)}度高く上がり、早く止まる',
      Part.tee => '1打目のずれは、左右に約${_spread(n, l.driveAt(n).toDouble())}ヤード',
      Part.long => '190ヤードのずれは、左右に約${_spread(n, 190)}ヤード',
      Part.near => '120ヤードのずれは、左右に約${_spread(n, 120)}ヤード',
      Part.pin => '150ヤードのずれは、左右に約${_spread(n, 150)}ヤード',
      Part.wedge => '80ヤードのずれは、左右に約${_spread(n, 80)}ヤード',
      Part.miss => 'ミスした球の曲がりが、${_pc(1 - Life.missCut(n))}%減る',
      Part.chip => '寄せの散らばりが、${_pc(1 - Life.cutAt(n))}%減る',
      Part.lob => 'ウェッジが${Life.loftAt(n).toStringAsFixed(1)}度高く上がり、早く止まる',
      Part.curve => '球の曲がりが、${_signed(Life.curveAt(n) - 1)}',
      Part.sand => '砂で失う力が、${_pc(Life.toughAt(n))}%減る',
      Part.rough => '深い芝で失う力が、${_pc(Life.toughAt(n))}%減る',
      Part.stop => '球を止める力が、${_pc(Life.stopAt(n) - 1)}%増し',
      Part.tap => '3ヤードまでの輪が、${_more(Life.tightAt(n))}',
      Part.mid => '6ヤード前後の輪が、${_more(Life.tightAt(n))}',
      Part.grade => 'のぼりとくだりの輪が、${_more(Life.gradeAt(n))}',
      Part.lag => '10ヤードからの輪が、${_more(Life.tightAt(n))}',
      Part.read => '曲がる道筋が、${_pc(Life.readAt(n))}%先まで見える',
      Part.pace => '強さのずれが、${_pc(1 - Life.paceAt(n))}%減る',
      Part.wind => '風に流される分が、${_pc(1 - Life.cutAt(n))}%減る',
      Part.slope => '坂で曲がる分が、${_pc(1 - Life.cutAt(n))}%減る',
      Part.wet => 'ぬれた日の輪が、${_more(Life.wetAt(n))}',
      Part.cold => '雪と朝夕の輪が、${_more(Life.wetAt(n))}',
      Part.woods => '木のそばの深い芝で、輪が${_more(Life.woodsAt(n))}',
      Part.strange => switch (_pc(Life.strangeAt(n) - 1)) { final v when v >= 0 => '初めてのコースで、球が$v%散らばる', final v => '初めてのコースでも、散らばりが${-v}%減る' },
      Part.nerve => '最後のホールの輪が、${_more(Life.nerveAt(n))}',
      Part.rally => '打数を落とした次のホールの輪が、${_more(Life.nerveAt(n))}',
      Part.chase => '首位を追っているとき、輪が${_more(Life.leadAt(n))}',
      Part.hold => '首位にいるとき、輪が${_more(Life.leadAt(n))}',
      Part.stamina => '1年に${4 + 2 * l.restCups(n)}大会まで、出ても疲れない',
      Part.tough => 'けがをしても、飛ぶ距離は${_pc(Life.hurtLoss(n))}%しか落ちない',
    };

/// 前の伸びで、試合の何がどれだけ変わったか。数字の所を「前→今」にする。
String effectGrew(Life l, Part p) {
  final number = RegExp(r'[\d.]+(?=[^\d.]*$)'), was = partEffect(l, p, l.was[p.index]), now = partEffect(l, p, l.at(p));
  final a = number.firstMatch(was)?[0], b = number.firstMatch(now)?[0];
  return a == b || was.replaceFirst(number, '') != now.replaceFirst(number, '') ? now : now.replaceFirst(number, '$a→$b');
}

/// 点を振る画面。
const spendTitle = '点を振る', spendAuto = 'この分野に\nおまかせ', spendAll = '全部おまかせ', spendDone = 'これで決める', spendKeep = '点を残して、決める';
String ptsText(int n) => '$n点';
String ptsLeft(int n) => 'あと$n点';
String ptsHave(int n) => 'まだ振っていない点が、$n点ある';
String costText(int n) => '$n点で＋1';
const cupPtsHeading = 'この大会で入った点';
const practiceDone = '今月の練習', practiceSlow = '能力1つ分には、あと少し。続きは、次の練習で伸びる';
List<String> grewFrom(Life l, List<int> had) => [for (final p in Part.values) if (l.at(p) > had[p.index]) '${partTexts[p.index]} ${Life.scoreAt(had[p.index])}→${l.partScore(p)}'];
List<String> partsGrew(Life l) => [for (final p in Part.values) if (l.upOf(p) > 0) '${partTexts[p.index]}+${l.upOf(p)}'];
const grewHeading = '伸びた能力';
String grewRest(int n) => 'ほかに$nつの能力も、伸びた';

/// 分野の段が上がったとき、何ができるようになったか。E から S まで。
const rankTexts = [
  ['長いホールの2打目が、少し短いクラブになる', '1打目を、相手より前に置ける日が増える', '長いホールで、2打でグリーンに届く日がある', '2打目に、いつも短いクラブが持てる', '長いホールは、もう長くない'],
  ['1打目が、道に残るようになった', '狭い道でも、思い切り振れる', '池のそばの旗を、まっすぐ狙える', '大きなミスが、ほとんど出ない', '狙った所に、球が落ちる'],
  ['グリーンで、球が止まり始めた', '外しても、旗のそばに寄せられる', '奥の旗でも、手前でも、球を止められる', 'どこからでも、打数を落とさない', '球は、思った所で止まる'],
  ['短いパットを、こわがらなくなった', '遠くからでも、2回で終われる', '曲がる道筋が、見えるようになった', '5ヤードなら、入る気がする', 'グリーンに乗れば、もう勝負は終わり'],
  ['知らないコースでも、いつもの球が打てる', '雨の日に、差をつけられる', '坂に立っても、曲がらない', 'どんな天気でも、同じ球が出る', '荒れた日ほど、楽しい'],
  ['落としたあとに、引きずらない', '続けて出ても、最後まで歩ける', '大事な1打ほど、よく見える', '何があっても、同じ顔でいられる', '最後の3ホールは、自分の時間'],
];
String rankUp(String name, String mark) => '「$name」が、$markになった';

/// 力が C に届くと、いつも効く。
const skillTexts = ['1打目が、さらに10ヤード伸びる', '外しても、曲がりが半分になる', '深い芝と砂から、さらに力強く出せる'];

/// 力が B に届くと覚える必殺技。名前、効き目、S で強くなった形。
const ultTexts = [
  ('天越え', '木を越えて、2割遠くへ飛ぶ', '木を越えて、3割遠くへ飛ぶ'),
  ('一本道', '風にも坂にも、流されない', '流されず、輪の合う間も長い'),
  ('水切り', '池は水面を1回跳ね、芝ではぴたりと止まる', '池は水面を3回跳ね、芝ではぴたりと止まる'),
];

// みがく技。名前、覚えたとき、極めたときの効き目。鍵は life.dart の wazas
const wazaTexts = {
  'low': ('低い球', '球の上を打つと、風の影響が半分になる', '球の上を打つと、風にほとんど流されない'),
  'high': ('高い球', '球の下を打つと、もっと高く上がって止まる', '球の下を打つと、とても高く上がって、すぐ止まる'),
  'easy': ('8割で打つ', '8割までの力なら、輪が合いやすい', '8割までの力なら、輪がとても合いやすい'),
  'slope': ('坂に負けない', '足元の傾きの影響が、半分になる', '足元の傾きの影響を、ほとんど受けない'),
  'sand': ('砂から寄せる', '砂から、輪が合いやすく、力もそろう', '砂から、輪がとても合いやすく、力もそろう'),
  'dig': ('埋まった球', '深く埋まっても、半分沈んだ球のように打てる', '深く埋まっても、浮いた球のように打てる'),
  'fringe': ('外からパター', 'グリーンの外の短い芝でも、パターの球がよく転がる', 'グリーンの外の短い芝でも、パターの球がグリーンのように転がる'),
  'read': ('坂を読む', 'パットの曲がる道筋が、もっと先まで見える', 'パットの曲がる道筋が、ずっと先まで見える'),
  'lag': ('長いパット', '10ヤードより遠いパットで、ちょうど良い強さが分かる', '5ヤードより遠いパットで、ちょうど良い強さが、細かく分かる'),
  'short': ('短いパット', '3ヤードまでのパットで、輪が合いやすい', '3ヤードまでのパットで、輪がとても合いやすい'),
  'back': ('立て直す', '打数を落とした次のホールで、輪が合いやすい', '打数を落とした次のホールで、輪がとても合いやすい'),
  'last': ('大詰め', '最後のホールで、輪が合いやすい', '最後のホールで、輪がとても合いやすい'),
};
const wazaKinds = ['遠くへ', '寄せ', 'パット', '心'];
const wazaOne = '覚えた', wazaTwo = '極めた';
const kitTitle = '持ち物', kitClubs = 'クラブ', kitUlt = '必殺技', kitArts = '技';
const carryTitle = '持っていく技', carryText = '3つまで。押すと、入れたり外したりできる。';
const carryOpen = '入れ替える', carryDone = 'これで行く';
String carryLeft(int n) => n > 0 ? 'あと$nつ、入る' : 'いっぱい。替えるには、先に1つ外す';
String wazaLearned(String name, bool two) => '「$name」を、${two ? '極めた' : '覚えた'}';

// ホーム
const tabTexts = ['ホーム', '自分', '店', '予定', 'あゆみ'];
const nextCupHeading = '次の大会', cupMark = ' 大会', goHome = '家に帰る', needNext = '次に要る';
String cupIn(int month) => '$month月';
String monthAsk(int month) => '$month月は、何をする？';
const trustTitle = '何を伸ばす？', trustHow = '打たずに、月を進める。伸びは、自分で打つより小さい';
/// 過ごし方の名前と、説明。[Act] と同じ並び。
const actTexts = [('練習場で打つ', '打った球のとおりに、能力が伸びる'), ('練習を任せる', '伸ばす分野だけ選ぶ'), ('出かける', '')];
const rangeGo = '練習の続き', rangeLeft = '打った球は、残っている';
const tiredHeading = '疲れ', tiredFull = '疲れがいっぱい。3球でやめるか、任せると抜ける';
const actCosts = ['', '疲れ−2', '疲れない'];
String actMeet(Life l) => '${actTexts.last.$1}：${dailies[l.asks.first].$3.title}';
const actMeetNote = '選んだことで、伸びるものが決まる';
/// 前の月にしたこと。
String didText(Life l) => switch (l.did!) {
      Act.train => l.fresh == null ? '練習場で、球を打った' : wazaLearned(wazaTexts[l.fresh]!.$1, l.waza[l.fresh] == 2),
      Act.trust => '決まった練習を、こなした',
      Act.meet => '出かけて、手ごたえをつかんだ',
    };
String careFaded(int yards) => '年を取った分、1打目が約$yardsヤード短い';
String careSage(int read, int near) => '年の功で、パットの道筋が$read%先まで見え、寄せの散らばりが$near%減る';
const hurtText = 'けがを抱えている。飛ぶ距離が、いつもより短い';
const skillHeading = 'いつも効く力', ultHeading = '必殺技を覚えた', ultUpHeading = '必殺技が強くなった';
const ultHow = '会心3回で、1打だけ使える';
const gradeMarks = ['F', 'E', 'D', 'C', 'B', 'A', 'S'];
const clubsHint = '押すと、持っている物から選べる。買うのは店で';
const slotLabels = ['ドライバー', '長いクラブ', 'アイアン', 'ウェッジ', 'パター', 'ボール', '手袋と靴', '練習道具'];

/// 店の物。名前、説明、熟練度5で付く効き目。鍵は game/gear.dart の gears。
const gearTexts = {
  'd0': ('いつものドライバー', 'くせがない', ''),
  'w0': ('いつものウッド', 'くせがない', ''),
  'i0': ('いつものアイアン', 'くせがない', ''),
  'g0': ('いつものウェッジ', 'くせがない', ''),
  'p0': ('いつものパター', 'くせがない', ''),
  'b0': ('いつものボール', 'くせがない', ''),
  's0': ('いつもの手袋と靴', 'くせがない', ''),
  'd1': ('大砲', 'とてもよく飛ぶ。輪が合いにくい', '輪が合いやすくなる'),
  'd2': ('素直', '輪が合いやすい。少し飛ばない', '球が散らばらなくなる'),
  'd3': ('風切り', '風に流されにくい。輪が少し合いにくい', '風に、ほとんど流されない'),
  'd4': ('山なり', '高く上がって、早く止まる。少し飛ばない', '飛ぶようになる'),
  'd5': ('地走り', '低く出て、よく転がる。球が散らばる', '球が散らばらなくなる'),
  'd6': ('一番星', 'よく飛び、散らばらない。輪が少し合いにくい', 'さらに飛ぶ'),
  'w1': ('軽がる', '輪が合いやすい。少し飛ばない', '球が散らばらなくなる'),
  'w2': ('高台', '高く上がって、グリーンで止まる。少し飛ばない', 'さらに早く止まる'),
  'w3': ('草渡り', '深い芝からでも、よく飛ぶ。輪が少し合いにくい', '輪が合いやすくなる'),
  'w4': ('遠矢', 'よく飛ぶ。輪が合いにくい', '輪が合いやすくなる'),
  'w5': ('一直線', '散らばらず、風にも強い。少し飛ばない', '飛ぶようになる'),
  'i1': ('鬼止め', '落ちてから、強く戻る。少し飛ばない', '球が散らばらなくなる'),
  'i2': ('草刈り', '深い芝や砂でも、あまり損をしない。曲げにくい', '輪が合いやすくなる'),
  'i3': ('曲げ師', '大きく曲がる。木をよけて狙える。球が散らばる', '球が散らばらなくなる'),
  'i4': ('大らか', '輪が合いやすい。落ちてから止まりにくい', '球が散らばらなくなる'),
  'i5': ('針の穴', '球が散らばらない。輪が合いにくい', '輪が合いやすくなる'),
  'i6': ('白銀', 'よく飛び、散らばらず、輪も合いやすい。少し止まりにくい', '早く止まるようになる'),
  'g1': ('砂かき', '砂から、よく出る。寄せが少し散らばる', '寄せが散らばらなくなる'),
  'g2': ('ふわり', '高く上がって、旗のそばで止まる。輪が少し合いにくい', '輪が合いやすくなる'),
  'g3': ('転がし', '低く出て転がる。寄せが散らばらない', 'さらに散らばらない'),
  'g4': ('草抜け', '深い芝から、よく出る。少し止まりにくい', '輪が合いやすくなる'),
  'g5': ('吸いつき', '強く戻り、旗のそばに止まる。砂は苦手', 'さらに散らばらない'),
  'p1': ('重石', '輪が、とても合いやすい。強さがずれやすい', '強さがずれにくくなる'),
  'p2': ('線読み', '曲がる道筋が、よく見える。強さがずれやすい', '道筋が、さらに見える'),
  'p3': ('一歩前', '短いパットの輪が合いやすい。長いパットは苦手', '強さがずれにくくなる'),
  'p4': ('遠目', '長いパットの輪が合いやすい。短いパットは苦手', '強さがずれにくくなる'),
  'p5': ('坂守り', 'のぼりとくだりに強い。平らな所は少し苦手', '曲がる道筋が見える'),
  'p6': ('月の光', '輪も道筋も強さも、全部が良い', 'のぼりとくだりにも強い'),
  'b1': ('飛び玉', '全部のクラブで、少し飛ぶ。止まりにくい', 'さらに飛ぶ'),
  'b2': ('止め玉', '落ちてから、早く止まる。少し飛ばない', '球が戻るようになる'),
  'b3': ('雨玉', 'ぬれた日に、輪が合いやすい。少し飛ばない', '早く止まるようになる'),
  'b4': ('風玉', '風に流されにくい。少し止まりにくい', '球が散らばらなくなる'),
  'b5': ('名人玉', '飛んで、早く止まる。風には少し弱い', '輪が合いやすくなる'),
  's1': ('雨の手袋', 'ぬれた日に、輪が合いやすい', 'いつでも、輪が合いやすい'),
  's2': ('山の靴', '坂に立っても、球が曲がりにくい', '球が散らばらなくなる'),
  's3': ('吸う手袋', 'いつでも、輪が合いやすい。ぬれた日は少し苦手', 'ぬれた日にも強い'),
  's4': ('旅の靴', '疲れずに出られる大会が、1年に1つ増える', 'いつでも、輪が合いやすい'),
  't1': ('パターの練習台', '', ''),
  't2': ('寄せの網', '', ''),
  't3': ('重い素振り棒', '', ''),
  't4': ('砂と草の箱', '', ''),
  't5': ('的の幕', '', ''),
};

/// 物の説明。練習道具は、少ない点で上がるようになる能力。
String gearNote(Gear g) => g.parts.isEmpty ? g.note : '${g.parts.map((p) => partTexts[p.index]).join('・')}が、${_pc(1 - toolCut)}%少ない点で上がる';
const shopTitle = '店', cashHeading = '所持金', ownedLabel = '持っている', usingLabel = '使っている', buyLabel = '買う', careLabel = '受ける', hireLabel = '頼む', useLabel = '使う', shopCoach = 'コーチと体';
String cashLeft(int man) => 'あと${yen(man)}';
String masteryLabel(int lv) => '熟練度$lv';
String masteryNext(int? left) => left == null ? 'いちばん上まで、使いこんだ' : 'あと$left打で上がる';
String masteryTop(String up) => '熟練度$masteryMax：$up';
const masteryHow = 'クラブもボールも、大会で自分で打つほど手になじむ。長所が伸びて、短所が消えていく';
String masteryUp(String name, int lv) => '「$name」の熟練度が、$lvになった';
const buddyReady = '持ち物の画面で、名前を付けられる。最後のホールに強くなる';
const buddyName = '名前を付ける', buddyAgain = '名前を変える', buddyTitle = '相棒の名前', buddyHow = '名前を付けたクラブは、最後のホールで、輪が合いやすくなる。', buddyDone = '決める';
const buddyNames = ['はやて', 'いかずち', 'ひとすじ', 'まごころ', 'こがらし', 'あけぼの', 'つばめ', 'どっしり', 'なぎさ', 'ともしび'];
/// クラブの歩み。
String gearFeat(Gear g, List<num?> f) => [
      '${f[0]}大会',
      if (f[1]! > 0) '優勝${f[1]}回',
      if (f[2] case final v?) switch (g.slot) { < 2 => '最長$vヤード', < 4 => v == 0 ? '直接入れた' : '最短$vヤード', _ => '最長$vヤード' },
    ].join('・');
String gearOwners(List<String> names) => '前の持ち主　${names.join('、')}';
const careTitle = '体のケア', careNote = '疲れが1つ抜ける。月は進まない。1年に1度だけ', careDone = '今年は、もう受けた', careFresh = '疲れていない';
// 伸ばせる量
const capHeading = '伸ばせる量', capHow = '体が育つ・年を重ねる・勝つ・特性が目覚めると、広がる。高い能力ほど、多く使う', capFull = 'いっぱい', rangeLabel = '月の練習';
String capLeft(int n) => n > 0 ? 'あと$n' : capFull;

// 持ち味
const flairTitle = '持ち味', flairOpen = '選ぶ', flairNone = 'まだ無い。3つの能力がそろうと、身につく';
final flairHow = '3つの能力がそろって${Life.scoreAt(flairAt[0])}になると、身につく。${Life.scoreAt(flairAt[1])}で極まり、効き目が2倍になる。付けられるのは$flairMaxつまで。まだのものを押すと「めざす」になり、おまかせで点が多く入る。';
const flairOn = '付けている', flairPut = '付ける', flairWant = 'めざす', flairAiming = 'めざしている';
const flairGot = '持ち味が身についた', flairMastered = '持ち味が極まった', flairSwap = '「自分」の札で、付け替えられる', flairTag = '持ち味';
String flairName(String id, int lv) => '${flairTexts[id]!.$1}${lv > 1 ? '（極み）' : ''}';
String flairPart(Life l, Flair f, Part p) => '${partTexts[p.index]} ${l.partScore(p)}${l.flairLack(f, p) > 0 ? '／${l.partScore(p) + l.flairLack(f, p)}' : ''}';
List<String> flairAim(Life l, Flair f) => ['めざす「${flairTexts[f.id]!.$1}」', for (final p in f.parts) if (l.flairLack(f, p) case final n when n > 0) '${partTexts[p.index]} あと$n'];
/// 名前と効き目。鍵は game/flair.dart の flairs。
const flairTexts = {
  'far': ('ひと振りで先頭', 'ドライバーと長いクラブが、もっと飛ぶ'),
  'second': ('2打目の名手', '長いクラブが少し飛び、輪が合いやすく、散らばらない'),
  'iron': ('鉄の職人', 'アイアンの球が、散らばらない'),
  'high': ('空から落とす人', 'アイアンが高く上がって、旗のそばで止まる'),
  'fair': ('道を外さない人', 'ドライバーの球が、散らばらない'),
  'bend': ('曲げの名人', '球が大きく曲がり、散らばらない'),
  'wedge': ('100ヤードの主', 'ウェッジの輪が合いやすく、散らばらない'),
  'escape': ('脱出の名人', '深い芝と砂から、力を失わない'),
  'chip': ('外しても平気な人', '寄せが、散らばらない'),
  'spin': ('糸を引く人', 'アイアンとウェッジの球が、戻って、旗のそばで止まる'),
  'last': ('最後に外さない人', '短いパットと、最後のホールの輪が合いやすい'),
  'lag': ('2回で終わる人', '長いパットの輪が合いやすく、強さがずれない'),
  'read': ('芝と話す人', '道筋が先まで見え、のぼりとくだりに強い'),
  'wind': ('風と歩く人', 'どのクラブも、風に流されにくい'),
  'storm': ('荒れた日の人', '雨と雪と朝夕に、輪が合いやすい'),
  'chase': ('逆転の人', '追っているときと、打数を落としたあとに強い'),
  'hold': ('逃げ切る人', '首位にいるときに、輪が合いやすい'),
  'trip': ('旅の人', '疲れずに出られる大会が1つ増え、初めてのコースに強い'),
  'show': ('見せ場の人', '必殺技が1つたまって始まり、最後のホールに強い'),
  'tough': ('くずれない人', 'どのクラブも、輪が少し合いやすい'),
};

// 用具の契約
const makers = ['みどり工房', '青波ゴルフ', '山猫スポーツ', '月夜の鉄工所'];
const dealTitle = '用具の契約', dealSee = '話を聞く', dealNo = '今年は、断る';
const dealHow = '1年だけの約束。その用具を使って自分で打った大会だけが、数に入る。果たせなくても、先にもらったお金は返さなくていい。';
String dealCome(int n) => '用具の契約の話が、$nつ来ている';
String dealGoal(Deal d) => switch (d.goal) { 'play' => '${d.need}つの大会で、自分で打つ', 'top' => '5位までに、${d.need}回入る', 'win' => '1回、優勝する', _ => '会心を、${d.need}回出す' };
String dealGear(Gear g) => '使う物　${slotLabels[g.slot]}「${g.name}」';
const dealOwn = 'もう持っている';
String dealBuy(int price) => 'まだ持っていない。店で${yen(price)}';
String dealPay(Deal d) => '果たすと、あと${yen(d.bonus)}';
String dealYes(Deal d) => '結ぶ（すぐに${yen(d.fee)}）';
String dealNow(Deal d, int n) => n >= d.need ? '契約を果たした：${dealGoal(d)}' : '契約：${dealGoal(d)}（$n／${d.need}）';
String dealWith(Gear g) => '「${g.name}」を使っている';
String dealOff(Gear g, bool own) => own ? '「${g.name}」を使っていない。このままでは、数に入らない' : '「${g.name}」を、まだ買っていない';
String dealPaid(int man) => '契約を果たして、${yen(man)}もらった';

const coachHeading = 'コーチ';
const coachNames = ['町の先生', '名のある先生', '世界を知る先生'];
const coachHow = '今年いっぱい、1つの分野が少ない点で上がる。来てもらうのは、1年に1人';
String coachNote(int tier) => '選んだ分野が、${_pc(1 - coaches[tier].$2)}%少ない点で上がる';
String coachNow(Area a, int tier) => '今年は「${coachNames[tier]}」と、「${areaTexts[a.index]}」をみがく';
const coachPick = 'どの分野を見てもらう？';
const allowanceText = '高校のあいだは、ひと月に2万円のおこづかい。賞金が出るのは、プロになってから';

// 大会
const foeNames = ['父', '翔太', '氷室', '黒瀬', '天野', 'ハルドール', 'オルテガ', 'モロー'];
const cupNames = ['親子の3ホール', '町の子ども大会', '県の小学生大会', '中学生の新人大会', '県の中学生大会', '全国の中学生大会', '高校の県予選', '春の全国高校大会', '夏の全国高校大会', '最終プロテスト', 'プロの開幕戦', '日本一のプロ決定戦', '風の世界選手権', '年間最終戦', 'プロの新人大会', '真夏の招待大会', '竹林の大会', '南の島の大会', '紅葉の山の大会'];
const placeNames = ['町のコース', '海のコース', '紅葉の山のコース', '桜の川のコース', '高原のコース', '風の丘のコース', '湖のコース', '南の島のコース', '雪の山のコース', '茶畑のコース', 'ひまわりのコース', '竹林のコース', '火山のコース', '滝の谷のコース', 'ラベンダーのコース', '五重の塔のコース', '古城のコース', '氷河のコース', '赤い岩のコース', '砂漠のコース', '断崖のコース', '湿原のコース', '鬼岩の谷のコース', 'リンクスのコース', '松林のコース', '荒野のコース', '運河のコース', '河口のコース', '高地のコース', '火口湖のコース', '白樺のコース', 'オリーブの丘のコース', 'やしの浜のコース', '石切り場のコース', 'ぶどう畑のコース', '岬のコース', '堀の城のコース', '赤松のコース', '渓流のコース', 'ヒースの丘のコース', '黒い森のコース', 'サバンナのコース', '干潟のコース', '銀杏のコース', '雪どけのコース', '島めぐりのコース', '大草原のコース', '鏡池のコース', '白い砂丘のコース', '頂のコース'];
/// 大会の前に見せる、コースの絵。[placeNames] と同じ並び。
const placeArts = ['garden', 'sea', 'maple', 'river', 'meadow', 'dunes', 'lake', 'isle', 'snow', 'tea', 'sunflower', 'bamboo', 'volcano', 'falls', 'lavender', 'pagoda', 'castle', 'glacier', 'canyon', 'desert', 'cliff', 'marsh', 'oni', 'links', 'pines', 'waste', 'canal', 'estuary', 'alpine', 'crater', 'birch', 'olive', 'lagoon', 'quarry', 'vine', 'cape', 'moat', 'redpine', 'stream', 'heath', 'blackwood', 'savanna', 'tidal', 'ginkgo', 'thaw', 'skerry', 'prairie', 'mirror', 'whitedune', 'crown'];
/// 0.53 までの、物語の無い大会の名前。前の結果を読むときだけ使う。
String openCup(Life l, int age, int leg) => switch (leg) { 0 => '春の開幕戦', 1 => '${_placeShort(l.openCourse(age, leg))}オープン', 2 => '${_placeShort(l.openCourse(age, leg))}選手権', _ => '年間最終戦' };
String _placeShort(int course) => switch (course) { 1 => '海風', 6 => '湖水', _ => placeNames[course].replaceFirst('のコース', '') };

/// どんな大会か。[cupNames] の番号で引く。
const _cupNotes = {
  0: '父と子の、3ホールだけの勝負',
  6: '県の高校生で、一番を決める大会',
  7: '全国の高校生が集まる、春の日本一決定戦',
  8: '高校生の日本一を決める。高校で最後の大会',
  9: 'これに受かれば、プロになれる',
  10: 'プロの1年が始まる、春でいちばん大きな大会',
  11: '日本一のプロを決める、大きな大会',
  12: 'メジャーの4つ目。招待で来た、海の向こう。知らない顔ばかり',
  13: 'その年に活躍した人だけが出る、最後の大会',
  14: '若いプロだけで争う、小さな大会',
  15: '招かれた人だけが出る、真夏の大会',
  16: '竹林で開かれる、秋の大会',
  17: '南の島へ渡って戦う、真夏の大会',
  18: '紅葉の山で開かれる、秋の大会',
};
/// 世界で戦ってきた人か。38歳の、風の世界選手権の前後の文が変わる。
bool _worldly(Life l) => l.tier == 2 || l.seasons.any((s) => s.tier == 2);
String cupNote(Life l) => l.isStory && l.year == 12 && _worldly(l) ? 'メジャーの4つ目。何度も戦った相手が、手をあげてくれた' : l.isStory ? _cupNotes[l.year]! : kindNotes[l.kind]!;

/// 大会の格ごとの、どんな大会か。
const kindNotes = {
  Kind.low: '国内ツアーをめざす人が集まる、下部の大会',
  Kind.lowEnd: '下部ツアーの、しめくくり。国内への、最後の一押し',
  Kind.home: '国内のプロが、各地を回る大会',
  Kind.crown: '日本一のプロを決める。勝てば、来年のメジャーに呼ばれる',
  Kind.homeEnd: '国内で、その年に活躍した人だけが出る',
  Kind.world: '世界を回るツアーの大会。知らない顔ばかり',
  Kind.worldEnd: '世界で、その年に活躍した人だけが出る',
  Kind.flower: 'メジャーの1つ目。花の丘で、いつも同じコース',
  Kind.rock: 'メジャーの2つ目。赤い岩の間へ、打っていく',
  Kind.hill: 'メジャーの3つ目。高原の、いちばん長い戦い',
  Kind.wind: 'メジャーの4つ目。止まない風の中で打つ',
};
const majorTag = 'メジャー', majorNames = {Kind.flower: '花の世界選手権', Kind.rock: '赤岩の世界選手権', Kind.hill: '高原の世界選手権', Kind.wind: '風の世界選手権'};

/// 物語の無い大会の名前。
String kindName(Kind k, int leg, int course) => majorNames[k] ?? switch (k) {
      Kind.low => '${_placeShort(course)}チャレンジ',
      Kind.lowEnd => '下部ツアー最終戦',
      Kind.home => leg == 0 ? '春の開幕戦' : '${_placeShort(course)}オープン',
      Kind.crown => cupNames[11],
      Kind.homeEnd => cupNames[13],
      Kind.world => '${_placeShort(course)}国際',
      _ => '世界ツアー最終戦',
    };
String cupTitle(Life l, Cup c) => c.story ? cupNames[l.storyAt(l.age)!] : kindName(c.kind, c.leg, c.course);

/// 物語の無い大会に、何がかかっているか。
String cupStake(Life l) => l.kind.major
    ? '勝てば、5年先までメジャーに出られる'
    : l.leg == legs - 1
        ? '今年の、しめくくり。賞金の順位が、ここで決まる'
        : l.kind == Kind.crown
            ? '勝てば、来年のメジャーに呼ばれる'
            : l.finalist
                ? '最終戦には、もう出られる'
                : '5位までに入ると、最終戦に出られる';
String cupName(Life l) => l.isStory ? cupNames[l.year] : cupTitle(l, l.cupAt(l.leg));

/// 結果の行（[Life.results]）の、大会の名前と歳。
String cupNameOf(Life l, int i, List<int> r) => r.length > 11 && r[7] > 0 ? kindName(l.kindOf(r), r[7] - 1, r[11]) : r.length > 7 && r[7] > 0 ? openCup(l, r[6], r[7] - 1) : cupNames[Life.yearOf(i, r)];
int cupAgeOf(int i, List<int> r) => r.length > 6 ? r[6] : years[Life.yearOf(i, r)].age;

/// 高校とプロテストの年の、大会の並び（月、名前、今の大会か、終わった大会の成績）。
List<(int, String, bool, String?)> calendarFor(Life l) => [
      for (final (m, n, y) in calendarOf(l.year, l.female)) (m, n, y == l.year, y == l.year ? null : l.results.where((r) => r.elementAtOrNull(4) == y).map(_placed).lastOrNull),
    ];

/// プロの年の [leg] 番目の、終わった大会の成績。出なかったら「休み」。
String legDone(Life l, int leg) {
  final r = l.results.where((r) => r.length > 11 && r[6] == l.age && (r[7] > 0 ? r[7] - 1 : l.storyLeg) == leg).firstOrNull;
  return r == null ? planTags[off] : _placed(r);
}
String _placed(List<int> r) => Life.yearOf(0, r) == 0 && !Life.wonOf(r) ? lostHeadline : Life.wonOf(r) ? wonHeadline(Life.yearOf(0, r)) : r[0] == missedCut ? missedHeadline : placeLabel(Life.placeOf(r));

// 年間スケジュール
const scheduleTitle = '年間スケジュール', scheduleNext = '次';
/// 予定の3つ。tour.dart の off・leave・self の並び。
const planTags = ['休み', '任せる', '打つ'];
const tierNames = ['下部ツアー', '国内ツアー', '世界ツアー'], tierNotes = ['20位までに入ると、来年は国内ツアーへ', '50位までに入ると、来年も国内ツアー', '70位までに入ると、来年も世界ツアー'];
const tierHeading = '今年、戦う場所', draftGo = 'この日程で始める', draftAuto = 'おまかせに戻す', draftStory = '節目';
const draftHow = '大会を押すと「打つ → 任せる → 休み」と替わる。\n点は世界ランキングの点、相手は強さ。';
String draftTitle(int age) => '$age歳の日程';
String draftLoad(int all, int free) => all > free ? '出すぎ。疲れが${all - free}つたまる' : all == free ? 'ちょうど、疲れずに回れる' : '疲れずに回れる。あと${free - all}つ出られる';
String draftCount(int mine, int trusted) => '打つ $mine・任せる $trusted';
const loadTwice = '移動が長く、2つ分つかれる', restedText = '前の大会を休んで、体が軽い', digestHeading = '任せた大会';
const calledNews = '海の向こうから、メジャーの招待状が届いた', worldNews = '世界ランキングで、世界ツアーに出られる位置にいる';
/// 年の初めの、去年のふり返り。
String draftNews(Life l) {
  final s = l.seasons.lastOrNull;
  if (s == null) return 'プロの1年目。まずは下部ツアーから、国内をめざす';
  if (s.age == Life.hurtAge) return '手首を痛めて、27歳の1年は出られなかった。${l.tier == 0 ? '下部から、やり直す' : ''}';
  return '去年は${tierNames[s.tier]}で${s.rank}位${s.wins > 0 ? '、${s.wins}勝' : ''}。${l.called ? calledNews : l.tiersOpen.contains(2) && l.tier < 2 ? worldNews : s.seat && !l.seat && s.tier == 1 ? '今年は、下部ツアーから' : s.tier == 0 && l.seat ? '今年から、国内ツアーに出られる' : ''}';
}
const worldHeading = '世界ランキング';
String worldLabel(int rank) => rank > 200 ? '圏外' : rankLabel(rank);
/// 日程を組むときの手がかり：優勝の賞金・世界ランキングの点・相手の力。
String cupHints(Life l, Cup c) => ['優勝${yen((c.kind.purse * .2).round())}', '点${c.kind.points}', '相手${l.cupLevel(c)}'].join(separator);

/// 今年の [i] 番目の大会の前にいるとした人生。自分で出ない大会なら null。
Life? cupOn(Life l, int i) {
  final year = l.tour ? (i == l.storyLeg ? l.storyAt(l.age)! : l.year) : calendarOf(l.year, l.female)[i].$3;
  return year == null ? null : l.on(year, i);
}

/// 自分で打たない大会。
String sideCup(String name) => name.endsWith('次') ? '$nameテスト' : name;
const sideNote = '話の中で進む。自分では打たない';

/// 12の大会の月と、大会の前にホームで過ごす月（何番目か → 月）。男子と女子。
const _cupMonths = [[4, 4, 5, 5, 6, 7, 8, 9, 10, 10, 11, 12], [3, 4, 5, 6, 7, 8, 8, 9, 10, 10, 11, 11]];
const _homeMonths = [{0: [3], 3: [5], 6: [8], 10: [11]}, {0: [2], 3: [6], 4: [7], 7: [9]}];
int legMonth(Life l, int leg) => _cupMonths[l.female ? 1 : 0][leg];

/// 次の大会までの、ホームで過ごす月。プロの年は、4つ。
List<int> monthsOf(Life l) {
  if (l.tour) return _homeMonths[l.female ? 1 : 0][l.leg] ?? const [];
  if (l.year == 0) return const [];
  final to = calendarFor(l).firstWhere((c) => c.$3).$1;
  return l.year == 6 ? const [5] : [for (var k = 3; k > 0; k--) (to - k + 11) % 12 + 1];
}
int cupMonthOf(Life l) => l.tour ? legMonth(l, l.leg) : calendarFor(l).firstWhere((c) => c.$3).$1;
const autoLabel = '任せる', passLabel = '出ない';
const goSelf = '自分で打つ', autoNote = '力は伸びにくい', passNote = '次の大会へ進む';
const autoDone = '任せた大会。最後の3ホールも、キャディと回った';
String tiringText(int tired) => tired >= Life.tiredMax ? '疲れがいっぱい。出ると、けがをする' : '出ると、疲れが1つたまる（今 $tired／${Life.tiredMax}）';
String _cupAfter(Life l, int champion) => l.finale
    ? '最後のパットを拾い上げて、帽子を取った。'
    : l.year == 0
        ? champion == 0 ? '父は帽子を取って、しばらく旗を見ていた。' : '父は笑って、ジュースを買ってくれた。'
        : l.year == 9
            ? '4日間が終わった。合格だ。来年から、プロになる。'
            : factOf(l) ?? (l.year == 12 && l.isStory && champion != 0
                ? _worldly(l) ? '帽子を取って、相手と握手した。「また来年」と、向こうの言葉で言えた。' : '海の向こうの風は、最後まで読めなかった。それでも、来てよかった。'
                : champion == 0
                ? 'カップは、思ったより軽かった。'
                : champion == 1
                    ? '${l.foeName}が、最後のパットを沈めた。'
                    : '優勝したのは、ちがう組の選手だった。');

/// 終わったばかりの大会を、これまでの自分の成績と並べた1つ。めずらしいことほど先。何も無ければ null。
String? factOf(Life l) {
  if (l.results.isEmpty) return null;
  final all = l.results, r = all.last, before = all.sublist(0, all.length - 1), won = Life.wonOf(r), place = Life.placeOf(r);
  int age(List<int> r) => cupAgeOf(0, r);
  final last = before.where(Life.wonOf).lastOrNull, dry = last == null ? 0 : age(r) - age(last);
  final gap = l.start.length < 3 ? 0 : l.start[0] - l.start.skip(1).reduce(min);
  int run(bool Function(List<int>) ok) => all.reversed.takeWhile(ok).length;
  if (won) {
    final wins = all.where(Life.wonOf).length, here = all.where((o) => Life.wonOf(o) && l.courseIn(o) == l.courseIn(r)).length, streak = run(Life.wonOf);
    final buddy = l.use.take(5).where((id) => l.nicks.containsKey(id) && (l.feats[id]?[1] ?? 0) % 5 == 0).firstOrNull;
    final kind = l.tour && r.length > 10 ? l.kindOf(r) : null, majors = l.majorWins;
    if (kind != null && kind.major && majors[kind] == 1) {
      final kinds = majors.values.where((n) => n > 0).length;
      if (kinds == 4) return '4つ目のメジャーを取った。これで、全部そろった。';
      return kinds == 1 ? '初めてのメジャー優勝。海の向こうの新聞に、自分の名前がのった。' : 'ちがうメジャーで、また勝った。そろえるまで、あと${4 - kinds}つ。';
    }
    if (kind == Kind.world && !before.any((o) => o.length > 10 && Life.wonOf(o) && l.kindOf(o) == kind)) return '世界ツアーで、初めての優勝。日本から、電話が鳴りやまない。';
    if (last == null) return '初めての優勝。カップを、しばらく手から放せなかった。';
    if (streak > 2) return '$streak大会続けての優勝。記者の数が、朝から増えていた。';
    if (dry > 1) return '$dry年ぶりの優勝。忘れかけていた重さだった。';
    if (gap > 2) return '$gap打差を、最後の3ホールでひっくり返した。';
    if (buddy != null) return '「${l.gearName(buddy)}」と取った、${l.feats[buddy]![1]}つ目の優勝。';
    if (wins % 5 == 0) return 'これで$wins勝目。最初の1つを、まだ覚えている。';
    if (here > 1) return 'このコースで勝つのは、$here回目。18番の旗が、手をふって見えた。';
    if (streak == 2) return '続けての優勝。前より、落ち着いて握手ができた。';
    return null;
  }
  final top = run((o) => Life.placeOf(o) < 6 && o[0] != missedCut), pond = l.slips[0] < 1 ? -1 : l.holes.indexWhere((h) => (l.ponds[h] ?? 0) > 1);
  if (gap < 0) return '首位で迎えた最後の3ホールで、逃した。帰りの車で、何度も打ち直した。';
  if (place == 2 && before.isNotEmpty && Life.placeOf(before.last) == 2) return 'また、2位だった。銀のカップだけが、増えていく。';
  if (l.ending.length > 1 && l.ending[0] - l.ending.reduce(min) == 1) return 'あと1打、届かなかった。どの1打だったかは、分かっている。';
  if (pond >= 0) return '${playedHoles(l)[pond]}で、また池に入れた。このホールでは、これで${l.ponds[l.holes[pond]]}回目。';
  if (top > 2) return 'これで$top大会続けて、5位まで。優勝の背中は、見えている。';
  if (dry > 2) return '最後に優勝してから、$dry年。練習場の灯りが消えるまで、打った。';
  return null;
}

/// 次の大会を、これまでの自分の成績と並べた1行。
String? hopeOf(Life l) {
  final all = l.results.where((r) => r.length > 8).toList(), duel = [for (final r in all.reversed) if (r[8] == l.foe && r[0] != r[1]) r[0] < r[1]];
  final here = all.where((r) => l.courseIn(r) == l.course), won = here.where(Life.wonOf).lastOrNull, wet = l.holes.indexWhere((h) => (l.ponds[h] ?? 0) > 1), run = l.results.reversed.takeWhile(Life.wonOf).length;
  final same = duel.isEmpty ? 0 : duel.takeWhile((w) => w == duel.first).length, place = placeNames[l.course];
  if (run > 1) return '$run大会続けて優勝している。次は、みんなが止めに来る';
  if (won != null) return '次の$placeは、${cupAgeOf(0, won)}歳のときに優勝した場所';
  if (same > 2) return duel.first ? '${l.foeName}に、$same連勝中。次も、同じ組だ' : '${l.foeName}に、$same連敗中。次も、同じ組だ';
  if (wet >= 0) return '次の${wet + 16}番は、これまで${l.ponds[l.holes[wet]]}回、池に入れたホール';
  if (here.isNotEmpty) return '次の$placeは、前に${_placed(here.last)}だった場所';
  return null;
}

/// 物語の無い大会での、相手の言葉。声があるように、物語の大会の言葉から拾う。
final openTalks = {
  2: {...foeTalks[6]!, 'bad': foeTalks[8]!['bad']!, 'own': foeTalks[10]!['own']!, 'oops': foeTalks[10]!['oops']!},
  3: {...foeTalks[16]!, 'good': foeTalks[9]!['good']!, 'oops': foeTalks[9]!['oops']!},
  4: {...foeTalks[7]!},
  5: {...foeTalks[16]!, 'good': foeTalks[14]!['good']!, 'bad': foeTalks[14]!['bad']!},
  6: {'good': foeTalks[17]!['good']!, 'bad': foeTalks[15]!['bad']!, 'own': foeTalks[11]!['own']!, 'oops': foeTalks[11]!['oops']!, 'last': foeTalks[7]!['last']!},
  7: {...foeTalks[12]!, 'bad': foeTalks[8]!['bad']!, 'oops': foeTalks[10]!['oops']!, 'last': foeTalks[6]!['last']!},
};
String ageLabel(int age) => '$age歳';
String monthLabel(int month) => '$month月';

/// その年の、大会の並び。月、名前、自分で打つ大会なら years の番号。高校・プロテスト・ツアーの、実際の時期に合わせてある。
/// プロテストとツアーは、男子と女子で時期が違う。
List<(int, String, int?)> calendarOf(int year, bool female) => year < 9
    ? const [(4, '親子勝負', 0), (6, '県予選', 6), (11, '地区大会', null), (3, '春の全国', 7), (8, '夏の全国', 8)]
    : year == 9
        ? female
            ? const [(8, '1次', null), (10, '2次', null), (11, '最終', 9), (12, '予選会', null)]
            : const [(6, '1次', null), (7, '2次', null), (9, '最終', 9), (12, '予選会', null)]
        : year > 13
            // 若いプロの1年。まだ小さな大会が中心
            ? [(female ? 3 : 4, '開幕戦', null), if (year == 15 || year == 17) (8, year == 15 ? '招待' : '南の島', year) else (9, year == 14 ? '新人大会' : year == 16 ? '竹林' : '紅葉の山', year), (10, '日本一', null), (female ? 11 : 12, '最終戦', null)]
        : female
            ? const [(3, '開幕戦', 10), (8, '世界', 12), (10, '日本一', 11), (11, '最終戦', 13)]
            : const [(4, '開幕戦', 10), (7, '世界', 12), (10, '日本一', 11), (12, '最終戦', 13)];
String schoolLabel(int age) => age < 13 ? '小学生' : age < 16 ? '中学生' : age < 19 ? '高校生' : age < 20 ? 'プロ志望' : 'プロ';
const foeHeading = '相手';
const foeHot = '続けての優勝を聞いて、腕を上げてきた';
String duelLabel(int won, int lost) => won + lost == 0 ? '初めて戦う' : '$won勝$lost敗';
const goCup = '大会へ';
/// 開いたばかりのものの案内。題と、何をするものか。[Guide] と同じ並び。
const guideTexts = [
  ('まず、練習場で打つ', '打った球のとおりに、能力が伸びる。3球のあとは、もう1球か、やめるか'),
  ('店が開いた', 'クラブや練習道具が買える。使うほど、手になじんで強くなる'),
  ('持ち味をめざそう', '3つの能力がそろうと、自分だけの強みになる'),
];

/// 調子のことば。いい順に3つ。ふつうなら空。
String formText(double form) => form > .45 ? '絶好調' : form < -.45 ? '不調' : '';
String foeFormText(Life l) => l.foeForm > .45 ? '今年は絶好調。いつもより手ごわい' : l.foeForm < -.45 ? '今年は調子を落としている' : '';
const mendText = '前に負けたところを、直してきた';
const standHeading = '同い年のライバル', shapeTexts = ['', 'けがで休み', 'けがから復帰', '引退'];
String peerLine(Peer p) => p.rank == null ? shapeTexts[p.shape.index] : [if (p.wins > 0) '${p.wins}勝', p.shape == Shape.back ? shapeTexts[p.shape.index] : formText(p.form)].where((t) => t.isNotEmpty).join(separator);
/// 3人の順位を1行で。引退した人は出さない。
String peersLine(List<Peer> all) => [for (final p in all) if (p.shape != Shape.gone) '${foeNames[p.foe]} ${p.rank == null ? shapeTexts[1] : rankLabel(p.rank!)}'].join(separator);
/// 3人の知らせ。無ければ null。
String? peerNews(Life l) {
  if (!l.tour || l.age < 21) return null;
  final all = l.peersIn(l.age);
  if (l.leg == 3) {
    for (final p in all) {
      final n = foeNames[p.foe];
      if (p.shape == Shape.hurt) return '$nが、けがで今年は休んでいる。ロッカーに、名札だけ残っていた';
      if (p.shape == Shape.back) return '$nが、けがから1年ぶりに帰ってきた。最初の1球を、みんなが見ていた';
      if (p.shape == Shape.gone && l.shapeOf(p.foe, l.age - 1) != Shape.gone) return '$nが、去年で引退した。最後の球を、子どもにわたしたらしい';
    }
  }
  final top = all.first;
  if (l.leg > 3 && l.tier != 1) return top.rank == null ? null : '${foeNames[top.foe]}は、国内で賞金の${top.rank}位にいるらしい';
  if (l.leg > 3 && top.rank != null && top.rank! < 6) return top.rank! < l.money ? '${foeNames[top.foe]}が、賞金の${top.rank}位を走っている。こちらは${l.money}位' : '${foeNames[top.foe]}が、賞金の${top.rank}位。すぐうしろにいる';
  return null;
}

/// 攻略帳
const bookTitle = '攻略帳', bookEmpty = '自分で打ったホールが、ここに残る', bookHow = '回るたびに、メモが1つ増える。3回で全部そろい、キャディの読みも当たりやすくなる。子にも渡せる';
const bookMore = 'もう1回で、次のメモ';
String bookLine(int n, int best, int ponds) => ['$n回', if (best > 0) '最高$best打', if (ponds > 0) '池$ponds回'].join(separator);
String bookHole(int k, int par) => '${k + 16}番　パー$par';
const _noteWhat = ['池', '砂', '林'], _noteWhere = ['奥', '手前', '右', '左'];
/// [hole] のメモ。1回目で1打目、2回目でグリーンのまわり、3回目で傾き（tool/golf/notes.js が作った表を読む）。
List<String> notesOf(int hole, int times) {
  final [_, tee, near, tilt] = holeNotes[hole];
  return [
    switch (tee) {
      0 => '手前に池。大きめのクラブで',
      1 => '手前に砂。短いと、つかまる',
      2 => '手前はあいている。短くても平気',
      9 => '広い。思いきり飛ばせる',
      10 => '両側がせまい。短いクラブも手',
      < 6 => '左に${_noteWhat[tee - 3]}。右寄りが安全',
      _ => '右に${_noteWhat[tee - 6]}。左寄りが安全',
    },
    near < 0 ? '旗のまわりは、どこでも打てる' : '${_noteWhere[near ~/ 100]}に${_noteWhat[near ~/ 10 % 10]}。外すなら${_noteWhere[near % 10]}',
    const ['グリーンは、手前から奥へ下る', 'グリーンは、奥から手前へ下る', 'グリーンは、左から右へ下る', 'グリーンは、右から左へ下る', 'グリーンは、ほとんど平ら'][tilt],
  ].take(times).toList();
}
String weakText(Life l) => '苦手：${partTexts[l.foeWeak.index]}';

// 大会の作戦と、最後の3ホールの前の順位表
const _caddies = ['沢田', '大西', '倉田'];
String caddieName(Life l) => l.year < 9 ? 'キャディ' : _caddies[(l.gen - 1) % 3];
String cupLength(int days) => '$days日間・${days * 18}ホール　${crowd + 2}人';
const planTitle = 'どう回る？';
const planText = '自分で打つのは、最後の3ホール。そこまでの打数は、回り方と能力で決まる。';
/// コースごとの性格（[placeNames] と同じ並び）。
const courseTexts = ['小さなグリーンのまわりで、差がつく', '広くて長い。遠くへ飛ぶほど、楽になる', '木が、両側から迫る。まっすぐが、いちばん効く', '小川が、グリーンのすぐ前を横切る', '道が広い。思い切り振っていい', '風が止まない。低く、まっすぐ', '池だらけ。外したら、終わり', '白い砂に囲まれた、小さなグリーン', '冷えた球は飛ばない。長い力がいる', '茶の木に囲まれた、段々の丘。寄せがものをいう', '道が広い。遠くへ飛ばした人が、楽になる', '竹が、両側から迫る。まっすぐ以外は、出られない', '黒い砂と、湯気の立つ池。長くて、休む所が無い', '谷の底を、細い道が続く。曲げたら、水の中', '花の丘を、ぬって進む。グリーンの手前で、差がつく', '赤い葉の林が、すぐ横にある。まっすぐ打つ人のコース', '深い砂が、いくつも口を開けている。出し方で決まる', '氷の浮いた池が、口を開けている。正確さがいる', '谷がまっすぐ続く。遠くへ飛ばした人が、先に見える', '道の外は、全部砂。飛ばして、道に残す', '風の強い崖の上。海の裂け目を、何度も越える', '短い芝が、水に切られた島になっている。届かせる場所を選ぶ', '林がすぐ横まで迫る。細い道の先に、岩の上の小さなグリーン', '人の背より深い、砂の落とし穴。風と小川も敵になる', 'つつじの咲く松林。池と小川が、グリーンを守る', '砂の海に、芝の島。届く所へ、正しく置いていく', '最後まで、横に水がある。逃げれば、砂が待つ', '川が海へ出る、湿った芝。池の向こうに、小さなグリーン', '雪の峰を見上げる丘。打ち下ろしと、谷ごえが続く', '火山の湖と、黒い砂。ふちに沿って、細く打つ', '白い幹のあいだを、まっすぐ抜ける', '海を見下ろす丘。高いグリーンの手前が、深い砂', '浅い海に囲まれた、小さなグリーン。届いて、止める', '深い穴の向こうへ、思い切り打つ', '畑のあいだの短い道。砂に囲まれたグリーンを狙う', '海へ突き出た芝。風が止まない', '城の堀が、グリーンの前を横切る', '人の背ほどの、あごの高い砂。出し方で決まる', '沢を何度もわたる。最後は、滝の前へ', 'むらさきの荒れ野。はじめの1打で、帯を越える', '木のろうか。曲げたら、出すだけになる', 'かわいた広い野。長くて、木かげが遠い', '潮の引いた水べ。外していい側は、いつも片方だけ', '黄色い並木の細い道。曲がり角を、正しく打つ', '冷たい水が流れる春の谷。上りが長い', '海を越えて、島から島へ打つ', '木が1本も無い。風と、草の中の砂だけ', '塔をうつす静かな池。グリーンは、水のすぐそば', '砂の丘のあいだを、ぬって進む', '長さも、水も、砂も、せまさもある。いちばん強い人の場所'];
/// 難しいコース（予定に印が付く）。
const hardCourses = {20, 21, 22, 23, 24, 25, 26, 31, 32, 33, 36, 38, 41, 42, 43, 47, 49}, hardTag = '難コース';
/// 作戦の名前と、どんな回り方か。[Power] と同じ並び。
const planShort = ['飛ばす', '外さない', '寄せで粘る'];
const planTexts = [('長いホールで攻める', '飛ばして稼ぐ。日によって、ばらつく'), ('道を外さない', '大きく崩れない。毎日、同じように'), ('寄せで粘る', '外しても、旗のそばで取り返す')];
const planFits = 'コース向き', planStyle = '自分の型';
String adviceText(Life l) => '${caddieName(l)}「${const ['ここは、飛ばした人が勝ちます', '曲げなければ、勝てます', '寄せで、差がつきます'][l.advice.index]}」';
const noSeatText = '国内の権利が無く、予選会から出る。少し不利になる';
String boardTitle(Life l) => l.cut == null ? (l.dayCount < 3 ? '2日目、残り3ホール' : '最終日、残り3ホール') : '2日目、残り3ホール';
String totalLabel(int over) => over > 0 ? '通算$overオーバー' : over < 0 ? '通算${-over}アンダー' : '通算パーと同じ';
String scoreOf(int over) => over == missedCut ? '予選落ち' : over > 0 ? '+$over' : over < 0 ? '−${-over}' : '0';
String gapText(int place, int me, int best) => me < best ? '首位。2位と${best - me}打差' : me == best ? '首位で並んでいる' : '$place位。首位と${me - best}打差';
String cutText(int me, int line) => '予選通過は、${scoreOf(line)}まで。${me > line ? 'あと${me - line}打、縮めたい。\n落ちれば、賞金は無い。' : 'ちょうど線の上。\n1打でも落とせば、賞金は無い。'}';
const dayHeads = ['1日目', '2日目', '3日目', '4日目'];
const untilHole = '15番まで';
const goLast = '最後の3ホールへ', goCutHoles = '予選通過をかけた3ホールへ';
const missedHeadline = '予選落ち';
const finalsHeading = '最終の順位表', prizeHeading = '賞金', rankHeading = '賞金の順位';
String yen(int man) => man >= 10000 && man % 10000 == 0 ? '${man ~/ 10000}億円' : man >= 10000 ? '${man ~/ 10000}億${man % 10000}万円' : '$man万円';
String netText(int man) => '税・遠征・家族の分を引いて、所持金に ${yen(man)}';
String earnedText(int man) => '今年の合計　${yen(man)}';
String moneyText(Life l) {
  final rank = l.money, line = l.seatLine, up = const ['国内ツアーへ上がれる', '国内ツアーに残れる', '世界ツアーに残れる'][l.tier];
  return rank <= line ? '来年、$up位置にいる' : '来年$up$line位まで、あと${rank - line}つ';
}
String moneyNow(Life l) => '${tierNames[l.tier]}　賞金の順位 ${l.money}位（${yen(l.earned)}）';
String totalLine(int mine, int theirs, String foe) => 'あなた ${scoreOf(mine)}　$foe ${scoreOf(theirs)}';
String cutAfter(bool missed) => missed ? '2日目で落ちた。荷物をまとめて、駐車場へ歩いた。' : '線の内側に残って、4日目まで打った。';

// プロの、間の年の成績
const seasonTitle = '1年ごとの成績', historyTitle = 'あゆみ', cupsHeading = '出た大会', noCups = 'まだ、大会に出ていない';
const seasonHeads = ['', '試合', '優勝', '賞金', '世界'];
const tierShort = ['下部', '国内', '世界'];
String rankLabel(int n) => '$n位';
const seasonHow = '下部ツアーで20位まで、国内ツアーで50位までに入ると、次の年は国内ツアーに出られる。\n世界ランキングの50位までに入ると、世界ツアーとメジャーに出られる。';
String endTour(int wins, int world) => 'プロの通算は$wins勝${world > 0 ? '。世界ランキングは最高$world位' : ''}';
String endMajors(int won, int kinds) => kinds > 3 ? 'メジャー$won勝。4つとも勝った' : 'メジャー$won勝';
String winsLabel(int n) => '$n勝';
const majorsHeading = 'メジャー4つ', majorsHow = '4つとも勝てば、世界で数人だけの記録になる', majorsDone = '4つとも勝った。世界で数人だけの記録';
String resumeCup(int holes) => holes < 3 ? '大会に戻る（あと${3 - holes}ホール）' : '大会に戻る（延長戦）';
const courseLoading = 'コースへ向かっています';
const courseFailed = 'コースを開けませんでした。';
const retryLabel = 'もう一度', backLabel = '戻る';

// 大会のあと
/// 最初の年は、父との遊びの勝負。
String wonHeadline(int year) => year == 0 ? '勝った' : year == 9 ? '1位で合格' : '優勝';
const lostHeadline = '負けた';
const youLabel = 'あなた';
String scoreLine(int mine, int theirs, String foe) => 'あなた $mine打　$foe $theirs打';
const continueLabel = '次へ';
// 練習場と記録
const practiceLabel = '練習場', recordsLabel = '記録';
const practiceText = '5球打って、旗までの残りを足す。少ないほど上手い。';
/// 種目ごとの、名前と説明。
const drillTexts = {
  'near': ('旗に寄せる', '短い芝から。1球ごとに遠くなる'),
  'out': ('深い芝と砂から出す', '芝に埋まった球と、砂の「目玉」'),
};
String drillBest(double? sum) => sum == null ? 'まだ打っていない' : '自己ベスト　合計${sum.toStringAsFixed(1)}ヤード';
const shelfHeading = 'カップの棚', bestHeading = '自己ベスト', courseHeading = 'コースごとの、いちばん良い3ホール';
const bestTexts = ['いちばん飛んだ1打', 'いちばん寄った1打'];
String yardsLabel(num yards) => '$yardsヤード';
const directIn = '直接、入った';
const notYet = 'まだ無い';
String overLabel(int over) => over > 0 ? '+$over' : over < 0 ? '−${-over}' : 'パーと同じ';
String cupsBy(String name, int times) => times > 1 ? '$name　$times回' : name;
/// 出かけた先の出来事。選んだ答えで、伸びるものが決まる。
class Scene {
  const Scene(this.title, this.text, this.choices, [this.echo]);

  /// [text] の {} の所に、[echo] の一言（前の勝ち負けや、選んだことで変わる）が入る。
  final String title, text;
  final List<Choice> choices;
  final String Function(Life)? echo;
}

class Choice {
  const Choice(this.power, this.say, this.after);
  final Power power;
  final String say, after;
}

/// 会話の場面の書き方：段落の頭に「名前：」。1段落ずつ、押して進む。名前と顔の絵。無い段落は、語り。
const faces = {'自分': 'hero', '父': 'father', '氷室': 'rival', '氷室の父': 'rival_old', '母': 'elder_f', '天野': 'amano', '先生': 'coach', '黒瀬': 'kurose'};
List<(String?, String)> beatsOf(String text) => [
      for (final p in text.split('\n\n'))
        if (faces.keys.where((n) => p.startsWith('$n：')).firstOrNull case final who?) (who, p.substring(who.length + 1)) else (null, p),
    ];
/// 話す人の顔。2代目からの父は、年を取った前の主人公。子が43歳からは、70代の顔。
String faceOf(String who, Life l) => who == '父' && l.gen > 1 ? (l.year == 13 ? 'daichi_old' : 'elder') : faces[who]!;
const skipLabel = 'とばす';

/// 節目の会話。歳（years の番号）と、大会の前か（false）あとか（true）で引く。見出し、絵、文。3〜6回押せば終わる長さにする。
const _tales = <(int, bool), (String, String, String)>{
  (0, false): ('約束', 'spring', '物置で、古い紙を見つけた。\n「プロ最終テスト」。18番に、赤い丸が付いている。\n\n自分：父さん、プロのテスト、受けてたの？\n\n父：最後の30センチを外して、落ちた。それだけだ。\n\n自分：……30センチを？\n\n父：3ホールだけ、勝負だ。\n終わったら、1つだけ教える。'),
  (0, true): ('1つだけ', 'home', '父：約束だ。1つだけ教える。\n\n父：外したんじゃない。\n外れるように、打った。\n\n自分：……わざと？　なんで？\n\n父：1つだけ、と言ったろう。\n\n紙のすみに、同じ組で回った人の名前があった。\n「氷室」'),
  (6, false): ('氷室', 'woods', '6月、雨の県予選。\n同じ組の胸の札に、「氷室」と書いてある。\n\n氷室：うちの父と、そっちのお父さん、同じ日にテストを受けてる。\n\n氷室：うちの父だけ受かって、3年でやめた。\n勝った気がしない、って。\n\n自分：……わざとだったら、どうする？\n\n氷室：譲られた勝ちは、いらない。\n球で、見せて。'),
  (9, true): ('合格', 'pass', '結果の紙を、指でたどった。\n自分の名前と、氷室の名前があった。\n\n自分：父さん。受かったよ。\n\n父：……そうか。ちゃんと、食べろよ。\n\n電話の向こうで、父が鼻をすすった。\n\n氷室：これからは、毎週いっしょだね。\n負けないけど。'),
  (15, true): ('先生の手帳', 'inn', '高校の先生が、古い手帳を持ってきた。\n父がテストを受けた日のページだ。\n\n先生：あの朝、病院から知らせが来たんだよ。\n\n「無事に生まれました。2人とも、元気です」\n\n先生：うれしくて、泣いてたよ。\nその日の、最後の30センチだ。\n\n自分：……じゃあ、どうして。\n\n先生：それは、お父さんに聞きなさい。'),
  (18, true): ('18番', 'home', '大会のあと、だれもいない18番に、父が来た。\n\n自分：もう、教えてよ。どうして外したの？\n\n父：プロになれば、1年の半分は家にいない。\n生まれたばかりの顔を見たら、それが怖くなった。\n\n父が、30センチの所に球を置いた。\n25年ごしの1打は、ことん、と入った。\n\n父：……入ったな。'),
  (13, false): ('最後の年', 'family', '2年前の夏。70歳の父が、プロの1次テストを受けた。\nかばんは、自分が持った。\n\n最後の18番。残りは、30センチ。\n父は、迷わずに打った。\n\n父：受からなかったが、楽しかった。\nおまえが、やめなかったからな。\n\n今年で、終わりにする。\n最後の大会は、氷室と同じ組になった。\n\n氷室：最後まで、手は抜かないよ。'),
  (13, true): ('30センチ', 'snow', '最後のグリーンに、10歳の子が走ってきた。\n「ねえ、30センチって、何？」\n\n自分：長い話だよ。\n……でも、全部話す。\n\n子どもが、30センチの所に球を置いて、打った。\n外れた。\n「もう1回！」\n\n父：……そっくりだ。'),
};

/// 2代目から。父は、前の主人公。相手は、氷室・天野・黒瀬の子。
const _heirTales = <(int, bool), (String, String, String)>{
  (0, false): ('ゆずられた打席', 'spring', '練習場の壁に、昔の父の名前が、小さく残っている。\n「プロの子なのに」と言われるのには、もう慣れた。\n\n自分：ねえ。どう打てば、勝てる？\n\n父：どう、打ちたい？\n\n父は、いつもそれしか言わない。\n\n父：よし。3ホールだけ、勝負してみるか。'),
  (6, false): ('もう1人の氷室', 'woods', '6月、雨の県予選。\n同じ組の胸の札に、「氷室」と書いてある。\n父から、何度も聞いた名字だ。\n\n{}\n\n自分：親の話は、いいよ。\n\n氷室：うん。今日は、自分の分で勝つ。'),
  (9, true): ('留守番電話', 'pass', '結果の紙に、自分の名前があった。\n\n家からの留守番電話は、5秒だけ。\n息の音と、ひと言。\n\n父：……いつもどおりで。\n\n氷室：うちも、それしか入ってなかった。'),
  (11, true): ('古い手帳', 'bench', '実家の物置で、父の古い手帳を見つけた。\n「もう、だめかもしれない」。1行だけ、書いてある。\n\n自分：……これ、父さんの？\n\n父：捨てたと、思ってた。\n\n自分：1度も、言わなかったよね。\n\n父：言ったら、おまえが怖くなるだろう。'),
  (13, false): ('最後の年', 'campus', '2日目で落ちる週のほうが、多くなった。\n今年で、終わりにする。\n\n自分：どうして、1度も教えてくれなかったの？\n\n父：自分の打ち方を、見つけてほしかったからだよ。\n\n30年近くたって、やっと聞けた。\n\n氷室：最後は、同じ組で頼んだから。'),
  (13, true): ('2つのいす', 'snow', '最後の日の夕方。グリーンの横に、いすが2つ残っていた。\n父と、氷室の親だった。\n\n父：……長い間、よく打ったね。\n\n自分：うん。楽しかった。\n\nその前を、10歳の子が走ってきた。'),
};

/// いまの節目の会話（見出し、絵、文）。無い大会なら null。
(String, String, String)? taleOf(Life l) {
  final t = (l.gen > 1 ? _heirTales : _tales)[(l.year, l.past)];
  if (t == null) return null;
  final p = l.elders.lastOrNull, words = p == null || p.won == p.lost ? '氷室：うちの親とは、引き分けだったって。' : p.won > p.lost ? '氷室：うちの親、そっちに勝ち越せないまま引退した。' : '氷室：うちの親が、勝ち越した相手の子だよね。';
  return (t.$1, t.$2, say(t.$3.replaceAll('{}', words), l));
}

/// 節目の無い月に、ホームに出る1行。
String newsOf(Life l) {
  if (l.slot == 0 && l.leg == 0 && l.tour) {
    return draftNews(l);
  }
  if (l.slot == 0) {
    if (peerNews(l) ?? hopeOf(l) case final t?) return t;
  }
  final lines = [
    ..._news[l.stage],
    if (l.foe == rivalFoe) ...['氷室は、朝いちばん早く来て、いちばん遅く帰るらしい', '氷室が、となりの町の大会で優勝した'],
    if (l.foe == 4) ...['天野から、短い手紙が来た。「次、同じ組だね！」', '天野が、テレビで笑いながら池に入れていた'],
    if (l.foe == 3 && l.age < 23) ...['黒瀬は、駐車場で毎晩パットをしている', '黒瀬が、50センチを外して、頭をかいていた'],
  ];
  return say(lines[(l.age * 5 + l.leg * 3 + l.slot) % lines.length], l);
}
const _news = [
  ['父が、庭の網を新しくしてくれた', '練習場の人が、帰りに球を1かご、おまけしてくれた', 'テストの点数は、見なかったことにした', '日が長くなって、もう1かご打てる'],
  ['家から、米が届いた', '宿の駐車場で、日が暮れるまで転がした', '新しい手ぶくろは、3日で穴があいた', '知らない人に、名前を呼ばれた'],
  ['子どもが、旗の絵をかいてくれた', '若い選手に、サインをたのまれた', '家の前の道で、近所の人が手をふってくれた', '朝の練習場に、いつもの顔がそろっている'],
];

/// 空もよう。名前と、打ち方がどう変わるか。
const skyTexts = {
  'noon': ('晴れ', ''),
  'dawn': ('朝', '芝がぬれて、転がりにくい'),
  'dusk': ('夕方', '芝が乾いて、よく転がる'),
  'rain': ('雨', '球が、ほとんど転がらない'),
  'snow': ('雪', '芝が凍って、よく転がる'),
  'wind': ('強い風', '低い球は、流されにくい'),
};
String skyLabel(String sky) => skyTexts[sky]!.$2.isEmpty ? skyTexts[sky]!.$1 : '${skyTexts[sky]!.$1}　${skyTexts[sky]!.$2}';

/// 順位表に並ぶ、ほかの選手。実在の選手の名前にしない。
const rivalNames = ['榎本', '長瀬', '滝口', '三枝', '日下', '柏木', '鳴海', '瀬戸', '五十嵐', '小暮'];
/// 海の向こうの大会に出る人。実在の選手と重ならないように、作った名前。
const worldNames = [
  'アルベック', 'バルドーニ', 'カルヴェス', 'ドルンハイム', 'エスケリン', 'フェルドマ', 'ガロヴィッチ', 'ホルムベル', 'イバレス', 'ヨンソール', //
  'カスティーロ', 'ラングヴェル', 'マルケッサ', 'ノルドバリ', 'オブライアス', 'ペトロッシ', 'クインタス', 'ロッセリーノ', 'サンドヴァル', 'タルコフ', //
  'ウルリケン', 'ヴァンデルー', 'ウィンスレイ', 'ヤンコヴァ', 'ザンブラーノ', 'アッシュコム', 'ベルナーク', 'コルデーロ', 'ダルグリフ', 'エルナンド', //
  'フォークナス', 'グリムステッド', 'ハヴェルカ', 'イングラス', 'キルバーン', 'レンドール', 'モンタルヴォ', 'ネスビット', 'オルソーネ', 'パルヴィ', //
];
/// 大会に出る、ほかの大勢。[rivalNames] と相手の名前は入れない。
const crowdNames = [
  '青木', '秋山', '浅野', '東', '安部', '荒井', '有田', '安藤', '飯島', '池上', '石黒', '石原', '市川', '伊原', '今井', '岩田', '上野', '植村', '内山', '江口', //
  '大島', '大塚', '大野', '岡本', '小川', '奥田', '尾形', '落合', '小野', '梶原', '片山', '金子', '川上', '川端', '河合', '神田', '菊地', '北川', '木下', '久保', //
  '熊谷', '栗原', '黒木', '桑原', '小池', '河野', '小島', '小西', '小山', '近藤', '斉藤', '坂口', '坂本', '佐野', '沢村', '塩田', '篠原', '柴田', '島田', '清水', //
  '白石', '杉山', '須藤', '関口', '高木', '高野', '滝沢', '竹内', '武田', '田島', '立花', '谷口', '田村', '千葉', '津田', '土屋', '寺田', '戸田', '富田', '内藤', //
  '中川', '永井', '中島', '中西', '中野', '成田', '西川', '西田', '野口', '野村', '橋本', '長谷', '服部', '花田', '浜田', '早川', '原田', '東山', '平田', '広瀬', //
  '福島', '藤井', '藤原', '古川', '星野', '堀', '本田', '前川', '牧野', '松下', '松田', '丸山', '三浦', '水野', '宮崎', '村田', '森田', '矢野', '山口', '横山',
];
String placeLabel(int place) => '$place位';
String championLabel(String name) => '優勝は、$name';

/// 試合の中の相手のひと言。年ごとに、1大会で1度ずつ。
/// good 自分が寄せた、bad 自分が池に入れた、own 相手が寄せた、oops 相手が失敗した、last 最後のホールのはじめ。
/// 女子の人生でも同じ文を使うので、男女どちらでもおかしくない言い方にする。
const foeTalks = {
  0: {'good': 'おお、寄せたな', 'bad': '池には、誰でも1度は入る', 'own': '父さんも、まだやれるだろう', 'oops': '今のは、見なかったことにしてくれ', 'last': '最後のホールだ。手は抜かないぞ'},
  6: {'good': '……うまい', 'bad': '……まだ、終わってない', 'own': 'ふつう', 'oops': '……くっ', 'last': '最後。ここで決める'},
  7: {'good': 'すごい！ 今の、もう1回見たい！', 'bad': 'あはは、いい水しぶき！', 'own': '見て見て、寄ったよ！', 'oops': 'あちゃー。でも、楽しい！', 'last': 'もう最後？ もっと回りたいな'},
  8: {'good': 'また、うまくなった', 'bad': '顔を上げて。まだ終わらない', 'own': 'いちばん練習した距離', 'oops': '……まだ、終わらせない', 'last': '高校で最後のホール。礼は、まだ言わない'},
  9: {'good': 'いいところに止めるね', 'bad': '雨の池は、深いよ。落ち着いて', 'own': '5回目だからね。ここは知ってる', 'oops': '……まだ、手がかたいな', 'last': '最後のホール。2人とも、受かろう'},
  14: {'good': '宿代が、近づいたね', 'bad': '池の球は、あきらめよう。高いけど', 'own': '夕飯代、いただき', 'oops': '……今夜は、おにぎりだな', 'last': '最後のホール。ふとんで寝よう'},
  15: {'good': 'プロって、そんなに寄るの？', 'bad': '池、冷たかった？', 'own': '大学生も、やるでしょう？', 'oops': 'あはは、先生に怒られる！', 'last': '最後のホール！ まだ、帰りたくないな'},
  16: {'good': '教えること、もう無いね', 'bad': '最後まで、つき合うよ', 'own': '……手が、覚えてる', 'oops': '最後の大会でも、こうなるんだ', 'last': '最後のホール。ゆっくり打つよ'},
  10: {'good': 'やっと、見られた', 'bad': '客の前でも、池は池', 'own': 'これが、プロの距離', 'oops': '……顔には、出さない', 'last': '最後のホール。4年分、見せて'},
  17: {'good': '今の、いい顔だった！', 'bad': '島の池は、あったかいよ！', 'own': 'プロになったの、見て見て！', 'oops': 'あちゃー、7年前と同じ所！', 'last': '最後のホール。笑って、帰ろう'},
  18: {'good': 'その寄せ、知ってる', 'bad': 'まだ、18番が残ってる', 'own': '父も、見てる', 'oops': '……今のは、忘れて', 'last': '18番。2人とも、見てる'},
  11: {'good': 'くうー、笑いそう。がまん、がまん', 'bad': 'そこ、去年も入れたんだよね', 'own': '笑わないと、寄るんだなあ', 'oops': 'あはは！ あ、笑っちゃった', 'last': '日本一まで、あと1ホールだね'},
  12: {'good': 'この風を、よく読んだ', 'bad': '海の向こうでも、池は池', 'own': 'この風にも、慣れた', 'oops': '……風のせいには、しない', 'last': '世界で最後のホール。相手が、よかった'},
  13: {'good': 'その寄せは、昔から変わらない', 'bad': 'その池も、今日で見おさめ', 'own': '腰は痛い。球は、まっすぐ', 'oops': '……年は、取りたくない', 'last': '最後のホール。ゆっくり歩こう'},
};

/// 節目の大会で、最後のホールの前に思い出すこと。
const _memories = {0: '終わったら、1つだけ教える。父は、そう言った。', 6: '「球で、見せて」。氷室の声が、まだ耳に残っている。', 13: '16歳の春から、ここまで来た。あと、1ホール。'};
String? memoryOf(Life l) => !l.isStory || l.gen > 1 && l.year == 0 ? null : _memories[l.year];

/// 女子のときの言い換え。左は上の文と一字一句同じにする（test/text_test.dart が見張る）。
const girlWords = {
  '「勝ち越したまま、行くのか」と氷室': '「勝ち越したまま、行くの？」と氷室',
  '「引き分けだな」と氷室': '「引き分けだね」と氷室',
  '「結局、追いつかれなかったな」と氷室': '「結局、追いつかれなかったね」と氷室',
};
String say(String text, Life life) => [if (life.female) girlWords, if (life.mother) motherWords, {kidName: kidOf(life.gen)}]
    .expand((words) => words.entries)
    .fold(text, (t, e) => t.replaceAll(e.key, e.value));

// 引退
const endTitle = '引退';
String endText(int wins, int won, int lost) =>
    '最後のグリーンで旗を抜いて、もう1度だけ、さした。'
    '\n${wins >= 7 ? '29年。棚には、もう置く場所がない。' : wins >= 3 ? '29年。勝った日も、負けた日も、朝は同じように球を打った。' : '29年。負けた日のことばかり、よく覚えている。それでも、やめなかった。'}'
    '\n\n${won > lost ? '「勝ち越したまま、行くのか」と氷室が言った。\n「追いつかせないよ」' : won == lost ? '「引き分けだな」と氷室が言った。\n「続きは、子どもたちで」' : '「結局、追いつかれなかったな」と氷室が言った。\n「子どもの代で、返すよ」'}'
    '\n\n次の日曜日。子どもの手を引いて、あの練習場へ行く。';
String endWins(int wins, int all) => '$all回の大会で、$wins回優勝';
String endPerfect(int perfect, int shots) => '$shots打のうち、会心は$perfect打';
String endRival(int won, int lost) => '氷室との勝負は、$won勝$lost敗';
const careerHeading = '歩いた道';
const endHeir = '子に継ぐ';
const endAgain = 'ちがう家で、もう一度';

// 子に継ぐ
String heirTitle(int gen) => '$gen代目は、どんな子？';
const heirText = '6年たった。16歳の春、明日から高校2年になる。';
const heirClub = 'ゆずるクラブ', heirArt = 'ゆずる技';
String heirPower(String name) => '$nameは、親ゆずり。はじめから少し伸びている';
String genLabel(int gen) => '$gen代目';
const familyHeading = '家の歩み';
String familyLine(int wins, int cups, int won, int lost) => '優勝$wins回（$cups大会）　氷室に$won勝$lost敗';
const motherName = '母';
const motherTalk = {'good': 'すごい、寄せたね', 'bad': '池には、誰でも1度は入るの', 'own': '母さんも、まだやれるでしょう', 'oops': '今のは、見なかったことにして', 'last': '最後のホール。手は抜かないよ'};

String _said(int? said, List<String> lines, [String none = '']) => said == null ? none : lines[said];

int stageOf(int year) => year < 9 ? 0 : year < 11 || year > 13 ? 1 : 2;
const dailyHeading = '出かけた先で';
final dailies = <(int, String, Scene)>[
  (0, 'school', Scene('雨の日', '朝から雨で、練習場は休み。\n放課後が、まるごと空いた。', [
    Choice(Power.tight, '目を閉じて、同じ速さで素振りする', '100回振って、目を開けた。足の位置が、1つもずれていなかった。'),
    Choice(Power.pow, '学校の階段を、走って上り下りする', '次の日、足が上がらなかった。その次の日は、上がった。'),
    Choice(Power.spin, 'たたみの上で、球を転がす', 'たたみの目に沿うと、少し速い。逆らうと、止まる。'),
  ])),
  (0, 'campus', Scene('残りの球', '日が暮れる。かごに残った球は、あと10球。', [
    Choice(Power.spin, '近くの的に、高さを変えて落とす', '10球とも、ちがう高さで落とした。止まる場所は、だいたい同じになった。'),
    Choice(Power.tight, '1球ずつ、長く間をあけて打つ', '最後の1球を打つころには、星が出ていた。'),
    Choice(Power.pow, '10球とも、思い切り振る', '10球目が、いちばん遠くへ飛んだ。'),
  ])),
  (0, 'school', Scene('昼休み', '友だちが、体育館でバスケットをしている。\n「1人足りないんだけど」', [
    Choice(Power.pow, 'まざって、思い切り走る', '最後の1本を、遠くから決めた。放課後まで、足が軽かった。'),
    Choice(Power.spin, '輪のそばから、そっと入れる役をする', '板に当てる強さを、少しずつ変えた。なぜか、よく入る。'),
    Choice(Power.tight, '今日は断って、屋上で息を整える', '昼の風を、10回吸って、10回はいた。午後の授業が、よく聞こえた。'),
  ])),
  (0, 'dawn', Scene('早く起きた朝', '目覚ましより、1時間早く起きてしまった。外はまだ暗い。', [
    Choice(Power.tight, '毎朝この時間に起きる、と決める', '1週間続けると、目覚ましがいらなくなった。'),
    Choice(Power.spin, '公園の砂場で、球を出してみる', '砂だけを打つ。20回目に、球がふわりと浮いた。'),
    Choice(Power.pow, '川まで走って、帰ってくる', '橋の上で、日がのぼった。帰りのほうが、速かった。'),
  ])),
  (0, 'night', Scene('動画を1本', '寝る前に、1本だけ動画を見る。', [
    Choice(Power.pow, 'いちばん飛ばす選手の、足の使い方', '布団の中で、足の指に力を入れてみた。そのまま寝てしまった。'),
    Choice(Power.tight, 'いつも同じ時間で打つ選手の、準備', '数えたら、どの1打も18秒だった。次の日から、まねをした。'),
    Choice(Power.spin, '林から寄せた名場面', '7回見直した。手より先に、ひざが動いている。'),
  ])),
  (0, 'bench', Scene('手のまめ', '右手のまめが、破れた。3日は、強く握れない。', [
    Choice(Power.spin, '軽く持って、寄せだけを練習する', '力を抜くと、球が静かに止まった。前より、上手くなっていた。'),
    Choice(Power.pow, '手を使わずに、足とおなかをきたえる', '4日目に打つと、同じ振り方で5ヤード先へ落ちた。'),
    Choice(Power.tight, '人の打ち方を、すわって数える', '上手い人ほど、上げるときと下ろすときの速さが変わらない。'),
  ])),
  (0, 'campus', Scene('小さい子', '練習場で、小学生に声をかけられた。\n「どうやったら、上手くなるの？」', [
    Choice(Power.tight, '「1、2、で打つんだよ」', '教えながら、自分もそうしていなかったことに気がついた。'),
    Choice(Power.pow, '「まず、思い切り振ってごらん」', '2人で、だれも見ていない方へ、思い切り振った。'),
    Choice(Power.spin, '「入れっこ、しよう」', '3回やって、1回負けた。本気だった。'),
  ])),
  (0, 'house', Scene('テストの前', 'あさってから、学校のテストだ。練習に行ける時間は、30分しかない。', [
    Choice(Power.pow, '30分、いちばん長いクラブだけを振る', '汗をかいたら、英語の単語が頭に入った。'),
    Choice(Power.spin, '30分、穴のまわりだけを回る', '同じ所からは、1度も打たなかった。'),
    Choice(Power.tight, '家で、時間を決めて机と素振りを交代する', '50分と10分。体が、時間を覚えた。'),
  ])),
  (0, 'studio', Scene('直しの店', '古いクラブを、直しの店に持っていった。\n「どこか、気になる所はある？」', [
    Choice(Power.spin, '「砂から、出しにくいんです」', '「道具じゃなくて、入れる所だね」\n店の人は、床に線を引いて教えてくれた。'),
    Choice(Power.tight, '「握る所が、すべります」', '新しく巻いてもらうと、手がいつも同じ所に収まった。'),
    Choice(Power.pow, '「もっと、重くできますか」', '振ると、体が引っぱられた。1か月たつと、引っぱられなくなった。'),
  ])),
  (0, 'garden', Scene('風の強い日', '旗が、音を立ててはためいている。\n「今日は、やめとくか」という声が聞こえる。', [
    Choice(Power.pow, '向かい風に、まっすぐ打っていく', '100ヤードで落ちた球が、夕方には、120ヤードまで行った。'),
    Choice(Power.tight, '風がやむ間を、待って打つ', '風にも、息つぎがある。待つのが、こわくなくなった。'),
    Choice(Power.spin, '低い球で、転がして寄せる', '風の下を、球が走っていった。'),
  ])),
  (0, 'night', Scene('うまくいかない日', '何を打っても、右へ曲がる。もう、2時間たった。', [
    Choice(Power.tight, '打つのをやめて、半分の速さで振る', '半分の速さでも、曲がる所は同じだった。そこだけを、直した。'),
    Choice(Power.pow, '曲がってもいいから、振り切る', '曲がったまま、遠くへ飛んだ。少し、笑えた。'),
    Choice(Power.spin, 'わざと、左へ曲げてみる', '左へ曲げられるようになったら、右へは曲がらなくなった。'),
  ])),
  (0, 'house', Scene('休みの日の手伝い', '近所の人に、引っこしの手伝いをたのまれた。', [
    Choice(Power.spin, '食器を、1つずつ紙で包む', '「手が、やわらかいね」とほめられた。1つも割らなかった。'),
    Choice(Power.pow, '大きな箱を、続けて運ぶ', '帰り道、クラブが、えんぴつみたいに軽かった。'),
    Choice(Power.tight, '荷物の順番を決める役をする', '決めたとおりに、昼までに終わった。急いだ人は、いなかった。'),
  ])),

  (1, 'dorm', Scene('仕事のあと', '仕事が終わって、日が暮れるまで1時間。コースには、だれもいない。', [
    Choice(Power.pow, 'いちばん長いホールで、1打目だけを打つ', '球を拾いに、300ヤード歩く。帰りは、走った。'),
    Choice(Power.tight, '同じ場所から、同じ球を打ち続ける', '落ちた球が、暗くなった芝の上で、1つにかたまっていた。'),
    Choice(Power.spin, '砂の中に、球を並べる', '最後は、旗が見えなかった。音で、寄ったと分かった。'),
  ])),
  (1, 'inn', Scene('試合の前の宿', '安い宿の、せまい部屋。あしたは、朝の6時に打ち始める。', [
    Choice(Power.tight, '夜の9時に、明かりを消す', '朝の4時に、すっと目が開いた。'),
    Choice(Power.spin, 'ろうかで、湯のみに向けて球を転がす', '7球続けて入った。となりの部屋の人が、拍手をした。'),
    Choice(Power.pow, '体をほぐして、ご飯をおかわりする', '「よく食べるねえ」と、宿の人が笑った。体が、朝まで温かかった。'),
  ])),
  (1, 'campus', Scene('先輩の誘い', '年上のプロが、声をかけてくれた。\n「1日だけ、いっしょに練習するか」', [
    Choice(Power.spin, '「寄せ方を、見せてください」', '同じ場所から、5通りの寄せ方。どれも、見たことがなかった。'),
    Choice(Power.pow, '「飛ばし方を、教えてください」', '「腕じゃない。地面を押すんだ」\n1日で、くつの底がへった。'),
    Choice(Power.tight, '「1日、となりで見ていていいですか」', '先輩は、1球も急がなかった。昼ご飯まで、同じ速さだった。'),
  ])),
  (1, 'house', Scene('お金の使い道', '初めて、賞金が少しだけ残った。', [
    Choice(Power.pow, '体のきたえ方を、習いに行く', '重いものを持つのに、力はあまりいらなかった。使い方だった。'),
    Choice(Power.tight, '自分の打ち方を写す、カメラを買う', '思っていた自分と、ちがう人が映っていた。毎晩、少しずつ近づけた。'),
    Choice(Power.spin, '寄せのクラブを、3本ためす', '3本とも、止まり方がちがう。いちばん素直な1本を残した。'),
  ])),
  (1, 'bench', Scene('打てない日', '背中が張って、今日は打たないほうがいいと言われた。', [
    Choice(Power.tight, 'これまでの点数を、全部見直す', '急いで打った日ほど、悪かった。紙に、そう書いてあった。'),
    Choice(Power.pow, 'プールで、ゆっくり泳ぐ', '水の中で、体の右と左が、同じ力になった。'),
    Choice(Power.spin, '芝の上を、はだしで歩く', '坂は、目より足のほうが、よく知っている。'),
  ])),
  (1, 'studio', Scene('新しい道具', 'クラブの会社の人が、試しに打ってほしいという。', [
    Choice(Power.spin, '「球が、いちばん止まるものを」', '落ちた所から、2歩も動かなかった。打ち方も、少し変えた。'),
    Choice(Power.tight, '「今までと、同じ重さのものを」', '持った瞬間に、分かった。これなら、いつもの間で打てる。'),
    Choice(Power.pow, '「いちばん飛ぶものを」', '「振れる人が、あまりいないんです」\n1週間で、振れるようになった。'),
  ])),
  (1, 'night', Scene('移動の夜', '次の会場まで、車で6時間。', [
    Choice(Power.pow, '休けいのたびに、体を動かす', '5回目の休けいで、となりの運転手も、いっしょに動いていた。'),
    Choice(Power.spin, 'コースの図を見て、寄せ方を考える', '頭の中で、18回寄せた。着いてみると、本当にその形をしていた。'),
    Choice(Power.tight, '同じ速さで、急がずに走る', '予定より、5分だけ早く着いた。'),
  ])),
  (1, 'dawn', Scene('試合のない週', '今週は、出られる大会がない。朝の練習場は、すいている。', [
    Choice(Power.tight, '試合と同じ時間に、同じ準備をする', '次の試合の朝、いつもの朝と、同じ気持ちだった。'),
    Choice(Power.spin, 'わざと、悪い所からだけ打つ', '木の根もと、深い芝、砂のふち。こわい場所が、減っていった。'),
    Choice(Power.pow, '山道を、重いかばんで歩く', '3日目から、景色を見るよゆうが出た。'),
  ])),

  (2, 'house', Scene('家にいる日', 'ひさしぶりに、1日だけ家にいる。', [
    Choice(Power.spin, '台所で、野菜を細く切る', '「前より、うまくなってない？」\n包丁も、力を抜くほうがよく切れる。'),
    Choice(Power.pow, '庭の土を、掘り返す', '畑が1つできた。腰の使い方は、打つときと同じだった。'),
    Choice(Power.tight, 'みんなと同じ時間に、寝て起きる', '体の中の時計が、もとに戻った。'),
  ])),
  (2, 'campus', Scene('若い選手', '練習場で、20歳の選手がとなりに来た。ものすごい音がする。', [
    Choice(Power.pow, '負けずに、となりで思い切り打つ', '3球だけ、同じ所まで飛んだ。4球目は、やめておいた。'),
    Choice(Power.tight, '音を気にせず、自分の順番で打つ', '「どうして、ずっと同じ所に落ちるんですか」\n先に聞いてきたのは、向こうだった。'),
    Choice(Power.spin, '寄せの勝負を、持ちかける', '5回やって、4回勝った。向こうは、メモを取っていた。'),
  ])),
  (2, 'bench', Scene('体の声', '朝、起きると腰が重い。昔のようには、すぐに動かない。', [
    Choice(Power.tight, '打つ前の準備を、15分長くする', '最初の1球から、いつもの間で打てるようになった。'),
    Choice(Power.spin, '体に楽な、短い寄せをみがく', '20ヤードなら、一生打てる。そう思うと、楽しくなった。'),
    Choice(Power.pow, '毎朝30分、体を作り直す', '3か月後、落ちていた10ヤードが、もどってきた。'),
  ])),
  (2, 'dawn', Scene('朝の散歩', '試合の町で、早く目が覚めた。知らない道を、歩いてみる。', [
    Choice(Power.pow, '長い坂道を、上まで登る', '町が全部見えた。足は、まだ動く。'),
    Choice(Power.spin, '川で、平たい石を投げる', '4回はねた。手首の使い方は、昔から変わっていない。'),
    Choice(Power.tight, '足音を数えながら、歩く', '1000歩で、ちょうど宿に戻った。'),
  ])),
  (2, 'studio', Scene('長く使ったクラブ', 'いつもの1本に、小さなひびが入った。', [
    Choice(Power.spin, '同じ形を、手でけずってもらう', '芝に当たる音まで、同じになった。いや、少しだけ良くなった。'),
    Choice(Power.pow, 'この機会に、長いものへ替える', '最初は、空振りをした。だれも見ていなくて、よかった。'),
    Choice(Power.tight, '重さの同じものを、10本くらべる', '10本目で、手が「これだ」と言った。'),
  ])),
  (2, 'inn', Scene('雨で中止', '雨で、今日の試合は中止になった。宿の広間に、選手が集まっている。', [
    Choice(Power.tight, '部屋に戻って、あしたの準備をする', '次の日、いちばん落ち着いていたのは、自分だった。'),
    Choice(Power.pow, 'ろうかの端で、体を動かし続ける', '気がつくと、若い選手が3人、うしろに並んでいた。'),
    Choice(Power.spin, '広間で、球の止め方を見せ合う', '何年やっていても、知らない止め方がある。'),
  ])),
  (2, 'garden', Scene('子ども教室', '子ども教室の先生を、たのまれた。20人が、こちらを見ている。', [
    Choice(Power.pow, 'いちばん遠くへ飛ばすところを見せる', '「もう1回！」が、12回続いた。'),
    Choice(Power.tight, '全員で、声を合わせて振る', '「いち、に」。20人の声で、自分の間もそろった。'),
    Choice(Power.spin, '小さな穴に、順番に入れさせる', '子どもは、曲がりを考えない。だから、入る。まねをしてみた。'),
  ])),
  (2, 'house', Scene('古い動画', '昔の試合の動画が出てきた。今より、ずっと若い。', [
    Choice(Power.spin, '寄せの場面だけを、くり返し見る', '今のほうが、上手い。それが、うれしかった。'),
    Choice(Power.tight, '振る速さを、今と比べる', '昔は、少し急いでいた。今の間のほうが、好きだ。'),
    Choice(Power.pow, '足の動きを、まねしてみる', '次の日、体中が痛かった。でも、少し飛んだ。'),
  ])),
  (2, 'night', Scene('夜の電話', '後輩から、電話が来た。3試合続けて、2日目で落ちたという。', [
    Choice(Power.tight, 'だまって、最後まで聞く', '1時間たって、「すっきりしました」と切れた。急がないのは、大事だ。'),
    Choice(Power.pow, '「あした、いっしょに走ろう」', '10キロ走った。先に止まったのは、後輩のほうだった。'),
    Choice(Power.spin, '「寄せを、見てあげる」', '人に教えると、自分の手のくせが見える。'),
  ])),
  (2, 'woods', Scene('冬のコース', '冬の芝は、うすくて固い。いつもの打ち方では、寄らない。', [
    Choice(Power.pow, '冬のあいだに、振る力をためる', '春の最初の1球で、横の人がふり向いた。'),
    Choice(Power.tight, '半分の力で、同じ球を打ち続ける', '力がいらないことに、また1つ気がついた。'),
    Choice(Power.spin, '固い芝から、止める球を工夫する', '100球に1球だった。冬の終わりには、10球に6球になった。'),
  ])),

  // ここから下は、前に会った人の続き（sequels）。{} に、前に選んだことが返ってくる
  (1, 'dorm', Scene('届いた手紙', '手紙が来た。\n「練習場で教わった、$kidNameです。ゴルフ部に入りました」\n{}\n\n返事を書く前に、少し打ちたくなった。', [
    Choice(Power.tight, '手紙を机に置いて、同じ速さで打つ', '100球目まで、手紙は見なかった。返事は、1行で足りた。'),
    Choice(Power.pow, '「負けないように飛ばすよ」と書く', '書いたからには、飛ばさないといけない。暗くなるまで振った。'),
    Choice(Power.spin, '寄せ方の絵を、かいて送る', '絵にすると、自分の寄せ方が、初めてちゃんと分かった。'),
  ], _kid1)),
  (2, 'campus', Scene('あの日の小学生', '練習日の組分けに、「$kidName」とあった。\nあの日の小学生が、プロになっていた。\n{}', [
    Choice(Power.pow, 'いちばん長いホールで、飛ばし合う', '$kidNameの球が、10ヤード先に落ちた。悔しくて、うれしかった。'),
    Choice(Power.spin, 'グリーンの横で、入れっこをする', '今度は、2回負けた。手加減は、していない。'),
    Choice(Power.tight, 'だまって、同じ速さで回る', '18ホール、2人の足音がそろっていた。'),
  ], _kid2)),
  (1, 'studio', Scene('店からの小包', '高校のとき世話になった直しの店から、小包が届いた。{}\n「試合で、使ってみて」', [
    Choice(Power.pow, '届いた日に、思い切り振ってみる', '手が、すぐになじんだ。いちばんいい音がした。'),
    Choice(Power.tight, '1週間、毎日同じだけ使ってみる', '7日目に、持っていることを忘れた。'),
    Choice(Power.spin, '芝の上で、少しずつためす', '芝に当たる所が、前より1センチだけ先になった。それだけで、止まった。'),
  ], _shop1)),
  (2, 'studio', Scene('店じまい', '直しの店の人が、今月で店をたたむという。\n「最後に、1球見せてよ。{}」', [
    Choice(Power.spin, '床の線の上で、低くやさしく打つ', '線の、ちょうど上を通った。\n「もう、直す所がないね」'),
    Choice(Power.pow, '店の奥の網へ、思い切り打つ', '網がゆれて、棚の箱が落ちた。2人で笑った。'),
    Choice(Power.tight, 'いつもの準備から、いつもどおり打つ', '店の人は、打つ前にうなずいた。音は、聞かなくても分かるらしい。'),
  ], _shop2)),
  (2, 'dawn', Scene('先輩のかばん持ち', '若いころ練習にさそってくれた先輩が、引退した。\n「1日だけ、かばんを持ってやるよ」\n{}', [
    Choice(Power.tight, '急がずに、先輩の歩く速さで回る', '最後まで、息が乱れなかった。昔、となりで見た速さだ。'),
    Choice(Power.spin, '寄せる前に、1球ずつ相談する', '「おれなら、逆から寄せる」\n6通り目の寄せ方だった。'),
    Choice(Power.pow, '「飛んだな」と言わせるまで振る', '14ホール目で、やっと言わせた。'),
  ], _senior)),
  (1, 'garden', Scene('昼休みの友だち', '高校の昼休みの友だちが、仕事を休んで見に来た。\n{}\n「試合のない日って、何してるの？」', [
    Choice(Power.pow, 'いっしょに、バスケットをする', '次の日、2人とも足が上がらなかった。'),
    Choice(Power.spin, '練習場で、寄せを教える', '「これ、輪のそばからそっと入れるのと同じだ」\n言われて、本当にそうだと思った。'),
    Choice(Power.tight, 'いつもの1日を、そのまま見せる', '「同じことを、よく毎日できるね」\nほめられたのだと、あとで気がついた。'),
  ], _friend1)),
  (2, 'house', Scene('友だちの子', '昼休みの友だちが、子どもを連れて遊びに来た。\n「何か、やって見せてよ」', [
    Choice(Power.spin, 'ろうかで、湯のみに球を入れる', '3球続けて入ると、その子は湯のみの中をのぞいた。'),
    Choice(Power.tight, '目を閉じて、同じ速さで振って見せる', '「機械みたい」と、その子が言った。友だちが、おなかをかかえて笑った。'),
    Choice(Power.pow, '庭で、大きく振って見せる', '風で、その子の帽子が飛んだ。もう1回、とせがまれた。'),
  ])),

  // 第2章で、1年ごとに進む分
  (1, 'inn', Scene('洗濯の夜', '宿の近くの、せまい洗濯屋。洗い終わるまで、あと40分。', [
    Choice(Power.pow, '外の駐車場で、重い水の袋を振る', '40分で、うでが上がらなくなった。シャツは、まだぬれていた。'),
    Choice(Power.tight, '回る音に合わせて、息をする', '吸って、吐いて。止まったとき、頭の中も静かになっていた。'),
    Choice(Power.spin, '洗濯かごに、球を下から投げ入れる', '高く上げると、はねない。12回目で、全部残った。'),
  ])),
  (1, 'night', Scene('道の駅の朝', '車の後ろで目が覚めた。外は、まだ青い。最初の1人が、店の戸を開けている。', [
    Choice(Power.tight, '温かいお茶を、ゆっくり飲む', 'いつも急いでいたのだと、飲み終わってから気がついた。'),
    Choice(Power.spin, '砂利の上から、1球だけ打ってみる', '足元が悪いほど、手はやさしくなる。そういうものらしい。'),
    Choice(Power.pow, 'となりの空き地を、走る', '3周目で、犬がついてきた。犬のほうが、速かった。'),
  ])),
  (1, 'campus', Scene('テレビの氷室', '食堂のテレビに、氷室が映っている。優勝した人への質問だった。', [
    Choice(Power.spin, '寄せの場面だけ、まねをする', '似ていない。でも、似ていない寄せが、1つ増えた。'),
    Choice(Power.pow, '最後まで見ないで、打ちに行く', '1球目が、今月でいちばん飛んだ。'),
    Choice(Power.tight, '打つ前の動きを、数える', '7つ。何度見ても、7つ。自分は、日によってちがっていた。'),
  ])),
  (1, 'house', Scene('6畳の部屋', '月の家賃が、いちばん安い部屋を借りた。帰るのは、月に4日だけ。', [
    Choice(Power.pow, '重い荷物を、4階まで3回に分けないで運ぶ', '階段の途中で、下の階の人と目が合った。2人で笑った。'),
    Choice(Power.tight, '毎晩、同じ時刻に窓を開ける', '同じ電車が、同じ音で通る。体の中に、時計が1つできた。'),
    Choice(Power.spin, 'たたみの上に、紙コップを置いて打つ', '夜中の1時に、30回続けて入った。だれにも、言えなかった。'),
  ])),
  (1, 'garden', Scene('はじめての取材', '小さな新聞の人が来た。\n「あなたの得意なことは、何ですか」', [
    Choice(Power.tight, '「あわてないことです」', '言いながら、お茶をこぼした。記事には、書かないでくれた。'),
    Choice(Power.spin, '「変な所から打つことです」', '写真は、木の根もとで撮られた。けっこう、気に入っている。'),
    Choice(Power.pow, '「遠くへ飛ばすことです」', '言ってしまったので、次の日から、少し多めに走った。'),
  ])),
  (1, 'dawn', Scene('古い球', 'かばんの底から、高校のときの球が出てきた。', [
    Choice(Power.spin, 'その球だけで、1日寄せる', 'きずのせいで、少し曲がる。曲がる分だけ、よく見るようになった。'),
    Choice(Power.pow, '海に向かって、1球だけ打とうとして、やめる', 'かわりに、砂浜を1時間走った。球は、ポケットで鳴っていた。'),
    Choice(Power.tight, 'まくら元に置いて、寝る', '久しぶりに、朝まで1度も起きなかった。'),
  ])),

  // 2代目からの分（heirDailies）。親は、プロだった人
  (0, 'house', Scene('サインの列', 'スーパーの前で、父がサインを求められた。\n待っているあいだ、かごを持たされている。', [
    Choice(Power.tight, '列が終わるまで、息を数えて待つ', '「お待たせ」\n父の息も、同じ速さだった。'),
    Choice(Power.pow, '米の袋も、まとめて持つ', '帰り道、父が袋を1つ取ろうとした。渡さなかった。'),
    Choice(Power.spin, 'かごの卵を、割らずに運ぶ', '10個とも、無事だった。父が、ふたを開けて数えていた。'),
  ])),
  (0, 'house', Scene('古い手袋', '押し入れから、父の古い手袋が出てきた。\n手のひらの所だけ、穴があいている。', [
    Choice(Power.tight, '自分の手袋と、並べて比べる', '穴の場所が、1つだけちがった。次の日から、握る強さを、いつも同じにした。'),
    Choice(Power.pow, 'はめて、思い切り振ってみる', '2回目で、ぬい目がほどけた。\n「よく持ったよ」と、父は笑った。'),
    Choice(Power.spin, 'はめたまま、短い球を打つ', '穴から、指の先が出る。じかにさわると、寄せの強さが、よく分かった。'),
  ])),
  (0, 'garden', Scene('後ろのいす', '父が、練習場の後ろのいすに座っている。\n今日も、「もう1球」しか言わない。', [
    Choice(Power.pow, '言われる前に、次の球を打つ', '50球、続けて打った。父の「もう1球」が、間に合わなくなった。'),
    Choice(Power.tight, '言われるまで、次の球を置かない', '父も、急がなかった。1時間で、30球。どれも、同じ音がした。'),
    Choice(Power.spin, 'いすのすぐ横へ、球を寄せる', '父は、足をどけなかった。球は、くつの前で止まった。'),
  ])),
  (1, 'house', Scene('家からの荷物', '家から、箱が届いた。米と、くつ下と、父の字の紙が1枚。\n「体に気をつけて」', [
    Choice(Power.pow, '米を炊いて、腹いっぱい食べる', '食べすぎて、苦しくなった。次の日の1打目は、今月でいちばん飛んだ。'),
    Choice(Power.tight, '紙を、いつも見る所にはる', '出かける前に、1度だけ見る。それが、1日の始まりの合図になった。'),
    Choice(Power.spin, 'くつ下を丸めて、空の箱へ投げ入れる', '下からそっと投げると、はねない。6足とも入った。'),
  ])),
  (1, 'studio', Scene('そっくり', '練習場で、年上の選手に言われた。\n「今の打ち方、親にそっくりだね」', [
    Choice(Power.pow, 'もっと大きく振って、ちがう所を見せる', '「そこは、似ていないね」\n球は、練習場の奥の網にささった。'),
    Choice(Power.tight, 'お礼を言って、いつもの順番で打つ', '似ていると言われても、手が乱れなくなっていた。'),
    Choice(Power.spin, '「どこが、似ていますか」と聞く', '「打つ前に、1度だけ芝をさわる所」\n自分では、気づいていなかった。'),
  ])),
  (1, 'night', Scene('日曜の電話', '日曜の夜、父から電話が来た。\n天気の話しか、しない。', [
    Choice(Power.tight, '毎週、同じ時間にかけ直す', '父は、いつも2回目の音で出た。1週間に、形ができた。'),
    Choice(Power.spin, '今週の寄せを、1つだけ話す', '「それは、怖いね」\n点数より先に、そう言ってくれた。'),
    Choice(Power.pow, '話しながら、片足で立っている', '天気の話は、長かった。次の日、足の内がわが痛かった。'),
  ])),
  (2, 'garden', Scene('庭のグリーン', '実家の庭に、父が小さなグリーンを作っていた。\n芝は、まだらだ。', [
    Choice(Power.spin, 'まだらの所を選んで、転がす', '球は、思わないほうへ曲がった。\n「そこ、直さないでおくよ」と、父が言った。'),
    Choice(Power.pow, '土を運ぶのを、手伝う', '1日で、30ぱい。夜、風呂でそのまま寝そうになった。'),
    Choice(Power.tight, '父と、同じ速さで草をぬく', '日が暮れるまで、2人とも、ほとんど話さなかった。急がない1日だった。'),
  ])),
  (2, 'campus', Scene('親子の大会', '親子で組む、お祭りの大会にさそわれた。\n父は、もう、くつをはいて待っている。', [
    Choice(Power.pow, '1打目を、全部まかせてもらう', '遠くへ飛ばすたびに、父が拍手をした。客より、長かった。'),
    Choice(Power.tight, '父の歩く速さに、合わせて回る', 'ゆっくり歩くと、芝の色まで見えた。4位だった。'),
    Choice(Power.spin, '寄せを、全部まかせてもらう', '「それ、教えていないよ」と、父が言った。\n「見てたから」と、返した。'),
  ])),
  (2, 'house', Scene('はじめての質問', '夕食のあと、父が急に聞いた。\n「その寄せ、どうやるの」\n\n打ち方を聞かれたのは、初めてだった。', [
    Choice(Power.spin, '台所の床で、やって見せる', '父は、3回まねをして、3回とも笑った。見せると、自分の順番がはっきりした。'),
    Choice(Power.tight, '「もう1球」と返す', '父が、声を出して笑った。言ってみて、分かった。待つほうも、急がないのが大事だ。'),
    Choice(Power.pow, '「それより、飛ばす所を見てて」と庭へ出る', '父は、いすを持って出てきた。「もう1球」と、30回言われた。'),
  ])),
];

/// 2代目からの人生にだけ、毎年1つずつ出る分。
const heirDailies = {43, 44, 45, 46, 47, 48, 49, 50, 51};

/// 続きの出来事と、その前の出来事。前のほうを選んでいた人生にだけ出る。
const sequels = {30: kidDaily, 31: kidDaily, 32: 8, 33: 8, 34: 14, 35: 2, 36: 2};
const kidDaily = 6, kidName = '小沢';

/// 教えた小学生は、代ごとに別の子。
const kidNames = [kidName, '杉本', '及川'];
String kidOf(int gen) => kidNames[(gen - 1) % kidNames.length];
String _kid1(Life l) => _said(l.kept[kidDaily], const ['「『1、2』で、まだ打っています」', '「思い切り振りすぎて、窓を割りました」', '「入れっこは、もう負けません」']);
String _kid2(Life l) => _said(l.kept[kidDaily], const ['「『1、2』、今も数えてます」', '「まず、思い切り振ってます。今も」', '「入れっこ、あのとき本気でしたよね」']);
String _shop1(Life l) => _said(l.kept[8], const ['\n砂から出すための、古い1本だった。', '\n握る所に巻く、新しい革だった。', '\n重りの付いた、練習用の棒だった。']);
String _shop2(Life l) => _said(l.kept[8], const ['砂から、出せるようになった？', 'もう、すべらない？', 'まだ、重いのが好き？']);
String _senior(Life l) => _said(l.kept[14], const ['「寄せは、もう教えることがないけどな」', '「地面、ちゃんと押してるか」', '「今度は、おれがとなりで見る番だ」']);
String _friend1(Life l) => _said(l.kept[2], const ['「あの遠くから決めた1本、まだ覚えてるよ」', '「輪のそばから入れるの、うまかったよね」', '「屋上で、息だけしてたよね」']);
String dailyText(Life l) => say(l.daily.text.replaceAll('{}', l.daily.echo?.call(l) ?? ''), l);

// 課題と、大会のふり返り
const taskTexts = {
  'water': '池に、1度も入れない',
  'putt': '3回以上かかるパットを、しない',
  'sand': '砂に、1度も入れない',
  'drive': '1打目を遠くへ飛ばして、2回道に残す',
  'near': '旗のそばに、2回寄せる',
  'perfect': '会心を、4回出す',
};
const taskHeading = '課題', taskNextHeading = '次の課題';
String taskMet(String part) => '課題を果たした。「$part」が、余分に伸びた';
/// 大会では、1日の最後の3ホール（16〜18番）。親子の勝負だけ1番から。
List<String> playedHoles(Life l) => l.start.isEmpty ? const ['1番', '2番', '3番', '延長'] : const ['16番', '17番', '18番', '延長'];
/// ふり返りの1行目。差がいちばん大きかったホール。
String turnText(Life l) => switch (l.turning) { null => 'どのホールも、同じ打数だった', (final k, final n) => n > 0 ? '差がついたのは${playedHoles(l)[k]}。$n打の差' : 'ものにしたのは${playedHoles(l)[k]}。${-n}打の差' };
/// 2行目。起きたことのうち、いちばん痛かったもの。池・砂・3回以上かかったパット。
String slipText(List<int> slips) => slips[4] > 0
    ? 'OBが${slips[4]}回${slips[0] > 0 ? '、池に${slips[0]}回' : ''}。1回ごとに、1打足された'
    : slips[0] > 0
    ? '池に${slips[0]}回。1回ごとに、1打足された'
    : slips[2] > 0
        ? '${slips[2]}つのホールで、パットに3回以上かかった'
        : slips[1] > 0
            ? '砂に${slips[1]}回'
            : '大きなミスは、1つも無かった';
String missText(Life l, double yards) => '惜しかったのは${playedHoles(l)[l.missAt > 3 ? 3 : l.missAt]}。穴まで、あと${yards.toStringAsFixed(1)}ヤード';

// 特性の目覚め
String traitName(Life l, Trait t) => l.awake(t) ? traitTexts[t.id]!.$4 : traitTexts[t.id]!.$1;
String traitNote(Life l, Trait t) => l.awake(t) ? traitTexts[t.id]!.$5 : traitTexts[t.id]!.$2;
const wakeHeading = '特性が目覚めた';
String wakeNear(String name, String how, int left) => '特性「$name」に合った働きだった。あと$left回で目覚める（$how）';
String wakeLeft(String how, int left) => '$how大会が、あと$left回で目覚める';
String wakeHow(String how) => '$how大会が2回あると、目覚める';
const wakeToo = '伸びやすい打ち方を練習で決めると、早く目覚める';

/// 氷室が、こちらの型に備えていること。型（飛距離・間合い・回転）ごと。
const counterTexts = ['氷室は、その飛距離に備えて、間合いをみがいてきた', '氷室は、その正確さに備えて、寄せをみがいてきた', '氷室は、その寄せに備えて、飛距離を伸ばしてきた'];

/// 引退した人の呼び名。前半は戦績、後半はいちばん伸ばした力で決まる。
const titleHeads = ['無敵の', '最後に勝った', '遅咲きの', '早咲きの', '名高い', 'しぶとい', '銀色の', '無冠の'];
const titlesHeading = 'これまでの呼び名';
String titlesCount(int n) => '$n / ${titleHeads.length * styleTexts.length}';
String titleOf(Life l) {
  final won = [for (final (i, r) in l.results.indexed) if (Life.wonOf(r)) Life.yearOf(i, r)];
  final pros = won.where((y) => y > 8).length;
  final per9 = won.length * 9 ~/ l.results.length; // 9大会あたりの優勝。出る大会は、1代目が14、2代目からは9
  final head = per9 > 5
      ? 0
      : won.contains(route.last)
          ? 1
          : pros > 1 && pros == won.length
              ? 2
              : won.length > 1 && pros == 0
                  ? 3
                  : per9 > 2
                      ? 4
                      : won.isNotEmpty
                          ? 5
                          : l.results.where((r) => Life.placeOf(r) == 2).length > 2
                              ? 6
                              : 7;
  final all = [...l.grown]..sort();
  return titleHeads[head] + styleTexts[all[2] - all[1] < 5 ? 3 : l.forte.index];
}

/// 大会のあとのひとこと。[champion] は 0 自分、1 相手、2から ほかの選手。
String afterOf(Life l, int champion) => say(l.cut != null ? cutAfter(l.sums[0] == missedCut) : _cupAfter(l, champion), l);

/// 親が母のときの言い換え。左は上の文と一字一句同じにする（test/text_test.dart が見張る）。
const motherWords = {
  '父：よし。3ホールだけ、勝負してみるか。': '母：よし。3ホールだけ、勝負してみる？',
  'おまえが怖くなるだろう': 'あなたが怖くなるでしょう',
  '父': '母',
};

/// 漢字のあとに付く助詞。折り返しの切れ目を選ぶときに使う（wrap.dart）。
const particles = 'をにへはがのとでも';
