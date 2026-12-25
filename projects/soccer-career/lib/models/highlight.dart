import '../game/world.dart';
import '../l10n/lang.dart';

/// 名場面の種類と、その重さ。
///
/// 同じ種類が重なるほど軽くなる（[Highlight.pick]）。優勝を10回した選手の
/// 4枚が全部優勝になると、キャリアの起伏が消える。
enum HighlightKind {
  finalWinner(97, Say('優勝を決めた1本', 'The goal that won the final')),
  worldCup(96, Say('世界の頂点', 'On top of the world')),
  continental(92, Say('大陸カップ優勝', 'Continental cup winners')),
  cup(82, Say('国内カップ優勝', 'Domestic cup winners')),
  title(78, Say('1部優勝', 'Champions')),
  statue(94, Say('本拠地に銅像が立つ', 'A statue at the ground')),
  retiredNumber(80, Say('背番号が永久欠番に', 'Number retired')),
  clubRecord(74, Say('クラブ最多記録を更新', 'Club record broken')),
  stayed(63, Say('誘いを断って残る', 'Turned them down to stay')),
  testimonial(61, Say('記念試合', 'Testimonial match')),
  homecoming(59, Say('帰ってきた日', 'The homecoming')),
  firstCap(72, Say('代表デビュー', 'First cap')),
  released(66, Say('落とされたクラブを見返す', 'Proving them wrong')),
  capGoal(65, Say('代表での初ゴール', 'First goal for the country')),
  promotion(64, Say('昇格', 'Promotion')),
  originGoal(62, Say('最初の目標を果たす', 'The first goal reached')),
  firstGoal(60, Say('プロ初ゴール', 'First professional goal')),
  hatTrick(58, Say('ハットトリック', 'Hat-trick')),
  rivalWin(56, Say('同期との対決を制す', 'Beating your rival')),
  debut(55, Say('プロデビュー', 'Professional debut')),
  lateWinner(50, Say('終了間際の決勝点', 'Late winner'));

  const HighlightKind(this.weight, Say label) : _label = label;

  final int weight;
  final Say _label;
  String get label => _label.t;
}

/// キャリアに残る1場面。引退の記録映像はここから作る。
///
/// **文は持たない。** クラブも相手もIDで覚えて、読むときに今の言葉で書く。
class Highlight {
  const Highlight({
    required this.kind,
    required this.year,
    required this.age,
    required this.clubId,
    this.matchday = 0,
    this.opponentId = '',
    this.opponentName = '',
    this.scored = 0,
    this.conceded = 0,
    this.goals = 0,
    this.assists = 0,
    this.minute = 0,
    this.pinned = false,
  });

  final HighlightKind kind;
  final int year;
  final int age;
  final String clubId;

  /// 0 は試合ではない場面（季末の優勝・昇格）。
  final int matchday;
  final String opponentId;

  /// 代表戦の相手などIDから名前を引けない相手のための控え。
  final String opponentName;
  final int scored;
  final int conceded;
  final int goals;
  final int assists;

  /// 決めた時間。無ければ 0。
  final int minute;

  /// 自分で選んで残した場面か。
  final bool pinned;

  /// 覚えておく数と、見せる数。
  static const int keep = 24;
  static const int shown = 4;

  bool get isMatch => opponentName.isNotEmpty;

  bool same(Highlight o) =>
      kind == o.kind && year == o.year && matchday == o.matchday;

  String get detail {
    final club = World.clubNameFor(clubId) ?? '';
    if (!isMatch) return tr('$year年・$age歳　$club', '$year, aged $age - $club');
    final foe = World.clubNameFor(opponentId) ?? opponentName;
    final at = minute > 0 ? tr(' $minute分', ' $minute\'') : '';
    return tr(
      '$year年・$age歳　$foe戦 $scored-$conceded$at',
      '$year, aged $age - $scored-$conceded v $foe$at',
    );
  }

  Highlight withPin(bool value) => Highlight(
    kind: kind,
    year: year,
    age: age,
    clubId: clubId,
    matchday: matchday,
    opponentId: opponentId,
    opponentName: opponentName,
    scored: scored,
    conceded: conceded,
    goals: goals,
    assists: assists,
    minute: minute,
    pinned: value,
  );

  /// 重い順。同じ種類の2つ目からは軽くする。
  ///
  /// **カップと優勝はまとめて1種類と数える。** 別々に数えると、強い選手の
  /// 4枚がトロフィーだけで埋まる（実測で4枚のうち2.6枚だった）。
  static List<Highlight> _ranked(List<Highlight> all) {
    HighlightKind group(HighlightKind k) => switch (k) {
      HighlightKind.continental || HighlightKind.cup => HighlightKind.title,
      _ => k,
    };
    final seen = <HighlightKind, int>{};
    final heavy = [...all]
      ..sort((a, b) {
        final d = b.kind.weight - a.kind.weight;
        return d != 0 ? d : a.year * 1000 + a.matchday - b.year * 1000 - b.matchday;
      });
    final scored = [
      for (final h in heavy)
        (
          h,
          h.kind.weight -
              40 *
                  (seen[group(h.kind)] = (seen[group(h.kind)] ?? -1) + 1),
        ),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final s in scored) s.$1];
  }

  static List<Highlight> add(List<Highlight> all, List<Highlight> fresh) {
    final next = [...all, ...fresh];
    if (next.length <= keep) return next;
    final kept = [
      ...next.where((h) => h.pinned),
      ..._ranked(next).where((h) => !h.pinned),
    ].take(keep).toSet();
    return [
      for (final h in next)
        if (kept.contains(h)) h,
    ];
  }

  /// 見せる4つ。**自分で選んだものが先**、残りは重い順。年の順に並べて返す。
  static List<Highlight> pick(List<Highlight> all) {
    final chosen = [
      ...all.where((h) => h.pinned),
      ..._ranked(all).where((h) => !h.pinned),
    ].take(shown).toSet();
    return [
      for (final h in all)
        if (chosen.contains(h)) h,
    ];
  }

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'year': year,
    'age': age,
    'clubId': clubId,
    'matchday': matchday,
    'opponentId': opponentId,
    'opponentName': opponentName,
    'scored': scored,
    'conceded': conceded,
    'goals': goals,
    'assists': assists,
    'minute': minute,
    'pinned': pinned,
  };

  /// 読めない1件は null。呼ぶ側で捨てる。
  static Highlight? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final kind = HighlightKind.values
        .where((k) => k.name == raw['kind'])
        .firstOrNull;
    if (kind == null) return null;
    int at(String key) => raw[key] is int ? raw[key] as int : 0;
    String text(String key) => raw[key] is String ? raw[key] as String : '';
    return Highlight(
      kind: kind,
      year: at('year'),
      age: at('age'),
      clubId: text('clubId'),
      matchday: at('matchday'),
      opponentId: text('opponentId'),
      opponentName: text('opponentName'),
      scored: at('scored'),
      conceded: at('conceded'),
      goals: at('goals'),
      assists: at('assists'),
      minute: at('minute'),
      pinned: raw['pinned'] == true,
    );
  }
}
