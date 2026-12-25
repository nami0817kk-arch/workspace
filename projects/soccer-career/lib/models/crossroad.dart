import 'dart:convert';
import 'dart:io' show gzip;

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
    required this.snapshot,
  });

  final CrossroadKind kind;
  final int year;
  final int age;
  final String chosen;
  final String other;
  final int weight;

  /// 戻る先の控え（その季を終えた時点）の年。
  final int snapshot;

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'year': year,
    'age': age,
    'chosen': chosen,
    'other': other,
    'weight': weight,
    'snapshot': snapshot,
  };

  static Crossroad? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final kind = CrossroadKind.values
        .where((k) => k.name == raw['kind'])
        .firstOrNull;
    final year = raw['year'];
    final snapshot = raw['snapshot'];
    if (kind == null || year is! int || snapshot is! int) return null;
    return Crossroad(
      kind: kind,
      year: year,
      age: raw['age'] is int ? raw['age'] as int : 0,
      chosen: '${raw['chosen'] ?? ''}',
      other: '${raw['other'] ?? ''}',
      weight: raw['weight'] is int ? raw['weight'] as int : 0,
      snapshot: snapshot,
    );
  }
}

/// 分かれ道の一覧と、戻る先の控え。キャリアとは別の鍵に置く。
///
/// 控えは季の切れ目の状態を丸ごと縮めたもの。**使われている控えと、
/// 一番新しい控えだけを残す**ので、増え続けない。
class Crossroads {
  const Crossroads({this.roads = const [], this.snapshots = const {}});

  final List<Crossroad> roads;
  final Map<int, String> snapshots;

  static const int keep = 5;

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

  Crossroads _tidy(List<Crossroad> roads, Map<int, String> snapshots) {
    if (snapshots.isEmpty) return Crossroads(roads: roads);
    final latest = snapshots.keys.reduce((a, b) => a > b ? a : b);
    final used = {latest, for (final r in roads) r.snapshot};
    return Crossroads(
      roads: roads,
      snapshots: {
        for (final e in snapshots.entries)
          if (used.contains(e.key)) e.key: e.value,
      },
    );
  }

  Crossroads withSnapshot(int year, Map<String, dynamic> state) =>
      _tidy(roads, {...snapshots, year: pack(state)});

  /// 分かれ道を足す。**戻る先の控えが無いものは残さない。**
  /// 同じ年の同じ種類は後のもので置き換え、重い順に [keep] 個。
  Crossroads add(Crossroad road) {
    if (!snapshots.containsKey(road.snapshot)) return this;
    final next =
        [
          for (final r in roads)
            if (r.kind != road.kind || r.year != road.year) r,
          road,
        ]..sort((a, b) {
          final d = b.weight - a.weight;
          return d != 0 ? d : a.year - b.year;
        });
    return _tidy(next.take(keep).toList(), snapshots);
  }

  Map<String, dynamic> toJson() => {
    'roads': [for (final r in roads) r.toJson()],
    'snapshots': {for (final e in snapshots.entries) '${e.key}': e.value},
  };

  factory Crossroads.fromJson(Map<String, dynamic> json) {
    final snapshots = <int, String>{
      for (final e in (json['snapshots'] as Map? ?? const {}).entries)
        ?int.tryParse('${e.key}'): '${e.value}',
    };
    return Crossroads(
      roads: [
        for (final raw in (json['roads'] as List? ?? const []))
          if (Crossroad.fromJson(raw) case final r?
              when snapshots.containsKey(r.snapshot))
            r,
      ],
      snapshots: snapshots,
    );
  }
}
