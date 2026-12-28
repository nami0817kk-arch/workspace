import '../l10n.dart';
import 'data.dart';
import 'junior.dart';
import 'tour.dart';
import 'weeks.dart';

/// 1つの大会が開かれる週。[at] はその回の何週目からか（0始まり）。
class Fair {
  const Fair(this.event, this.slot, this.at, [this.weeks = 1]);
  final Event event;
  final int slot, at, weeks;

  int get end => at + weeks;
  bool clashes(Fair o) => at < o.end && o.at < end;
}

/// `calendar` の並び（下部・チャレンジャー・一番大きな大会・250・500・最終戦）が始まる週。
const _peaks = [2, 6, 3, 3, 3, 3, 2, 3, 2], _t250 = [1, 2, 2, 2, 2, 2, 1, 2, 0], _t500 = [1, 3, 2, 2, 1, 2, 1, 2, 1];

/// ほかに回るツアー大会。(始まる週, 週の数, 大会)。土地も大会も架空。
const _more = <List<(int, int, Event)>>[
  [(0, 1, Event(Tier.t250, Surface.hard, 4200, Say('オーシャンロード大会', 'Ocean Road Open'), 'coast', trait: Trait.wind, far: true))],
  [
    (0, 1, Event(Tier.t250, Surface.hard, 4200, Say('冬の港大会', 'Winter Harbor Open'), 'harbor', trait: Trait.indoor, far: true)),
    (1, 1, Event(Tier.t500, Surface.hard, 4800, Say('ノースホール大会', 'North Hall Championships'), 'winter', trait: Trait.indoor, far: true)),
    (4, 2, Event(Tier.t1000, Surface.hard, 4800, Say('サンバレー・マスターズ', 'Sun Valley Masters'), 'monte', trait: Trait.heat, far: true)),
  ],
  [
    (0, 1, Event(Tier.t250, Surface.clay, 4200, Say('テラコッタ大会', 'Terracotta Open'), 'olive')),
    (1, 1, Event(Tier.t1000, Surface.clay, 4800, Say('ブルーコースト・マスターズ', 'Blue Coast Masters'), 'cross', far: true)),
  ],
  [(0, 2, Event(Tier.t1000, Surface.clay, 4800, Say('アルタ・マスターズ', 'Alta Masters'), 'alta', trait: Trait.altitude, far: true))],
  [(0, 1, Event(Tier.t250, Surface.grass, 4200, Say('朝つゆの芝大会', 'Morning Dew Open'), 'meadow', far: true))],
  [
    (0, 1, Event(Tier.t250, Surface.clay, 4200, Say('山あいの大会', 'Mountain Pass Open'), 'monte', trait: Trait.altitude, far: true)),
    (1, 1, Event(Tier.t250, Surface.clay, 4200, Say('ロッサ夏大会', 'Rossa Summer Open'), 'rossa', far: true)),
  ],
  [(0, 1, Event(Tier.t1000, Surface.hard, 4800, Say('リバーサイド・マスターズ', 'Riverside Masters'), 'river', trait: Trait.heat, far: true))],
  [(1, 1, Event(Tier.t250, Surface.hard, 4200, Say('パール湾大会', 'Pearl Bay Open'), 'pearl', trait: Trait.heat, far: true))],
  [(3, 1, Event(Tier.t250, Surface.hard, 4200, Say('ノースライト屋内大会', 'Northern Light Indoors'), 'winter', trait: Trait.indoor, far: true))],
];

/// 下の段の大会は、毎週どこかの町で開かれる。
const _towns = [
  ('coral', Say('コーラルベイ', 'Coral Bay')), ('olive', Say('オリーブヒル', 'Olive Hill')), ('maple', Say('メイプルホール', 'Maple Hall')), ('clover', Say('クローバー', 'Clover')),
  ('lake', Say('レイクサイド', 'Lakeside')), ('rossa', Say('ロッサ', 'Rossa')), ('harbor', Say('ハーバー', 'Harbor')), ('meadow', Say('メドウ', 'Meadow')), //
  ('river', Say('グランドリバー', 'Grand River')), ('monte', Say('モンテベルデ', 'Monte Verde')), ('pearl', Say('パール湾', 'Pearl Bay')),
];

final _made = <Surface, List<List<Fair>>>{};

/// その回に開かれる大会。**先頭は `calendar` と同じ並び、続きも保存に使うので変えない（足すのは後ろへ）**
List<Fair> fairsAt(int slot, Surface home) => (_made[home] ??= [
      for (final (i, (_, all)) in monthsOf(0, home: home).indexed)
        () {
          final n = weeksIn[i], big = i == 8 ? 1 : 2;
          // 毎週の大会で芝を使うのは6〜7月と、南半球の4月だけ
          final grounds = [for (final e in all.take(2)) if (e.surface != Surface.grass || const {2, 4, 5}.contains(i)) e.surface];
          return [
            Fair(all[0], i, n - 1),
            Fair(all[1], i, n - 1),
            Fair(all[2], i, _peaks[i], big),
            Fair(all[3], i, _t250[i]),
            Fair(all[4], i, _t500[i]),
            if (all.length > 5) Fair(all[5], i, n - 1),
            for (final (at, weeks, e) in _more[i]) Fair(e, i, at, weeks),
            for (var w = 0; w < n - 1; w++) ...[
              for (final (tier, cost, step, ja, en) in const [(Tier.futures, 900, 0, 'トライアル', 'Trial'), (Tier.challenger, 2600, 5, 'チャレンジ', 'Challenge')])
                if (_towns[(i * 4 + w + step) % _towns.length] case (final town, final name))
                  Fair(Event(tier, grounds[(w + step) % grounds.length], cost, Say('${name.ja}・$ja', '${name.en} $en'), town, far: tier == Tier.challenger), i, w),
            ],
          ];
        }(),
    ])[slot];

/// 1年の週（0〜51）と日付。どの年も同じ並びにする。1月5日の月曜から始まる。
int startOf(int slot) => weeksIn.take(slot).fold(0, (a, b) => a + b);
DateTime dayOf(int week) => DateTime.utc(2026, 1, 5 + week * 7);
String dateOf(DateTime d) => '${d.month}/${d.day}';

/// 17歳までの大会は、その月の3週目。
int kidWeek(int month) => [for (var w = 0; w < 52; w++) if (dayOf(w).month == month) w][2];

/// 終わった大会の記録。カレンダーに出す。
class Stamp {
  Stamp(this.year, this.week, this.weeks, this.title, this.tier, this.surface, this.result, this.points, {this.won = false});
  Stamp.fromJson(List<dynamic> j)
      : year = j[0] as int,
        week = j[1] as int,
        weeks = j[2] as int,
        title = Say(j[3] as String, j[4] as String),
        tier = Tier.values.byName(j[5] as String),
        surface = Surface.values.byName(j[6] as String),
        result = Say(j[7] as String, j[8] as String),
        points = j[9] as int,
        won = j[10] as bool;
  final int year, week, weeks, points;
  final Say title, result;
  final Tier tier;
  final Surface surface;
  final bool won;

  List<Object> toJson() => [year, week, weeks, title.ja, title.en, tier.name, surface.name, result.ja, result.en, points, won];

  /// 本戦で [left] 人になる前に負けた所。[left] は残りの試合の数。
  static Say reached(int round, int left) => switch (left) {
        0 => const Say('優勝', 'Champion'),
        1 => const Say('準優勝', 'Runner-up'),
        2 => const Say('ベスト4', 'Last 4'),
        3 => const Say('ベスト8', 'Last 8'),
        _ => Say('${round + 1}回戦', 'Round ${round + 1}'),
      };
}
