/// 画面に出す言葉の言語(2026-12-19、1.1.0 の英語対応。選手キャリアの `lib/l10n/lang.dart` にならった)。
///
/// **純Dart に置く**(`lib/gm/` も使うため。Flutter を読まない)。端末の言語は `main.dart` が渡す。
library;

enum Lang { ja, en }

/// 今の言語。**ここだけが答えを持つ。**
///
/// 既定は日本語(テストは端末の言語を英語として起動するので、端末から決めると日本語の画面を見られなくなる)。
/// `--dart-define=LANG=en` で英語にできる(掲載画像・英語の点検用)。実際のアプリは起動時に [setLangFromDevice]。
Lang _lang = const String.fromEnvironment('LANG') == 'en' ? Lang.en : Lang.ja;

Lang get currentLang => _lang;
bool get isEn => _lang == Lang.en;

/// 端末の言語から決める。日本語なら日本語、それ以外は英語(読めない日本語を出さない)。
void setLangFromDevice(String languageCode) => _lang = languageCode == 'ja' ? Lang.ja : Lang.en;

/// テストのため。
void setLangForTest(Lang lang) => _lang = lang;

/// 訳を使う場所に置く。**別の表に切り出さない**(片方だけ直して古くなるのを、目で見て分かるように)。
String tr(String ja, String en) => _lang == Lang.en ? en : ja;

/// 文ではないもの(枠の幅など)を言語で選ぶ。
T pick<T>(T ja, T en) => _lang == Lang.en ? en : ja;

/// 英語の数え方。**1(と -1)のときだけ s を落とす。** 埋め込む数が1になり得るなら必ず通す。
String plural(num n, String one, [String? many]) => '$n ${n.abs() == 1 ? one : (many ?? '${one}s')}';

/// `const` の表・enum の引数に入れる文。読むたびに今の言語を選ぶ。使う側は `String get label => _label.t;`。
class Say {
  const Say(this.ja, this.en);
  final String ja;
  final String en;
  String get t => tr(ja, en);

  @override
  String toString() => t;
}

/// 英語の序数(1st・2nd・3rd・4th・11th・21st)。
String ordinal(int n) {
  final m100 = n % 100;
  if (m100 >= 11 && m100 <= 13) return '${n}th';
  return switch (n % 10) { 1 => '${n}st', 2 => '${n}nd', 3 => '${n}rd', _ => '${n}th' };
}
