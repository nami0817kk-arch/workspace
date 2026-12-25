import 'dart:math';

import 'career.dart';
import 'game.dart';
import 'life.dart';
import 'life_log.dart';
import 'path.dart';
import 'player.dart';
import 'school.dart';

/// 「高校1年の春から」の質問1: 小さいころ、夢中だったのは。
enum KidPlay {
  wall('壁あて', '壁あて', Ability.catching, Ability.control, 0),
  run('かけっこ', 'かけっこ', Ability.speed, Ability.stamina, 1),
  swing('バットの素振り', '素振り', Ability.contact, Ability.stuff, 2);

  const KidPlay(this.label, this.noun, this.bat, this.pit, this.firstPlay);
  final String label;
  final String noun;

  /// 得意になる能力(打者・投手)。
  final Ability bat;
  final Ability pit;

  /// 6歳の分かれ道(`kid-first-play`)の選択肢。
  final int firstPlay;
}

/// 質問2: 中学では。
enum JuniorYears {
  bench('強豪の控え', '強豪チームの控えとして、技をみがいた', Ability.fielding, Ability.breaking,
      School.powerhouse, 0),
  star('弱いチームの中心', '弱いチームの中心として、引っ張った', Ability.power, Ability.stuff,
      School.academic, 1),
  track('陸上と両立', '陸上部と両立して、体を鍛えた', Ability.speed, Ability.stamina, School.local,
      1);

  const JuniorYears(
      this.label, this.note, this.bat, this.pit, this.school, this.club);
  final String label;
  final String note;
  final Ability bat;
  final Ability pit;

  /// 中学の3年間のチームの強さ。
  final School school;

  /// 13歳の分かれ道(`turn-jh-club`)の選択肢。
  final int club;
}

/// 3つの質問への答え。
class HighStart {
  const HighStart(
      {this.kid = KidPlay.wall,
      this.junior = JuniorYears.bench,
      this.school = School.powerhouse});
  final KidPlay kid;
  final JuniorYears junior;

  /// 質問3: 高校はどこへ。
  final School school;
}

/// 質問3で選べる高校と、その呼び名。
const highStartSchools = {
  School.powerhouse: '強豪の名門校',
  School.local: '地元の公立',
  School.newClub: '新しい野球部',
};

/// 答え1つで、得意な能力が上がる量。そのぶん、ほかの能力が下がる(総合評価は変わらない)。
const _leanStep = 6;

/// 生まれたばかりの `g` を、高校1年の春まで進める。
///
/// 6歳から実際に自動で育てるので、強さも成績もライバルとの勝敗も、6歳から遊んだ選手と同じ作りになる。
/// 強さは、ふつうに育てた選手の平均に合わせてある(`dart run tool/high_start.dart` で確かめる)。
void raiseToHighSchool(Game g, HighStart h) {
  while (g.stage != Stage.highSchool) {
    g.autoSpend();
    if (g.phase == Phase.term) {
      if (g.canChooseSchool) g.chooseSchool(h.junior.school);
      _act(g);
    } else if (g.pendingClutch != null) {
      g.autoClutch();
    } else {
      final e = g.pendingEvent!;
      g.resolveEvent(switch (e.id) {
        'kid-first-play' => h.kid.firstPlay,
        'turn-jh-club' => h.junior.club,
        _ => g.rng.nextInt(e.choices.length),
      });
    }
  }
  g.autoSpend();
  final pitcher = g.player.role == Role.pitcher;
  for (final a in [
    pitcher ? h.kid.pit : h.kid.bat,
    pitcher ? h.junior.pit : h.junior.bat,
  ]) {
    g.player = _lean(g.player, a);
  }
  g.condition = const Condition(); // 入学までに休んで、元気に始める
  g.summerCard = null;
  g.yearStart = Map.of(g.player.abilities);
  g.overallHistory.last = overall(g.player).round();

  // 自動で進めた9年ぶんの細かい記録は見せず、歩みだけを残す
  g.lifeLog
    ..add(LifeEvent(6, 'childhood', '小さいころは、${h.kid.noun}に夢中だった'))
    ..add(LifeEvent(13, 'childhood', '中学では、${h.junior.note}'));
  final last = g.records.last;
  g.log
    ..clear()
    ..addAll([
      '── 中学まで ──',
      '小さいころは、${h.kid.noun}に夢中だった。',
      '中学では、${h.junior.note}。',
      '中学最後の夏は、${last.resultText}。',
      if (g.cast.rival != null)
        'ライバルの${g.cast.rival!.name}とは、通算${g.cast.rivalWins}勝${g.cast.rivalLosses}敗。',
      '── ${g.player.age}歳 ──',
    ]);
  g.chooseSchool(h.school);
  g.fromHigh = true;
}

/// 自動で育てるときの1手。ふつうに遊ぶ人の、練習と休養が中心の遊び方。
void _act(Game g) {
  final low = mainAbilitiesOf(g.player.role)
      .reduce((a, b) => g.player.of(b) < g.player.of(a) ? b : a);
  g.choose(
      g.condition.fatigue >= 60 || g.slot == 3 && g.player.age.isOdd
          ? Plan.rest
          : (g.slot == 3 ? Plan.lesson : Plan.train),
      low);
}

/// 能力 `a` を伸ばし、ほかの能力から同じだけ引く。
Player _lean(Player p, Ability a) {
  final others = [
    for (final o in mainAbilitiesOf(p.role))
      if (o != a) o
  ];
  final v = {...p.abilities};
  final up = min(_leanStep, 99 - p.of(a));
  v[a] = p.of(a) + up;
  // 高いほうから1ずつ引く(低い能力をさらに削らない)
  for (var i = 0; i < up; i++) {
    final top = others.reduce((x, y) => v[y]! > v[x]! ? y : x);
    v[top] = v[top]! - 1;
  }
  return p.copyWith(abilities: v);
}
