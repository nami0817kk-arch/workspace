import 'package:flutter/material.dart';
import '../l10n/lang.dart';
import 'layout.dart';

/// 遊び方。はじめて始めるときに1度見せ、はじめの画面と設定からいつでも開ける。
class HowToScreen extends StatelessWidget {
  const HowToScreen({super.key, this.onStart});

  /// はじめて始めるときだけ渡す(「はじめる」ボタンが出る)。
  final VoidCallback? onStart;

  static List<(String, String)> get items => <(String, String)>[
        (
          tr('GMとして長く', 'A long career as GM'),
          tr('30チームから1つを選び、そのGM(チームの編成を任される人)になる。任期に年数の上限は無く、オーナーに解任されるか、自分で終えるまで続く。試合は自動で進み、GMの仕事はシーズンの外にある。勝つほど「GMの格」(10段階)が上がる。',
              'Pick one of 30 teams and become its GM, the person in charge of building the roster. There is no limit on tenure: it lasts until the owner fires you or you step down. Games play out automatically; your job is everything off the court. The more you win, the higher your GM Level (10 levels) climbs.')
        ),
        (
          tr('シーズンの流れ', 'How a season works'),
          tr('30チームが東西の地区に分かれて82試合。地区の1〜6位はプレーオフへ、7〜10位はプレーインで残り2枠を争う。どの回戦も4勝で勝ち抜け、ファイナルで勝てば優勝。',
              '30 teams split into East and West, 82 games each. The top 6 in each conference make the playoffs; seeds 7 to 10 fight for the last 2 spots in the Play-In. Every round is first to 4 wins, and winning the Finals earns the title.')
        ),
        (
          tr('選手の力と伸びしろ', 'Ratings and potential'),
          tr('OVRは選手の総合の力(控えは70前後、主力は80台、スターは90台)。POTは伸びきったときの見込み。若手はオフごとに伸び、30歳を過ぎると落ちていき、やがて引退する。',
              'OVR is a player\'s overall rating (bench players are around 70, core players in the 80s, stars in the 90s). POT is how good he can become. Young players grow each offseason, decline after 30, and eventually retire.')
        ),
        (
          tr('年俸の上限', 'Salary cap'),
          tr('上限・税の線・第1の壁・第2の壁がある。固い上限は無く、再契約と最低年俸の契約はいつでもできる。税の線を超えると信頼が下がり、壁を超えるとトレードで受け取る年俸が制限される。',
              'There is a cap, a tax line, a first apron and a second apron. The cap is soft: you can always re-sign players or sign minimum contracts. Going over the tax line costs you Trust, and going over an apron limits the salary you can take back in trades.')
        ),
        (
          tr('トレード', 'Trades'),
          tr('相手のチームを選び、出す選手と受け取る選手(ドラフトの指名権も)を選ぶ。相手の考え(優勝を狙う・立て直し中など)で欲しいものが違う。反応は申し込む前に見える。トレードブロックに載せた選手には申し込みが届きやすい。締め切りはシーズンの半分(41試合)まで。',
              'Pick a team, then choose the players (and draft picks) you give and get. What they want depends on their situation (win-now, rebuilding, and so on), and you can see their reaction before you offer. Players on the trade block attract more offers. The deadline is the season midpoint (game 41).')
        ),
        (
          tr('ドラフト', 'The draft'),
          tr('オフに新人を指名する。候補の力は幅でしか分からず、スカウトで狭まる。上位の順番はくじで決まる。指名権は3年先まで持て、トレードでは上位の保護を付けて出せる。候補を押すと経歴と身体測定、☆でボードに残せる。',
              'Draft rookies in the offseason. A prospect\'s ratings only show as a range, and scouting narrows it. The top of the order is set by the lottery. You can hold picks up to 3 years ahead, and trade them with a top-pick protection. Tap a prospect for his background and measurements, and tap the star to save him to your board.')
        ),
        (
          tr('契約', 'Contracts'),
          tr('契約が切れた選手は、再契約するか放すかを決める。残り1年の選手とは、シーズン前とシーズン中に延長の交渉もできる。自由契約の選手は補強のタブで取れる。オフの大物はほかのチームと競り合いで、申し込むと10日のうちに行き先を決める(高く出すほど選ばれやすい)。',
              'When a contract expires, decide whether to re-sign or release the player. With one year left, you can negotiate an extension before or during the season. Sign free agents in the Free Agents tab. Top free agents are contested by other teams: after you offer, they choose a destination within 10 days (the higher your offer, the better your odds).')
        ),
        (
          tr('オーナーの信頼', 'Owner trust'),
          tr('シーズンの初めに勝ち数の目標が決まる。目標との差・プレーオフの結果・ぜいたく税で信頼が動き、0になると解任。',
              'A win target is set at the start of each season. Trust moves with how you compare to the target, your playoff results and luxury tax. At 0, you are fired.')
        ),
        (
          tr('ローテーションと気持ち', 'Rotation and morale'),
          tr('チームの画面で先発と控えの順を決められる。力の低い選手を先発にすると弱くなる。出番が減った選手は気持ちが下がり、20を切ると再契約に応じない。',
              'Set your starters and bench order on the Team screen. Starting weaker players makes the team worse. Players who lose playing time lose morale, and below 20 they refuse to re-sign.')
        ),
        (
          tr('経営とオーナーの目標', 'Business and owner goals'),
          tr('入場料を選ぶ。人気が高く値段が安いほど客が入る。毎シーズン目標が3つ(勝ち数・黒字・もう1つ)。果たすと信頼が上がる。',
              'Set ticket prices. The higher the hype and the lower the price, the bigger the crowd. Each season has 3 goals (wins, profit and one more). Meeting them raises Trust.')
        ),
        (
          tr('練習', 'Practice'),
          tr('チームの画面の「練習」で強さ(軽め・ふつう・きつい)と、選手ごとの重点を決める。きついと若手が伸びやすいが、けがが増える。重点の能力はオフに伸びる。オフの初めに成長の報告が出る。',
              'On the Team screen, choose the practice intensity (Light, Normal, Hard) and a focus for each player. Hard practice helps young players grow but causes more injuries. Focus ratings improve in the offseason, and a growth report appears when it begins.')
        ),
        (
          tr('出場時間とコーチ陣', 'Minutes and coaching staff'),
          tr('出場時間は選手ごとに決められる(合計240分)。36分を超えると疲れ、期待より少ない選手は気持ちが下がる。コーチ陣はヘッドコーチ・トレーナー・スカウト・育成の4人。力が高いほど効くが給料も高い。入れ替えはシーズン前とオフだけ。',
              'Set minutes for each player (240 in total). Past 36 minutes players tire, and players getting fewer minutes than expected lose morale. The coaching staff has 4 roles: head coach, trainer, scout and development coach. Better coaches help more but cost more, and you can only change them before the season and in the offseason.')
        ),
        (
          tr('表彰と殿堂', 'Awards and Hall of Fame'),
          tr('シーズンの終わりにMVP・ファイナルMVP・最優秀守備・新人王・シックスマン賞・躍進賞と、オールリーグの3チームが決まる。表彰を重ねた選手は、引退すると殿堂に入る。リーグのタブの「リーグの歴史」で見られる。',
              'At season\'s end, MVP, Finals MVP, Defensive Player, Rookie of the Year, Sixth Man, Most Improved and the three All-League teams are decided. Players with many honors enter the Hall of Fame when they retire. See it under League history in the League tab.')
        ),
        (
          tr('チーム選びと実績', 'Picking a team and achievements'),
          tr('強いチームはオーナーの期待が高く、弱いチームは若手と指名権で先を見る。難しさ(やさしい・ふつう・きびしい)は始めるときに選び、途中では変えられない。実績は23個(「3年で頂点」のような縛りもある)。記録と実績は任期をまたいで残る。',
              'Strong teams face high owner expectations; weak teams look ahead with young players and picks. Choose a difficulty (Easy, Normal, Hard) at the start; it cannot be changed later. There are 23 achievements, including challenge runs like a title within 3 years. Records and achievements carry over between tenures.')
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('遊び方', 'How to play'))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: contentMaxWidth(context)),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (var i = 0; i < items.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: cs.primary,
                              child: Text('${i + 1}',
                                  style: TextStyle(
                                      color: cs.onPrimary,
                                      fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(items[i].$1,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16)),
                                  const SizedBox(height: 4),
                                  Text(items[i].$2),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (onStart != null)
                  FilledButton(onPressed: onStart, child: Text(tr('はじめる', 'Start'))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
