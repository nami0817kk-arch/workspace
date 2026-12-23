import 'package:tennis_life/game/data.dart';
import 'package:tennis_life/l10n.dart';

const opponents = [
  Opponent(
    Player(Say('ディエゴ・サルモラ', 'Diego Salmora'), Style.grinder, [52, 60, 58, 60, 44, 68, 70, 60]),
    Surface.clay,
    Say('下部大会 準決勝', 'Challenger semifinal'),
    Say('どこまでも拾う。前に出るのは苦手で、短い球を嫌がる。', 'Chases everything. Hates coming forward for short balls.'),
  ),
  Opponent(
    Player(Say('エリオット・ウェイン', 'Elliot Wayne'), Style.net, [66, 56, 60, 52, 72, 64, 56, 60]),
    Surface.grass,
    Say('ツアー大会 準々決勝', 'Tour quarterfinal'),
    Say('すぐ前に出てくる。バックハンドは細い。', 'Rushes the net. The backhand is shaky.'),
  ),
  Opponent(
    Player(Say('ヴィクトル・ハルデン', 'Viktor Halden'), Style.power, [76, 60, 76, 66, 58, 56, 58, 66]),
    Surface.hard,
    Say('ツアー大会 決勝', 'Tour final'),
    Say('格上。サーブとフォアは速いが、走らされると乱れる。', 'Ranked above you. Huge serve and forehand, but poor on the run.'),
  ),
];
