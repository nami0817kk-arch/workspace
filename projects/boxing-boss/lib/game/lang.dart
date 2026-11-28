/// 表示の言語（日本語・英語）。文字はその場で両方を書き、ここで選ぶ。
class Lang {
  static bool ja = true;
}

/// 日本語と英語のどちらかを返す
String tr(String ja, String en) => Lang.ja ? ja : en;
