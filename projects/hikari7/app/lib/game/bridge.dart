import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:shared_preferences/shared_preferences.dart';

import '../monetization/monetization.dart';
import '../monetization/purchase_service.dart';

/// ゲーム本体（WebView の中の JS）の保存先。端末の SharedPreferences に「web:」を付けて置く。
///
/// WebView の localStorage は消えることがあるので使わない。ゲームは起動のときに
/// [snapshot] を受け取り、書くたびに [set] を呼ぶ（JS 側の HStore）。
class WebStore {
  WebStore(this._prefs);
  final SharedPreferences _prefs;
  static const prefix = 'web:';

  Map<String, String> snapshot() => {
    for (final k in _prefs.getKeys())
      if (k.startsWith(prefix) && _prefs.getString(k) != null) k.substring(prefix.length): _prefs.getString(k)!,
  };

  String? get(String key) => _prefs.getString(prefix + key);

  /// 端末に書けたら true
  Future<bool> set(String key, String? value) =>
      value == null ? _prefs.remove(prefix + key) : _prefs.setString(prefix + key, value);
}

/// ページの `<head>` の直後に、起動のときの値（保存データ・広告を消したか）を埋め込む。
/// `</script>` で閉じられないよう、`</` は `<\/` にしてから入れる。
String injectBoot(String html, Map<String, Object?> boot) {
  final json = jsonEncode(boot).replaceAll('</', r'<\/');
  const head = '<head>';
  final i = html.indexOf(head);
  final tag = '<script>window.__HIKARI_APP=$json;</script>';
  if (i < 0) return tag + html;
  return html.substring(0, i + head.length) + tag + html.substring(i + head.length);
}

/// 結果のシェアの中身（ゲームの canvas で描いた画像と、送る文）。
class ShareRequest {
  const ShareRequest({required this.bytes, required this.mime, required this.text, this.origin});
  final Uint8List bytes;
  final String mime;
  final String text;

  /// 押したボタンの位置（WebView の中の CSS の座標）。iPad の共有シートの吹き出しの元
  final Rect? origin;

  /// 画像の大きさの上限（1080×1350 の JPEG はおよそ 0.3〜0.6MB）
  static const maxBytes = 8 * 1024 * 1024;
  static final _dataUrl = RegExp(r'^data:(image/(?:png|jpeg));base64,');

  /// `{"type":"share","img":"data:image/jpeg;base64,…","text":"…","rect":{x,y,w,h}}` を読む。形が違えば null
  static ShareRequest? parse(Map<String, Object?> m) {
    final img = m['img'];
    final text = m['text'];
    if (img is! String || text is! String || text.isEmpty || text.length > 500) return null;
    final head = _dataUrl.firstMatch(img);
    if (head == null) return null;
    final Uint8List bytes;
    try {
      bytes = base64Decode(img.substring(head.end));
    } catch (_) {
      return null;
    }
    if (bytes.isEmpty || bytes.length > maxBytes) return null;
    Rect? origin;
    final r = m['rect'];
    if (r is Map) {
      final v = [r['x'], r['y'], r['w'], r['h']];
      if (v.every((e) => e is num && e.isFinite)) {
        final n = v.cast<num>().map((e) => e.toDouble()).toList();
        if (n[2] > 0 && n[3] > 0) origin = Rect.fromLTWH(n[0], n[1], n[2], n[3]);
      }
    }
    return ShareRequest(bytes: bytes, mime: head.group(1)!, text: text, origin: origin);
  }
}

/// iPad の共有シートの吹き出しの元（画面の座標）。押したボタンの位置を WebView の位置でずらし、
/// WebView の中に収める。位置が無い・外れているときは WebView の下の真ん中にする（大きさ0だと iPad で出ない）。
Rect shareOrigin(Rect? inPage, Rect view) {
  final fallback = Rect.fromCenter(center: Offset(view.center.dx, view.bottom - 60), width: 2, height: 2);
  if (inPage == null) return fallback;
  final r = inPage.shift(view.topLeft).intersect(view);
  if (r.width < 1 || r.height < 1) return fallback;
  return r;
}

/// ゲーム本体から届く頼みごとを受けて、広告・課金・保存・外部リンクにつなぐ。
///
/// 届く形は JSON 1つ: `{"type": "reward"|"rewardCancel"|"between"|"prepInter"|"store"|"buy"|"restore"|"refresh"|"open"|"licenses"|"haptic"|"review"|"theme"|"bgm"|"voice"|"share"|"ticketUse", ...}`。
/// 返事は JS の関数を呼んで返す（`hikariAdResult` / `hikariAdShowing` / `hikariBetweenDone` / `hikariSetApp` / `hikariShareDone` / `hikariTicket`）。
/// 動画の頼みには番号（id）が付き、返事にも同じ番号を付ける（「やめる」の後に届いた結果を、別の特典に入れないため）。
class GameBridge {
  GameBridge({
    required this.money,
    required this.store,
    required this.runJs,
    required this.openUrl,
    required this.showLicenses,
    this.haptic,
    this.review,
    this.theme,
    this.bgm,
    this.voice,
    this.share,
  });

  final Monetization money;
  final WebStore store;
  final Future<void> Function(String js) runJs;
  final Future<void> Function(Uri url) openUrl;
  final void Function() showLicenses;

  /// 振動（`light` / `success` / `warn`）。ゲームの設定で切ってあれば、そもそも届かない
  final void Function(String kind)? haptic;

  /// レビューのお願い（出すかどうか・回数は iOS が決める）
  final Future<void> Function()? review;

  /// 画面の明るさ（上の帯の文字色を合わせる）
  final void Function(bool dark)? theme;

  /// BGM（場面の曲の名前と音量 0〜1。名前が null なら止める）
  final void Function(String? key, double vol)? bgm;

  /// 台詞の声（`f1/0a1b2c3d` の形。声のキーとファイル名）
  final void Function(String file)? voice;

  /// 結果のシェア（iOS の共有シートを出す）。出せたら true
  final Future<bool> Function(ShareRequest req)? share;

  /// 鳴らしてよい BGM（tool/make_bgm.py の TRACKS と同じ）
  static const bgmKeys = {'title', 'practice', 'night', 'stage', 'judge', 'ending'};
  static final _voiceFile = RegExp(r'^[fm][1-4]/[0-9a-f]{8}$');

  bool _rewardBusy = false;

  /// ゲームで「やめる」が押された動画の番号。
  final _canceled = <Object?>{};

  /// 開いてよい外部ページ（プライバシーポリシーと問い合わせ先）。それ以外は開かない。
  static const allowedHosts = {'hikari7.pages.dev'};

  Future<void> handle(String raw) async {
    Map<String, Object?> m;
    try {
      m = (jsonDecode(raw) as Map).cast<String, Object?>();
    } catch (_) {
      return;
    }
    switch (m['type']) {
      case 'store':
        final k = m['k'];
        if (k is String) await store.set(k, m['v'] as String?);
      case 'reward':
        await _reward(m['id']);
      case 'rewardCancel':
        _canceled.add(m['id']);
      case 'between':
        try {
          await money.betweenRounds(
            (m['rnd'] as num?)?.toInt() ?? 0,
            onShown: () => unawaited(runJs("window.hikariAdShowing&&hikariAdShowing('inter')")),
          );
        } finally {
          // 広告を閉じてから次の審査へ進める（出さなかったときもすぐ返す）
          await runJs('window.hikariBetweenDone&&hikariBetweenDone()');
        }
      case 'prepInter':
        money.prepareInterstitial();
      case 'refresh':
        await pushApp();
      case 'buy':
        final id = m['id'];
        await _buy(id is String && PurchaseService.allIds.contains(id) ? id : PurchaseService.removeAdsId);
      case 'ticketUse':
        await _useTicket();
      case 'restore':
        await _restore();
      case 'open':
        final u = Uri.tryParse('${m['url']}');
        if (u != null && u.scheme == 'https' && allowedHosts.contains(u.host)) await openUrl(u);
      case 'licenses':
        showLicenses();
      case 'haptic':
        final k = m['k'];
        if (k is String && const {'light', 'success', 'warn'}.contains(k)) haptic?.call(k);
      case 'review':
        await review?.call();
      case 'theme':
        final d = m['dark'];
        if (d is bool) theme?.call(d);
      case 'bgm':
        final k = m['k'];
        final v = m['vol'];
        if (k == null || (k is String && bgmKeys.contains(k))) {
          bgm?.call(k as String?, v is num ? v.toDouble().clamp(0.0, 1.0) : 0.33);
        }
      case 'voice':
        final f = m['f'];
        if (f is String && _voiceFile.hasMatch(f)) voice?.call(f);
      case 'share':
        await _share(m);
    }
  }

  /// 動画を見せて、見終えたかを返す。**ゲーム側は返事を受けてから特典を渡す**
  /// （返事は画面がどこにあっても届く。ゲーム本体の待ち手は消えない）。
  Future<void> _reward(Object? id) async {
    final idJs = jsonEncode(id is num ? id : null);
    if (_rewardBusy) {
      // 前の動画をまだ扱っている。黙って捨てず、この頼みには「使えなかった」と返す
      await runJs('hikariAdResult(false,${jsonEncode('前の動画を準備しています。少し待ってからもう一度お試しください')},$idJs)');
      return;
    }
    _rewardBusy = true;
    try {
      final g = await money.beforeReward(
        onWaiting: () => unawaited(runJs('window.hikariAdWaiting&&hikariAdWaiting()')),
        onShown: () => unawaited(runJs('window.hikariAdShowing&&hikariAdShowing($idJs)')),
        canceled: () => _canceled.contains(id),
      );
      final msg = switch (g) {
        RewardGate.granted => null,
        RewardGate.declined => '動画を最後まで見ると使えます',
        RewardGate.unavailable => '動画を読み込めませんでした。少し待ってからもう一度お試しください',
        RewardGate.showFailed => '動画を表示できませんでした。画面を全体表示にしてお試しください',
      };
      await runJs('hikariAdResult(${g == RewardGate.granted},${jsonEncode(msg)},$idJs)');
    } finally {
      _canceled.remove(id);
      _rewardBusy = false;
    }
  }

  /// 共有シートを出す。閉じたら（出せなかったときも）ゲームに返す。ゲームは返事でボタンを戻す
  Future<void> _share(Map<String, Object?> m) async {
    final req = ShareRequest.parse(m);
    var ok = false;
    if (req != null && share != null) {
      try {
        ok = await share!(req);
      } catch (_) {
        ok = false;
      }
    }
    await runJs('window.hikariShareDone&&hikariShareDone($ok,${jsonEncode(ok ? null : '共有できませんでした')})');
  }

  /// ゲームに渡した「応募の権利」の印の置き場（game.html の OSHI_KEY と同じ）。使い切るとゲームが頭に「-」を付ける。
  static const oshiKey = 'hikari7_oshi_tok';
  bool _ticketBusy = false;

  Future<bool> _ticketSaved(String token) async => (store.get(oshiKey) ?? '').contains(token);

  /// 途中で落ちた1枚を片付ける（権利が保存されていれば使ったことにし、いなければ1枚戻す）。ゲームを読み込む前に呼ぶ
  Future<void> settleTickets() => money.tickets.settle(_ticketSaved);

  /// チケットを1枚「応募の権利」に替え、その印をゲームに返す。前の権利が残っていれば、減らさずにそれを返す。
  /// **権利を端末に書けてから使ったことにする。** ゲームの返事の受け取りに失敗しても、次に開いたときに権利が残っている
  Future<void> _useTicket() async {
    if (_ticketBusy) return; // 前の頼みの返事が届く
    _ticketBusy = true;
    String? token;
    try {
      await settleTickets();
      final had = store.get(oshiKey) ?? '';
      if (had.isNotEmpty && !had.startsWith('-')) {
        token = had;
      } else {
        final t = await money.tickets.use();
        if (t != null) {
          var ok = false;
          await money.tickets.settle((_) async => ok = await store.set(oshiKey, t));
          if (ok) token = t;
        }
      }
    } catch (_) {
      // 端末に書けない。使いかけの印が残っていれば、次に片付く
    } finally {
      _ticketBusy = false;
      final n = money.tickets.count;
      final msg = token != null ? null : n > 0 ? '保存できませんでした。チケットは減っていません。端末の空きを確かめて、もう一度お試しください' : 'チケットがありません';
      await runJs('window.hikariTicket&&hikariTicket(${jsonEncode(token)},$n,${jsonEncode(msg)})');
    }
  }

  Future<void> _buy(String id) async {
    final r = await money.buy(id);
    if (PurchaseService.ticketPacks[id] case final n?) {
      return pushApp(buyDone: true, msg: switch (r) {
        PurchaseOutcome.purchased => 'チケットが$n枚入りました。ありがとうございます',
        PurchaseOutcome.pending => '保護者の承認を待っています。承認されるとチケットが入ります',
        PurchaseOutcome.timedOut => '購入の結果がまだ届いていません。届きしだい自動で入ります',
        PurchaseOutcome.notSaved => '購入は済みましたが、端末に保存できませんでした。端末の空きを確かめてアプリを開き直すと、チケットが入ります',
        PurchaseOutcome.canceled => null,
        PurchaseOutcome.unavailable => 'ストアに接続できませんでした',
        PurchaseOutcome.failed => '購入できませんでした',
      });
    }
    await pushApp(msg: switch (r) {
      PurchaseOutcome.purchased => id == PurchaseService.removeAdsId ? '広告を消しました。ありがとうございます' : '追加パックを入れました。ありがとうございます',
      PurchaseOutcome.pending =>
        id == PurchaseService.removeAdsId ? '保護者の承認を待っています。承認されると広告が消えます' : '保護者の承認を待っています。承認されると追加パックが入ります',
      PurchaseOutcome.timedOut => '購入の結果がまだ届いていません。届きしだい自動で入ります',
      PurchaseOutcome.canceled => null,
      PurchaseOutcome.unavailable => 'ストアに接続できませんでした',
      PurchaseOutcome.failed || PurchaseOutcome.notSaved => '購入できませんでした',
    });
  }

  Future<void> _restore() async {
    bool owned() => money.adFree || Monetization.packIds.any(money.owns);
    final had = owned();
    final r = await money.restore();
    final msg = r == PurchaseOutcome.purchased || (!had && owned())
        ? '購入を復元しました'
        : had
            ? '購入はすでに入っています'
            : '復元できる購入が見つかりませんでした';
    await pushApp(msg: msg);
  }

  /// 広告を消したか・価格をゲーム本体に伝える（購入が後から届いたときにも呼ぶ）。
  Future<void> pushApp({String? msg, bool buyDone = false}) async {
    final s = await appState();
    if (buyDone) s['buyDone'] = true;
    if (msg != null) s['msg'] = msg;
    await runJs('window.hikariSetApp&&hikariSetApp(${jsonEncode(s)})');
  }

  Future<Map<String, Object?>> appState() async {
    String? price;
    var canBuy = false;
    var avail = false;
    final prices = <String, String?>{};
    // 1つ取れなくても、ほかは渡す（まとめて try にすると、1つの失敗で全部の値段が消える）
    Future<T?> get<T>(Future<T?> f) async {
      try {
        return await f.timeout(const Duration(seconds: 3));
      } catch (_) {
        return null;
      }
    }

    price = await get<String>(money.price);
    canBuy = await get<bool>(money.canBuy) ?? false;
    avail = await get<bool>(money.storeAvailable) ?? false;
    prices['story'] = await get<String>(money.priceOf(PurchaseService.storyPackId));
    prices['audition'] = await get<String>(money.priceOf(PurchaseService.auditionPackId));
    for (final MapEntry(key: id, value: n) in PurchaseService.ticketPacks.entries) {
      prices['oshi$n'] = await get<String>(money.priceOf(id));
    }
    return {
      'adFree': money.adFree,
      'tickets': money.tickets.count,
      'price': price,
      'canBuy': canBuy,
      'storeOk': avail,
      'owned': {'story': money.owns(PurchaseService.storyPackId), 'audition': money.owns(PurchaseService.auditionPackId)},
      'prices': prices,
    };
  }
}
