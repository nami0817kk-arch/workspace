import '../l10n.dart';
import 'season.dart';

/// 深く関わる4人と、2周目からの前の主人公。そのあとは、大切な人になりうる3人（heart.dart）。
enum Who { coach, noa, mother, trainer, elder, aki, claire, frida }

/// 話す所。3D の部屋の名前と同じ。
enum Place {
  court(Say('コート', 'On court')),
  locker(Say('ロッカールーム', 'Locker room')),
  home(Say('家', 'Home')),
  phone(Say('電話', 'On the phone')),
  clinic(Say('治療室', 'Treatment room')),
  bakery(Say('町のパン屋', 'The bakery')),
  airport(Say('空港', 'The airport')),
  atelier(Say('絵描きの部屋', 'The painter\'s room'));

  const Place(this.label);
  final Say label;
}

/// せりふ1つ。身ぶり・表情・寄りは 3D（tool/match3d）の名前。[away] は目をそらす量。
class Line {
  const Line(this.ja, this.en, [this.pose = 'tHips', this.mood = 'warm', this.shot = 'mid', this.away = 0]);
  final String ja, en, pose, mood, shot;
  final double away;

  /// 口が動く長さ。
  double get secs => (english ? en.length * .045 : ja.length * .11).clamp(.5, 3.4).toDouble();
}

/// 返事で起きること。[love] は大切な人を選ぶ、[child] は子どもを迎える。
enum Act { none, love, child }

class Reply {
  const Reply(this.say, this.warm, this.back, {this.act = Act.none, this.feel = 0, this.end});
  final Say say;

  /// 近づく量。画面には出さない。
  final int warm;
  final List<Line> back;
  final Act act;

  /// 調子への効き目。
  final double feel;

  /// 結びの文。`{n}` は相手の名前。無ければ、近づいた量から決まる。
  final Say? end;
}

/// 手を止めて話す場面。25歳の冬と、子どもの話だけ（2026-12-31 にユーザーが決定。コーチ・ノア・母・トレーナーとは話さない）。
class Talk {
  const Talk(this.id, this.who, this.place, this.when, this.lines, this.replies);

  /// 保存に使う名前。一度出たら二度と出ない。変えない。
  final String id;
  final Who who;
  final Place place;
  final bool Function(Season) when;
  final List<Line> lines;
  final List<Reply> replies;

  bool fits(Season s) => !s.told.contains(id) && when(s);
}
