import '../l10n/lang.dart';
import 'career.dart';
import 'combos.dart';
import 'game_sim.dart';
import 'personality.dart';
import 'player.dart';
import 'potential_view.dart';

/// 図鑑(2026-11-21 の作り込み B-3)。遊ぶうちに見つけたもの(組み合わせ・方針の相性・伸び方の型・隠れた特性・ドラフトの年)を残す。
/// 任期をまたいで残る(プロフィールに持つ)。ごほうびは付けない(ユーザー「ご褒美はいらない」)。未発見は「？？？」。

enum CodexKind {
  combo(Say('組み合わせ', 'Combos')),
  matchup(Say('方針の相性', 'Matchups')),
  growth(Say('伸び方の型', 'Growth types')),
  trait(Say('隠れた特性', 'Hidden traits')),
  draft(Say('ドラフトの年', 'Draft classes'));

  const CodexKind(this._label);
  final Say _label;
  String get label => _label.t;
}

/// 図鑑の1項目。[good] が false なら「失敗の記録」(悪い組み合わせ・不作の年など)。
class CodexEntry {
  const CodexEntry(this.key, this.kind, this.title, this.text, {this.good = true});
  final String key;
  final CodexKind kind;
  final String title, text;
  final bool good;
}

/// 図鑑の全部の項目。
List<CodexEntry> get codexEntries => [
  for (final x in Combo.values) CodexEntry('combo:${x.name}', CodexKind.combo, x.label, x.text, good: x.good),
  for (final x in Matchup.values) CodexEntry('match:${x.name}', CodexKind.matchup, x.label, x.edge > 0 ? tr('攻める側が有利になる', 'Favors the attacking side') : tr('守る側が有利になる', 'Favors the defending side')),
  for (final x in GrowthType.values)
    if (x != GrowthType.normal) CodexEntry('growth:${x.name}', CodexKind.growth, x.label, x.text, good: x != GrowthType.bust),
  for (final x in Trait.values)
    if (!visibleTraits.contains(x) && x != Trait.lateBloomer)
      CodexEntry('trait:${x.name}', CodexKind.trait, x.label, x.text, good: x != Trait.troublemaker && x != Trait.fragile),
  CodexEntry('draft:good', CodexKind.draft, tr('豊作の年', 'Deep class'), tr('上の方の候補の層が厚い', 'Plenty of talent near the top')),
  CodexEntry('draft:bad', CodexKind.draft, tr('不作の年', 'Weak class'), tr('上の方でも当たり外れが大きい', 'Even the top picks are hit or miss'), good: false),
  CodexEntry('draft:star', CodexKind.draft, tr('目玉のいる年', 'Franchise prospect'), tr('1人、飛び抜けた候補がいる', 'One prospect stands far above the rest')),
  CodexEntry('draft:pos', CodexKind.draft, tr('得意なポジションの年', 'Position-heavy class'), tr('あるポジションに良い候補が多い', 'Many good prospects at one position')),
];

/// [c] のキャリアで見つけたもの(項目の key → いつ・何で見つけたか)。
Map<String, String> discoveriesOf(Career c) {
  final out = <String, String>{};
  final team = c.me.def.short;
  for (final x in c.combosFound) {
    out['combo:${x.name}'] = tr('${c.season}年目・$teamで${c.comboSecs[x.index] ~/ 60}分一緒に出て分かった', 'Year ${c.season}: found after ${c.comboSecs[x.index] ~/ 60} min together with $team');
  }
  for (final x in c.matchupsFound) {
    out['match:${x.name}'] = tr('${c.season}年目・試合で${c.matchupSeen[x.index]}回確かめた', 'Year ${c.season}: confirmed ${plural(c.matchupSeen[x.index], 'time')} in games');
  }
  final everyone = <int, Player>{
    for (final t in c.teams) ...{for (final p in [...t.roster, ...t.twoWay]) p.id: p},
    for (final p in c.freeAgents) p.id: p,
  };
  for (final id in c.growthKnown) {
    final p = everyone[id];
    if (p == null) continue;
    final g = growthTypeOf(p);
    if (g == GrowthType.normal) continue;
    out.putIfAbsent('growth:${g.name}', () => tr('${c.season}年目・${p.name}で分かった', 'Year ${c.season}: learned from ${p.name}'));
  }
  for (final p in [...c.me.roster, ...c.me.twoWay]) {
    for (final t in traitsShown(c, p).$1) {
      if (visibleTraits.contains(t)) continue;
      out.putIfAbsent('trait:${t.name}', () => tr('${c.season}年目・${p.name}で分かった', 'Year ${c.season}: learned from ${p.name}'));
    }
  }
  // ドラフトの年: 終わったドラフト(今季のドラフトは、指名が始まってから)
  final last = c.phase == Phase.draft || c.phase == Phase.contracts || c.phase == Phase.over ? c.season : c.season - 1;
  for (var s = 1; s <= last; s++) {
    final d = c.draftClassFor(s);
    if (d.quality == 1) out.putIfAbsent('draft:good', () => tr('$s年目のドラフト', 'Year $s draft'));
    if (d.quality == -1) out.putIfAbsent('draft:bad', () => tr('$s年目のドラフト', 'Year $s draft'));
    if (d.star) out.putIfAbsent('draft:star', () => tr('$s年目のドラフト', 'Year $s draft'));
    if (d.strongPos != null) out.putIfAbsent('draft:pos', () => tr('$s年目のドラフト(${d.strongPos!.label})', 'Year $s draft (${d.strongPos!.label})'));
  }
  return out;
}
