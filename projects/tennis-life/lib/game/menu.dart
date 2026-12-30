import '../l10n.dart';
import 'data.dart';
import 'season.dart';

/// 練習と試合でたまり、能力に振るポイント。**並びは保存に使うので変えない**
enum Pts {
  power(Say('力', 'Power')),
  speed(Say('速さ', 'Speed')),
  body(Say('体', 'Body')),
  touch(Say('技', 'Touch')),
  steady(Say('安定', 'Control')),
  heart(Say('心', 'Heart'));

  const Pts(this.label);
  final Say label;
}

/// 週の1枠（午前か午後）に置く練習。[base] は、できること・組み立て・型・人の反応がどの練習として数えられるか。
/// **名前は保存に使うので変えない**
enum Drill {
  bigServe(Say('全力サーブ', 'Full-power serves'), Practice.serve, 11, {Pts.power: 10, Pts.touch: 2}, hard: true),
  target(Say('的当てサーブ', 'Target serves'), Practice.serve, 7, {Pts.touch: 9, Pts.steady: 3}),
  second(Say('2本目だけ', 'Second serves only'), Practice.serve, 6, {Pts.steady: 9, Pts.heart: 3}),
  drive(Say('フォア強打', 'Forehand drives'), Practice.forehand, 11, {Pts.power: 9, Pts.speed: 3}, hard: true),
  cross(Say('クロスの連続', 'Crosscourt rallies'), Practice.forehand, 9, {Pts.steady: 9, Pts.body: 3}),
  wrongFoot(Say('逆をつく練習', 'Wrong-footing'), Practice.backhand, 8, {Pts.touch: 9, Pts.speed: 3}),
  slice(Say('スライス', 'Slices'), Practice.backhand, 6, {Pts.touch: 6, Pts.steady: 6}),
  fastReturn(Say('速い球を返す', 'Returning pace'), Practice.backhand, 9, {Pts.speed: 7, Pts.steady: 5}),
  volley(Say('ボレーの連続', 'Rapid volleys'), Practice.net, 9, {Pts.touch: 7, Pts.speed: 5}),
  hill(Say('坂道ダッシュ', 'Hill sprints'), Practice.running, 15, {Pts.speed: 12}, hard: true),
  long(Say('長い距離を走る', 'Distance running'), Practice.running, 14, {Pts.body: 12}, hard: true),
  weights(Say('筋トレ', 'Weights'), Practice.running, 13, {Pts.power: 7, Pts.body: 5}, hard: true),
  core(Say('体幹', 'Core work'), Practice.running, 8, {Pts.body: 6, Pts.steady: 6}),
  sparring(Say('練習試合', 'Practice match'), Practice.sparring, 12, {Pts.heart: 7, Pts.touch: 5}, hard: true),
  tiebreak(Say('タイブレーク形式', 'Tiebreak drills'), Practice.sparring, 9, {Pts.heart: 12}),
  film(Say('映像の研究', 'Film study'), Practice.prepare, 0, {Pts.heart: 4, Pts.touch: 4}),
  stretch(Say('ストレッチ', 'Stretching'), Practice.rest, -10, {Pts.body: 3}),
  off(Say('完全休養', 'Full rest'), Practice.rest, -25, {}),

  /// 選んだ必殺技の特訓。[Season.feat] に向けて進む。
  special(Say('必殺技の特訓', 'Special training'), Practice.sparring, 10, {Pts.power: 3, Pts.heart: 3}, hard: true),

  /// 当たりそうな相手の組み立てに備える。[Season.studyOf] に効く。
  study(Say('対策練習', 'Match prep'), Practice.prepare, 5, {Pts.touch: 4, Pts.steady: 4, Pts.heart: 4}),

  /// 実家で母のごはんを食べて休む。体の疲れは完全休養ほど抜けないが、沈んだ調子が戻る。
  home(Say('実家で休む', 'A day at your mother\'s'), Practice.rest, -15, {});

  const Drill(this.label, this.base, this.tire, this.points, {this.hard = false});
  final Say label;
  final Practice base;

  /// 疲れ方。負なら抜ける。[hard] が続くと体を痛めやすい。
  final int tire;
  final Map<Pts, int> points;
  final bool hard;

  /// 選ぶものがあって、いつもは置けない練習。
  bool get chosen => this == special || this == study;

  /// [a] を鍛える練習か。課題を直すのに数える。
  bool trains(Ability a) => base.abilities.contains(a);
}

/// 同じ週の午前と午後で噛み合う組み合わせ。[boosts] が増える。**名前は保存に使うので変えない**
enum Combo {
  legsReturn(Drill.hill, Drill.fastReturn, [Pts.speed]),
  filmMatch(Drill.film, Drill.sparring, [Pts.heart, Pts.touch]),
  weightsServe(Drill.weights, Drill.bigServe, [Pts.power]),
  weightsDrive(Drill.weights, Drill.drive, [Pts.power]),
  coreSecond(Drill.core, Drill.second, [Pts.steady]),
  runCross(Drill.long, Drill.cross, [Pts.body, Pts.steady]),
  sliceVolley(Drill.slice, Drill.volley, [Pts.touch]),
  targetWrong(Drill.target, Drill.wrongFoot, [Pts.touch]),
  legsVolley(Drill.hill, Drill.volley, [Pts.speed]),
  nerveStretch(Drill.tiebreak, Drill.stretch, [Pts.heart]);

  const Combo(this.first, this.then, this.boosts);
  final Drill first, then;
  final List<Pts> boosts;
  static const rate = 1.5;

  Say get label => Say('${first.label.ja} → ${then.label.ja}', '${first.label.en}, then ${then.label.en}');
  static Combo? of(Drill am, Drill pm) => values.where((c) => c.first == am && c.then == pm).firstOrNull;
}

/// [menu]（午前・午後の順）でたまるポイントと、噛み合った組み合わせ。同じ練習は3回目から半分。
(List<double>, List<Combo>) yieldOf(List<Drill> menu) {
  final got = List.filled(Pts.values.length, 0.0), seen = <Drill, int>{}, combos = <Combo>[];
  for (final (i, d) in menu.indexed) {
    final pair = i ~/ 2 * 2, combo = pair + 1 < menu.length ? Combo.of(menu[pair], menu[pair + 1]) : null;
    if (combo != null && i.isOdd) combos.add(combo);
    final times = seen[d] = (seen[d] ?? 0) + 1;
    for (final MapEntry(key: p, value: n) in d.points.entries) {
      got[p.index] += n * (combo != null && combo.boosts.contains(p) ? Combo.rate : 1) * (times > 2 && d != Drill.special ? .5 : 1);
    }
  }
  return (got, combos);
}

/// きつい練習が3枠続くところがあるか。
bool tooHard(List<Drill> menu) {
  var run = 0;
  return menu.any((d) => (run = d.hard ? run + 1 : 0) >= 3);
}

/// 能力を1つ上げるのに使う、主なポイントと添えるポイント。
extension FacetPoints on Facet {
  (Pts, Pts) get kinds => switch (this) {
        Facet.servePace || Facet.forePower => (Pts.power, Pts.touch),
        Facet.returnAttack || Facet.netSmash => (Pts.power, Pts.speed),
        Facet.backPower => (Pts.power, Pts.steady),
        Facet.footSpeed => (Pts.speed, Pts.body),
        Facet.footReach => (Pts.speed, Pts.steady),
        Facet.returnReact => (Pts.speed, Pts.heart),
        Facet.bodyPower => (Pts.body, Pts.heart),
        Facet.bodyRecover => (Pts.body, Pts.steady),
        Facet.bodyTough => (Pts.body, Pts.power),
        Facet.footBalance => (Pts.body, Pts.touch),
        Facet.servePlace || Facet.backSlice => (Pts.touch, Pts.steady),
        Facet.foreAngle => (Pts.touch, Pts.power),
        Facet.netVolley => (Pts.touch, Pts.speed),
        Facet.serveSecond => (Pts.steady, Pts.heart),
        Facet.returnBlock || Facet.foreSteady => (Pts.steady, Pts.body),
        Facet.backSteady => (Pts.steady, Pts.touch),
        Facet.mindClutch => (Pts.heart, Pts.touch),
        Facet.mindFocus => (Pts.heart, Pts.steady),
        Facet.mindReset => (Pts.heart, Pts.body),
        Facet.netApproach => (Pts.heart, Pts.speed),
      };
}

/// いまの値から1上げるのに使うポイントの合計。高いほど高く、得意なほど安い。
int priceOf(int value, Talent talent) {
  const steps = [(55, 7), (60, 8), (65, 9), (70, 10), (75, 13), (80, 20), (85, 32), (90, 55), (100, 90)];
  final base = steps.firstWhere((s) => value < s.$1).$2;
  return (base * switch (talent) { Talent.gift => .8, Talent.quick => .9, Talent.normal => 1, Talent.slow => 1.2 }).round();
}

/// 必殺技を覚えるのに要る能力。初めのものが、その技の中心。
extension SpecialNeeds on Shot {
  List<(Facet, int)> get needs => switch (this) {
        Shot.untouchable => const [(Facet.servePace, 70), (Facet.servePlace, 65)],
        Shot.stepIn => const [(Facet.returnAttack, 70), (Facet.returnReact, 65)],
        Shot.backFlash => const [(Facet.backPower, 70), (Facet.mindReset, 60)],
        Shot.impossibleGet => const [(Facet.footSpeed, 70), (Facet.footReach, 70)],
        Shot.runningWinner => const [(Facet.forePower, 70), (Facet.footSpeed, 65)],
        Shot.twentyBalls => const [(Facet.bodyPower, 70), (Facet.foreSteady, 65)],
        Shot.fingertip => const [(Facet.netVolley, 70), (Facet.footBalance, 65)],
        Shot.deepBreath => const [(Facet.mindFocus, 70), (Facet.mindClutch, 65)],
        _ => const [],
      };

  /// 段 [stage] から次の技へ進化させるのに使うポイント。
  Map<Pts, int> evolveCost(int stage) {
    final (main, sub) = needs.first.$1.kinds;
    return {main: const [60, 140][stage], sub: const [30, 70][stage]};
  }
}
