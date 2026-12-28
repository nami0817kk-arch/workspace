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

/// プロの1年の、回ごとの週の数。現実のツアーと同じ順番。最後の大会のあとは [offWeeks] 週のオフ。
const weeksIn = [4, 8, 5, 5, 5, 5, 4, 5, 5];
const offWeeks = 6;

/// その回に出る、合間の大会の数。「試合に出る」は、1つ多く詰めこむ。週が足りなければ減る。
int sidesAt(int slot, Effort e) => switch (e) {
      Effort.hard => 0,
      Effort.normal => sideTrips[slot].length,
      Effort.light => sideTrips[slot].length + 1,
    };
int mostSides(int slot) => sidesAt(slot, Effort.light);

/// 合間の大会の数から見た、過ごし方。
Effort effortOf(int slot, int sides) => sides == 0 ? Effort.hard : sides > sideTrips[slot].length ? Effort.light : Effort.normal;

/// 大会の無い週は、はじめの1週だけ休んで、あとは練習。[main] が無い回は、最後の週に [last]。
List<Week> weeksOf(int slot, {(int, int)? main, List<(int, int)> sides = const [], bool resting = false, Week last = Week.work}) {
  final n = weeksIn[slot], out = List<Week?>.filled(n, null);
  void put((int, int) f, Week w) => out.fillRange(f.$1, f.$1 + f.$2, w);
  for (final f in sides) {
    put(f, Week.side);
  }
  main == null ? out[n - 1] = last : put(main, Week.event);
  final free = out.where((w) => w == null).length;
  var rests = resting ? free : free > 1 ? 1 : 0;
  return [for (final w in out) w ?? (rests-- > 0 ? Week.rest : Week.train)];
}
