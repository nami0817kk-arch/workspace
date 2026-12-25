import 'dart:math';

import 'game.dart';
import 'rng.dart';

/// 手書きの最期（最期の場面1000本、2026-11-23 決定）。
///
/// - 一本ずつ、道（`kWays` のキー）・死に方（`kDeathKinds` のキー。null ならどれでも）・希少度・称号・最期の文・条件を持つ。
/// - 条件に合う手書きの最期のうち、**いちばん条件の細かいもの**（[EndingDef.spec] が大きいもの）が出る。
///   同じ細かさが並んだら、その人生の名と生年で決まる一本（遊ぶたびには変わらない）。
/// - 合うものがなければ、`ending.dart` の組み立て（道×死に方×幸福）に落ちる。
/// - 図鑑では、手書きの最期は `hand:<id>` の鍵で数える。
///
/// 本数の配分（CLAUDE.md）: 幼くして40／村70／商い70／仏門80／忍び・流れ者・野盗90／足軽・侍130／城主・家老150／
/// 大名・下剋上180／天下人70／女の道120。いまは幼くして40本（`endings_young.dart`）。

/// 希少度（よくある500・珍しい300・稀150・幻50）。
enum Tier { common, uncommon, rare, phantom }

const kTierNames = {
  Tier.common: 'よくある最期',
  Tier.uncommon: '珍しい最期',
  Tier.rare: '稀な最期',
  Tier.phantom: '幻の最期',
};

class EndingDef {
  const EndingDef({
    required this.id,
    required this.way,
    required this.tier,
    required this.title,
    required this.text,
    required this.cond,
    this.kinds,
    this.spec = 1,
  });

  final String id, way;

  /// 当てはまる死に方。null ならどれでも。
  final Set<String>? kinds;
  final Tier tier;
  final String title;

  /// 最期の文。{名}{歳}{年}{元号}{国}{友}{子} を、その人生の値で置き換える。
  final String text;
  final bool Function(Game g) cond;

  /// 条件の細かさ。大きいほど優先する。
  final int spec;
}

/// 最期の文の差し込み。
String fillEnding(Game g, String t) {
  final l = g.l;
  final friend = l.people['幼なじみ']?.name ?? '幼なじみ';
  return t
      .replaceAll('{名}', l.name)
      .replaceAll('{歳}', '${g.age}')
      .replaceAll('{年}', '${g.year}')
      .replaceAll('{元号}', gengo(g.year))
      .replaceAll('{国}', l.region)
      .replaceAll('{友}', friend)
      .replaceAll('{子}', l.female ? '娘' : '子');
}

/// 見ていない最期を探すとき、下りてよい細かさの下限。
/// 死因・位を失ったこと・隠居・変えた歴史に合わせた最期があるなら、それより大まかな最期は文が食い違いうる
/// （お産で亡くなった人に「病に倒れ」、国を失った人に「城の奥の間で」）ので、そこより下へは下りない。
/// その事情が無かったことにして条件を見直し、当てはまらなくなる最期を「事情に合わせた最期」とみなす。
int _stateFloor(Game g, List<EndingDef> cands) {
  final l = g.l;
  final dead = l.dead, rank = l.rank, flags = {...l.flags};
  var floor = 0;
  void without(void Function() clear) {
    clear();
    try {
      final own = [for (final e in cands) if (!e.cond(g)) e.spec];
      if (own.isNotEmpty) floor = max(floor, own.reduce(min));
    } finally {
      l
        ..dead = dead
        ..rank = rank;
      l.flags
        ..clear()
        ..addAll(flags);
    }
  }

  without(() => l.dead = '');
  without(() => l.rank = l.maxRank);
  without(() => l.flags.remove('retired'));
  without(() => l.flags.removeWhere((f) => f.startsWith('history_')));
  return floor;
}

/// 条件に合う手書きの最期を探す。なければ null。
EndingDef? findHandEnding(
  Game g,
  String way,
  String kind,
  List<EndingDef> catalog, {
  bool Function(EndingDef e)? eraFits,
  Set<String> seen = const {},
  bool Function(EndingDef e)? yields,
}) {
  // [eraFits]: 泰平の世まで生きて亡くなった人には、「乱世を生き抜いた」最期（kinds に era を持つもの）も
  // 候補に入れる（`ending.dart` の `eraEndingFits`）。どれが出るかは、ほかの最期と同じく細かさで決まる。
  var cands = [
    for (final e in catalog)
      if (e.way == way &&
          (e.kinds == null ||
              e.kinds!.contains(kind) ||
              (eraFits != null && e.kinds!.contains('era') && eraFits(e))) &&
          e.cond(g))
        e,
  ];
  if (cands.isEmpty) return null;
  // まだ図鑑に無い最期を先に出す（2026-12-25 ユーザー決定）。無ければ、見た中で今までどおり選ぶ。
  // [yields]: 泰平の世でほかへ譲る最期（`yieldsToPeace`）は、出ないまま未見で残り続けるので数えない。
  if (seen.isNotEmpty) {
    final floor = _stateFloor(g, cands);
    final fresh = [
      for (final e in cands)
        if (e.spec >= floor &&
            !seen.contains('hand:${e.id}') &&
            !(yields?.call(e) ?? false))
          e,
    ];
    if (fresh.isNotEmpty) cands = fresh;
  }
  final top = cands.map((e) => e.spec).reduce((a, b) => a > b ? a : b);
  final best = cands.where((e) => e.spec == top).toList();
  // 同じ細かさなら、その人生の名と生年で決まる一本。
  var h = g.l.startYear;
  for (final c in g.l.name.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return best[h % best.length];
}
