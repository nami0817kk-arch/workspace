import 'dart:math';

import 'life.dart';
import 'tour.dart';

/// 同い年の3人（氷室・黒瀬・天野。[foeNames] の番号）の、その年のようす。
enum Shape { fit, hurt, back, gone }

const peers = [rivalFoe, 3, 4];

/// ひとりの1年。[form] は調子（-1〜1）、[rank] は賞金の順位（休んだ年と引退したあとは null）。
typedef Peer = ({int foe, Shape shape, double form, int? rank, int wins});

/// 3人の1年は、名前と歳だけで決まる。保存しないので、古い人生でもそのまま続く。
extension Peers on Life {
  Random _dice(int foe, int age) => Random((family + given).runes.fold<int>(gen, (a, c) => a * 31 + c & 0xffffff) * 97 + age * 7 + foe);

  /// 引退したか。1代目の黒瀬は22歳まで（物語のとおり）。
  bool _gone(int foe, int age) => switch (foe) { 3 => age > (gen < 2 ? 22 : 35), 4 => age > 40, _ => false };

  /// けがで1年休む人。1年に多くてひとりで、物語の大会で当たる年には休まない。
  int? _down(int age) {
    if (age < 24 || age > 39) return null;
    final r = _dice(9, age);
    if (r.nextDouble() > .3) return null;
    final foe = peers[r.nextInt(peers.length)], story = storyAt(age);
    return _gone(foe, age) || story != null && years[story].foe == foe ? null : foe;
  }

  Shape shapeOf(int foe, int age) => _gone(foe, age) ? Shape.gone : _down(age) == foe ? Shape.hurt : _down(age - 1) == foe ? Shape.back : Shape.fit;

  /// 相手として大会に出てくる人。
  List<int> peersAt(int age) => [for (final f in peers) if (!const [Shape.gone, Shape.hurt].contains(shapeOf(f, age))) f];

  /// 調子の波。前の年から、半分だけ引きつぐ。
  double formOf(int foe, int age) {
    double at(int a) => _dice(foe, a).nextDouble() * 2 - 1;
    return ((at(age) + at(age - 1)) * .75).clamp(-1.0, 1.0);
  }

  /// [age]歳の3人。いつも国内にいる。順位の良い順。今年なら、大会が進むにつれて順位が動く。
  List<Peer> peersIn(int age) {
    final now = age == this.age, taken = {if (!now) ...[for (final s in seasons) if (s.age == age && s.tier == 1) s.rank] else if (tier == 1) money};
    final list = <Peer>[];
    for (final foe in peers) {
      final shape = shapeOf(foe, age), form = formOf(foe, age);
      if (shape == Shape.gone || shape == Shape.hurt) {
        list.add((foe: foe, shape: shape, form: form, rank: null, wins: 0));
        continue;
      }
      final drift = now ? (_dice(foe + 10, age * legs + leg).nextDouble() * 2 - 1) * 7 * (1 - leg / legs) : 0;
      final raw = (const {rivalFoe: 9, 3: 26, 4: 16}[foe]! - form * 14 + drift + max(0, 24 - age) * 5 + max(0, age - 38) * 2).round().clamp(1, 140);
      var rank = gen < 2 && age < 22 ? Life.seatRank + (raw + 1) ~/ 2 : raw;
      while (!taken.add(rank)) {
        rank++;
      }
      // こちらの大会で優勝した分は、必ず入れる
      final here = results.where((r) => r.length > 8 && r[6] == age && r[8] == foe && Life.championOf(r) == 1).length;
      list.add((foe: foe, shape: shape, form: form, rank: rank, wins: max(here, now ? 0 : rank < 4 ? 2 : rank < 12 ? 1 : 0)));
    }
    return list..sort((a, b) => (a.rank ?? 999) - (b.rank ?? 999));
  }

  /// 今の相手の調子。プロの年だけ。
  double get foeForm => tour && peers.contains(foe) ? formOf(foe, age) : 0;

  /// 勝ち越している相手は、苦手を直してくる。その分（能力の数字）。
  int get mended {
    final (w, l) = duel(foe);
    return min(12, 2 * max(0, w - l - 1));
  }
}
