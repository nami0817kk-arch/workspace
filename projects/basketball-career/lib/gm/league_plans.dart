import '../l10n/lang.dart';

/// AI の GM の数年の計画(2026-11-21 の作り込み C-1)。計画からチームの考え方(＝T-2 の事情)が決まり、成り行きで前倒し・切り替えが起きる。
/// 計画そのものは隠れていて、うわさと実際の動き(主力を売った・指名権を集めた)から読む。
enum TeamPlan {
  rebuild3(Say('3年で立て直す', '3-year rebuild'), Say('主力を売って指名権と若手を集め、3年目に勝負に出る', 'Sells key players for picks and youngsters, then makes a push in year 3')),
  allIn(Say('今年に全部を賭ける', 'All in this year'), Say('指名権を出して大物を取る。外れると数年は低迷する', 'Trades picks for a star. If it fails, a few down years follow')),
  core(Say('主役を中心に組む', 'Build around a star'), Say('若いエースの周りに、合う選手を毎年足していく', 'Adds fitting players every year around a young ace')),
  slim(Say('年俸を減らして身軽にする', 'Slim down payroll'), Say('高い契約を出して、FA の大物を狙う年に備える', 'Sheds big contracts to prepare for a star free agent year'));

  const TeamPlan(this._label, this._text);
  final Say _label, _text;
  String get label => _label.t;
  String get text => _text.t;
}
