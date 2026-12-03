import 'game.dart';
import 'names.dart';
import 'rivalgyms.dart';
import 'rng.dart';
import 'world.dart';

/// 名前の重なりをなくす（2026-12-03「基本的に被らないようにして」）。
/// ジム・宿敵のジム・ランキング・届いた話・決まった試合・相手の候補で、苗字が重ならないようにする。
/// 優先はジムの人＞宿敵のジムの選手＞決まった名前の選手＞古くからいる選手（番号の小さい順）。
/// 後から来た選手の苗字が重なったら、その選手に別の名前を決めて保存する（`Npc.fixedName`）。
/// 名前の候補が足りなければ重なったままにする（基本は重ならない）。
extension Naming on Game {
  /// 苗字の見分け（漢字かカタカナ、ローマ字）。外国の一つ名は名前で見る
  static (String, String) famKeys(PersonName n) =>
      (n.familyJa.isNotEmpty ? n.familyJa : n.givenJa, n.familyEn.isNotEmpty ? n.familyEn : n.givenEn);

  /// 宿敵のジムの選手の名前（'苗字 名前' / 'Given Family'）
  List<PersonName> get rivalNames => [
        for (final g in rivalGyms)
          for (final m in g.roster) rivalManName(m),
      ];

  /// 名前のある選手（同じ選手は番号でまとめる）
  Map<int, List<Npc>> npcGroups([Iterable<Npc> extra = const []]) {
    final groups = <int, List<Npc>>{};
    void add(Npc n) => (groups[n.id] ??= []).add(n);
    for (final w in world.values) {
      for (final l in w.ranked.values) {
        l.forEach(add);
      }
    }
    for (final o in offers) {
      add(o.opp);
    }
    for (final o in fixtures) {
      add(o.opp);
    }
    for (final a in matchAsks) {
      add(a.opp);
    }
    for (final c in matchCache.values) {
      for (final o in c.$2) {
        add(o.opp);
      }
    }
    extra.forEach(add);
    return groups;
  }

  /// 名前のある選手の苗字（ジムの人を新しく作るときは、できればこれも避ける）
  Set<String> get npcFamilies => {
        for (final g in npcGroups().values) ...[famKeys(g.first.name).$1, famKeys(g.first.name).$2],
      };

  /// ジムの人と宿敵のジムの選手の苗字（どの階級でも避ける）
  Set<String> get baseFamilies {
    final used = <String>{};
    for (final n in [
      for (final f in fighters) f.name,
      for (final t in gym.trainers) t.name,
      for (final p in prospects) p.fighter.name,
      for (final c in scoutState.candidates) c.f.name,
      ...rivalNames,
    ]) {
      final (a, b) = famKeys(n);
      used
        ..add(a)
        ..add(b);
    }
    return used;
  }

  /// 重なった選手に別の名前を決める。名前のある選手は600人ほどいるので、重ならないのは同じ階級の中
  /// （ジムの人と宿敵のジムの選手は、どの階級でも重ならない）
  void settleNames([Iterable<Npc> extra = const []]) {
    final base = baseFamilies;
    final rivalKeys = {for (final n in rivalNames) famKeys(n).$1};
    final groups = npcGroups(extra);
    final byCls = <int, List<int>>{};
    for (final e in groups.entries) {
      (byCls[e.value.first.cls] ??= []).add(e.key);
    }
    for (final ids in byCls.values) {
      final used = {...base};
      bool free(PersonName n) {
        final (a, b) = famKeys(n);
        return !used.contains(a) && !used.contains(b);
      }

      ids.sort((a, b) {
        final fa = groups[a]!.first.fixedName != null ? 0 : 1, fb = groups[b]!.first.fixedName != null ? 0 : 1;
        return fa != fb ? fa - fb : a.compareTo(b);
      });
      for (final id in ids) {
        final g = groups[id]!;
        final n = g.first;
        var name = n.name;
        // 宿敵のジムの選手（名前は名簿のもの）はそのまま
        if (n.rival >= 0 && n.fixedName != null && rivalKeys.contains(famKeys(name).$1)) continue;
        if (!free(name)) {
          final r = Rng(n.seed ^ 0x2f6b9d1);
          for (var i = 0; i < 80; i++) {
            final c = n.region == 'jp' ? PersonName.random(r, avoid: used) : foreignName(r, n.region);
            if (free(c)) {
              name = c;
              for (final m in g) {
                m.fixedName = c;
              }
              break;
            }
          }
        }
        final (a, b) = famKeys(name);
        used
          ..add(a)
          ..add(b);
      }
    }
  }
}
