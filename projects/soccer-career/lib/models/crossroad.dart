import 'dart:convert';
import 'dart:io' show gzip;

import '../game/world.dart';
import '../l10n/lang.dart';
import 'entourage.dart';

/// 重い分かれ道の種類。引退後の「もしもの人生」はここから始まる（2.0 の D）。
enum CrossroadKind { transfer, stay, injury, national, rival }

/// 分かれ道1つ。選んだほうと、選ばなかったほう。
///
/// [chosen] / [other] は文ではなく印（クラブID・国ID・戻し方の名前）。
class Crossroad {
  const Crossroad({
    required this.kind,
    required this.year,
    required this.age,
    required this.chosen,
    required this.other,
    required this.weight,
    this.snapshot = '',
  });

  final CrossroadKind kind;
  final int year;
  final int age;
  final String chosen;
  final String other;
  final int weight;

  /// **選ぶ直前の状態を丸ごと縮めたもの**（[pack]）。戻る先はここ。
  final String snapshot;

  /// 選ばなかったほうの人生の名前。「25歳、◯◯へ移っていたら」。
  String get label => switch (kind) {
    CrossroadKind.transfer => tr(
      '$age歳、${_club(chosen)}へ移らず${_club(other)}に残っていたら',
      'What if, at $age, you had stayed at ${_club(other)}',
    ),
    CrossroadKind.stay => tr(
      '$age歳、${_club(other)}へ移っていたら',
      'What if, at $age, you had joined ${_club(other)}',
    ),
    CrossroadKind.injury => tr(
      '$age歳の大けがを「${_rehab(other)}」で治していたら',
      'What if you had handled the injury at $age differently (${_rehab(other)})',
    ),
    CrossroadKind.national => tr(
      '$age歳、${World.byId(other).name}の代表を選んでいたら',
      'What if, at $age, you had played for ${World.byId(other).name}',
    ),
    CrossroadKind.rival =>
      other == 'near'
          ? tr('$age歳、同期のけがに会いに行っていたら', 'What if, at $age, you had visited your injured rival')
          : tr('$age歳、同期のけがより自分を選んでいたら', 'What if, at $age, you had put yourself before your injured rival'),
  };

  /// 元の人生で選んだこと。
  String get made => switch (kind) {
    CrossroadKind.transfer => tr('選んだのは ${_club(chosen)}への移籍', 'You chose to join ${_club(chosen)}'),
    CrossroadKind.stay => tr('選んだのは ${_club(chosen)}への残留', 'You chose to stay at ${_club(chosen)}'),
    CrossroadKind.injury => tr('選んだのは「${_rehab(chosen)}」', 'You chose: ${_rehab(chosen)}'),
    CrossroadKind.national => tr('選んだのは ${World.byId(chosen).name}の代表', 'You chose ${World.byId(chosen).name}'),
    CrossroadKind.rival =>
      chosen == 'near'
          ? tr('選んだのは 会いに行くこと', 'You chose to reach out')
          : tr('選んだのは 自分に集中すること', 'You chose to focus on yourself'),
  };

  static String _club(String id) => World.clubNameFor(id) ?? id;

  static String _rehab(String name) =>
      RehabPlan.values.where((p) => p.name == name).firstOrNull?.label ?? name;

  Crossroad get withoutSnapshot => Crossroad(
    kind: kind,
    year: year,
    age: age,
    chosen: chosen,
    other: other,
    weight: weight,
  );

  static String pack(Map<String, dynamic> state) {
    final bytes = utf8.encode(jsonEncode(state));
    try {
      return 'gz:${base64.encode(gzip.encode(bytes))}';
    } on UnsupportedError {
      // Web には gzip が無い。縮めずに置く。
      return base64.encode(bytes);
    }
  }

  static Map<String, dynamic> unpack(String packed) {
    final bytes = packed.startsWith('gz:')
        ? gzip.decode(base64.decode(packed.substring(3)))
        : base64.decode(packed);
    return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
  }

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'year': year,
    'age': age,
    'chosen': chosen,
    'other': other,
    'weight': weight,
    if (snapshot.isNotEmpty) 'snapshot': snapshot,
  };

  static Crossroad? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final kind = CrossroadKind.values
        .where((k) => k.name == raw['kind'])
        .firstOrNull;
    final year = raw['year'];
    if (kind == null || year is! int) return null;
    return Crossroad(
      kind: kind,
      year: year,
      age: raw['age'] is int ? raw['age'] as int : 0,
      chosen: '${raw['chosen'] ?? ''}',
      other: '${raw['other'] ?? ''}',
      weight: raw['weight'] is int ? raw['weight'] as int : 0,
      snapshot: raw['snapshot'] is String ? raw['snapshot'] as String : '',
    );
  }
}

/// 分かれ道の一覧。キャリアとは別の鍵に置く。
class Crossroads {
  const Crossroads({this.roads = const [], this.home});

  /// 重い順。**選ぶ直前の控えごと持つ**ので、[keep] 個より増やさない。
  final List<Crossroad> roads;

  /// もしもの人生を歩いているあいだの、元の人生（引退した状態を縮めたもの）。
  final String? home;

  static const int keep = 5;

  bool get isEmpty => roads.isEmpty && home == null;

  Crossroads withHome(String? packed) => Crossroads(roads: roads, home: packed);

  /// 分かれ道を足す。同じ年の同じ種類は後のもので置き換え、重い順に [keep] 個。
  ///
  /// [snapshot] は**残ると決まってから**呼ぶ（縮めるのが一番重い）。
  Crossroads add(Crossroad road, String Function() snapshot) {
    final next =
        [
          for (final r in roads)
            if (r.kind != road.kind || r.year != road.year) r,
          road,
        ]..sort((a, b) {
          final d = b.weight - a.weight;
          return d != 0 ? d : a.year - b.year;
        });
    final kept = next.take(keep).toList();
    final at = kept.indexOf(road);
    if (at >= 0) {
      kept[at] = Crossroad(
        kind: road.kind,
        year: road.year,
        age: road.age,
        chosen: road.chosen,
        other: road.other,
        weight: road.weight,
        snapshot: snapshot(),
      );
    }
    return Crossroads(roads: kept, home: home);
  }

  Map<String, dynamic> toJson() => {
    'roads': [for (final r in roads) r.toJson()],
    'home': home,
  };

  /// **控えの無い分かれ道は捨てる**（戻れない）。
  factory Crossroads.fromJson(Map<String, dynamic> json) => Crossroads(
    roads: [
      for (final raw in (json['roads'] as List? ?? const []))
        if (Crossroad.fromJson(raw) case final r? when r.snapshot.isNotEmpty) r,
    ],
    home: json['home'] as String?,
  );
}
