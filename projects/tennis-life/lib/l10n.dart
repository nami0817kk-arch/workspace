/// 日英の文。日本語と英語を必ず隣に置く（片方だけ古くならないように）。
bool english = false;

/// 女子の世界か、何代目の人生か。同い年のライバルと10歳下の若手の名前だけが替わる。文と保存は、どれも同じものを使う。
/// 次の人生のライバルは、前のライバルの子にあたる。3代で一巡りする。
bool herTour = false;
int generation = 1;

const _rivals = [
  [('ノア', 'ノア'), ('Noa', 'Noa'), ('イリヤン', 'イリヤン'), ('Ilian ', 'Ilian ')],
  [('ノア', 'ルカ'), ('Noa', 'Luka'), ('イリヤン', 'マティス'), ('Ilian ', 'Mathis ')],
  [('ノア', 'エリク'), ('Noa', 'Erik'), ('イリヤン', 'カイル'), ('Ilian ', 'Kyle ')],
], _hers = [
  [('ノア', 'リア'), ('Noa', 'Lia'), ('イリヤン', 'イリアナ'), ('Ilian ', 'Iliana ')],
  [('ノア', 'ソフィ'), ('Noa', 'Sofi'), ('イリヤン', 'マリカ'), ('Ilian ', 'Marika ')],
  [('ノア', 'ニナ'), ('Noa', 'Nina'), ('イリヤン', 'ケイラ'), ('Ilian ', 'Kayla ')],
];

/// 前の主人公の名前。文の中の `{elder}` と入れ替わる。
Say elderName = const Say('', '');

/// 前の主人公が母親のとき、家で待つのは祖母になる（前の人生の母と同じ人）。
bool grandma = false;

const _grans = [
  ('お母さん', 'おばあちゃん'), ('母さん', 'ばあちゃん'), ('お父さん', 'おじいちゃん'), ('母', '祖母'), //
  ('Your father and I', 'Your grandpa and I'), ('A mother can', 'A grandmother can'), ('Your mother', 'Your grandmother'), ('your mother', 'your grandmother'), ('Mom', 'Grandma'), //
];

/// 部活の無い国。高校の3年間の人と言葉を、地元のクラブのものに替える。
bool townClub = false;

const _clubs = [
  ('香坂先生', 'マルタ'), ('Ms. Kosaka', 'Marta'), ('千尋', 'ロビン'), ('Chihiro', 'Robin'), //
  ('高校', 'クラブ'), ('high school', 'club'), ('High School', 'Club'), ('部室', 'ロッカー室'), ('部員', '仲間'), ('入部', '入会'), //
];

String tr(String ja, String en) {
  var s = english ? en : ja;
  if (herTour || generation > 1) s = (herTour ? _hers : _rivals)[(generation - 1) % 3].fold(s, (t, w) => t.replaceAll(w.$1, w.$2));
  if (townClub) s = _clubs.fold(s, (t, w) => t.replaceAll(w.$1, w.$2));
  if (grandma) s = _grans.fold(s, (t, w) => t.replaceAll(w.$1, w.$2));
  // 名前は最後に入れる。名前の中の字が替わらないように
  return s.contains('{elder}') ? s.replaceAll('{elder}', english ? elderName.en : elderName.ja) : s;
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
