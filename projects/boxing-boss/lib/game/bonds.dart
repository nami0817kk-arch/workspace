import 'dart:math' as math;

import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'living.dart';
import 'world.dart';

/// 選手どうしの関係（仲の良さと条件で決まる。先輩・後輩は assignMentors のまま）
enum Bond {
  friend('親友', 'Best friend', '試合の時に客席から声を出す。親友のKO負けで落ち込む', 'Cheers from the crowd at his fights; a KO loss hits him too'),
  rival('ライバル', 'Rival', '張り合って2人とも伸びる。同じ王座を争うことになる', 'They push each other to grow, and may end up chasing the same belt'),
  peer('同期', 'Same intake', '一緒に上がると励みになる。片方だけ先へ行くと焦る', 'Rising together lifts both; falling behind stings'),
  senior('先輩', 'Senior', '先輩が強いほど伸びる', 'A strong senior helps him grow'),
  junior('後輩', 'Junior', '面倒を見ると信頼が上がる', 'Looking after him builds trust'),
  bad('不仲', 'At odds', 'スパーで熱くなり、怪我をしやすい。ジムの空気が悪くなる', 'Sparring gets heated and injuries happen; the gym mood sours');

  const Bond(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

extension BondWork on Game {
  String _key(int a, int b) => a < b ? '$a-$b' : '$b-$a';
  Map<String, dynamic> get _rel => (x['rel'] as Map?)?.cast<String, dynamic>() ?? (x['rel'] = <String, dynamic>{});

  /// 仲の良さ（−100〜100）
  double rel(Fighter a, Fighter b) => ((_rel[_key(a.id, b.id)] ?? 0) as num).toDouble();
  void addRel(Fighter a, Fighter b, double v) {
    if (a.id == b.id) return;
    _rel[_key(a.id, b.id)] = (rel(a, b) + v).clamp(-100.0, 100.0);
  }

  int joinWeek(Fighter f) => ((f.x['jw'] ?? 0) as num).toInt();

  /// 2人の関係（いちばん強いもの1つ）
  Bond? bondOf(Fighter a, Fighter b) {
    final r = rel(a, b);
    if (r <= -40) return Bond.bad;
    if (r >= 60) return Bond.friend;
    if (a.cls == b.cls && (a.overall - b.overall).abs() <= 1.0 && a.licensed && b.licensed) return Bond.rival;
    if ((joinWeek(a) - joinWeek(b)).abs() <= 26 && (a.age - b.age).abs() <= 3) return Bond.peer;
    if (a.mentor == b.id) return Bond.senior;
    if (b.mentor == a.id) return Bond.junior;
    return null;
  }

  List<(Fighter, Bond?, double)> mates(Fighter f) => [
        for (final o in fighters)
          if (o.id != f.id) (o, bondOf(f, o), rel(f, o)),
      ]..sort((a, b) => b.$3.compareTo(a.$3));

  bool hasRival(Fighter f) => fighters.any((o) => o.id != f.id && bondOf(f, o) == Bond.rival);

  /// ジムの空気（仲の平均。−100〜100）
  double get gymMood {
    if (fighters.length < 2) return 0;
    var s = 0.0, n = 0;
    for (var i = 0; i < fighters.length; i++) {
      for (var j = i + 1; j < fighters.length; j++) {
        s += rel(fighters[i], fighters[j]);
        n++;
      }
    }
    return s / n;
  }

  String get gymMoodText {
    final m = gymMood;
    return m >= 30 ? tr('とても良い', 'Great') : m >= 10 ? tr('良い', 'Good') : m > -10 ? tr('ふつう', 'Okay') : m > -30 ? tr('ぎすぎすしている', 'Tense') : tr('悪い', 'Bad');
  }

  /// スパーの相手（会長が決めた相手。決めていなければトレーナーが選ぶ）
  Fighter? sparPartner(Fighter f) {
    final chosen = (f.x['spp'] as num?)?.toInt();
    final c = chosen == null ? null : fighter(chosen);
    if (c != null && !c.injured) return c;
    // トレーナーが選ぶ：次の相手と同じ型の選手か、同じくらいの強さの選手
    final next = nextFixture(f);
    final pool = [for (final o in fighters) if (o.id != f.id && !o.injured && o.licensed) o];
    if (pool.isEmpty) return null;
    if (next != null) {
      final same = pool.where((o) => o.style == next.opp.style).toList();
      if (same.isNotEmpty) return same.first;
    }
    pool.sort((a, b) => (a.overall - f.overall).abs().compareTo((b.overall - f.overall).abs()));
    return pool.first;
  }

  void setSparPartner(Fighter f, Fighter? p) => p == null ? f.x.remove('spp') : f.x['spp'] = p.id;

  /// スパーの1回：相手が強いほど伸びるが疲れる。仲が深まる。不仲だと熱くなって怪我をしやすい
  (double, double, double) sparDay(Fighter f) {
    final p = sparPartner(f);
    if (p == null) return (1.0, 0, 0);
    final gain = (1 + (p.overall - f.overall) * 0.04).clamp(0.85, 1.2);
    final tire = math.max(0.0, (p.overall - f.overall) * 1.5);
    addRel(f, p, 1.5 + rng.gauss());
    final next = nextFixture(f);
    if (next != null && p.style == next.opp.style) f.x['sps'] = p.style.index; // 次の相手と同じ型と組んだ
    final risk = bondOf(f, p) == Bond.bad ? 2.0 : 1.0;
    return (gain, tire, risk);
  }

  /// 毎週：仲は少しずつ揺れて0へ戻る。同じトレーナーだと深まる。ジムの空気がやる気に効く
  void bondWeek(void Function(String, String, {bool good, bool bad}) add) {
    for (final f in fighters) {
      if (f.x['jw'] == null) f.x['jw'] = week - (f.wins + f.losses + f.draws) * 12 - f.age * 3; // 続きのセーブ：戦績と年からおおよそ
    }
    for (var i = 0; i < fighters.length; i++) {
      for (var j = i + 1; j < fighters.length; j++) {
        final a = fighters[i], b = fighters[j];
        final before = bondOf(a, b);
        var d = -rel(a, b) * 0.01 + rng.gauss() * 1.2;
        if (trainerOf(a) != null && trainerOf(a) == trainerOf(b)) d += 0.3;
        if (a.mentor == b.id || b.mentor == a.id) d += 0.4;
        addRel(a, b, d);
        final after = bondOf(a, b);
        if (after != before && (after == Bond.friend || after == Bond.bad)) {
          add(after == Bond.friend ? '${a.shortName}と${b.shortName}は、すっかり仲良くなった' : '${a.shortName}と${b.shortName}の仲がこじれている',
              after == Bond.friend ? '${a.shortName} and ${b.shortName} have become close friends' : 'Things have soured between ${a.shortName} and ${b.shortName}',
              good: after == Bond.friend, bad: after == Bond.bad);
        }
      }
    }
    final mood = gymMood;
    for (final f in fighters) {
      f.motivation = (f.motivation + mood / 100 * 0.3 + (fighters.any((o) => o.id != f.id && o.has(Trait.moodMaker)) ? 0.15 : 0)).clamp(0, 100);
    }
  }

  /// ひいき：1人だけ特別扱いすると、ほかの選手との仲が下がることがある
  void favoritism(Fighter f) {
    for (final o in fighters) {
      if (o.id != f.id && !o.supported && rng.chance(0.5)) addRel(f, o, -10);
    }
  }

  /// 試合のあと：親友・同期・ライバルの気持ちが動く
  void bondAfterFight(Fighter f, Offer o, int res, bool stopped) {
    for (final m in fighters) {
      if (m.id == f.id) continue;
      final b = bondOf(f, m);
      if (res == 1) addRel(f, m, 0.8); // 仲間の勝ちを喜ぶ
      if (b == Bond.friend && res == -1 && stopped) m.moodWeeks = math.min(m.moodWeeks, 0) - 1;
      if (b == Bond.peer && res == 1 && o.title != null) {
        // 同期が先に行った：励みになるか、焦るか
        if (rng.chance(0.5)) {
          m.motivation = (m.motivation + 4).clamp(0, 100);
        } else {
          m.motivation = (m.motivation - 3).clamp(0, 100);
          note('同期の${f.shortName}が王座を取り、${m.shortName}は焦っている', '${m.shortName} feels left behind now that ${f.shortName} has a title', bad: true);
        }
      }
    }
  }

  /// 試合の日に親友が客席から声を出す（当たりの上乗せ）
  double friendCheer(Fighter f) => fighters.any((o) => o.id != f.id && bondOf(f, o) == Bond.friend && !o.injured) ? 0.01 : 0;

  /// 同門対決の種：同じ階級の2人が日本の上位（5位以内）にいる
  (Fighter, Fighter)? sameGymClash() {
    for (var i = 0; i < fighters.length; i++) {
      for (var j = i + 1; j < fighters.length; j++) {
        final a = fighters[i], b = fighters[j];
        if (a.cls != b.cls) continue;
        final ra = rankOf(a, Tier.japan), rb = rankOf(b, Tier.japan);
        if (ra != null && rb != null && ra <= 5 && rb <= 5) return (a, b);
      }
    }
    return null;
  }
}
