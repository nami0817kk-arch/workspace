import 'dart:math';

import '../l10n.dart';
import 'people.dart';
import 'tour.dart';

/// 1週間の過ごし方。**並びは保存に使うので変えない（足すのは後ろへ）**
enum Week {
  rest(Say('休み', 'Rest')),
  train(Say('練習', 'Train')),
  side(Say('合間', 'Extra')),
  event(Say('大会', 'Event')),
  work(Say('仕事', 'Work'));

  const Week(this.label);
  final Say label;
}

/// プロの1年の、回ごとの週の数。最後の大会のあとは [offWeeks] 週のオフ。
const weeksIn = [4, 6, 6, 6, 5, 5, 4, 5, 4];
const offWeeks = 7;

/// その回に出る、合間の大会の数。「試合に出る」は、1つ多く詰めこむ。
int sidesAt(int slot, Effort e) => switch (e) {
      Effort.hard => 0,
      Effort.normal => sideTrips[slot].length,
      Effort.light => sideTrips[slot].length + 1,
    };

/// 休み → 練習 → 合間の大会 → [last]（大会か仕事）の順に並べる。
List<Week> weeksOf(int slot, Effort e, {bool resting = false, Week last = Week.event}) {
  final n = weeksIn[slot] - 1, sides = resting || last != Week.event ? 0 : sidesAt(slot, e);
  final rest = resting ? n : min(1, n - sides - 1);
  return [for (var i = 0; i < rest; i++) Week.rest, for (var i = rest + sides; i < n; i++) Week.train, for (var i = 0; i < sides; i++) Week.side, last];
}
