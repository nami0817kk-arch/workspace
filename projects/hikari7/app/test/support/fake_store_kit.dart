// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:convert';

import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';

import 'package:hikari7/monetization/purchase_service.dart';

final ticketOne = PurchaseService.ticketPacks.keys.first;
final ticketThree = PurchaseService.ticketPacks.keys.last;

/// 結果が後から届く、偽の App Store。本物の [StorePurchaseService] につなぐ
/// (docs/app-pitfalls.md 1・7番)。
class FakeStoreKit extends InAppPurchasePlatform {
  final _stream = StreamController<List<PurchaseDetails>>.broadcast();
  final buyCalls = <String>[], completed = <String?>[];
  bool offline = false, starts = true;
  Object? buyThrows;
  Future<void> Function()? onQuery;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _stream.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    await onQuery?.call();
    return ProductDetailsResponse(productDetails: [
      if (!offline)
        for (final id in ids)
          ProductDetails(
              id: id,
              title: id,
              description: '',
              price: id == ticketThree ? '¥800' : '¥300',
              rawPrice: 1,
              currencyCode: 'JPY'),
    ], notFoundIDs: const []);
  }

  @override
  Future<bool> buyConsumable(
      {required PurchaseParam purchaseParam, bool autoConsume = true}) async {
    buyCalls.add(purchaseParam.productDetails.id);
    if (buyThrows case final e?) throw e;
    return starts;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {}

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase.purchaseID);

  PurchaseDetails tx(String id, String? tx,
          {PurchaseStatus status = PurchaseStatus.purchased,
          bool revoked = false}) =>
      PurchaseDetails(
        purchaseID: tx,
        productID: id,
        verificationData: PurchaseVerificationData(
            localVerificationData:
                jsonEncode({if (revoked) 'revocationDate': 1}),
            serverVerificationData: '',
            source: 'app_store'),
        transactionDate: '0',
        status: status,
      )..pendingCompletePurchase = status != PurchaseStatus.pending;

  Future<void> send(String id, String? t,
      {PurchaseStatus status = PurchaseStatus.purchased,
      bool revoked = false}) async {
    _stream.add([tx(id, t, status: status, revoked: revoked)]);
    await flush();
  }

  void sendAll(List<PurchaseDetails> l) => _stream.add(l);
  void fail() => _stream.addError(StateError('store'));

  static Future<void> flush() async {
    for (var i = 0; i < 30; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }
}
