import '../l10n/lang.dart';

/// 始まりの物語（2.0）。**違いは主に最初の1年だけ**で、強さは変えない。
///
/// 良い所とつらい所を必ず1つずつ持つ。どれかがただの得になると、
/// 選ぶことが正解探しになる。
enum Origin {
  townStar(
    Say('町クラブの星', 'Star of a small town'),
    Say('背番号10。出番をもらいやすい', 'You wear number 10 and get your minutes'),
    Say('注目されにくい', 'Hardly anyone is watching'),
    Say(
      '平均評価7.0以上・15試合以上でシーズンを終え、上のクラブの目に留まる',
      'Finish a season with 15+ games at a 7.0 average and get noticed by bigger clubs',
    ),
    Say('選抜の合宿で、同じ部屋になった', 'You shared a room at a regional camp'),
  ),
  powerhouse(
    Say('強豪ユースの控え', 'Reserve at a top academy'),
    Say('施設と仲間に恵まれる', 'Great facilities, strong teammates'),
    Say('最初は途中出場から。出番が少ない', 'You start off the bench and minutes are scarce'),
    Say('先発の座を勝ち取る', 'Win your first start'),
    Say('同じユースから、別のクラブへ進んだ', 'Came out of the same academy and signed elsewhere'),
  ),
  released(
    Say('ユースを落とされた', 'Released by an academy'),
    Say('見返す相手がいる', 'You have someone to prove wrong'),
    Say('監督の評価は低いところから', 'The manager needs convincing'),
    Say(
      '自分を落としたクラブとの試合で、得点に絡むか評価7.5以上',
      'Against the club that let you go, get a goal, an assist or a 7.5',
    ),
    Say('自分が落とされた日、残ったのが彼だった', 'The day you were let go, this was the one they kept'),
  ),
  abroad(
    Say('単身海外へ', 'Alone in a new country'),
    Say('名前が売れやすい', 'Your name travels faster'),
    Say('なじむまで、仲間との連携が悪い', 'It takes time to click with the team'),
    Say(
      '初めて得点に絡み（守る選手は無失点でも）、ロッカールームに居場所を作る',
      'Get a first goal, assist or clean sheet, and find your place in the dressing room',
    ),
    Say('同じ日に、同じ国から海を渡ってきた', 'Crossed the sea on the same day as you'),
  ),
  comeback(
    Say('大けがからの再出発', 'Back from a serious injury'),
    Say('支えてくれた人との縁が強い', 'Strong ties with those who stood by you'),
    Say('最初の12試合は、けがが再発しやすい', 'For 12 games the injury can flare up again'),
    Say('1シーズンに20試合以上出て、無事に戦い抜く', 'Get through a season with 20 or more games'),
    Say('リハビリ室の、隣のベッドにいた', 'The next bed over in the rehab ward'),
  ),
  starChild(
    Say('有名選手の子', 'Child of a famous player'),
    Say('最初から注目されている', 'All eyes on you from day one'),
    Say('最初の1年は、悪い試合がたたかれる', 'For a year, every bad game gets torn apart'),
    Say('愛称がつき、自分の名前で呼ばれる', 'Earn a nickname of your own'),
    Say('子どもの頃から、ずっと比べられてきた', 'You have been compared since childhood'),
  );

  const Origin(Say label, Say good, Say hard, Say goal, Say meeting)
    : _label = label,
      _good = good,
      _hard = hard,
      _goal = goal,
      _meeting = meeting;

  final Say _label;
  final Say _good;
  final Say _hard;
  final Say _goal;
  final Say _meeting;

  String get label => _label.t;
  String get good => _good.t;
  String get hard => _hard.t;

  /// 最初の目標。届くまで消えない。
  String get goal => _goal.t;

  /// 同期との出会い方。
  String get meeting => _meeting.t;

  static Origin? parse(Object? name) =>
      values.where((o) => o.name == name).firstOrNull;
}
