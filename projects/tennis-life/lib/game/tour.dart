import 'dart:math';

import '../l10n.dart';
import 'data.dart';
import 'deeds.dart';
import 'junior.dart';

/// 大会の段階。[points] と [prizes] は本戦で勝った数（0〜優勝）の順。点は現実の男子ツアー（2026年）と同じで、出場の順位はその目安。
enum Tier {
  futures(Say('下部ツアー', 'Entry-level tour'), [65, 67, 69, 72, 74], [], 9999, 9999, [0, 1, 3, 7, 14, 25], (0, 0), [300, 500, 850, 1400, 2500, 4300]),
  challenger(Say('チャレンジャー', 'Challenger'), [66, 68, 71, 73, 76], [64, 66], 350, 650, [0, 7, 14, 25, 50, 100], (4, 2),
      [1000, 1700, 2900, 5000, 8500, 14500]),
  t250(Say('ツアー250', 'Tour 250'), [70, 74, 78, 83, 88], [67, 69], 100, 260, [0, 25, 50, 100, 165, 250], (13, 7), [7500, 12000, 21000, 36000, 62000, 110000]),
  t500(Say('ツアー500', 'Tour 500'), [74, 78, 84, 89, 94], [69, 71], 50, 150, [0, 50, 100, 200, 330, 500], (25, 13), [22000, 40000, 75000, 140000, 260000, 490000]),
  t1000(Say('ツアー1000', 'Tour 1000'), [73, 78, 83, 88, 93, 97, 99], [68, 70], 75, 200, [10, 30, 50, 100, 200, 400, 650, 1000], (20, 10),
      [24000, 36000, 60000, 100000, 190000, 330000, 600000, 1100000]),
  slam(Say('4大大会', 'Grand slam'), [71, 76, 82, 88, 93, 97, 99], [66, 68, 70], 100, 236, [10, 50, 100, 200, 400, 800, 1300, 2000], (30, 16),
      [100000, 150000, 230000, 380000, 650000, 1250000, 2500000, 4500000]),

  /// 上位8人だけ。はじめの3試合は総当たりで、2勝すれば準決勝へ進む。
  finals(Say('最終戦', 'Season finals'), [92, 94, 96, 98, 99], [], 8, 8, [0, 200, 400, 600, 1000, 1500], (0, 0), [330000, 720000, 1100000, 1500000, 2600000, 5000000]),

  // 12〜14歳。強さは12歳のときのもので、年ごとに上がる（juniorStep）。賞金は無い
  town(Say('町の大会', 'Town juniors'), [21, 25, 30], [], 9999, 9999, [0, 4, 10, 22], (0, 0), [0, 0, 0, 0]),
  district(Say('地区の大会', 'District juniors'), [26, 30, 34, 38], [], 200, 200, [4, 12, 28, 50, 90], (0, 0), [0, 0, 0, 0, 0]),
  national(Say('全国の大会', 'National juniors'), [31, 35, 38, 41, 43], [], 60, 60, [15, 40, 80, 140, 220, 360], (0, 0), [0, 0, 0, 0, 0, 0]),
  junior(Say('国際ジュニア', 'International juniors'), [35, 38, 41, 43, 45], [], 16, 16, [30, 80, 150, 250, 400, 650], (0, 0), [0, 0, 0, 0, 0, 0]),

  // 15〜17歳。強さはどれも12歳のときのもので、年ごとに上がる（juniorLift）。はじめの3つが高校、あとの4つがアカデミー
  regional(Say('地区の大会', 'District juniors'), [27, 31, 35, 38], [], 9999, 9999, [4, 12, 28, 50, 90], (0, 0), [0, 0, 0, 0, 0]),
  teamLocal(Say('団体戦・地区予選', 'Team event, district'), [28, 32, 36], [], 9999, 9999, [6, 16, 32, 60], (0, 0), [0, 0, 0, 0]),
  teamNation(Say('団体戦・全国大会', 'Team event, national'), [32, 36, 39, 42], [], 9999, 9999, [20, 50, 100, 180, 300], (0, 0), [0, 0, 0, 0, 0]),
  ladder(Say('入れ替え戦', 'Court challenge'), [29, 34, 38], [], 9999, 9999, [0, 6, 14, 30], (0, 0), [0, 0, 0, 0]),
  circuit(Say('国際ジュニア・下の段', 'Junior circuit'), [29, 33, 37, 40], [], 700, 700, [8, 30, 65, 120, 210], (0, 0), [0, 0, 0, 0, 0]),
  world(Say('国際ジュニア・上の段', 'Junior world series'), [33, 36, 39, 42, 44], [], 350, 350, [20, 60, 120, 200, 320, 500], (0, 0), [0, 0, 0, 0, 0, 0]),
  slamJr(Say('ジュニアの4大大会', 'Junior grand slam'), [35, 38, 41, 43, 45], [], 200, 200, [40, 100, 200, 350, 600, 1000], (0, 0), [0, 0, 0, 0, 0, 0]);

  const Tier(this.label, this.main, this.qualifying, this.mainRank, this.qualifyingRank, this.points, this.qualified, this.prizes);
  final Say label;

  /// 相手の強さ。本戦と予選の、1回戦から順に。
  final List<int> main, qualifying;

  /// この順位までなら本戦（予選）に出られる。
  final int mainRank, qualifyingRank;
  final List<int> points, prizes;

  /// 予選を勝ち上がったときと、最後で負けたときの点。
  final (int, int) qualified;

  /// 上のツアー。
  bool get big => index >= Tier.t250.index && index <= Tier.finals.index;

  /// 仲間2人と戦い、3試合のうち2つ取れば次へ進む。
  bool get team => this == teamLocal || this == teamNation;

  /// 4大大会と最終戦。いちばん大きな会場で行われる。
  bool get grand => this == slam || this == finals;

  /// シードが付く順位。本戦の人数の4分の1。
  int get seeds => switch (this) { slam || t1000 => 32, t250 || t500 => 8, _ => 0 };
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

  Event on(Surface s) => s == surface ? this : Event(tier, s, cost, title, town, trait: trait, far: far);
}

/// ツアーの決まり。初めて関わったときに、1つずつ説明する。
enum Rule {
  qualifying(Say('予選', 'Qualifying'),
      Say('順位が少し足りない人は、本戦の前に予選を戦う。勝ち上がると本戦に入れて、点も少し多くもらえる。',
          'If your ranking falls just short, you play qualifying first. Win through and you join the main draw, with a few extra points.')),
  lucky(Say('繰り上がり', 'Lucky loser'),
      Say('予選の最後で負けた。それでも、本戦の選手が休めば、空いた席に入れることがある。荷物をまとめる前に、電話が鳴った。',
          'You lost in the last round of qualifying. But when someone withdraws, the empty place can be yours. The phone rang before you had packed.')),
  wild(Say('推薦枠', 'Wild card'),
      Say('主催者は、順位に関係なく何人かを招ける。あなたの名前を覚えている町が、本戦の席を用意してくれた。',
          'Organizers can invite a few players whatever their ranking. A town that remembers your name saved you a place.')),
  lastYear(Say('去年の点', 'Last year\'s points'),
      Say('順位は、直近1年の成績で決まる。去年の同じ月に取った点は、その月が終わると消える。勝った大会ほど、次の年は守る側になる。',
          'Your ranking counts the last twelve months. Points from the same month last year drop off when it ends. The bigger the win, the more you must defend.')),
  direct(Say('4大大会の本戦', 'Into the grand slams'),
      Say('4大大会の本戦には、順位の順に104人が予選なしで入れる。世界の100位が、その目安だ。そのかわり、休むと0点が1年残る。',
          'The 104 best-ranked entrants go straight into the grand slam main draw. That means about the top 100. In return, skipping one leaves a zero on your record for a year.')),
  seed(Say('シード', 'Seeding'),
      Say('4大大会では、上位32人にシードが付く。シード同士は、3回戦まで当たらない。',
          'At a grand slam the top 32 are seeded. Seeds can\'t meet each other before the third round.')),
  duty(Say('出る義務', 'Required events'),
      Say('ツアー1000の本戦に入れる順位になると、出る義務ができる。けがでも、休むと0点が1年残る。順位に数える大会は18。0点の枠が、その1つを埋めてしまう。',
          'Once you rank high enough for the Tour 1000 main draws, you\'re required to play them. Miss one, even injured, and a zero fills one of your 18 counted events for a year.')),
  protect(Say('守られた順位', 'Protected ranking'),
      Say('長いけがで休んだ人は、休む前の順位で大会に申し込める。使えるのは、戻ってから9大会まで。シードには使えない。',
          'After a long injury you may enter events with the ranking you had before it. It lasts for nine events, and never earns you a seed.')),
  finals(Say('年末の最終戦', 'The season finals'),
      Say('今年いちばん点を取った8人だけの大会。ここの点は、数える18大会に上乗せされる。はじめの3試合は総当たりで、負けても次がある。2勝すれば準決勝へ進む。',
          'Only the eight best of the year play here, and the points come on top of your 18 events. You start with three group matches, so one loss doesn\'t end it. Win two to reach the semifinals.'));

  const Rule(this.title, this.text);
  final Say title, text;
}

/// 町に残る思い出。後ろのものほど強く、上書きされない。
enum Memory { bitter, settled, firstWin, title }

/// 町ごとに1つ。[slot] はそれが起きた回（18歳の1月からの通し）、[foe] は最後の相手。
class Mark {
  const Mark(this.kind, this.slot, this.foe);
  final Memory kind;
  final int slot;
  final Say foe;

  /// 客が名前を覚えている。子どもの頃のことは、自分だけが覚えている。
  bool get loved => slot >= 0 && kind.index >= Memory.firstWin.index;

  /// [now] と同じ年のことなら月だけ、前の年のことなら年齢も付ける。
  Say label(int now, [Way? way]) {
    final year = yearOf(slot), month = monthName(monthsOf(year, way: way)[slot % calendar.length].$1);
    final m = year == yearOf(now) ? month : Say('${year + 18}歳の${month.ja}', '${month.en}, age ${year + 18}');
    return switch (kind) {
      Memory.bitter => Say('${m.ja}に${foe.ja}に負けた町。借りがある', 'You lost to ${foe.en} here in ${m.en}. A score to settle'),
      Memory.settled => Say('${m.ja}に、苦い負けの借りを返した町', 'You settled an old score here in ${m.en}'),
      Memory.firstWin => slot < 0
          ? Say('${m.ja}に、生まれて初めて勝った町', 'You won the first match of your life here in ${m.en}')
          : Say('${m.ja}に、プロで初めて勝った町', 'You won your first pro match here in ${m.en}'),
      Memory.title => Say('${m.ja}に優勝した町', 'You won a title here in ${m.en}'),
    };
  }
}

Say monthName(int m) => Say('$m月', const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m - 1]);

const _home = 500, _near = 900, _far = 2600, _tour = 4200, _big = 4800, _slam = 5500;

/// 1年の9回。どの月も「下部ツアー・チャレンジャー・その月の一番大きな大会・250・500」の順で、保存に使うので並べ替えない。
/// 11月だけ、上位8人の最終戦が付く。土地も大会も架空。
const calendar = <(int, List<Event>)>[
  (1, [
    Event(Tier.futures, Surface.hard, _near, Say('コーラルベイ杯', 'Coral Bay Cup'), 'coral', trait: Trait.heat),
    Event(Tier.challenger, Surface.clay, _far, Say('アルタ高原杯', 'Alta Highlands Cup'), 'alta', trait: Trait.altitude, far: true),
    Event(Tier.slam, Surface.hard, _slam, Say('サザンスカイ・オープン', 'Southern Sky Open'), 'southern', trait: Trait.heat, far: true),
    Event(Tier.t250, Surface.hard, _tour, Say('サザンクロス大会', 'Southern Cross Classic'), 'cross', trait: Trait.wind, far: true),
    Event(Tier.t500, Surface.hard, _big, Say('サンゴ礁大会', 'Great Reef Championships'), 'coast', trait: Trait.heat, far: true),
  ]),
  (3, [
    Event(Tier.futures, Surface.hard, _home, Say('ふるさとオープン', 'Hometown Open'), 'home', trait: Trait.home),
    Event(Tier.challenger, Surface.clay, _far, Say('ロッサ渓谷杯', 'Rossa Valley Cup'), 'rossa', far: true),
    Event(Tier.t1000, Surface.hard, _big, Say('デザートローズ・マスターズ', 'Desert Rose Masters'), 'desert', trait: Trait.wind, far: true),
    Event(Tier.t250, Surface.clay, _tour, Say('アマポーラ大会', 'Amapola Trophy'), 'alta', trait: Trait.altitude, far: true),
    Event(Tier.t500, Surface.hard, _big, Say('カクタス大会', 'Cactus Classic'), 'monte', trait: Trait.heat, far: true),
  ]),
  (4, [
    Event(Tier.futures, Surface.clay, _near, Say('オリーブヒル杯', 'Olive Hill Cup'), 'olive'),
    Event(Tier.challenger, Surface.grass, _far, Say('ノースメドウ杯', 'North Meadow Cup'), 'meadow', trait: Trait.wind, far: true),
    Event(Tier.t1000, Surface.clay, _big, Say('ポルトソーレ大会', 'Porto Sole Trophy'), 'porto', far: true),
    Event(Tier.t250, Surface.clay, _tour, Say('ロッサ城下大会', 'Rossa Castle Open'), 'rossa', far: true),
    Event(Tier.t500, Surface.clay, _big, Say('オリーブ海岸大会', 'Olive Coast Trophy'), 'olive', trait: Trait.wind),
  ]),
  (6, [
    Event(Tier.futures, Surface.clay, _near, Say('テラコッタ杯', 'Terracotta Cup'), 'olive', trait: Trait.heat),
    Event(Tier.challenger, Surface.hard, _far, Say('スカイライン杯', 'Skyline Cup'), 'monte', trait: Trait.altitude, far: true),
    Event(Tier.slam, Surface.clay, _slam, Say('リュミエール・オープン', 'Lumiere Open'), 'lumiere', far: true),
    Event(Tier.t250, Surface.clay, _tour, Say('湖畔大会', 'Lakeshore Trophy'), 'lake', far: true),
    Event(Tier.t500, Surface.clay, _big, Say('赤レンガ大会', 'Red Brick Championships'), 'maple', far: true),
  ]),
  (7, [
    Event(Tier.futures, Surface.grass, _near, Say('クローバー杯', 'Clover Cup'), 'clover'),
    Event(Tier.challenger, Surface.clay, _far, Say('モンテベルデ杯', 'Monte Verde Cup'), 'monte', trait: Trait.altitude, far: true),
    Event(Tier.slam, Surface.grass, _slam, Say('グリーンフィールド選手権', 'Greenfield Championships'), 'meadow', trait: Trait.wind, far: true),
    Event(Tier.t250, Surface.grass, _tour, Say('クローバー大会', 'Clover Classic'), 'clover'),
    Event(Tier.t500, Surface.grass, _big, Say('ローズガーデン大会', 'Rose Garden Championships'), 'coast', trait: Trait.wind, far: true),
  ]),
  (8, [
    Event(Tier.futures, Surface.hard, _home, Say('夏祭りオープン', 'Summer Festival Open'), 'home', trait: Trait.home),
    Event(Tier.challenger, Surface.grass, _far, Say('レイクサイド杯', 'Lakeside Cup'), 'lake', far: true),
    Event(Tier.t1000, Surface.hard, _big, Say('グランドリバー大会', 'Grand River Classic'), 'river', trait: Trait.heat, far: true),
    Event(Tier.t250, Surface.hard, _tour, Say('コーラルベイ大会', 'Coral Bay Classic'), 'coral', trait: Trait.heat),
    Event(Tier.t500, Surface.hard, _big, Say('キャピタル大会', 'Capital Trophy'), 'harbor', trait: Trait.heat, far: true),
  ]),
  (9, [
    Event(Tier.futures, Surface.hard, _near, Say('シーブリーズ杯', 'Sea Breeze Cup'), 'coral', trait: Trait.wind),
    Event(Tier.challenger, Surface.clay, _far, Say('サンタリオ杯', 'Santa Rio Cup'), 'rossa', far: true),
    Event(Tier.slam, Surface.hard, _slam, Say('ハーバーライト・オープン', 'Harborlight Open'), 'harbor', far: true),
    Event(Tier.t250, Surface.hard, _tour, Say('レイクタウン大会', 'Lake Town Open'), 'lake', far: true),
    Event(Tier.t500, Surface.hard, _big, Say('ふるさと国際大会', 'Hometown International'), 'home', trait: Trait.home),
  ]),
  (10, [
    Event(Tier.futures, Surface.hard, _near, Say('メイプルホール杯', 'Maple Hall Cup'), 'maple', trait: Trait.indoor),
    Event(Tier.challenger, Surface.grass, _far, Say('サウスコースト杯', 'South Coast Cup'), 'coast', trait: Trait.wind, far: true),
    Event(Tier.t1000, Surface.hard, _big, Say('イースタンパール大会', 'Eastern Pearl Trophy'), 'pearl', trait: Trait.heat, far: true),
    Event(Tier.t250, Surface.hard, _tour, Say('ノースライト大会', 'Northern Light Open'), 'winter', trait: Trait.indoor, far: true),
    Event(Tier.t500, Surface.hard, _big, Say('メイプルホール大会', 'Maple Hall Championships'), 'maple', trait: Trait.indoor),
  ]),
  (11, [
    Event(Tier.futures, Surface.clay, _near, Say('レンガ倉庫杯', 'Brick Hall Cup'), 'maple', trait: Trait.indoor),
    Event(Tier.challenger, Surface.hard, _far, Say('ウインターライト杯', 'Winter Light Cup'), 'winter', trait: Trait.indoor, far: true),
    Event(Tier.t1000, Surface.hard, _big, Say('リュミエール屋内大会', 'Lumiere Indoor Masters'), 'lumiere', trait: Trait.indoor, far: true),
    Event(Tier.t250, Surface.hard, _tour, Say('ウインターライト大会', 'Winter Light Trophy'), 'winter', trait: Trait.indoor, far: true),
    Event(Tier.t500, Surface.hard, _big, Say('メドウアリーナ大会', 'Meadow Arena Championships'), 'meadow', trait: Trait.indoor, far: true),
    Event(Tier.finals, Surface.hard, _slam, Say('ザ・ファイナルエイト', 'The Final Eight'), 'eight', trait: Trait.indoor, far: true),
  ]),
];

/// 通しの回から、18歳を0とした年。12〜14歳は負の数になる。
int yearOf(int at) => (at / calendar.length).floor();

/// その月の一番大きな大会。
Event peakOf(int slot) => calendar[slot].$2[2];

/// 選んだ大会のほかに、その時期に回るツアー大会。順位が届かなければ、一つ下の段に出る。
const sideTrips = <List<Tier>>[
  [Tier.t250], [Tier.t1000, Tier.t250], [Tier.t1000, Tier.t500], [Tier.t1000], [Tier.t500], [Tier.t250, Tier.t250], [Tier.t1000], [Tier.t500], [Tier.t500],
];

const _rankTable = [
  (0, 1400), (20, 900), (50, 600), (100, 412), (180, 300), (240, 250), (300, 200), (430, 150), (620, 100), (1050, 50), (1550, 30), (2200, 20), (3700, 10), (4400, 7),
  (5000, 5), (6500, 3), (8800, 2), (11000, 1), //
];

/// 直近1年の点から世界の順位を出す。
int rankOf(int points) => rankIn(_rankTable, points);

int rankIn(List<(int, int)> table, int points) {
  for (var i = 1; i < table.length; i++) {
    final (p1, r1) = table[i];
    if (points > p1) continue;
    final (p0, r0) = table[i - 1];
    return (r0 + (r1 - r0) * (points - p0) / (p1 - p0)).round();
  }
  return 1;
}

/// 順位の壁。ここを越えると、出られる大会が増える。
enum Wall {
  challengerMain(350, Say('チャレンジャーの本戦', 'the challenger main draw')),
  tourQualifying(260, Say('ツアー250の予選', 'tour 250 qualifying')),
  slamQualifying(236, Say('4大大会の予選', 'grand slam qualifying')),
  slamMain(100, Say('4大大会の本戦', 'direct entry to the grand slams')),
  masters(75, Say('ツアー1000の本戦', 'direct entry to the tour 1000s')),
  seeded(32, Say('4大大会のシード', 'a grand slam seed')),
  finals(8, Say('年末の最終戦', 'the season finals'));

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

/// 下の段で当たる人を増やすために足した席（48〜99）の名字。前の記録の顔ぶれを変えないよう、分けて持つ。
const _moreSurnames = [
  Say('アルデーン', 'Alden'), Say('バルトーリ', 'Bartolli'), Say('カヴァネル', 'Cavanel'), Say('ダルシェフ', 'Darshev'),
  Say('エルムリン', 'Elmlin'), Say('フォスカーロ', 'Foscaro'), Say('ギルモント', 'Gilmont'), Say('ハーヴェス', 'Harveth'),
  Say('イングレン', 'Ingren'), Say('ジュリアーノフ', 'Julianov'), Say('カステーヌ', 'Castene'), Say('ロンバルド', 'Lombardo'),
  Say('メリドール', 'Meridor'), Say('ノクターン', 'Nocterne'), Say('オルセーノ', 'Orseno'), Say('プラヴィッツ', 'Pravitz'),
  Say('クアレン', 'Quallen'), Say('レンツォーネ', 'Renzone'), Say('セヴリック', 'Sevrick'), Say('トーレンス', 'Torrens'),
  Say('ウンベルグ', 'Umberg'), Say('ヴィスコーニ', 'Viscone'), Say('ヴォルケン', 'Volken'), Say('ワイズモア', 'Wisemore'),
  Say('ザネッティン', 'Zanettin'), Say('アスティエル', 'Astiel'), Say('ブリモンド', 'Brimond'), Say('コルデッリ', 'Cordelli'),
  Say('ドレヴィン', 'Drevin'), Say('エスピノール', 'Espinol'), Say('フェルドマール', 'Feldmar'), Say('グランヴィク', 'Granvik'),
  Say('ヘルミオン', 'Hermion'), Say('イストラン', 'Istran'), Say('ヤルヴィク', 'Jarvik'), Say('コヴァレンツ', 'Kovalenz'),
  Say('ランゼッタ', 'Lanzetta'), Say('モンテローニ', 'Monterone'), Say('ニールセルト', 'Nielsert'), Say('オステルマン', 'Ostermann'),
  Say('ペトロヴァン', 'Petrovan'), Say('リドルフィ', 'Ridolfi'), Say('サンテーロ', 'Santero'), Say('ティモレフ', 'Timorev'),
  Say('ウルバネク', 'Urbanek'), Say('ヴェステリン', 'Vesterin'), Say('ワルデナー', 'Waldener'), Say('ゼーリッヒ', 'Seelich'),
  Say('ベルモーラ', 'Belmora'), Say('コスタリアン', 'Costarian'), Say('デュランゴー', 'Durangau'), Say('ロヴェリーノ', 'Roverino'),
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
  Pro(this.id, this.name, this.style, this.level, this.habits, {this.age = 0});
  final int id;
  final Say name;
  final Style style;
  final double level;
  final int age;
  final List<Habit> habits;

  /// その日の出来 [day] を足した相手。
  /// 上位の相手も、特性と必殺技を磨いている。能力の数字には出ず、試合で効く。自分が特性と必殺技を育てきって、よく考えて選んでも、世界1位は50人に1人ほどになる分。
  static const polishMost = 7.8;
  static double polishAt(num level) => ((level - 66) / 24).clamp(0, 1) * polishMost;

  Opponent on(Surface surface, Say round, double day) => Opponent(
        _body(level + day),
        surface,
        round,
        _foeNotes[style]!,
        id: id,
        habits: habits,
        polish: polishAt(level),
      );

  /// 型どおりの山と谷。上位は99で頭打ちになって差が消えるので、能力は低めの所から並べ、残りを場数にする。
  Player _body(double at) {
    final shape = _shape[style]!, soft = Opponent.softOf(id).of, strong = Opponent.strongOf(id).of;
    double mean(List<int> l) => l.reduce((a, b) => a + b) / l.length;
    final force = mean([for (final d in shape) (at + d).round().clamp(1, 99)]);
    final shown = [
      for (final a in Ability.values) (min(at, 91) + shape[a.index] + (a == soft ? -5 : a == strong ? 5 : 0)).round().clamp(1, 99),
    ];
    return Player(name, style, shown, nerve: force - mean(shown));
  }
}

/// 年齢ごとの、一番良いころとの差。25〜29歳が山。
double curve(int age) => age < 25
    ? -(25 - age) * 1.7
    : age <= 29
        ? 0
        : age <= 32
            ? -(age - 29) * 1.2
            : -3.6 - (age - 32) * 2;

/// ツアーの顔ぶれ。[seed] と年だけで決まるので、保存は番号1つで足りる。
/// 48の席があり、座っている人は年を取って引退し、同じ席に新人が来る。
class Roster {
  Roster(this.seed, Style mine) {
    final rng = Random(seed);
    final names = _names = [..._surnames]..shuffle(rng), own = Random(seed + 11);
    _others = [..._moreSurnames]..shuffle(own);
    _first = [
      for (final (i, last) in names.indexed)
        () {
          final initial = String.fromCharCode(65 + rng.nextInt(26));
          return Pro(i, Say('$initial・${last.ja}', '$initial. ${last.en}'), Style.values[rng.nextInt(4)],
              58 + 42 * i / (names.length - 1), _twoHabits(rng));
        }(),
      // 前からいる48人とは別の乱数で作る。上の方の顔ぶれは変えない
      for (final (i, last) in _others.indexed)
        if (String.fromCharCode(65 + own.nextInt(26)) case final initial)
          Pro(_seats + i, Say('$initial・${last.ja}', '$initial. ${last.en}'), Style.values[own.nextInt(4)],
              58 + 22 * i / (_others.length - 1), _twoHabits(own)),
    ];
    // 自分と違う型にすると、当たるたびに勝負の形がはっきりする
    final style = switch (mine) {
      Style.power => Style.grinder,
      Style.grinder => Style.net,
      Style.net => Style.power,
      Style.allRound => Style.power,
    };
    starHabits = _twoHabits(rng);
    starStyle = style;
  }

  final int seed;
  late final List<Pro> _first;
  late final List<Say> _names, _others;
  static const _seats = 48;
  final Map<int, List<Pro>> _years = {};

  /// その年の顔ぶれ。[year] は主人公が18歳の年を0とする。
  List<Pro> prosIn(int year) => _years[year] ??= year < 0 ? _kids(year) : [
        for (final p in _first) _sitting(p, year),
        if (starAge(year) >= 18) star(year),
      ];

  /// 12〜17歳の、同い年の32人。番号は300から。プロになるのは、このうちのほんの数人。
  List<Pro> _kids(int year) {
    final rng = Random(seed + 7);
    return [
      for (var i = 0; i < 32; i++)
        () {
          final last = _names[(i * 5 + 3) % _names.length], initial = String.fromCharCode(65 + rng.nextInt(26));
          return Pro(kidId + i, Say('$initial・${last.ja}', '$initial. ${last.en}'), Style.values[rng.nextInt(4)], 19 + 25 * i / 31 + juniorLift(year), _twoHabits(rng), age: 18 + year);
        }(),
    ];
  }

  /// その席に、その年に座っている人。
  Pro _sitting(Pro first, int year) {
    final rng = Random(seed + first.id * 977);
    var p = first, age = 20 + rng.nextInt(13), left = year;
    var peak = first.level - curve(age);
    while (true) {
      final last = 33 + rng.nextInt(5);
      if (age + left <= last) return Pro(p.id, p.name, p.style, peak + curve(age + left), p.habits, age: age + left);
      left -= last - age + 1;
      age = 19;
      peak = first.level + 1 + rng.nextInt(7);
      final gen = p.id ~/ 200 + 1, from = first.id < _seats ? _names : _others, surname = from[(first.id + 17 * gen) % from.length], initial = String.fromCharCode(65 + rng.nextInt(26));
      p = Pro(first.id + 200 * gen, Say('$initial・${surname.ja}', '$initial. ${surname.en}'), Style.values[rng.nextInt(4)], 0, _twoHabits(rng));
    }
  }

  /// この年の始めまでに引退した、いちばん強かった人。
  Pro? retiredBy(int year) {
    final now = {for (final p in prosIn(year)) p.id};
    return prosIn(year - 1).where((p) => !now.contains(p.id) && p.level >= 72).fold(null, (a, b) => a == null || b.level > a.level ? b : a);
  }

  /// 10歳下の若手。30歳前後の壁になる。
  static const starId = 101, starName = Say('イリヤン・ソーレ', 'Ilian Sorre');
  static int starAge(int year) => year + 8;
  Pro star(int year) => Pro(starId, starName, starStyle == Style.power ? Style.allRound : Style.power, 96 - max(0, 22 - starAge(year)) * 3.5, starHabits.reversed.toList(),
      age: starAge(year));
  late final Style starStyle;
  late final List<Habit> starHabits;

  static const kidId = 300;
  static List<Habit> _twoHabits(Random rng) => ([...Habit.values]..shuffle(rng)).take(2).toList();

  /// この人生で会う顔なじみ。相部屋だったユッカと、ほかの4人。
  late final faces = {Face.jukka, ...([...Face.values]..remove(Face.jukka)..shuffle(Random(seed + 3))).take(4)};

  /// 強さが [target] に近い、顔なじみ。近い人がいても、当たるのはときどき。
  Pro? faceNear(num target, int dice, Set<int> except, int year) {
    final rng = Random(dice * 31 + 5);
    if (rng.nextInt(6) > 0) return null;
    final close = [
      for (final f in faces)
        if (!except.contains(f.id)) ?faceIn(f, year),
    ].where((p) => (p.level - target).abs() <= 3).toList();
    return close.isEmpty ? null : close[rng.nextInt(close.length)];
  }

  /// その年の顔なじみ。プロでない年は null。若いうちは、早く伸びる。
  Pro? faceIn(Face f, int year) {
    final age = f.ageIn(year);
    return age < 18 || age > f.until ? null : Pro(f.id, f.full, f.style, f.peak + (age < 25 ? (age - 25) * 3.2 : curve(age)), _twoHabits(Random(seed + f.id)), age: age);
  }

  /// 強さが [target] に近い人から1人。[except] にはもう当たった人を入れる。
  Pro near(num target, Random rng, Set<int> except, int year) {
    final close = prosIn(year).where((p) => !except.contains(p.id)).toList()
      ..sort((a, b) => (a.level - target).abs().compareTo((b.level - target).abs()));
    // 強さの幅は、前からいる48人のうち近い6人まで。その幅に入る全員から選ぶ（人数だけが増え、手ごわさは変わらない）
    final edge = (close.where((p) => p.id % 200 < _seats).elementAt(5).level - target).abs();
    final all = close.takeWhile((p) => (p.level - target).abs() <= edge).toList();
    return all[rng.nextInt(all.length)];
  }
}

/// 4大大会の名前。優勝を数えるのに使う。
final slamTitles = {for (final (_, events) in calendar) for (final e in events) if (e.tier == Tier.slam) e.title.ja};
