import '../l10n/lang.dart';

/// GM の技能(5本の木)。格が上がるたびに1点もらい、1点で1段階上げる(各3段階まで)。
enum Skill {
  negotiation(Say('交渉', 'Negotiation'), [
    Say('値切りに応じてもらいやすい(+6%)', 'Counterparts accept haggling more often (+6%)'),
    Say('値切りに応じてもらいやすい(+12%)', 'Counterparts accept haggling more often (+12%)'),
    Say('値切りに応じてもらいやすい(+18%)。代理人との値切りが4回まで', 'Counterparts accept haggling more often (+18%). Up to 4 haggles with agents'),
  ]),
  eye(Say('目利き', 'Scouting eye'), [
    Say('ドラフトのスカウトが1回増える', 'One more draft scouting trip'),
    Say('ドラフトのスカウトが2回増える', 'Two more draft scouting trips'),
    Say('ドラフトのスカウトが3回増える', 'Three more draft scouting trips'),
  ]),
  development(Say('育成', 'Development'), [
    Say('25歳以下の選手がオフに伸びやすい(小)', 'Players 25 and under grow more in the offseason (small)'),
    Say('25歳以下の選手がオフに伸びやすい(中)', 'Players 25 and under grow more in the offseason (medium)'),
    Say('25歳以下の選手がオフに伸びやすい(大)', 'Players 25 and under grow more in the offseason (large)'),
  ]),
  charisma(Say('人望', 'Leadership'), [
    Say('区切りごとの選手の気持ちが少し上がる', 'Player morale rises slightly each stretch'),
    Say('選手の気持ちが上がり、相性が上がりやすい', 'Morale rises and chemistry builds faster'),
    Say('選手の気持ちが上がり、相性がかなり上がりやすい', 'Morale rises and chemistry builds much faster'),
  ]),
  network(Say('人脈', 'Connections'), [
    Say('トレードの相手が少し受けやすい(3%)', 'Trade partners accept slightly more often (3%)'),
    Say('トレードの相手が受けやすい(6%)', 'Trade partners accept more often (6%)'),
    Say('トレードの相手がかなり受けやすい(9%)', 'Trade partners accept much more often (9%)'),
  ]);

  const Skill(this._label, this._levels);
  final Say _label;
  final List<Say> _levels;
  String get label => _label.t;

  /// 1〜3段階目の効き。
  List<String> get levels => [for (final s in _levels) s.t];
}

const skillMax = 3;
