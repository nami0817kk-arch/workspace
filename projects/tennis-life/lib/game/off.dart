import '../l10n.dart';

/// オフの過ごし方。効き目は、翌年の始まり方が1つ変わるだけ。能力は上がらない。名前は保存と 3D に使うので変えない（足すのは後ろへ）。
enum Off {
  rest(Say('実家で休む', 'Rest at your mother\'s house')),
  trip(Say('南の海へ行く', 'Go to the southern sea')),
  back(Say('地元のコートに帰る', 'Go back to your home court')),
  town(Say('テニスの町へ行く', 'Stay in a tennis town')),
  camp(Say('冬の道を走る', 'Run the winter road')),
  hobby(Say('趣味に打ち込む', 'Lose yourself in a hobby'));

  const Off(this.label);
  final Say label;

  /// 体と気持ちをゆるめる3つ。毎年どれか1つは必ず出る。
  bool get gentle => index < 3;
}

/// 今年がどんな年だったか。似合う過ごし方ほど、札に出やすくなる。
enum YearShape {
  hurt(Say('けがで、休む日の多い年だった', 'A year with too many days lost to injury'), {Off.rest, Off.hobby}),
  title(Say('優勝の写真が、1枚ふえた年だった', 'A year with a title in the album'), {Off.trip, Off.back}),
  hard(Say('苦い負けが続いて、少し疲れた年だった', 'The losses wore you down this year'), {Off.hobby, Off.trip, Off.rest}),
  plain(Say('長い1年が、終わった', 'A long year has come to an end'), {Off.camp, Off.town});

  const YearShape(this.label, this.suits);
  final Say label;
  final Set<Off> suits;
}
