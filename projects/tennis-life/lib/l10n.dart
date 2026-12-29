/// 日英の文。日本語と英語を必ず隣に置く（片方だけ古くならないように）。
bool english = false;

/// 女子の世界か、何代目の人生か。同い年のライバルと10歳下の若手の名前だけが替わる。文と保存は、どれも同じものを使う。
/// 次の人生のライバルは、前のライバルの子にあたる。3代で一巡りする。
bool herTour = false;

/// 前の主人公が女性か。母が、前の人生で選んだ人のときは、その人の名前。
bool elderHer = false;
String? momLook;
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

/// 顔なじみ8人の名。男子の2代目・3代目と、女子の1〜3代目。名字は変わらない。
const _faces = [
  ('ブルーノ・カステル', 'Bruno Castel', [('ダリオ', 'Dario'), ('レンツォ', 'Renzo'), ('ブルーナ', 'Bruna'), ('ダリア', 'Daria'), ('レナータ', 'Renata')]),
  ('ユッカ・ハロネン', 'Jukka Halonen', [('エーロ', 'Eero'), ('ヴィレ', 'Ville'), ('アイノ', 'Aino'), ('サトゥ', 'Satu'), ('ヘイニ', 'Heini')]),
  ('オスカー・ヴィンテル', 'Oskar Vinter', [('ニルス', 'Nils'), ('アクセル', 'Axel'), ('アストリッド', 'Astrid'), ('イングリッド', 'Ingrid'), ('マイケン', 'Majken')]),
  ('ディミ・ラザール', 'Dimi Lazar', [('アンドレイ', 'Andrei'), ('ラドゥ', 'Radu'), ('ミレラ', 'Mirela'), ('イオアナ', 'Ioana'), ('ダナ', 'Dana')]),
  ('チャロ・メディーノ', 'Charo Medino', [('パコ', 'Paco'), ('ナンド', 'Nando'), ('チャリ', 'Chari'), ('ピラール', 'Pilar'), ('ロラ', 'Lola')]),
  ('ヴィクトル・ゾラン', 'Viktor Zoran', [('ゴラン', 'Goran'), ('ミロシュ', 'Milos'), ('ヴェスナ', 'Vesna'), ('ミリャナ', 'Mirjana'), ('ヤスナ', 'Jasna')]),
  ('サム・オケレ', 'Sam Okele', [('トビ', 'Tobi'), ('フェミ', 'Femi'), ('ンゴジ', 'Ngozi'), ('アマラ', 'Amara'), ('イフェ', 'Ife')]),
  ('ルイ・アランダ', 'Luis Aranda', [('ニコ', 'Nico'), ('ティト', 'Tito'), ('ルシア', 'Lucia'), ('エバ', 'Eva'), ('ヌリア', 'Nuria')]),
];

String tr(String ja, String en) => _settle(english ? en : ja, english);

/// 名前の置き換えまで済ませた日英の文。別の人生でも変わらずに読む物（本）は、これで残して [Say.plain] で出す。
Say settled(Say t) => Say(_settle(t.ja, false), _settle(t.en, true));

String _settle(String s, bool en) {
  if (herTour || generation > 1) {
    final turn = (generation - 1) % 3;
    s = (herTour ? _hers : _rivals)[turn].fold(s, (t, w) => t.replaceAll(w.$1, w.$2));
    if (herTour || turn > 0) {
      s = _faces.fold(s, (t, f) {
        final (ja, first) = f.$3[herTour ? turn + 2 : turn - 1];
        return en ? t.replaceAll(f.$2, '$first ${f.$2.split(' ').last}') : t.replaceAll(f.$1, '$ja・${f.$1.split('・').last}');
      });
    }
  }
  if (townClub) s = _clubs.fold(s, (t, w) => t.replaceAll(w.$1, w.$2));
  if (grandma) s = _grans.fold(s, (t, w) => t.replaceAll(w.$1, w.$2));
  // 名前は最後に入れる。名前の中の字が替わらないように
  return s.contains('{elder}') ? s.replaceAll('{elder}', en ? elderName.en : elderName.ja) : s;
}

/// ライバルのせりふ。女子の世界では、自分と相手の呼び方も替わる。
String rivalVoice(String s) => herTour ? s.replaceAll('おれ', 'わたし').replaceAll('おまえ', 'あんた') : s;

/// `const` の表に置く文。画面に出すときに言語を選ぶ。
class Say {
  const Say(this.ja, this.en);
  final String ja, en;

  /// 名前を置き換えずに出す。
  String get plain => english ? en : ja;

  @override
  String toString() => tr(ja, en);
}
