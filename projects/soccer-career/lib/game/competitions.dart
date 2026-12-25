import 'dart:math';

import '../models/career.dart';
import '../models/competition.dart';
import 'eligibility.dart';
import 'squads.dart';
import 'world.dart';

/// 大陸カップ・昇格プレーオフ・移籍市場の窓・登録メンバー。
///
/// どれも「シーズンの外側」の仕組み。試合中の操作は増やさず、
/// シーズンの区切りで結果として現れる。
class Competitions {
  Competitions({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// 今シーズン、大陸カップでどこまで行ったか。
  ///
  /// 出場していなければ none。クラブの強さと国の格で勝ち上がりが決まる。
  ContinentalStage runContinental(
    CareerState state, {
    required bool qualified,
  }) {
    if (!qualified) return ContinentalStage.none;

    final country = World.byId(state.club.countryId);
    // 大陸の平均的な強さと比べる。格の低い国のクラブはグループで消える。
    final field = 60 + country.confederation.index * 2;
    final edge = (state.club.strength - field) / 22;

    var stage = ContinentalStage.group;
    for (final next in [
      ContinentalStage.round16,
      ContinentalStage.quarter,
      ContinentalStage.semi,
      ContinentalStage.runnerUp,
      ContinentalStage.winner,
    ]) {
      final chance = (0.45 + edge).clamp(0.05, 0.85);
      if (_random.nextDouble() >= chance) break;
      stage = next;
    }
    return stage;
  }

  /// 国内カップの成績。
  ///
  /// 一発勝負なので、リーグでは届かない相手にも勝ちうる。弱いクラブに
  /// 居ても上の舞台に手が届く道を1本残しておく。
  CupStage runDomesticCup(CareerState state) {
    final country = World.byId(state.club.countryId);
    final field = 55 + country.prestige * 2;
    final edge = (state.club.strength - field) / 30;

    var stage = CupStage.early;
    for (final next in [
      CupStage.round16,
      CupStage.quarter,
      CupStage.semi,
      CupStage.runnerUp,
      CupStage.winner,
    ]) {
      // 一発勝負は5分に近い。ただし5回勝ち抜く必要があるので、
      // 1回戦ごとの確率を上げすぎると優勝が日常になる
      // （0.5+edge のときは強豪で毎季3割が優勝していた）。
      final chance = (0.45 + edge * 0.6).clamp(0.15, 0.62);
      if (_random.nextDouble() >= chance) break;
      stage = next;
    }
    return stage;
  }

  /// 世界大会の成績を、試合をせずに振る。招集されている選手だけ。
  ///
  /// **ふつうは `WorldCupEngine` で1試合ずつ戦う。** ここを通るのは、
  /// 大会を開かずに季末へ来たときの控えだけ。
  ///
  /// 4年に1度しか回ってこないので、キャリアで出られるのは多くて3回か4回。
  /// だから1回が重い。
  WorldCupStage runWorldCup(CareerState state, {required bool calledUp}) {
    if (!calledUp) return WorldCupStage.none;

    // 複数の国籍を持つ選手は、選んだ代表で戦う。
    final country = World.byId(state.nationalTeam);
    final edge = (country.prestige - 3) / 10 + (state.player.overall - 75) / 60;

    var stage = WorldCupStage.group;
    for (final next in [
      WorldCupStage.round32,
      WorldCupStage.round16,
      WorldCupStage.quarter,
      WorldCupStage.semi,
      WorldCupStage.runnerUp,
      WorldCupStage.winner,
    ]) {
      final step = (0.42 + edge).clamp(0.05, 0.8);
      // 32強が増えたぶん、最初の2段を半分ずつにして16強までの確率を保つ。
      final chance = next.index <= WorldCupStage.round16.index
          ? sqrt(step)
          : step;
      if (_random.nextDouble() >= chance) break;
      stage = next;
    }
    return stage;
  }

  /// その年に世界大会があるか。現実と同じ 2030・2034…の4年に1度。
  ///
  /// 2026 は外す。キャリアの1年目（2026-27 の季）の終わりには、
  /// 2026年の夏はもう過ぎている。
  static bool isWorldCupYear(int year) => year % 4 == 2 && year > 2026;

  /// 移籍市場の窓。シーズンの節の位置で決まる。
  ///
  /// 冬の窓は中盤の数節だけ。ここを逃すとシーズン終了まで動けない。
  TransferWindow windowAt(CareerState state) {
    if (state.seasonFinished) return TransferWindow.summer;
    final total = state.fixtures.length;
    final matchday = state.matchday;
    final winterFrom = (total * 0.45).round();
    final winterTo = winterFrom + 2;
    if (matchday >= winterFrom && matchday <= winterTo) {
      return TransferWindow.winter;
    }
    return TransferWindow.closed;
  }

  /// 登録メンバーに入れるか。
  ///
  /// 外国人枠が埋まっていれば外れる。枠に余裕があっても、クラブの中で
  /// 力が足りなければ25人に入れない。加入した瞬間に「登録外」になりうる
  /// のが現実で、それがローンに出る動機になる。
  SquadStatus registrationFor(CareerState state) {
    final country = World.byId(state.club.countryId);
    final foreign = Eligibility.isForeignIn(state.player.nationality, country);

    if (foreign) {
      final limit = country.foreignRule.squadLimit;
      if (limit != null) {
        final used = Eligibility.usedSlots(
          state.club,
          country,
          year: state.year,
          known: state.known,
        );
        // 自分の分が入らないなら登録外。
        if (used >= limit) return SquadStatus.outOfSquad;
      }
    }

    // **クラブの中での力量。名簿を数えて決める。**
    //
    // 以前は `overall - club.strength < -8` という線だった。
    // 当たってはいたが、**落ちた理由が「強さの差」という
    // 誰も見たことの無い数字だけ**で、誰に押し出されたのかが分からない。
    // いまは「同じ枠にあなたより上が何人居るか」で見る。
    final squad = Squad.of(
      state.club,
      year: state.year,
      known: state.known,
    );
    final ahead = squad.aheadOf(state.player.position, state.player.overall);
    if (ahead >= Squad.quotaFor(state.player.position.family)) {
      return SquadStatus.outOfSquad;
    }
    return SquadStatus.registered;
  }

  /// 昇格プレーオフの相手と結果。
  ///
  /// 3〜6位で回る。順位が上ほど勝ち上がりやすいが、確実ではない。
  bool winsPromotionPlayoff(int position, {Random? random}) {
    final chance = (0.5 - (position - 3) * 0.09).clamp(0.15, 0.5);
    return (random ?? _random).nextDouble() < chance;
  }

  /// 大陸カップの成績が国の格に効く。
  ///
  /// 自分のクラブが勝ち上がると、その国のリーグの評価が上がる。
  /// リーグ係数が動くと、翌年以降の出場枠と年俸水準が変わる。
  int coefficientGain(ContinentalStage stage) => switch (stage) {
    ContinentalStage.winner => 3,
    ContinentalStage.runnerUp => 2,
    ContinentalStage.semi => 1,
    _ => 0,
  };
}
