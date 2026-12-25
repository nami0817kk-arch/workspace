import 'dart:math';

import '../l10n/lang.dart';
import 'formulas.dart';

/// 蹴る（飛ぶ）側。
enum PenaltySide {
  left(Say('左', 'Left')),
  centre(Say('中央', 'Centre')),
  right(Say('右', 'Right'));

  const PenaltySide(this._label);

  final Say _label;
  String get label => _label.t;
}

/// PK戦の1本。
class PenaltyKick {
  const PenaltyKick({
    required this.ours,
    required this.scored,
    this.aim,
    this.dive,
  });

  final bool ours;
  final bool scored;

  /// 蹴った側と、GKが飛んだ側。**自分が関わった1本にだけある。**
  final PenaltySide? aim;
  final PenaltySide? dive;

  bool get mine => aim != null;
}

/// 決勝のPK戦（2.0 の J）。
///
/// 自分が関わるのは1本だけ。1・3・5番目から選び、左・中央・右へ蹴る。
/// **GK なら、相手のその番のキックに飛ぶ方向を選ぶ。**
///
/// 勝つ確率は五分のまま動かさない（`Formulas.shootoutBase` と同じ考え。
/// `shootout_test` が見張る）。
class Shootout {
  Shootout({required this.keeper, required this.skill, Random? random})
    : _random = random ?? Random();

  /// 自分がGKか。
  final bool keeper;

  /// キックの精度。GKなら反応。60 を基準に小さく効く。
  final int skill;
  final Random _random;

  static const List<int> turns = [1, 3, 5];

  final List<PenaltyKick> kicks = [];
  int? _turn;

  /// 選んだ番。まだなら null、自分は関わらないなら 0。
  int? get turn => _turn;

  int get scoredFor => kicks.where((k) => k.ours && k.scored).length;
  int get scoredAgainst => kicks.where((k) => !k.ours && k.scored).length;
  int _taken({required bool ours}) =>
      kicks.where((k) => k.ours == ours).length;

  bool get decided {
    final us = _taken(ours: true), them = _taken(ours: false);
    if (us > 5 || them > 5 || (us == 5 && them == 5)) {
      return us == them && scoredFor != scoredAgainst;
    }
    return scoredFor > scoredAgainst + (5 - them) ||
        scoredAgainst > scoredFor + (5 - us);
  }

  bool get won => decided && scoredFor > scoredAgainst;

  /// 先に蹴るのは自分たち。
  bool get _oursNext => _taken(ours: true) == _taken(ours: false);

  /// 次が、自分の関わる1本か。
  bool get myMoment =>
      _turn != null &&
      !decided &&
      _oursNext == !keeper &&
      _taken(ours: !keeper) + 1 == _turn;

  /// 番を選ぶ。自分の番の手前まで進む。0 なら最後まで見ている。
  void begin(int turn) {
    if (_turn != null) return;
    _turn = turn;
    _advance();
  }

  /// 自分の1本。GKなら飛ぶ方向。
  void take(PenaltySide mine) {
    if (!myMoment) return;
    final edge = (skill - 60) * Formulas.penaltySkillSlope;
    final PenaltyKick kick;
    if (keeper) {
      final aim = _pick();
      final read = mine == aim;
      final goal = read
          ? Formulas.penaltyReadKeeper - edge
          : Formulas.penaltyUnread;
      kick = PenaltyKick(
        ours: false,
        scored: _random.nextDouble() < goal,
        aim: aim,
        dive: mine,
      );
    } else {
      final dive = _pick();
      final read = mine == dive;
      final goal =
          (read
              ? (mine == PenaltySide.centre
                    ? Formulas.penaltyReadCentre
                    : Formulas.penaltyRead)
              : Formulas.penaltyUnread) +
          edge -
          pressureAt(_turn!);
      kick = PenaltyKick(
        ours: true,
        scored: _random.nextDouble() < goal,
        aim: mine,
        dive: dive,
      );
    }
    kicks.add(kick);
    _advance();
  }

  /// 残りを自動で終わらせる。
  void autoPlay() {
    begin(turns[_random.nextInt(turns.length)]);
    if (myMoment) take(_pick());
  }

  /// 番ごとの重圧。5番目が一番重い（画面もこれを読む）。
  static double pressureAt(int turn) =>
      turn >= 5 ? Formulas.penaltyPressureLast : turn >= 3
      ? Formulas.penaltyPressureMiddle
      : 0;

  /// 中央はわずかに少ない。
  PenaltySide _pick() {
    final roll = _random.nextDouble();
    return roll < 0.35
        ? PenaltySide.left
        : roll < 0.65
        ? PenaltySide.centre
        : PenaltySide.right;
  }

  void _advance() {
    while (!decided && !myMoment) {
      kicks.add(
        PenaltyKick(
          ours: _oursNext,
          scored: _random.nextDouble() < Formulas.penaltyTeam,
        ),
      );
    }
  }
}
