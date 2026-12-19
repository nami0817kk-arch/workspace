import '../l10n/lang.dart';
import 'rng.dart';

/// 架空の選手名。実在の選手と同じ組み合わせになりにくいよう、高名な選手を思わせる名(マイケル・コービーなど)は入れない。
/// NBA に寄せて、ほとんどを海外の選手にする(日本の選手は1割ほど)。
const _familyJa = [
  '佐伯', '高森', '橘', '真壁', '石動', '久我', '鳴海', '日向', '桐生', '早瀬',
  '三条', '如月', '黒川', '朝比奈', '藤代', '水城', '柏木', '葛西', '有馬', '篠宮',
];
const _givenJa = [
  '蓮', '颯', '湊', '陸', '悠真', '大翔', '航', '凌', '隼', '奏太',
  '晴', '迅', '岳', '慧', '樹', '駿', '瑛太', '拓真', '朔', '仁',
];
const _givenEn = [
  'ダリル', 'トレイ', 'マーカス', 'デショーン', 'ブロディ', 'カイル', 'ジャマール', 'テレンス',
  'オーウェン', 'ネイサン', 'イーライ', 'ローガン', 'アイザイア', 'クインシー', 'ドノバン', 'レジー',
  'ジャレット', 'マリク', 'テランス', 'デヴォン', 'キーナン', 'ショーン', 'コーディ', 'ランス',
  'ダミアン', 'エメット', 'ギデオン', 'ハドソン', 'イグナス', 'ヨナス', 'マテオ', 'ニコラス',
  'オマール', 'パトリック', 'ラシード', 'サイラス', 'タイリース', 'ウェスリー', 'ザビエル', 'ブレント',
];
const _familyEn = [
  'ハーグレイブ', 'ウィットモア', 'ペンバートン', 'オコンクォ', 'ラドクリフ', 'ブラックウッド', 'ケンドリック', 'ソーンダイク',
  'マクレイン', 'アシュフォード', 'フェアチャイルド', 'ベルモント', 'クロウリー', 'ドレイトン', 'ヘイスティングス', 'ロックウェル',
  'アデバヨミ', 'バルデス', 'カリンスキー', 'デュボワ', 'エスコバル', 'フォンテーン', 'ギャロウェイ', 'ホロウェル',
  'イバラ', 'ヤンコビッチ', 'キングスリー', 'ランカスター', 'メリウェザー', 'ノースカット', 'オルセン', 'プレスコット',
  'クエンティン', 'ラングフォード', 'サンタナ', 'ティベリウス', 'ウンベルト', 'ヴァンダーメア', 'ウィンスロー', 'ヨーク',
];

String randomName(Rng rng) {
  if (rng.chance(0.9)) return '${rng.pick(_givenEn)}・${rng.pick(_familyEn)}';
  return '${rng.pick(_familyJa)} ${rng.pick(_givenJa)}';
}

// 英語の画面での読み(2026-12-19、1.1.0)。**上の表と同じ順・同じ数**(names_test が確かめる)。
// 保存する名前は日本語のまま(乱数の引き方も、名前が重ならないかの判定も言語で変えない)。表示のときだけ [localName] で引き直す。
const _familyJaEn = [
  'Saeki', 'Takamori', 'Tachibana', 'Makabe', 'Isurugi', 'Kuga', 'Narumi', 'Hinata', 'Kiryu', 'Hayase',
  'Sanjo', 'Kisaragi', 'Kurokawa', 'Asahina', 'Fujishiro', 'Mizuki', 'Kashiwagi', 'Kasai', 'Arima', 'Shinomiya',
];
const _givenJaEn = [
  'Ren', 'Hayate', 'Minato', 'Riku', 'Yuma', 'Hiroto', 'Wataru', 'Ryo', 'Hayato', 'Sota',
  'Haru', 'Jin', 'Gaku', 'Kei', 'Itsuki', 'Shun', 'Eita', 'Takuma', 'Saku', 'Hitoshi',
];
const _givenEnEn = [
  'Darryl', 'Trey', 'Marcus', 'DeShawn', 'Brody', 'Kyle', 'Jamal', 'Terrence',
  'Owen', 'Nathan', 'Eli', 'Logan', 'Isaiah', 'Quincy', 'Donovan', 'Reggie',
  'Jarrett', 'Malik', 'Terrance', 'Devon', 'Keenan', 'Shawn', 'Cody', 'Lance',
  'Damian', 'Emmett', 'Gideon', 'Hudson', 'Ignas', 'Jonas', 'Mateo', 'Nicholas',
  'Omar', 'Patrick', 'Rasheed', 'Silas', 'Tyrese', 'Wesley', 'Xavier', 'Brent',
];
const _familyEnEn = [
  'Hargrave', 'Whitmore', 'Pemberton', 'Okonkwo', 'Radcliffe', 'Blackwood', 'Kendrick', 'Thorndike',
  'McLain', 'Ashford', 'Fairchild', 'Belmont', 'Crowley', 'Drayton', 'Hastings', 'Rockwell',
  'Adebayomi', 'Valdez', 'Kalinsky', 'Dubois', 'Escobar', 'Fontaine', 'Galloway', 'Holloway',
  'Ibarra', 'Jankovic', 'Kingsley', 'Lancaster', 'Merriweather', 'Northcutt', 'Olsen', 'Prescott',
  'Quentin', 'Langford', 'Santana', 'Tiberius', 'Humberto', 'Vandermeer', 'Winslow', 'York',
];

/// 表を突き合わせた辞書(日本語の語 → 英語の語)。
final Map<String, String> _nameWords = {
  for (final (ja, en) in [(_familyJa, _familyJaEn), (_givenJa, _givenJaEn), (_givenEn, _givenEnEn), (_familyEn, _familyEnEn)])
    for (var i = 0; i < ja.length; i++) ja[i]: en[i],
};

/// 英語の名前 → 保存している日本語の名前(英語の文から名前を読み戻すとき用)。
final Map<String, String> _nameWordsBack = {for (final e in _nameWords.entries) e.value: e.key};

/// 保存している名前(日本語)を、今の言語で見せる形にする。日本語ならそのまま。
/// 「ダリル・ハーグレイブ」→ Darryl Hargrave、「佐伯 蓮」→ Ren Saeki(英語は名→姓)、「…(元選手)」→ "… (ex-player)"。
/// 表に無い名前(古い版の保存など)はそのまま返す。
String localName(String ja) {
  if (!isEn) return ja;
  var s = ja;
  var suffix = '';
  if (s.endsWith('(元選手)')) {
    s = s.substring(0, s.length - 5);
    suffix = ' (ex-player)';
  }
  final western = s.split('・');
  if (western.length == 2 && _nameWords.containsKey(western[0]) && _nameWords.containsKey(western[1])) {
    return '${_nameWords[western[0]]} ${_nameWords[western[1]]}$suffix';
  }
  final jp = s.split(' ');
  if (jp.length == 2 && _nameWords.containsKey(jp[0]) && _nameWords.containsKey(jp[1])) {
    return '${_nameWords[jp[1]]} ${_nameWords[jp[0]]}$suffix';
  }
  return ja;
}

/// [localName] の逆(英語の名前 → 保存の形)。表に無ければそのまま。
String rawNameOf(String shown) {
  final w = shown.split(' ');
  if (w.length != 2) return shown;
  final a = _nameWordsBack[w[0]], b = _nameWordsBack[w[1]];
  if (a == null || b == null) return shown;
  return _familyJa.contains(b) ? '$b $a' : '$a・$b';
}

/// 名前の表の長さがそろっているか(テスト用)。
bool get nameTablesAligned =>
    _familyJa.length == _familyJaEn.length && _givenJa.length == _givenJaEn.length &&
    _givenEn.length == _givenEnEn.length && _familyEn.length == _familyEnEn.length && _nameWords.length == _nameWordsBack.length;
