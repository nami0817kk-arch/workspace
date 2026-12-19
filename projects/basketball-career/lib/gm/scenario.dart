import '../l10n/lang.dart';
import 'career.dart';
import 'personality.dart';
import 'player.dart';

/// シナリオ(お題つきの始め方)。チームは同じリーグの中から、お題に合わせて選ぶ。保存は番号なので後ろに足す。
enum Scenario {
  rebuild(Say('どん底からの再建', 'Rock bottom rebuild'), Say('リーグでいちばん弱いチームを、3年以内にプレーオフ(地区6位以内)へ', 'Take the league\'s weakest team to the playoffs (top 6 in the conference) within 3 years'), 3),
  dynasty(Say('優勝候補の重圧', 'Pressure of a favorite'), Say('いちばん強いチームで、2年以内に優勝する', 'Win the title within 2 years with the strongest team'), 2),
  taxHell(Say('年俸の山', 'Mountain of salary'), Say('年俸がいちばん高いチームを、2年以内にぜいたく税の線より下にして、勝ち越す', 'Get the highest payroll under the luxury tax line within 2 years and finish above .500'), 2),
  // ここから下は、遊ぶうちに出てくるお題(2026-11-21 の作り込み D-2。強さに効く特典は無い)
  legacyMess(Say('伝説の後始末', 'Legends\' cleanup'), Say('主力が年老いて年俸だけ高い強豪を、3年以内にプレーオフ(地区6位以内)へ', 'Take an old, expensive contender to the playoffs (top 6 in the conference) within 3 years'), 3),
  noPicks(Say('指名権ゼロ', 'No picks left'), Say('先の指名権をすべて出しきったチームを、3年以内に勝ち越しへ', 'Get a team with all future picks traded away above .500 within 3 years'), 3),
  outdated(Say('流行に取り残されたチーム', 'Out of style'), Say('流行と逆の型ばかりのチームを、3年以内にプレーオフ(地区6位以内)へ', 'Take a team built on out-of-fashion archetypes to the playoffs (top 6 in the conference) within 3 years'), 3),
  troubled(Say('問題児だらけ', 'Full of troublemakers'), Say('不満を抱えた選手の多いチームを、2年以内に相性60以上で勝ち越す', 'Get an unhappy team to chemistry 60+ and above .500 within 2 years'), 2),
  expansion(Say('拡張チーム', 'Expansion team'), Say('主力を引き抜かれた新しいチームを、4年以内にプレーオフ(地区6位以内)へ', 'Take a new team stripped of its stars to the playoffs (top 6 in the conference) within 4 years'), 4);

  const Scenario(this._label, this._goal, this.years);
  final Say _label, _goal;
  String get label => _label.t;
  String get goal => _goal.t;

  /// 期限(何年目のシーズンまで)。
  final int years;
}

/// [c] のリーグで、シナリオに合うチーム。
int scenarioTeam(Career c, Scenario s) {
  final ids = [for (var i = 0; i < c.teams.length; i++) i];
  switch (s) {
    case Scenario.rebuild:
      ids.sort((a, b) => c.strengthRank(b).compareTo(c.strengthRank(a)));
    case Scenario.dynasty:
      ids.sort((a, b) => c.strengthRank(a).compareTo(c.strengthRank(b)));
    case Scenario.taxHell:
      ids.sort((a, b) => c.teams[b].payroll.compareTo(c.teams[a].payroll));
    case Scenario.legacyMess:
      // 上の方のチームで、主力(上から8人)がいちばん年寄りのチーム
      double age(int t) {
        final top = [...c.teams[t].roster]..sort((a, b) => b.ovr.compareTo(a.ovr));
        return top.take(8).fold(0, (s, p) => s + p.age) / 8;
      }
      ids.removeWhere((t) => c.strengthRank(t) >= 12);
      ids.sort((a, b) => age(b).compareTo(age(a)));
    case Scenario.noPicks:
      // 真ん中の強さのチーム
      ids.sort((a, b) => (c.strengthRank(a) - 15).abs().compareTo((c.strengthRank(b) - 15).abs()));
    case Scenario.outdated:
      // 流行に合わない型がいちばん多いチーム
      double fit(int t) => [...c.teams[t].roster.map(c.fashion)].fold(0.0, (s, x) => s + x);
      ids.sort((a, b) => fit(a).compareTo(fit(b)));
    case Scenario.troubled:
      int trouble(int t) => c.teams[t].roster.where((p) => hasTrait(p, Trait.troublemaker) || p.morale < 45).length;
      ids.sort((a, b) => trouble(b).compareTo(trouble(a)));
    case Scenario.expansion:
      ids.sort((a, b) => c.strengthRank(b).compareTo(c.strengthRank(a)));
  }
  return ids.first;
}

/// シーズンの終わりに、お題を果たしたか(地区の順位 [rank]、結果 [result] は 5 が優勝)。
bool scenarioDone(Career c, Scenario s, {required int rank, required int result}) => switch (s) {
      Scenario.rebuild => rank <= 6,
      Scenario.dynasty => result >= 5,
      Scenario.taxHell => c.me.payroll < taxLine && c.me.wins > c.me.losses,
      Scenario.legacyMess || Scenario.outdated || Scenario.expansion => rank <= 6,
      Scenario.noPicks => c.me.wins > c.me.losses,
      Scenario.troubled => c.me.chem >= 60 && c.me.wins > c.me.losses,
    };

/// お題が出てくる条件(初めからあるお題は null)。[profile] はこれまでの記録。条件の文は、出る前から見せる(D-2)。
String? scenarioLock(Scenario s) => switch (s) {
      Scenario.rebuild || Scenario.dynasty || Scenario.taxHell => null,
      Scenario.legacyMess => tr('一度優勝すると出てくる', 'Unlocks after you win a title'),
      Scenario.noPicks => tr('トレードで通算10回勝つと出てくる', 'Unlocks after winning 10 trades overall'),
      Scenario.outdated => tr('1つの任期を5年続けると出てくる', 'Unlocks after a 5-year tenure'),
      Scenario.troubled => tr('図鑑で隠れた特性「問題児」を見つけると出てくる', 'Unlocks after finding the hidden trait "Troublemaker" in the Codex'),
      Scenario.expansion => tr('レギュラーシーズンで55勝すると出てくる', 'Unlocks after a 55-win regular season'),
    };
