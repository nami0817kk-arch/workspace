import 'dart:math';

import '../l10n.dart';
import 'data.dart';
import 'tour.dart';

/// 主人公の国。違うのは、育った町のコート・遠い大会の費用・名前の候補だけ。
enum Nation {
  japan(Say('日本', 'Japan'), Surface.clay, 1.2, 'ja', [Say('高瀬', 'Takase'), Say('水城', 'Mizuki'), Say('朝比', 'Asahi'), Say('真木', 'Maki')],
      [Say('蓮', 'Ren'), Say('湊', 'Minato'), Say('陸', 'Riku'), Say('悠', 'Yu')], [Say('凛', 'Rin'), Say('葵', 'Aoi'), Say('澪', 'Mio'), Say('紬', 'Tsumugi')]),
  korea(Say('韓国', 'South Korea'), Surface.hard, 1.2, 'ja', [Say('ハン', 'Han'), Say('ソ', 'Seo'), Say('ユン', 'Yun'), Say('ムン', 'Mun')],
      [Say('ジユ', 'Jiyu'), Say('ドユン', 'Doyun'), Say('ハジュン', 'Hajun'), Say('シウ', 'Siu')], [Say('ソア', 'Soa'), Say('ハリン', 'Harin'), Say('ジアン', 'Jian'), Say('ミレ', 'Mirae')]),
  usa(Say('アメリカ', 'United States'), Surface.hard, 1, '', [Say('ハドソン', 'Hudson'), Say('カーヴァー', 'Carver'), Say('ウェルズ', 'Wells'), Say('ブルックス', 'Brooks')],
      [Say('イーサン', 'Ethan'), Say('ケイレブ', 'Caleb'), Say('マイルズ', 'Miles'), Say('オーウェン', 'Owen')], [Say('ハーパー', 'Harper'), Say('クロエ', 'Chloe'), Say('ルビー', 'Ruby'), Say('ヘイゼル', 'Hazel')]),
  brazil(Say('ブラジル', 'Brazil'), Surface.clay, 1.2, '', [Say('カルヴァーリョ', 'Carvalho'), Say('モライス', 'Morais'), Say('バルボーザ', 'Barbosa'), Say('テシェイラ', 'Teixeira')],
      [Say('ルアン', 'Luan'), Say('カイオ', 'Caio'), Say('エンゾ', 'Enzo'), Say('ダヴィ', 'Davi')], [Say('ララ', 'Lara'), Say('イザベラ', 'Isabela'), Say('マヌエラ', 'Manuela'), Say('リヴィア', 'Livia')]),
  australia(Say('オーストラリア', 'Australia'), Surface.hard, 1.2, '', [Say('マーロウ', 'Marlow'), Say('ドーソン', 'Dawson'), Say('ウィットン', 'Whitton'), Say('ハーディ', 'Hardy')],
      [Say('アーチー', 'Archie'), Say('クーパー', 'Cooper'), Say('ジャスパー', 'Jasper'), Say('フィン', 'Finn')], [Say('マチルダ', 'Matilda'), Say('アイラ', 'Isla'), Say('ウィロー', 'Willow'), Say('ポピー', 'Poppy')]),
  britain(Say('イギリス', 'United Kingdom'), Surface.grass, .9, '', [Say('アシュトン', 'Ashton'), Say('ペンバートン', 'Pemberton'), Say('ハートリー', 'Hartley'), Say('ウィンスロー', 'Winslow')],
      [Say('ジョージ', 'George'), Say('ルイス', 'Lewis'), Say('セオ', 'Theo'), Say('フレディ', 'Freddie')], [Say('フローレンス', 'Florence'), Say('エルシー', 'Elsie'), Say('ローズ', 'Rose'), Say('アイヴィ', 'Ivy')]),
  france(Say('フランス', 'France'), Surface.clay, .9, '', [Say('ルメール', 'Lemaire'), Say('ドゥラクール', 'Delacour'), Say('ボワイエ', 'Boyer'), Say('マルシャル', 'Marchal')],
      [Say('リュカ', 'Lucas'), Say('ノエル', 'Noel'), Say('テオ', 'Theo'), Say('ジュール', 'Jules')], [Say('カミーユ', 'Camille'), Say('ジュリエット', 'Juliette'), Say('マノン', 'Manon'), Say('エロディ', 'Elodie')]),
  spain(Say('スペイン', 'Spain'), Surface.clay, .9, '', [Say('モンテロ', 'Montero'), Say('イダルゴ', 'Hidalgo'), Say('セラーノ', 'Serrano'), Say('カスティーリョ', 'Castillo')],
      [Say('マテオ', 'Mateo'), Say('ウーゴ', 'Hugo'), Say('ディエゴ', 'Diego'), Say('イケル', 'Iker')], [Say('ルシア', 'Lucia'), Say('アルバ', 'Alba'), Say('カルメン', 'Carmen'), Say('イネス', 'Ines')]),
  italy(Say('イタリア', 'Italy'), Surface.clay, .9, '', [Say('ベラルディ', 'Belardi'), Say('コスタンツォ', 'Costanzo'), Say('ヴィターレ', 'Vitale'), Say('モレッリ', 'Morelli')],
      [Say('レオナルド', 'Leonardo'), Say('トンマーゾ', 'Tommaso'), Say('エリア', 'Elia'), Say('ニコロ', 'Niccolo')], [Say('ジュリア', 'Giulia'), Say('キアラ', 'Chiara'), Say('ベアトリーチェ', 'Beatrice'), Say('アリーチェ', 'Alice')]),
  germany(Say('ドイツ', 'Germany'), Surface.clay, .9, '', [Say('ヴァイスマン', 'Weissmann'), Say('ケラー', 'Keller'), Say('リヒター', 'Richter'), Say('ブラント', 'Brandt')],
      [Say('ルーカス', 'Lukas'), Say('ヨナス', 'Jonas'), Say('フェリックス', 'Felix'), Say('エミール', 'Emil')], [Say('レナ', 'Lena'), Say('ミア', 'Mia'), Say('クララ', 'Clara'), Say('ヨハンナ', 'Johanna')]);

  const Nation(this.label, this.home, this.trip, this._order, this.families, this.boys, this.girls);
  final Say label;

  /// 育った町のコート。
  final Surface home;

  /// 遠い大会の費用の倍率。
  final double trip;
  final String _order;
  final List<Say> families, boys, girls;

  bool get familyFirst => _order == 'ja';
}

/// 主人公。始めに決めて、一生変わらない。
class Me {
  const Me({this.family = const Say('あなた', 'You'), this.given = const Say('', ''), this.woman = false, this.nation = Nation.usa, this.lefty = false, this.likes, this.tall = 180, this.spurt = 13});

  Me.fromJson(Map<String, dynamic> j)
      : family = _say(j['family']),
        given = _say(j['given']),
        woman = j['woman'] as bool,
        nation = Nation.values.byName(j['nation'] as String),
        lefty = j['lefty'] as bool,
        likes = j['likes'] == null ? null : Surface.values.byName(j['likes'] as String),
        tall = j['tall'] as int,
        spurt = (j['spurt'] as num).toDouble();

  static Say _say(dynamic v) => Say((v as List)[0] as String, v[1] as String);

  final Say family, given;
  final bool woman, lefty;
  final Nation nation;

  /// 得意なコート。前の版の記録には無い。
  final Surface? likes;

  /// 大人になったときの背（cm）と、いちばん伸びる年齢。
  final int tall;
  final double spurt;

  Say get full => given.ja.isEmpty
      ? family
      : Say(nation.familyFirst ? '${family.ja} ${given.ja}' : '${given.ja}・${family.ja}', '${given.en} ${family.en}');

  double heightAt(double age) => age >= 18 ? tall.toDouble() : tall * (.845 + .155 / (1 + exp(-(age - spurt) / .45)));

  /// 背が一気に伸びている間。足がもつれ、体を痛めやすい。
  bool growingAt(double age) => (age - spurt).abs() <= .6;

  Map<String, dynamic> toJson() => {
        'family': [family.ja, family.en],
        'given': [given.ja, given.en],
        'woman': woman,
        'nation': nation.name,
        'lefty': lefty,
        'likes': likes?.name,
        'tall': tall,
        'spurt': spurt,
      };
}

/// 幼い頃の場面その1。テニスを始めたきっかけ。
enum Spark {
  racket(Say('押し入れで、母の古いラケットを見つけた', 'You found Mom\'s old racket in the closet'), Style.allRound, Style.net, [Ability.mental, Ability.backhand]),
  tv(Say('夜のテレビで、遠い国の決勝を見た', 'You saw a final from far away on late-night TV'), Style.power, Style.net, [Ability.serve, Ability.forehand]),
  wall(Say('町のコートの壁に、暗くなるまで打っていた', 'You hit against the wall of the town court until dark'), Style.grinder, Style.allRound, [Ability.footwork, Ability.stamina]);

  const Spark(this.label, this.first, this.second, this.good);
  final Say label;
  final Style first, second;
  final List<Ability> good;
}

/// その2。ラケットを持った手。
enum Hand {
  right(Say('右手', 'The right hand')),
  left(Say('左手', 'The left hand')),
  switched(Say('左利きだけど、右手を選んだ', 'You are left-handed, but you chose the right'));

  const Hand(this.label);
  final Say label;

  int bonus(Ability a) => switch ((this, a)) {
        (right, Ability.forehand) || (left, Ability.serve) => 2,
        (switched, Ability.backhand) => 3,
        (switched, Ability.forehand) => -1,
        _ => 0,
      };
}

/// その3。足が喜んだコート。
Say groundOf(Surface s) => switch (s) {
      Surface.hard => const Say('日ざしに焼けた、かたいコート', 'A hard court baked by the sun'),
      Surface.clay => const Say('靴下まで赤くなる、土のコート', 'A clay court that turned your socks red'),
      Surface.grass => const Say('夏のあいだだけ開く、芝のコート', 'A grass court that opened only in summer'),
    };

/// 3つの答えから決まる、始めの型と12歳の能力。型は、練習と試合の選び方でこのあと変わっていく。
Player childOf(Spark spark, Hand hand, Surface ground) {
  final lean = {for (final s in Style.values) s: 0};
  void add(Style s, int by) => lean[s] = lean[s]! + by;
  add(spark.first, 3);
  add(spark.second, 2);
  switch (ground) {
    case Surface.hard:
      add(Style.power, 2);
      add(Style.allRound, 1);
    case Surface.clay:
      add(Style.grinder, 3);
    case Surface.grass:
      add(Style.net, 4);
  }
  final top = lean.values.reduce(max), style = lean[spark.first] == top ? spark.first : Style.values.firstWhere((s) => lean[s] == top);
  final grown = heroes.firstWhere((h) => h.style == style);
  return Player(grown.name, style, [
    for (final a in Ability.values) (33 + (grown[a] - 61) * .55 + hand.bonus(a) + (spark.good.contains(a) ? 2 : 0)).round(),
  ]);
}

const _t = Tier.town, _d = Tier.district, _n = Tier.national, _w = Tier.junior;

/// 12〜14歳の1年。どの月も「町・地区・全国・国際ジュニア」の順で、保存に使うので並べ替えない。
const _twelve = <(int, List<Event>)>[
  (4, [
    Event(_t, Surface.hard, 0, Say('春まつりジュニア', 'Spring Fair Juniors'), 'home', trait: Trait.home),
    Event(_d, Surface.clay, 0, Say('オリーブ地区大会', 'Olive District Juniors'), 'olive'),
    Event(_n, Surface.hard, 0, Say('全国ジュニア・春', 'National Juniors, Spring'), 'river', far: true),
    Event(_w, Surface.clay, 0, Say('リュミエール・ジュニア', 'Lumiere Juniors'), 'lumiere', far: true),
  ]),
  (7, [
    Event(_t, Surface.clay, 0, Say('川べりジュニア', 'Riverside Juniors'), 'clover', trait: Trait.wind),
    Event(_d, Surface.hard, 0, Say('コーラルベイ地区大会', 'Coral Bay District Juniors'), 'coral', trait: Trait.heat),
    Event(_n, Surface.grass, 0, Say('全国ジュニア・芝', 'National Juniors on Grass'), 'meadow', far: true),
    Event(_w, Surface.grass, 0, Say('グリーンフィールド・ジュニア', 'Greenfield Juniors'), 'meadow', trait: Trait.wind, far: true),
  ]),
  (8, [
    Event(_t, Surface.hard, 0, Say('夏祭りジュニア', 'Summer Festival Juniors'), 'home', trait: Trait.home),
    Event(_d, Surface.clay, 0, Say('湖畔地区大会', 'Lakeshore District Juniors'), 'lake'),
    Event(_n, Surface.hard, 0, Say('全国ジュニア選手権', 'National Junior Championships'), 'harbor', trait: Trait.heat, far: true),
    Event(_w, Surface.hard, 0, Say('ハーバーライト・ジュニア', 'Harborlight Juniors'), 'harbor', far: true),
  ]),
  (11, [
    Event(_t, Surface.hard, 0, Say('木枯らしジュニア', 'North Wind Juniors'), 'coral', trait: Trait.wind),
    Event(_d, Surface.hard, 0, Say('メイプル地区大会', 'Maple District Juniors'), 'maple', trait: Trait.indoor),
    Event(_n, Surface.hard, 0, Say('全国ジュニア室内', 'National Indoor Juniors'), 'winter', trait: Trait.indoor, far: true),
    Event(_w, Surface.clay, 0, Say('オレンジ・ジュニア', 'Orange Grove Juniors'), 'monte', trait: Trait.heat, far: true),
  ]),
];

final _teens = <(int, List<Event>)>[
  (3, const [
    Event(_t, Surface.clay, 0, Say('菜の花ジュニア', 'Meadow Flower Juniors'), 'clover'),
    Event(_d, Surface.hard, 0, Say('スカイライン地区大会', 'Skyline District Juniors'), 'monte', trait: Trait.altitude),
    Event(_n, Surface.clay, 0, Say('全国ジュニア・クレー', 'National Juniors on Clay'), 'rossa', far: true),
    Event(_w, Surface.hard, 0, Say('サザンスカイ・ジュニア', 'Southern Sky Juniors'), 'southern', trait: Trait.heat, far: true),
  ]),
  (5, _twelve[0].$2),
  (7, _twelve[1].$2),
  (8, _twelve[2].$2),
  (10, const [
    Event(_t, Surface.grass, 0, Say('秋晴れジュニア', 'Autumn Sky Juniors'), 'lake'),
    Event(_d, Surface.clay, 0, Say('ロッサ地区大会', 'Rossa District Juniors'), 'rossa'),
    Event(_n, Surface.hard, 0, Say('全国ジュニア・秋', 'National Juniors, Autumn'), 'river', far: true),
    Event(_w, Surface.hard, 0, Say('イースタンパール・ジュニア', 'Eastern Pearl Juniors'), 'pearl', trait: Trait.heat, far: true),
  ]),
  (12, _twelve[3].$2),
];

/// 15歳の分かれ道。名前は保存に使うので変えない。
enum Way {
  /// 高校の部活。日本のほかは、地元のクラブ（言葉は `l10n.dart` の `townClub` が替える）。
  school([Ability.mental, Ability.stamina, Ability.footwork]),

  /// 海外のアカデミー。
  academy([Ability.serve, Ability.forehand, Ability.backhand, Ability.returning]);

  const Way(this.focus);

  /// 3年間でよく伸びる能力。
  final List<Ability> focus;
}

const _g = Tier.regional, _l = Tier.ladder, _c = Tier.circuit, _s = Tier.slamJr;

/// 高校の3年間。どの月も3つで、保存に使うので並べ替えない。
final _school = <(int, List<Event>)>[
  (4, [
    const Event(_g, Surface.clay, 0, Say('若葉地区大会', 'Young Leaf District Open'), 'clover'),
    _twelve[0].$2[2],
    _twelve[0].$2[3],
  ]),
  (6, const [
    Event(_g, Surface.hard, 0, Say('雨あがり地区大会', 'After-Rain District Open'), 'coral', trait: Trait.wind),
    Event(_n, Surface.clay, 0, Say('全国ジュニア・クレー', 'National Juniors on Clay'), 'rossa', far: true),
    Event(Tier.teamLocal, Surface.hard, 0, Say('高校団体戦・地区予選', 'High School Team District Round'), 'home', trait: Trait.home),
  ]),
  (7, [
    const Event(_g, Surface.clay, 0, Say('せみしぐれ地区大会', 'Midsummer District Open'), 'lake', trait: Trait.heat),
    _twelve[1].$2[2],
    _twelve[1].$2[3],
  ]),
  (8, [
    const Event(_g, Surface.hard, 0, Say('入道雲地区大会', 'Thundercloud District Open'), 'olive', trait: Trait.heat),
    _twelve[2].$2[2],
    const Event(Tier.teamNation, Surface.hard, 0, Say('高校団体戦・全国大会', 'High School Team Nationals'), 'pearl', trait: Trait.heat, far: true),
  ]),
  (10, const [
    Event(_g, Surface.hard, 0, Say('メイプル地区オープン', 'Maple District Open'), 'maple', trait: Trait.indoor),
    Event(_n, Surface.hard, 0, Say('全国ジュニア・秋', 'National Juniors, Autumn'), 'river', far: true),
    Event(_w, Surface.hard, 0, Say('イースタンパール・ジュニア', 'Eastern Pearl Juniors'), 'pearl', trait: Trait.heat, far: true),
  ]),
  (12, [
    const Event(_g, Surface.hard, 0, Say('初雪地区大会', 'First Snow District Open'), 'monte', trait: Trait.altitude),
    _twelve[3].$2[2],
    _twelve[3].$2[3],
  ]),
];

/// アカデミーの3年間。はじめの1つは、いつもアカデミーの中の入れ替え戦。
const _academy = <(int, List<Event>)>[
  (1, [
    Event(_l, Surface.hard, 0, Say('冬の入れ替え戦', 'Winter Court Challenge'), 'academy'),
    Event(_c, Surface.clay, 0, Say('コルクの森ジュニア', 'Cork Forest Juniors'), 'olive', far: true),
    Event(_s, Surface.hard, 0, Say('サザンスカイ・ジュニア選手権', 'Southern Sky Junior Championships'), 'southern', trait: Trait.heat, far: true),
  ]),
  (3, [
    Event(_l, Surface.clay, 0, Say('春の入れ替え戦', 'Spring Court Challenge'), 'academy'),
    Event(_c, Surface.hard, 0, Say('灯台ジュニア', 'Lighthouse Juniors'), 'coral', trait: Trait.wind, far: true),
    Event(Tier.world, Surface.hard, 0, Say('スカイライン国際ジュニア', 'Skyline International Juniors'), 'monte', trait: Trait.altitude, far: true),
  ]),
  (6, [
    Event(_l, Surface.clay, 0, Say('初夏の入れ替え戦', 'Early Summer Court Challenge'), 'academy'),
    Event(_c, Surface.clay, 0, Say('ぶどう畑ジュニア', 'Vineyard Juniors'), 'rossa', far: true),
    Event(_s, Surface.clay, 0, Say('リュミエール・ジュニア選手権', 'Lumiere Junior Championships'), 'lumiere', far: true),
  ]),
  (7, [
    Event(_l, Surface.hard, 0, Say('真夏の入れ替え戦', 'Midsummer Court Challenge'), 'academy', trait: Trait.heat),
    Event(_c, Surface.grass, 0, Say('ひつじ丘ジュニア', 'Sheep Hill Juniors'), 'lake', far: true),
    Event(_s, Surface.grass, 0, Say('グリーンフィールド・ジュニア選手権', 'Greenfield Junior Championships'), 'meadow', trait: Trait.wind, far: true),
  ]),
  (9, [
    Event(_l, Surface.hard, 0, Say('秋の入れ替え戦', 'Autumn Court Challenge'), 'academy'),
    Event(_c, Surface.hard, 0, Say('川港ジュニア', 'River Port Juniors'), 'river', far: true),
    Event(_s, Surface.hard, 0, Say('ハーバーライト・ジュニア選手権', 'Harborlight Junior Championships'), 'harbor', far: true),
  ]),
  (11, [
    Event(_l, Surface.hard, 0, Say('年の終わりの入れ替え戦', 'Year-End Court Challenge'), 'academy'),
    Event(_c, Surface.hard, 0, Say('冬の広場ジュニア', 'Winter Square Juniors'), 'winter', trait: Trait.indoor, far: true),
    Event(Tier.world, Surface.clay, 0, Say('オレンジ国際ジュニア', 'Orange Grove International Juniors'), 'maple', trait: Trait.heat, far: true),
  ]),
];

final _years = <(int, Surface, Way?), List<(int, List<Event>)>>{};

/// その年の月と大会。[year] は18歳が0で、12歳は -6。「ふるさと」の大会は、[home]（育った国のコート）で行われる。
/// 15〜17歳（-3〜-1）は、選んだ [way] で中身が替わる。
List<(int, List<Event>)> monthsOf(int year, {Surface home = Surface.hard, Way? way}) => _years[(year >= 0 ? 0 : year == -6 ? -6 : year < -3 ? -5 : -3, home, year < 0 && year >= -3 ? way ?? Way.school : null)] ??= [
      for (final (m, events) in year >= 0 ? calendar : year == -6 ? _twelve : year < -3 ? _teens : way == Way.academy ? _academy : _school) (m, [for (final e in events) e.town == 'home' ? e.on(home) : e]),
    ];

const _juniorTable = [(0, 500), (15, 300), (30, 200), (80, 120), (150, 60), (280, 32), (450, 16), (700, 8), (1000, 4), (1400, 2), (1800, 1)];

/// 国内のジュニアの順位。
int juniorRankOf(int points) => rankIn(_juniorTable, points);

/// ジュニアの壁。越えると、1つ上の大会に出られる。
const juniorWalls = [(200, Say('地区の大会', 'district events')), (60, Say('全国の大会', 'national events')), (16, Say('国際ジュニア', 'international juniors')), (1, Say('国内の1位', 'national No. 1'))];

/// 1歳ごとに、同い年の相手が強くなる量。
const juniorStep = 6.2;

/// 12歳のときと比べた、その年の相手の強さ。体のできてくる15歳からは、伸びがゆるやかになる。
double juniorLift(int year) => juniorStep * min(year + 6, 2) + 4.4 * max(0, year + 4);

const _worldTable = [(0, 1500), (40, 900), (100, 640), (200, 420), (330, 250), (480, 150), (700, 80), (1000, 48), (1500, 20), (2200, 8), (3200, 2), (4000, 1)];

/// 世界のジュニアの順位。アカデミーではこちらを使う。
int worldRankOf(int points) => rankIn(_worldTable, points);
const worldWalls = [(700, Say('国際ジュニア', 'the junior circuit')), (350, Say('上の段の大会', 'the world series')), (200, Say('ジュニアの4大大会', 'the junior slams')), (1, Say('ジュニア世界1位', 'junior world No. 1'))];
