import 'fighter.dart';
import 'gym.dart';
import 'lang.dart';

/// 練習の並び：前の日との相性（1 良い・−1 悪い・0 ふつう）と、その説明
(int, String, String) comboOf(Train? prev, Train t) {
  if (prev == null) return (0, '', '');
  if (prev == Train.mitt && t == Train.spar) return (1, 'ミットで固めた打ち方をスパーで試す（スパーの伸び1.15倍）', 'Test the mitt work in sparring (sparring ×1.15)');
  if (prev == Train.road && t == Train.rest) return (1, '走り込みの翌日の休みで、疲れが多く抜ける', 'Rest after roadwork clears more fatigue');
  if (prev == Train.video && t == Train.spar) return (1, '見た動きをスパーで試す（読みが多く伸びる）', 'Try what you watched in sparring (extra ring IQ)');
  if (prev.isDrill && (t == Train.mitt || t == Train.bag) && t.effects.containsKey(prev.drillStat)) return (1, '強化した能力を、ミットやサンドバッグで仕上げる', 'Polish the drilled skill on the mitts or bag');
  if (prev == Train.shadow && t == Train.tech) return (1, 'シャドーで形を作ってから技の練習（技の進み1.2倍）', 'Shadowbox first, then technique (technique ×1.2)');
  if (prev == Train.spar && t == Train.spar) return (-1, '2日続けてのスパーは打たれすぎ（疲れと怪我が増える）', 'Back-to-back sparring: too much punishment (more fatigue and injury risk)');
  return (0, '', '');
}

/// 同じ練習の慣れ：その週の何回目か（練習の虫は1回遅く、気分屋は1回早く慣れる）
double habitMult(Fighter f, int count) {
  final shift = f.has(Trait.gymRat) ? 1 : f.has(Trait.moody) ? -1 : 0;
  final n = count - shift;
  return n <= 3 ? 1.0 : n == 4 ? 0.8 : 0.6;
}

/// マンネリ：4週続けて同じ献立だと全体0.9倍
extension FighterRoutine on Fighter {
  int get sameWeeks => ((x['mr'] ?? 0) as num).toInt();
  void noteMenu() {
    final key = menu.map((t) => t.name).join(',');
    if (x['mk'] == key) {
      x['mr'] = sameWeeks + 1;
    } else {
      x['mk'] = key;
      x['mr'] = 1;
    }
  }

  double get monotony => sameWeeks >= 4 ? 0.9 : 1.0;
  String get monotonyText => sameWeeks >= 4 ? tr('同じ献立が${sameWeeks}週続いて、体が慣れている（伸び0.9倍）', 'Same plan for $sameWeeks weeks; his body has adapted (gains ×0.9)') : '';
}

/// トレーナーが献立を並べ直す：腕（指導と見る目の平均）が良いほど、相性の良い並びにし、同じ練習を重ねすぎない
List<Train> arrangeWeek(List<Train> m, Trainer? t) {
  final skill = t == null ? 0.0 : (t.a('coach') + t.a('eye')) / 2;
  if (skill < 9) return m; // 腕が低いと、組んだままにしがち
  final out = [...m];
  // スパーの前の日をミットにする（できれば）
  for (var d = 1; d < 6; d++) {
    if (out[d] == Train.spar && out[d - 1] != Train.mitt && out[d - 1] != Train.rest) {
      final i = out.indexOf(Train.mitt);
      if (i >= 0 && i != d) {
        out[i] = out[d - 1];
        out[d - 1] = Train.mitt;
      }
    }
  }
  // スパーを2日続けない
  for (var d = 1; d < 6; d++) {
    if (out[d] == Train.spar && out[d - 1] == Train.spar) {
      final j = out.indexWhere((x) => x != Train.spar && x != Train.rest);
      if (j >= 0) {
        out[j] = Train.spar;
        out[d] = m[j] == Train.spar ? Train.mass : m[j];
      }
    }
  }
  // 同じ練習を4回以上入れない（4回目からは慣れるので、別の練習へ）
  final count = <Train, int>{};
  for (var d = 0; d < 6; d++) {
    count[out[d]] = (count[out[d]] ?? 0) + 1;
    if (out[d] != Train.rest && count[out[d]]! > 3) out[d] = out[d] == Train.road ? Train.core : Train.road;
  }
  return out;
}
