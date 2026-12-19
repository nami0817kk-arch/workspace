import '../l10n/lang.dart';
import 'names.dart';
import 'rng.dart';

/// ほかのチームの GM の型。
enum GmStyle {
  aggressive(Say('攻め型', 'Aggressive'), Say('大物を取りに行く。話は早いが、釣り合いには厳しくない', 'Goes after stars. Moves fast, not strict about value'), 0.97),
  patient(Say('我慢型', 'Patient'), Say('若手を育てて待つ。年寄りの獲得には慎重', 'Develops youngsters and waits. Wary of older players'), 1.02),
  analytic(Say('分析型', 'Analytical'), Say('数字で見る。釣り合いを見抜かれやすい', 'Goes by the numbers. Quick to spot lopsided deals'), 1.06),
  thrifty(Say('倹約型', 'Thrifty'), Say('年俸を減らしたい。高い年俸の選手には慎重', 'Wants to cut salary. Wary of big contracts'), 1.03),
  gambler(Say('勝負師', 'Gambler'), Say('賭けに出る。ときどき割に合わない話にも乗る', 'Takes risks. Sometimes accepts bad deals'), 0.94);

  const GmStyle(this._label, this._text, this.hardness);
  final Say _label, _text;
  String get label => _label.t;
  String get text => _text.t;

  /// トレードの受けにくさに掛ける数(1より大きいほど厳しい)。
  final double hardness;
}

/// GM の見る目(2026-11-21 の作り込み T-1)。ほかのチームの選手の伸びしろを、どれだけずれて見るか(伸びきったときの力の±)。
enum GmEye {
  sharp(Say('鋭い', 'Sharp'), 1),
  normal(Say('ふつう', 'Average'), 4),
  loose(Say('甘い', 'Loose'), 8);

  const GmEye(this._label, this.noise);
  final Say _label;
  String get label => _label.t;
  final int noise;
}

/// [p] の見る目(名前から決まる。鋭い3割・ふつう4割半・甘い2割半)。
GmEye eyeOf(GmPerson p) {
  var h = 17;
  for (final u in p.nameJa.codeUnits) {
    h = (h * 131 + u) & 0x7fffffff;
  }
  final x = h % 20;
  return x < 6 ? GmEye.sharp : x < 15 ? GmEye.normal : GmEye.loose;
}

/// GM の話し方(2026-11-21 の作り込み T-3)。強気は初めに高く吹っかけ、素直は落としどころに近い案を出し、気の短い GM は早く打ち切る。
enum GmTemper {
  strong(Say('強気', 'Bold'), 3),
  honest(Say('素直', 'Straightforward'), 3),
  short(Say('気の短い', 'Impatient'), 2);

  const GmTemper(this._label, this.rounds);
  final Say _label;
  String get label => _label.t;

  /// やり取りできる回数。
  final int rounds;
}

GmTemper temperOf(GmPerson p) => switch (p.style) {
      GmStyle.aggressive || GmStyle.gambler => GmTemper.strong,
      GmStyle.patient || GmStyle.analytic => GmTemper.honest,
      GmStyle.thrifty => GmTemper.short,
    };

/// ほかのチームの GM(名前と型)。
class GmPerson {
  const GmPerson(this.nameJa, this.style);

  /// 名前(日本語)。見る目はこちらから決める(言語で変えない)。
  final String nameJa;

  /// 今の言語で見せる名前。
  String get name => localName(nameJa);
  final GmStyle style;
}

/// チームの GM。リーグの種・チームの番号・何代目かから決める(乱数の列を使わないので、リーグの続きを変えない)。
GmPerson gmOf(int seed, int team, {int era = 0}) {
  final rng = Rng(seed * 100003 + team * 7919 + era * 104729 + 17);
  return GmPerson(randomName(rng), GmStyle.values[rng.nextInt(GmStyle.values.length)]);
}
