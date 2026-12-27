/// このアプリで売るもの。**ほかのアプリへ写すときに書き換えるのは、このファイルだけ**
/// （`purchase_service.dart`・`tickets.dart` はそのまま写す。写し方は CLAUDE.md の「札の部品を写す」）。
///
/// 商品ID は App Store Connect に作るものと1文字も違えない。
enum Product {
  /// 広告を消す（非消耗型・370円）。札は増えない。
  removeAds('ranse_remove_ads', 0),

  /// 生まれ選びの札（消耗型。1枚300円・3枚800円）。何が選べるかは買う前に全部見える＝運で中身が変わる品ではない。
  ticket1('ranse_birth_fuda_1', 1),
  ticket3('ranse_birth_fuda_3', 3);

  const Product(this.id, this.tickets);
  final String id;

  /// 1回買うと増える枚数。0 は買い切り（復元できる品）。
  final int tickets;

  bool get consumable => tickets > 0;

  /// 買う画面に並べる札。
  static const packs = [ticket1, ticket3];

  static Set<String> get ids => {for (final p in values) p.id};
  static Product? byId(String id) => values.where((p) => p.id == id).firstOrNull;
}
