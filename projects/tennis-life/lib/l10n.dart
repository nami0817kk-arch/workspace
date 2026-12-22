/// 日英の文。日本語と英語を必ず隣に置く（片方だけ古くならないように）。
bool english = false;

String tr(String ja, String en) => english ? en : ja;

/// `const` の表に置く文。画面に出すときに言語を選ぶ。
class Say {
  const Say(this.ja, this.en);
  final String ja, en;

  @override
  String toString() => tr(ja, en);
}
