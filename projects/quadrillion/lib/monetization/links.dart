import 'package:url_launcher/url_launcher.dart';

/// アプリの中から開く、公開ページの置き場所（goso-boat の lib/app/links.dart を写したもの）。
///
/// 審査の決まり（Apple 5.1.1）で、プライバシーポリシーはアプリの中からも開けなければならない。
/// 不適切な広告の報告先（Apple 2.5.18）はサポートのページに書いてある。
/// 置き場所が変わったらビルド時に --dart-define=LEGAL_BASE_URL で差し替える。
class Links {
  static const base = String.fromEnvironment('LEGAL_BASE_URL', defaultValue: 'https://quadrillion.pages.dev');

  static Uri get privacy => Uri.parse('$base/privacy.html');

  /// 問い合わせ先と「不適切な広告の報告」の案内がある。
  static Uri get support => Uri.parse('$base/support.html');

  static Uri get terms => Uri.parse('$base/terms.html');

  /// 外のブラウザで開く。開けなければ false。テストでは差し替える
  static Future<bool> Function(Uri url) open = _launch;

  static Future<bool> _launch(Uri url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
