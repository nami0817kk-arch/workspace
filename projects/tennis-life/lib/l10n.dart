/// 日英の文。日本語と英語を必ず隣に置く（片方だけ古くならないように）。
bool english = false;

/// 女子の世界。同い年のライバルと10歳下の若手の名前だけが替わる。文と保存は、男女で同じものを使う。
bool herTour = false;

const _hers = [('ノア', 'リア'), ('Noa', 'Lia'), ('イリヤン', 'イリアナ'), ('Ilian ', 'Iliana ')];

/// 部活の無い国。高校の3年間の人と言葉を、地元のクラブのものに替える。
bool townClub = false;

const _clubs = [
  ('香坂先生', 'マルタ'), ('Ms. Kosaka', 'Marta'), ('千尋', 'ロビン'), ('Chihiro', 'Robin'), //
  ('高校', 'クラブ'), ('high school', 'club'), ('High School', 'Club'), ('部室', 'ロッカー室'), ('部員', '仲間'), ('入部', '入会'), //
];

String tr(String ja, String en) {
  var s = english ? en : ja;
  if (herTour) s = _hers.fold(s, (t, w) => t.replaceAll(w.$1, w.$2));
  return townClub ? _clubs.fold(s, (t, w) => t.replaceAll(w.$1, w.$2)) : s;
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
