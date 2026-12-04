import '../l10n/lang.dart';

/// **構想外から、どう戻るか**（2026-12-04、1.3.0 の B）。
///
/// 構想外（`CareerState.frozenOut`）は、出られないので評価点で戻す道が
/// 閉じている。以前は監督交代か移籍を待つだけで、選ぶものが無かった。
/// 3つの道を置き、**どれにも代償を付ける**（ユーザーの決定）。
///
/// 冬の移籍はまだ無いので、格下へ・期限付きの話がまとまるのはシーズン終わり。
/// それまでの過ごし方と、まとまる話が選んだ道で変わる。
enum Comeback {
  /// 残って課題をこなす。毎節、監督の信頼が少しずつ戻るが、気持ちが削れる。
  /// 戻り切れば、この季は悪い季として市場に残らない。
  stay(
    Say('残って課題をこなす', 'Stay and do the work'),
    Say(
      '毎節、監督の信頼が少しずつ戻る。ただ出られない日々は気持ちを削る。'
          '季のうちに戻り切れば、市場はこの季を忘れる。',
      'The manager trust comes back a little every week, but sitting out wears '
          'you down. Win your place back before the season ends and the market '
          'forgets it.',
    ),
  ),

  /// 格下へ移る。季末に、身の丈より下のクラブから必ず話が来る。
  /// 新しい監督は最初から信頼してくれるが、年俸は下がる。
  drop(
    Say('格下へ移る', 'Drop down a level'),
    Say(
      '季末に、自分より下のクラブから必ず話が来る。向こうの監督は最初から'
          '使ってくれるが、年俸は下がり、舞台も小さくなる。',
      'At the end of the season a smaller club will definitely come in. Their '
          'manager wants you from day one, but the pay drops and so does the stage.',
    ),
  ),

  /// 期限付きで出る。季末に、出場が約束された貸し出し先が必ず見つかる。
  /// 契約はそのまま凍るので、戻ればまた今のクラブの序列からやり直し。
  loan(
    Say('期限付きで出る', 'Go out on loan'),
    Say(
      '季末に、出場が約束された貸し出し先が必ず見つかる。契約はそのまま残るので、'
          '1年後には今のクラブに戻り、序列はそこからやり直しになる。',
      'At the end of the season a loan with guaranteed minutes is found. Your '
          'contract stays as it is, so in a year you come back and start again '
          'at the bottom of the pecking order.',
    ),
  );

  const Comeback(this._label, this._detail);
  final Say _label;
  final Say _detail;

  String get label => _label.t;
  String get detail => _detail.t;
}
