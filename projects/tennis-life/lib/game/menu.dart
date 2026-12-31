import '../l10n.dart';
import 'data.dart';
import 'season.dart';

/// 週の1枠（午前か午後）に置く練習。遊ぶ人は [Work] を1つ選ぶだけで、これはコーチが並べる。[base] は、できること・組み立て・型・人の反応がどの練習として数えられるか。
/// **名前は保存に使うので変えない**
enum Drill {
  bigServe(Say('全力サーブ', 'Full-power serves'), Practice.serve, 11, 12, hard: true),
  target(Say('的当てサーブ', 'Target serves'), Practice.serve, 7, 12),
  second(Say('2本目だけ', 'Second serves only'), Practice.serve, 6, 12),
  drive(Say('フォア強打', 'Forehand drives'), Practice.forehand, 11, 12, hard: true),
  cross(Say('クロスの連続', 'Crosscourt rallies'), Practice.forehand, 9, 12),
  wrongFoot(Say('逆をつく練習', 'Wrong-footing'), Practice.backhand, 8, 12),
  slice(Say('スライス', 'Slices'), Practice.backhand, 6, 12),
  fastReturn(Say('速い球を返す', 'Returning pace'), Practice.backhand, 9, 12),
  volley(Say('ボレーの連続', 'Rapid volleys'), Practice.net, 9, 12),
  hill(Say('坂道ダッシュ', 'Hill sprints'), Practice.running, 15, 12, hard: true),
  long(Say('長い距離を走る', 'Distance running'), Practice.running, 14, 12, hard: true),
  weights(Say('筋トレ', 'Weights'), Practice.running, 13, 12, hard: true),
  core(Say('体幹', 'Core work'), Practice.running, 8, 12),
  sparring(Say('練習試合', 'Practice match'), Practice.sparring, 12, 12, hard: true),
  tiebreak(Say('タイブレーク形式', 'Tiebreak drills'), Practice.sparring, 9, 12),
  film(Say('映像の研究', 'Film study'), Practice.prepare, 0, 8),
  stretch(Say('ストレッチ', 'Stretching'), Practice.rest, -10, 3),
  off(Say('完全休養', 'Full rest'), Practice.rest, -25, 0),

  /// 選んだ必殺技の特訓。[Season.feat] に向けて進む。
  special(Say('必殺技の特訓', 'Special training'), Practice.sparring, 10, 6, hard: true),

  /// 当たりそうな相手の組み立てに備える。[Season.studyOf] に効く。
  study(Say('対策練習', 'Match prep'), Practice.prepare, 5, 12),

  /// 実家で母のごはんを食べて休む。体の疲れは完全休養ほど抜けないが、沈んだ調子が戻る。
  home(Say('実家で休む', 'A day at your mother\'s'), Practice.rest, -15, 0);

  const Drill(this.label, this.base, this.tire, this.gain, {this.hard = false});
  final Say label;
  final Practice base;

  /// 疲れ方。負なら抜ける。[hard] が続くと体を痛めやすい。
  final int tire;
  final bool hard;

  /// 能力を伸ばす量。
  final int gain;

  /// 選ぶものがあって、いつもは置けない練習。
  bool get chosen => this == special || this == study;

  /// [a] を鍛える練習か。課題を直すのに数える。
  bool trains(Ability a) => base.abilities.contains(a);
}

/// 毎回1つだけ選ぶ、練習の狙い。前の8つは能力（[Ability] と同じ並び）。中身の練習はコーチが組む（[Season.menuFor]）。
enum Work {
  serve,
  returning,
  forehand,
  backhand,
  net,
  footwork,
  stamina,
  mental,
  rest(Say('休む', 'Rest')),

  /// 実家で母のごはんを食べて休む。
  home(Say('実家で休む', 'Rest at your mother\'s')),

  /// 次の大会で当たりそうな相手の組み立てに備える。
  study(Say('次の相手に備える', 'Prepare for your next opponents')),

  /// 選んだ必殺技の特訓。
  special(Say('必殺技の特訓', 'Special training'));

  const Work([this._label]);
  final Say? _label;
  Ability? get ability => index < Ability.values.length ? Ability.values[index] : null;
  Say get label => _label ?? ability!.label;
  static Work of(Ability a) => values[a.index];
}

/// きつい練習が3枠続くところがあるか。
bool tooHard(List<Drill> menu) {
  var run = 0;
  return menu.any((d) => (run = d.hard ? run + 1 : 0) >= 3);
}

/// いまの値から1上げるのに使う成長ポイント。練習で伸びる幅も、同じ値段で決まる。高いほど上がりにくく、得意なほど上げやすい。
int priceOf(int value, Talent talent) {
  const steps = [(55, 7), (60, 8), (65, 9), (70, 10), (75, 13), (80, 20), (85, 32), (90, 55), (100, 90)];
  final base = steps.firstWhere((s) => value < s.$1).$2;
  return (base * talent.price).round();
}

extension TalentPrice on Talent {
  double get price => switch (this) { Talent.gift => .8, Talent.quick => .9, Talent.normal => 1, Talent.slow => 1.2 };
}
