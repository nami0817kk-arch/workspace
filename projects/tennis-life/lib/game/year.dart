import '../l10n.dart';
import 'junior.dart';
import 'people.dart';
import 'tour.dart';

/// 1年の流れ。月によって、本拠地の空と空気が変わる。
enum Phase {
  opening(Say('始まりの季節', 'Season opening'), Say('新しい1年。まだ、誰の1年も決まっていない。', 'A new year. Nobody knows yet how it will end.')),
  clay(Say('土の季節', 'Clay season'), Say('土の季節が来た。球は高く弾み、打ち合いは長くなる。', 'Clay season. The ball kicks up and the rallies grow long.')),
  grass(Say('芝の季節', 'Grass season'), Say('芝の季節は短い。どの町も、少しだけ静かになる。', 'Grass season is short. Every town goes a little quiet.')),
  summer(Say('真夏のハード', 'Summer hard courts'), Say('真夏のハードコート。シャツを、日に何度も替える。', 'Summer on hard courts. You change your shirt again and again.')),
  indoor(Say('屋内の追い込み', 'The indoor stretch'), Say('日が短くなった。残りの点を、みんなが追い始める。', 'The days grow short. Everyone is chasing the last points.'));

  const Phase(this.label, this.note);
  final Say label, note;

  static Phase of(int month) => month < 4 ? opening : month < 7 ? clay : month < 8 ? grass : month < 10 ? summer : indoor;
}

/// 4大大会のある回か。
bool slamAt(int slot) => peakOf(slot).tier == Tier.slam;

/// 出られない4大大会を、家のテレビで見る。回ごとに1つ。
const broadcasts = <int, Say>{
  0: Say('テレビの向こうは、真夏だった。画面の選手が、ひざに手をつく。さっきまでの自分と、同じ姿だった。',
      'It is midsummer on the other side of the screen. A player bends over, hands on knees. You were standing just like that a while ago.'),
  3: Say('赤い土の上の、長い打ち合い。母は湯のみを持ったまま動かない。「あなたも、あそこに立つの？」',
      'A long rally on red clay. Mom has forgotten the cup in her hands. "Will you stand there one day?"'),
  4: Say('芝のコートでは、誰も声を出さない。音を消したのかと思った。球の音だけが、部屋に響いた。',
      'Nobody speaks around the grass court. You check the volume. Only the sound of the ball fills the room.'),
  6: Say('夜の試合。何万人もの客が、いっせいに立ち上がる。気がつくと、自分も立っていた。',
      'A night match. The whole stadium rises at once. You notice that you are standing too.'),
};

/// 写真になる出来事。[weight] が大きいものから、年末の3枚に選ばれる。名前は保存と 3D に使う。
enum Snap {
  start(0),
  morning(0),
  last(0),
  through(1),
  bitter(2),
  tour(3),
  nation(3),
  debut(4),
  gift(3),
  club(3),
  comeback(4),
  kids(4),
  journey(5),
  slam(5),
  summer(4),
  center(4),
  slamJr(5),
  crew(7),
  rival(5),
  own(6),
  win(6),
  title(6),
  meet(6),
  cup(6),
  slamWin(7),
  champion(8),
  lastRival(7),
  beyond(7),
  love(8),
  child(7),

  /// オフの1枚。[Photo.who] は「場面の id : 一緒に写る人 : 子が女の子か : 子の歳」。
  off(6),

  /// 引退試合。アルバムの最後の1枚になる。
  sendoff(9);

  const Snap(this.weight);
  final int weight;

  static Snap of(First f) => values.byName(f.name);
}

/// 一生たまる写真。[event] は、その回の大会の並び順。本拠地や家の写真では null。
class Photo {
  Photo(this.kind, this.age, this.slot, this.event, this.text, {this.who, this.base = 0});
  Photo.fromJson(List<dynamic> j)
      : kind = Snap.values.byName(j[0] as String),
        age = j[1] as int,
        slot = j[2] as int,
        event = j[3] as int?,
        text = Say(j[4] as String, j[5] as String),
        who = j.elementAtOrNull(6) as String?,
        base = j.elementAtOrNull(7) as int? ?? 0;
  final Snap kind;
  final int age, slot;
  final int? event;
  final Say text;

  /// 一緒に写っている人（[Season.bodyOf]）。約束の遠征と、オフ（[Snap.off]）。
  final String? who;

  /// 撮った時の本拠地。
  final int base;

  List<Object?> toJson() => [kind.name, age, slot, event, text.ja, text.en, who, base];
}

/// 今年の3枚。同じ種類は1枚まで。選んだあとは、起きた順に並べる。
List<Photo> bestThree(int age, List<Photo> moments, int base, [Way? way]) {
  final months = monthsOf(age - 18, way: way), first = monthName(months.first.$1), end = monthName(months.last.$1);
  final all = [
    Photo(Snap.start, age, 0, null, age == 18
            ? const Say('1月。ひびの入ったコートから、1年が始まった。', 'January. The year began on a cracked old court.')
            : Say('${first.ja}。$age歳の1年が始まった。', '${first.en}. Your year at $age began.'),
        base: base),
    Photo(Snap.morning, age, months.length ~/ 2, null, const Say('誰もいない朝。自分の足音だけが聞こえた。', 'An empty morning. The only sound was your own footsteps.'), base: base),
    Photo(Snap.last, age, months.length - 1, null, Say('${end.ja}。最後の球を拾って、1年が終わった。', '${end.en}. You picked up the last ball, and the year was over.'), base: base),
    ...moments,
  ];
  // 同じ重さなら、あとに起きたほう
  final ranked = [...all.indexed]..sort((a, b) => a.$2.kind.weight != b.$2.kind.weight ? b.$2.kind.weight - a.$2.kind.weight : b.$1 - a.$1);
  final kinds = <Snap>{}, best = [for (final p in ranked) if (kinds.add(p.$2.kind)) p].take(3).toList();
  best.sort((a, b) => a.$2.slot != b.$2.slot ? a.$2.slot - b.$2.slot : a.$1 - b.$1);
  return [for (final (_, p) in best) p];
}

/// 引退のときに開くアルバム。重い出来事から [count] 枚を、起きた順に。同じ種類は3枚まで。
List<Photo> lifeAlbum(List<Photo> all, [int count = 12]) {
  final seen = <Snap, int>{};
  final ranked = [...all.indexed]..sort((a, b) => a.$2.kind.weight != b.$2.kind.weight ? b.$2.kind.weight - a.$2.kind.weight : a.$1 - b.$1);
  final best = [for (final p in ranked) if ((seen[p.$2.kind] = (seen[p.$2.kind] ?? 0) + 1) <= 3) p].take(count).toList()..sort((a, b) => a.$1 - b.$1);
  return [for (final (_, p) in best) p];
}

/// 30歳からの年末に決めること。
enum Road {
  go(Say('続ける', 'Keep going'), Say('来年も、いつもどおりに戦う', 'Another year, same as always')),
  last(Say('来年を最後にする', 'One last year'), Say('発表して、最後の1年に入る', 'Announce it, and play your final year')),
  stop(Say('今年でやめる', 'Stop here'), Say('静かにラケットを置く', 'Put the racket down, quietly'));

  const Road(this.label, this.note);
  final Say label, note;
}

/// 選手の終わり方。
enum End { chosen, last, limit, injury }

/// 来年の目標。
enum Aim {
  wall(Say('次の壁を越える', 'Break the next barrier'), Say('もっと大きな大会へ', 'On to bigger events')),
  title(Say('トロフィーを増やす', 'Win more titles'), Say('どこかの町で、最後まで勝つ', 'Win it all, somewhere')),
  rival(Say('ノアの前を行く', 'Stay ahead of Noa'), Say('順位でも、コートの上でも', 'In the rankings and on court')),
  healthy(Say('けがなく1年を戦う', 'Stay healthy all year'), Say('11月まで、自分の足で立つ', 'Still standing in November'));

  const Aim(this.label, this.note);
  final Say label, note;
}
