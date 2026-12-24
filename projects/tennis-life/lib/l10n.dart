/// 日英の文。日本語と英語を必ず隣に置く（片方だけ古くならないように）。
bool english = false;

/// 女子の世界。同い年のライバルと10歳下の若手の名前だけが替わる。文と保存は、男女で同じものを使う。
bool herTour = false;

const _hers = [('ノア', 'リア'), ('Noa', 'Lia'), ('イリヤン', 'イリアナ'), ('Ilian ', 'Iliana ')];

String tr(String ja, String en) {
  final s = english ? en : ja;
  return herTour ? _hers.fold(s, (t, w) => t.replaceAll(w.$1, w.$2)) : s;
}

/// ライバルのせりふ。女子の世界では、自分と相手の呼び方も替わる。
String rivalVoice(String s) => herTour ? s.replaceAll('おれ', 'わたし').replaceAll('おまえ', 'あんた') : s;

/// `const` の表に置く文。画面に出すときに言語を選ぶ。
class Say {
  const Say(this.ja, this.en);
  final String ja, en;

  @override
  String toString() => tr(ja, en);
}
