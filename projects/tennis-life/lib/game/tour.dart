import 'dart:math';

import '../l10n.dart';
import 'data.dart';

/// 大会の段階。[points] と [prizes] は本戦で勝った数（0〜優勝）の順。
enum Tier {
  /// 合間の小さな大会。画面には出さず、まとめて結果にする。
  minor(Say('小さな大会', 'Minor event'), [66, 68, 70, 72], [], 9999, 9999, [0, 2, 5, 9, 16], [0, 150, 300, 550, 900]),
  challenger(Say('下部大会', 'Challenger'), [64, 66, 68, 70, 72], [], 9999, 9999, [0, 11, 26, 45, 70, 105],
      [300, 700, 1400, 2600, 5000, 9000]),
  tour(Say('ツアー大会', 'Tour event'), [69, 71, 73, 76, 79], [66, 68], 150, 420, [8, 25, 50, 90, 140, 220],
      [3000, 6000, 12000, 22000, 45000, 90000]),
  slam(Say('4大大会', 'Grand slam'), [70, 72, 74, 76, 79, 82, 85], [67, 69], 100, 260, [15, 50, 95, 180, 360, 560, 750, 1000],
      [40000, 70000, 110000, 180000, 320000, 600000, 1200000, 2500000]);

  const Tier(this.label, this.main, this.qualifying, this.mainRank, this.qualifyingRank, this.points, this.prizes);
  final Say label;

  /// 相手の強さ。本戦と予選の、1回戦から順に。
  final List<int> main, qualifying;

  /// この順位までなら本戦（予選）に出られる。
  final int mainRank, qualifyingRank;
  final List<int> points, prizes;
}

class Event {
  const Event(this.tier, this.surface, this.cost, this.title, this.town, {this.trait, this.far = false});
  final Tier tier;
  final Surface surface;
  final int cost;
  final Say title;

  /// 町。同じ町に、季節を変えて別の大会が来る。思い出の保存に使うので変えない。
  final String town;
  final Trait? trait;
  final bool far;
}

/// 町に残る思い出。後ろのものほど強く、上書きされない。
enum Memory { bitter, settled, firstWin, title }

/// 町ごとに1つ。[slot] はそれが起きた回、[foe] は最後の相手。
class Mark {
  const Mark(this.kind, this.slot, this.foe);
  final Memory kind;
  final int slot;
  final Say foe;

  /// 客が名前を覚えている。
  bool get loved => kind.index >= Memory.firstWin.index;

  Say get label {
    final m = monthName(calendar[slot].$1);
    return switch (kind) {
      Memory.bitter => Say('${m.ja}に${foe.ja}に負けた町。借りがある', 'You lost to ${foe.en} here in ${m.en}. A score to settle'),
      Memory.settled => Say('${m.ja}に、苦い負けの借りを返した町', 'You settled an old score here in ${m.en}'),
      Memory.firstWin => Say('${m.ja}に、プロで初めて勝った町', 'You won your first pro match here in ${m.en}'),
      Memory.title => Say('${m.ja}に優勝した町', 'You won a title here in ${m.en}'),
    };
  }
}

Say monthName(int m) => Say('$m月', const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m - 1]);

const _home = 500, _near = 900, _far = 2200, _tour = 4800, _slam = 5500;

/// 1年の9回。どの月も「近い下部大会・遠い下部大会・大きな大会」。土地も大会も架空。
const calendar = <(int, List<Event>)>[
  (1, [
    Event(Tier.challenger, Surface.hard, _near, Say('コーラルベイ杯', 'Coral Bay Cup'), 'coral', trait: Trait.heat),
    Event(Tier.challenger, Surface.clay, _far, Say('アルタ高原杯', 'Alta Highlands Cup'), 'alta', trait: Trait.altitude, far: true),
    Event(Tier.slam, Surface.hard, _slam, Say('サザンスカイ・オープン', 'Southern Sky Open'), 'southern', trait: Trait.heat, far: true),
  ]),
  (3, [
    Event(Tier.challenger, Surface.hard, _home, Say('ふるさとオープン', 'Hometown Open'), 'home', trait: Trait.home),
    Event(Tier.challenger, Surface.clay, _far, Say('ロッサ渓谷杯', 'Rossa Valley Cup'), 'rossa', far: true),
    Event(Tier.tour, Surface.hard, _tour, Say('デザートローズ・マスターズ', 'Desert Rose Masters'), 'desert', trait: Trait.wind, far: true),
  ]),
  (4, [
    Event(Tier.challenger, Surface.clay, _near, Say('オリーブヒル杯', 'Olive Hill Cup'), 'olive'),
    Event(Tier.challenger, Surface.grass, _far, Say('ノースメドウ杯', 'North Meadow Cup'), 'meadow', trait: Trait.wind, far: true),
    Event(Tier.tour, Surface.clay, _tour, Say('ポルトソーレ大会', 'Porto Sole Trophy'), 'porto', far: true),
  ]),
  (6, [
    Event(Tier.challenger, Surface.clay, _near, Say('テラコッタ杯', 'Terracotta Cup'), 'olive', trait: Trait.heat),
    Event(Tier.challenger, Surface.hard, _far, Say('スカイライン杯', 'Skyline Cup'), 'monte', trait: Trait.altitude, far: true),
    Event(Tier.slam, Surface.clay, _slam, Say('リュミエール・オープン', 'Lumiere Open'), 'lumiere', far: true),
  ]),
  (7, [
    Event(Tier.challenger, Surface.grass, _near, Say('クローバー杯', 'Clover Cup'), 'clover'),
    Event(Tier.challenger, Surface.clay, _far, Say('モンテベルデ杯', 'Monte Verde Cup'), 'monte', trait: Trait.altitude, far: true),
    Event(Tier.slam, Surface.grass, _slam, Say('グリーンフィールド選手権', 'Greenfield Championships'), 'meadow', trait: Trait.wind, far: true),
  ]),
  (8, [
    Event(Tier.challenger, Surface.hard, _home, Say('夏祭りオープン', 'Summer Festival Open'), 'home', trait: Trait.home),
    Event(Tier.challenger, Surface.grass, _far, Say('レイクサイド杯', 'Lakeside Cup'), 'lake', far: true),
    Event(Tier.tour, Surface.hard, _tour, Say('グランドリバー大会', 'Grand River Classic'), 'river', trait: Trait.heat, far: true),
  ]),
  (9, [
    Event(Tier.challenger, Surface.hard, _near, Say('シーブリーズ杯', 'Sea Breeze Cup'), 'coral', trait: Trait.wind),
    Event(Tier.challenger, Surface.clay, _far, Say('サンタリオ杯', 'Santa Rio Cup'), 'rossa', far: true),
    Event(Tier.slam, Surface.hard, _slam, Say('ハーバーライト・オープン', 'Harborlight Open'), 'harbor', far: true),
  ]),
  (10, [
    Event(Tier.challenger, Surface.hard, _near, Say('メイプルホール杯', 'Maple Hall Cup'), 'maple', trait: Trait.indoor),
    Event(Tier.challenger, Surface.grass, _far, Say('サウスコースト杯', 'South Coast Cup'), 'coast', trait: Trait.wind, far: true),
    Event(Tier.tour, Surface.clay, _tour, Say('アマポーラ大会', 'Amapola Trophy'), 'alta', trait: Trait.altitude, far: true),
  ]),
  (11, [
    Event(Tier.challenger, Surface.clay, _near, Say('レンガ倉庫杯', 'Brick Hall Cup'), 'maple', trait: Trait.indoor),
    Event(Tier.challenger, Surface.hard, _far, Say('ウインターライト杯', 'Winter Light Cup'), 'winter', trait: Trait.indoor, far: true),
    Event(Tier.tour, Surface.grass, _tour, Say('サザンクロス大会', 'Southern Cross Classic'), 'cross', far: true),
  ]),
];

const _rankTable = [(0, 900), (50, 600), (100, 412), (200, 270), (400, 160), (700, 100), (1100, 60), (2000, 30), (4000, 10), (8000, 1)];

/// 直近1年の点から世界の順位を出す。
int rankOf(int points) {
  for (var i = 1; i < _rankTable.length; i++) {
    final (p1, r1) = _rankTable[i];
    if (points > p1) continue;
    final (p0, r0) = _rankTable[i - 1];
    return (r0 + (r1 - r0) * (points - p0) / (p1 - p0)).round();
  }
  return 1;
}

/// 順位の壁。ここを越えると、出られる大会が増える。
enum Wall {
  tourQualifying(420, Say('ツアー大会の予選', 'tour qualifying')),
  slamQualifying(260, Say('4大大会の予選', 'grand slam qualifying')),
  tourMain(150, Say('ツアー大会の本戦', 'direct entry to tour events')),
  slamMain(100, Say('4大大会の本戦', 'direct entry to the grand slams'));

  const Wall(this.rank, this.label);
  final int rank;
  final Say label;

  static Wall? next(int rank) => values.where((w) => rank > w.rank).firstOrNull;

  int gap(int points) {
    var need = 0;
    while (rankOf(points + need) > rank) {
      need++;
    }
    return need;
  }
}

/// 相手の名字。作り物だけ。男女どちらの話でも使えるよう、名は頭文字にする。
const _surnames = [
  Say('サルモラ', 'Salmora'), Say('ハルデン', 'Halden'), Say('モルヴェイン', 'Morvane'), Say('テッサーロ', 'Tessaro'),
  Say('ブランデル', 'Brandel'), Say('リンドヴァル', 'Lindvarr'), Say('オルティーガ', 'Ortiega'), Say('ケストラン', 'Kestran'),
  Say('ドレイモンド', 'Draymond'), Say('イルヴァネ', 'Ilvane'), Say('コルヴィッシュ', 'Corvish'), Say('ヴェルナック', 'Vernack'),
  Say('アシュコム', 'Ashcombe'), Say('ノルデイル', 'Nordale'), Say('ファルケッタ', 'Falchetta'), Say('ザヴェリン', 'Zaverin'),
  Say('トルミナ', 'Tolmina'), Say('ペルグレイ', 'Pelgray'), Say('ロスメア', 'Rosmere'), Say('ガルディノ', 'Gardino'),
  Say('ベルカント', 'Belcant'), Say('クラヴィス', 'Clavis'), Say('ドーヴェル', 'Dauvel'), Say('エストラーダン', 'Estradan'),
  Say('フィンマーク', 'Finmarck'), Say('グレイホルム', 'Greyholm'), Say('ホルンベック', 'Hornbeck'), Say('イザルデ', 'Isarde'),
  Say('ヤノヴィエ', 'Janovie'), Say('カルデーノ', 'Kaldeno'), Say('ラグランド', 'Lagrand'), Say('マルケリン', 'Markelin'),
  Say('ネヴィアン', 'Nevian'), Say('オドリック', 'Odrick'), Say('パラディーソ', 'Paradiso'), Say('クインベル', 'Quimbel'),
  Say('ラヴェンホル', 'Ravenhol'), Say('ソルベルグ', 'Solbergh'), Say('タリヴァン', 'Talivan'), Say('ウルメア', 'Ulmere'),
  Say('ヴァレンツ', 'Valentz'), Say('ウィルデン', 'Wilden'), Say('イェスタード', 'Yestard'), Say('ゾルナー', 'Zolner'),
  Say('アルマーニョ', 'Almagno'), Say('ボスウェイ', 'Bosway'), Say('チェルカ', 'Cerka'), Say('デルヴォー', 'Delvaux'),
];

const _shape = {
  Style.power: [8, -2, 9, 1, -5, -5, -4, -2],
  Style.grinder: [-8, 1, -1, 1, -13, 9, 10, 1],
  Style.net: [6, -4, -2, -6, 12, 3, -5, -4],
  Style.allRound: [0, 0, 0, 0, 0, 0, 0, 0],
};

const _foeNotes = {
  Style.power: Say('一撃が速い。走らせると乱れる。', 'Hits huge, but falters on the run.'),
  Style.grinder: Say('どこまでも拾う。前に出るのは苦手。', 'Chases everything. Uneasy at the net.'),
  Style.net: Say('すぐ前に出てくる。バックハンドは細い。', 'Rushes the net. Shaky backhand.'),
  Style.allRound: Say('穴がない。先に崩れないことが大事。', 'No weak spot. Stay patient.'),
};

class Pro {
  Pro(this.id, this.name, this.style, this.level, this.habits);
  final int id;
  final Say name;
  final Style style;
  final double level;
  final List<Habit> habits;

  /// その日の出来 [day] を足した相手。
  Opponent on(Surface surface, Say round, double day) => Opponent(
        Player(name, style, [for (final d in _shape[style]!) (level + day + d).round().clamp(1, 99)]),
        surface,
        round,
        _foeNotes[style]!,
        id: id,
        habits: habits,
      );
}

/// ツアーの顔ぶれ。[seed] だけで決まるので、保存は番号1つで足りる。
class Roster {
  Roster(this.seed, Style mine) {
    final rng = Random(seed);
    final names = [..._surnames]..shuffle(rng);
    pros = [
      for (final (i, last) in names.indexed)
        () {
          final initial = String.fromCharCode(65 + rng.nextInt(26));
          return Pro(i, Say('$initial・${last.ja}', '$initial. ${last.en}'), Style.values[rng.nextInt(4)],
              58 + 28 * i / (names.length - 1), _twoHabits(rng));
        }(),
    ];
    // 自分と違う型にすると、当たるたびに勝負の形がはっきりする
    final style = switch (mine) {
      Style.power => Style.grinder,
      Style.grinder => Style.net,
      Style.net => Style.power,
      Style.allRound => Style.power,
    };
    rivalHabits = _twoHabits(rng);
    rivalStyle = style;
    rivalStops = ([for (var i = 0; i < calendar.length; i++) i]..shuffle(rng)).take(7).toSet();
  }

  final int seed;
  late final List<Pro> pros;
  late final Style rivalStyle;
  late final List<Habit> rivalHabits;

  /// ライバルが、近くの大会に出る回。
  late final Set<int> rivalStops;

  static const rivalId = 100, rivalName = Say('ノア・ヴァルシュ', 'Noa Valsh');

  Pro rival(int slot) => Pro(rivalId, rivalName, rivalStyle, 64 + slot * .6, rivalHabits);

  static List<Habit> _twoHabits(Random rng) => ([...Habit.values]..shuffle(rng)).take(2).toList();

  /// 強さが [target] に近い人から1人。[except] にはもう当たった人を入れる。
  Pro near(num target, Random rng, Set<int> except) {
    final close = pros.where((p) => !except.contains(p.id)).toList()
      ..sort((a, b) => (a.level - target).abs().compareTo((b.level - target).abs()));
    return close[rng.nextInt(6)];
  }
}
