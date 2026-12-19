import '../l10n/lang.dart';

/// 記録帳の1件。
class RecordEntry {
  const RecordEntry(this.value, this.name, this.season);
  final double value;
  final String name;
  final int season;

  List<Object> toJson() => [value, name, season];
  static RecordEntry fromJson(List j) => RecordEntry((j[0] as num).toDouble(), j[1] as String, j[2] as int);
}

/// 記録の種類(表示名と、値の見せ方)。
Map<String, String> get recordLabels => {
      'g_pts': tr('1試合の得点', 'Points in a game'),
      'g_reb': tr('1試合のリバウンド', 'Rebounds in a game'),
      'g_ast': tr('1試合のアシスト', 'Assists in a game'),
      'g_stl': tr('1試合のスティール', 'Steals in a game'),
      'g_blk': tr('1試合のブロック', 'Blocks in a game'),
      's_wins': tr('シーズンの勝ち数(自分のチーム)', 'Season wins (your team)'),
      's_streak': tr('連勝(自分のチーム)', 'Win streak (your team)'),
      's_ppg': tr('シーズンの平均得点', 'Season PPG'),
      's_rpg': tr('シーズンの平均リバウンド', 'Season RPG'),
      's_apg': tr('シーズンの平均アシスト', 'Season APG'),
    };

String recordText(String key, double v) => key.startsWith('s_') && key != 's_wins' && key != 's_streak' ? v.toStringAsFixed(1) : v.round().toString();
