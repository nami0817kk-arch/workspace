import 'fighter.dart';
import 'game.dart';
import 'lang.dart';

/// 選手の年表の1行
class LifeLine {
  LifeLine(this.week, this.age, this.ja, this.en, this.big);
  final int week, age;
  final String ja, en;
  final bool big; // 王座など大きな出来事（金で出す）
  String get text => tr(ja, en);
}

/// 選手の歩みの書き込み・読み出し（Fighter.x の 'tl'）
extension FighterLife on Fighter {
  List<LifeLine> get life => [
        for (final m in ((x['tl'] as List?) ?? []))
          LifeLine(((m as Map)['w'] as num).toInt(), (m['a'] as num).toInt(), '${m['j']}', '${m['e']}', m['b'] == 1),
      ];

  /// その種類の出来事を、もう書いたか（初KO などは一度だけ）
  bool lifeHas(String key) => ((x['tk'] as List?) ?? []).contains(key);

  void _markLife(String key) => x['tk'] = [...((x['tk'] as List?) ?? []), key];
}

extension LifeWork on Game {
  /// 年表に1行書く。key を渡すと、同じ種類は一度だけ
  void lifeLog(Fighter f, String ja, String en, {bool big = false, String? key, int? atWeek}) {
    if (key != null) {
      if (f.lifeHas(key)) return;
      f._markLife(key);
    }
    final list = [...((f.x['tl'] as List?) ?? [])];
    list.add({'w': atWeek ?? week, 'a': f.age, 'j': ja, 'e': en, if (big) 'b': 1});
    f.x['tl'] = list;
  }

  /// その週の「2028年7月（19歳）」
  String lifeDate(LifeLine l) {
    final d = dateOf(l.week);
    return tr('${d.year}年${d.month}月（${l.age}歳）', '${_mon[d.month - 1]} ${d.year} (age ${l.age})');
  }
}

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
