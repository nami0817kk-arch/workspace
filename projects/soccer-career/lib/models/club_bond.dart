import '../l10n/lang.dart';

/// クラブに残した足あと（2.0）。並びがそのまま起きる順。
enum ClubMoment {
  banner(Say('横断幕', 'Banner')),
  chant(Say('応援歌', 'Song')),
  stayed(Say('街の壁画', 'Town mural')),
  testimonial(Say('記念試合', 'Testimonial')),
  record(Say('クラブ最多記録', 'Club record')),
  number(Say('永久欠番', 'Retired number')),
  statue(Say('銅像', 'Statue'));

  const ClubMoment(Say label) : _label = label;

  final Say _label;
  String get label => _label.t;
}

/// 去った後、古巣のスタンドがどう迎えるか。
enum Farewell { applause, whistle }

/// 1つのクラブとの間に残ったもの。
///
/// 年数・試合数・得点は持たない——季の記録から数える（`ClubLegend`）。
/// ここに置くのは、数え直しても出てこないものだけ。
class ClubBond {
  const ClubBond({
    required this.clubId,
    this.moments = const [],
    this.chant,
    this.stays = 0,
    this.farewell,
    this.number = 0,
  });

  final String clubId;
  final List<ClubMoment> moments;

  /// 選んだ応援歌の番号。
  final int? chant;

  /// 大きなクラブの誘いを断って残った回数。
  final int stays;

  final Farewell? farewell;

  /// そのクラブで最後に着けた背番号。0 は着けたまま。
  final int number;

  bool has(ClubMoment m) => moments.contains(m);

  ClubBond copyWith({
    ClubMoment? add,
    int? chant,
    int? stays,
    Farewell? farewell,
    bool welcomeBack = false,
    int? number,
  }) => ClubBond(
    clubId: clubId,
    moments: add == null || has(add) ? moments : [...moments, add],
    chant: chant ?? this.chant,
    stays: stays ?? this.stays,
    farewell: welcomeBack ? null : farewell ?? this.farewell,
    number: number ?? this.number,
  );

  Map<String, dynamic> toJson() => {
    'clubId': clubId,
    'moments': [for (final m in moments) m.name],
    'chant': chant,
    'stays': stays,
    'farewell': farewell?.name,
    'number': number,
  };

  /// 読めない1件は null。呼ぶ側で捨てる。
  static ClubBond? fromJson(Object? raw) {
    if (raw is! Map || raw['clubId'] is! String) return null;
    final names = raw['moments'] is List ? raw['moments'] as List : const [];
    int? at(String key) => raw[key] is int ? raw[key] as int : null;
    return ClubBond(
      clubId: raw['clubId'] as String,
      moments: [
        for (final m in ClubMoment.values)
          if (names.contains(m.name)) m,
      ],
      chant: at('chant'),
      stays: at('stays') ?? 0,
      farewell: Farewell.values
          .where((f) => f.name == raw['farewell'])
          .firstOrNull,
      number: at('number') ?? 0,
    );
  }
}
