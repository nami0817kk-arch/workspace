/// アマの大会の「結果の1枚」(2.0)。自分の活躍を主役に見せる(`lib/ui/summer_screen.dart`)。
class SummerCard {
  const SummerCard({
    required this.title,
    required this.result,
    required this.champion,
    required this.line,
    required this.word,
    required this.games,
    this.highlight,
    this.goal,
    this.awards = const [],
    this.duel,
    this.next,
  });

  final String title; // 「夏の大会」
  final String result; // 「地方大会 決勝敗退」
  final bool champion;
  final String line; // 自分の成績
  final String? highlight; // この大会の一打
  final String word; // 監督の一言
  final String? goal; // 今年の目標と、もらった経験点
  final List<String> awards;
  final String? duel; // ライバルとの直接対決
  final String? next; // 次の直接対決の予告
  final List<String> games; // 全試合(1試合ずつ)
}

/// 監督の一言。どこまで勝ったかと、個人の出来(50 が平均)で変わる。
String summerWord(
    {required bool champion,
    required bool reachedFinal,
    required double rating,
    required int pick}) {
  final words = champion
      ? (rating >= 55
          ? ['おまえが引っぱってくれた優勝だ。胸を張れ', '最高の夏になったな。おまえの力だ']
          : ['全員でつかんだ優勝だ。次は、おまえが主役になれ', 'よく勝ちきった。来年は、もっと打って投げてくれ'])
      : reachedFinal
          ? ['あと1つだった。この悔しさは、必ず力になる', '決勝まで来たんだ。下を向くな']
          : rating >= 58
              ? ['負けはしたが、おまえの出来は一番だった', 'おまえのせいじゃない。来年は、みんなで勝とう']
              : rating >= 45
                  ? ['悪くなかった。あと一歩を、練習で埋めよう', 'いい経験をしたな。次は勝ちに行くぞ']
                  : ['苦しかったな。だが、ここからだ', '思うようにいかない日もある。明日からまた始めよう'];
  return words[pick % words.length];
}
