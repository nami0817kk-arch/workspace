import '../monetization/purchase_service.dart';
import '../l10n/lang.dart';

/// 購入・復元の結果を、利用者に見せる一言にする(取りやめは何も出さない)。
String? purchaseMessage(PurchaseOutcome r, {required bool restore}) => switch (r) {
      PurchaseOutcome.purchased => restore ? tr('購入を復元した。広告が出なくなった。', 'Purchase restored. Ads are removed.') : tr('ありがとう! 広告が出なくなった。', 'Thank you! Ads are removed.'),
      PurchaseOutcome.pending => tr('承認待ち。承認されると広告が消える。', 'Waiting for approval. Ads will be removed once approved.'),
      PurchaseOutcome.canceled => null,
      PurchaseOutcome.unavailable => restore ? tr('復元できる購入が見つからなかった。', 'No purchase found to restore.') : tr('購入できなかった。', 'The purchase could not be completed.'),
      // notSaved はチケットだけの結果
      PurchaseOutcome.failed || PurchaseOutcome.notSaved => restore ? tr('復元に失敗した。あとでもう一度。', 'Restore failed. Please try again later.') : tr('購入に失敗した。あとでもう一度。', 'Purchase failed. Please try again later.'),
    };
