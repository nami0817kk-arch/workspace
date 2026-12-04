import 'ending.dart';
import 'endings_catalog.dart';
import 'hints/hints_castle.dart';
import 'hints/hints_daimyo.dart';
import 'hints/hints_merchant_priest.dart';
import 'hints/hints_peace.dart';
import 'hints/hints_shadow_samurai.dart';
import 'hints/hints_tenka_woman.dart';
import 'hints/hints_young_village.dart';
import 'ways.dart';

/// 図鑑の手がかり（2026-12-04、12月の版。ユーザーと決めた「集めるほど開く」三段）。
///
/// まだ見ていない最期の席を押すと、その道で見た最期の数に応じて手がかりが出る。
/// - 一段目（その道で1本見た）: 死に方
/// - 二段目（その道の4分の1を見た）: 称号の一部（後ろを伏せる）
/// - 三段目（その道の半分を見た）: 届き方の一行（`hints/` に1本ずつ手で書いた）
/// 手がかりはお金で開かない（お金で結末は変えない決まり、2026-11-25）。

/// 届き方の一行。id → 文。
final Map<String, String> kEndingHints = {
  ...kHintsYoungVillage,
  ...kHintsMerchantPriest,
  ...kHintsShadowSamurai,
  ...kHintsCastle,
  ...kHintsDaimyo,
  ...kHintsTenkaWoman,
  ...kHintsPeace,
};

/// その道で [seen] 本を見て、道に [total] 本あるときの段（0〜3）。
int hintStage(int seen, int total) {
  if (seen <= 0 || total <= 0) return 0;
  if (seen * 2 >= total) return 3;
  if (seen * 4 >= total) return 2;
  return 1;
}

/// 次の段が開くまでに、その道であと何本見ればよいか。三段目なら null。
int? toNextStage(int seen, int total) {
  final s = hintStage(seen, total);
  if (s >= 3) return null;
  if (s == 0) return 1 - seen;
  final need = s == 1 ? (total + 3) ~/ 4 : (total + 1) ~/ 2;
  return need - seen;
}

/// 一段目: 死に方。
String deathHint(EndingDef d) {
  final k = d.kinds;
  if (k == null || k.isEmpty) return '死に方を問わない最期';
  final names = [
    for (final id in k)
      if (id == 'era') '泰平の世に穏やかに' else kDeathKinds[id] ?? id,
  ];
  return '${names.join('・')}の最期';
}

/// 二段目: 称号の前半だけを見せ、後ろを〇で伏せる。
String maskTitle(String title) {
  final chars = title.runes.toList();
  if (chars.length <= 2) return '〇' * chars.length;
  final keep = chars.length ~/ 2;
  return String.fromCharCodes(chars.take(keep)) + '〇' * (chars.length - keep);
}

/// 道ごとの本数。
Map<String, int> endingsPerWay() {
  final m = <String, int>{};
  for (final d in kHandEndings) {
    m[d.way] = (m[d.way] ?? 0) + 1;
  }
  return m;
}
