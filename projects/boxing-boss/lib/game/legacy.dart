import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'fairmatch.dart';
import 'fighter.dart';
import 'game.dart';
import 'gym.dart';
import 'lang.dart';
import 'names.dart';
import 'rivalgyms.dart';
import 'persona.dart';
import 'world.dart';

/// 年表の1行（大きな出来事だけ）
class Era {
  Era(this.week, this.gen, this.ja, this.en);
  final int week, gen;
  final String ja, en;
  String get text => tr(ja, en);
  Map<String, dynamic> toJson() => {'w': week, 'g': gen, 'ja': ja, 'en': en};
  factory Era.fromJson(Map<String, dynamic> j) => Era(j['w'] ?? 0, j['g'] ?? 1, j['ja'] ?? '', j['en'] ?? '');
}

/// 因縁（宿敵のジムの選手に負けた）
class Feud {
  Feud(this.npc, this.fighterId, this.rival, this.week);
  final Npc npc;
  final int fighterId, rival, week;
  Map<String, dynamic> toJson() => {'n': npc.toJson(), 'f': fighterId, 'r': rival, 'w': week};
  factory Feud.fromJson(Map<String, dynamic> j) => Feud(Npc.fromJson((j['n'] as Map).cast<String, dynamic>()), j['f'] ?? 0, j['r'] ?? 0, j['w'] ?? 0);
}

/// 一代記・宿敵・最初の導きの状態（保存は Game の 'lg'）
class LegacyState {
  LegacyState({this.bossAge = 45, this.gen = 1, this.exp = 0, this.guide = 0, List<Era>? timeline, List<Feud>? feuds, Set<String>? hints, List<String>? pastBosses})
      : timeline = timeline ?? [],
        feuds = feuds ?? [],
        hints = hints ?? {},
        pastBosses = pastBosses ?? [];
  int bossAge; // 会長の年齢
  int gen; // 何代目
  double exp; // 会長の経験（腕）
  int guide; // 最初の導きの段（-1 で終わり）
  final List<Era> timeline;
  final List<Feud> feuds;
  final Set<String> hints; // 一言を見た画面
  final List<String> pastBosses; // 歴代の会長（日本語・英語を | で）

  int get level => (exp / 10).floor().clamp(0, 10); // 会長の腕（0〜10）

  Map<String, dynamic> toJson() => {
        'ba': bossAge, 'g': gen, 'x': exp, 'gd': guide,
        't': timeline.map((e) => e.toJson()).toList(),
        'f': feuds.map((e) => e.toJson()).toList(),
        'h': hints.toList(), 'pb': pastBosses,
      };
  factory LegacyState.fromJson(Map<String, dynamic>? j) {
    if (j == null) return LegacyState(guide: -1);
    return LegacyState(
      bossAge: j['ba'] ?? 45,
      gen: j['g'] ?? 1,
      exp: ((j['x'] as num?) ?? 0).toDouble(),
      guide: j['gd'] ?? -1,
      timeline: ((j['t'] as List?) ?? []).map((e) => Era.fromJson((e as Map).cast<String, dynamic>())).toList(),
      feuds: ((j['f'] as List?) ?? []).map((e) => Feud.fromJson((e as Map).cast<String, dynamic>())).toList(),
      hints: ((j['h'] as List?) ?? []).cast<String>().toSet(),
      pastBosses: ((j['pb'] as List?) ?? []).cast<String>(),
    );
  }
}

/// 会長の始まりの年齢（経歴で違う）
int startAge(Background b) => switch (b) { Background.exChallenger => 38, Background.exTrainer => 52, Background.salesman => 44, Background.family => 30 };

/// 最初の導きの段
const guideSteps = [
  ['選手の画面を開いて「練習」のタブを見てみよう。週の献立で伸びる能力が変わる', 'Open a fighter and look at the Training tab. The weekly plan decides what grows'],
  ['入門希望の子が来ている。スカウトのタブで入門させるか決めよう（スカウトにもそこから行ける）', 'A kid wants to join. Decide on the Scouting tab (you can go scouting from there too)'],
  ['「次の週へ」で1週間進めよう。練習の結果と出来事が届く', 'Press "Next week" to move on. You will see how training went'],
  ['試合の話が来たら、予定のタブで受けよう。最初の相手は勝てる相手を選んである', 'When an offer comes in, take it on the Schedule tab. The first opponent is one you can beat'],
  ['試合の日はセコンドにつこう。合間に作戦・手当て・かける言葉を選ぶ', 'On fight night, work the corner: tactics, cut work and what to tell him'],
];

extension Legacy on Game {
  LegacyState get lg => legacy;

  /// 会長の名前
  String get bossName => boss.isEmpty ? tr('会長', 'the boss') : boss;

  /// 導き役（担当トレーナーか、いなければ古株の練習生）
  String get guideName => gym.trainers.isNotEmpty ? gym.trainers.first.fullName : tr('古株の練習生', 'An old-timer at the gym');

  String? get guideText => lg.guide < 0 || lg.guide >= guideSteps.length ? null : tr(guideSteps[lg.guide][0], guideSteps[lg.guide][1]);

  /// 導きを進める（その段の条件を満たしたら次へ）
  void guideCheck({String? opened}) {
    if (lg.guide < 0) return;
    final done = switch (lg.guide) {
      0 => opened == 'fighter' || fighters.isEmpty,
      1 => prospects.isEmpty || fighters.length > (mode == StartMode.inherit ? 3 : 0),
      2 => week >= 1,
      3 => fixtures.isNotEmpty || history.isNotEmpty,
      4 => history.isNotEmpty,
      _ => true,
    };
    if (done) {
      lg.guide++;
      if (lg.guide >= guideSteps.length) {
        lg.guide = -1;
        note('$guideName「あとは会長の思うようにやってくれ」', '$guideName: "The rest is up to you, boss"');
      }
      guideCheck(opened: opened);
    }
  }

  void skipGuide() => lg.guide = -1;

  /// 初めて開いた画面の一言を見たか
  bool hintSeen(String key) => lg.hints.contains(key);
  void seeHint(String key) => lg.hints.add(key);

  /// 年表に書く
  void era(String ja, String en) {
    lg.timeline.add(Era(week, lg.gen, ja, en));
    if (lg.timeline.length > 300) lg.timeline.removeAt(0);
  }

  /// 毎週：会長の年齢・因縁の再戦の話・宿敵の動き
  void legacyWeek(void Function(String, String, {bool good, bool bad}) add) {
    if (week > 0 && week % 52 == 0) {
      lg.bossAge++;
      if (lg.bossAge == 65) add('$bossNameも65歳になった。そろそろ後継ぎを考える頃だ', '$bossName turns 65. Time to think about a successor');
      if (lg.bossAge >= 75) {
        add('$bossNameは75歳。体が言うことをきかなくなり、会長を退くことになった', 'At 75, $bossName can no longer go on and steps down', bad: true);
        if (heir != null) {
          handOver(0);
        } else {
          retireBoss();
        }
        return;
      }
    }
    // 因縁の再戦の話
    for (final fd in [...lg.feuds]) {
      final f = fighter(fd.fighterId);
      if (f == null) {
        lg.feuds.remove(fd);
        continue;
      }
      if (week - fd.week < 12 || booked(f) || f.sidelined || !canFight(f) || offers.any((o) => o.opp.id == fd.npc.id) || !rng.chance(0.06)) continue;
      // 相手が王者なら挑戦、自分が王者なら防衛戦。どちらもできなければ、時期が来るまで待つ
      // 相手は今の世界の選手を使う（写しの止まった強さは使わない）。階級が違えば因縁は保留（同じ階級に戻れば再開）
      // （ランキングにいない相手は、同じ階級なら写しのまま）
      final npc = npcById(f.cls, fd.npc.id) ?? (fd.npc.cls == f.cls && !world.keys.any((c) => npcById(c, fd.npc.id) != null) ? fd.npc : null);
      if (npc == null) continue;
      final (ok, gt, gd) = grudgeTerms(f, npc);
      if (!ok || oppTaken(f, npc)) continue;
      offers.removeWhere((o) => o.fighterId == f.id); // 因縁の再戦を先にする
      final rv = rivals[fd.rival];
      offers.add(Offer(fighterId: f.id, opp: npc, rounds: gt?.titleRounds ?? licenseRounds(f), purse: gt != null ? pay(f, 0, title: gt) : (pay(f, licenseRounds(f), ranked: true) * 1.5).round(), week: week + 10, expires: week + 2, title: gt, defense: gd,
          fromJa: '因縁の再戦（${rv.nameJa}）', fromEn: 'Grudge rematch (${rv.name})', weak: Weak.values[rng.range(0, Weak.values.length - 1)]));
      add('会見で${npc.fullName}が「${f.shortName}なんか、また倒してやる」と言い放った', 'At the presser, ${fd.npc.fullName} says he will beat ${f.shortName} again', bad: true);
    }
  }

  /// 試合の後：会長の経験・年表・因縁
  void legacyAfterFight(Fighter f, Offer o, int res, bool wonTitle, bool unified) {
    lg.exp += res == 1 ? (o.title != null ? 3 : 0.6) : 0.2;
    if (wonTitle) {
      era(unified ? '${f.fullName}が世界王座を統一した' : '${f.fullName}が${o.title!.ja}王座を獲った', unified ? '${f.fullName} unified world titles' : '${f.fullName} won the ${o.title!.en} title');
    }
    final rv = o.opp.rival;
    if (rv < 0) return;
    final feud = lg.feuds.where((x) => x.fighterId == f.id && x.npc.id == o.opp.id).toList();
    if (res == -1 && feud.isEmpty) {
      lg.feuds.add(Feud(o.opp, f.id, rv, week));
      note('${rivals[rv].bossJa}会長が笑っていた。${f.shortName}と${o.opp.fullName}の因縁が生まれた', '${rivals[rv].boss} was laughing. ${f.shortName} has a score to settle with ${o.opp.fullName}', bad: true);
    } else if (res == 1 && feud.isNotEmpty) {
      lg.feuds.removeWhere((x) => feud.contains(x));
      note('${f.shortName}が${o.opp.fullName}に雪辱を果たした！${rivals[rv].bossJa}会長はリングを降りずに帰っていった', '${f.shortName} got his revenge on ${o.opp.fullName}! ${rivals[rv].boss} left without a word', good: true);
      era('${f.fullName}が${rivals[rv].nameJa}の${o.opp.fullName}に雪辱した', '${f.fullName} avenged his loss to ${o.opp.fullName} of ${rivals[rv].name}');
    } else if (res == 1 && rng.chance(0.4)) {
      note('${rivals[rv].bossJa}会長「次はこうはいかんぞ」', '${rivals[rv].boss}: "It won\'t go like that next time"');
    }
  }

  /// 後継ぎの候補（自分のジムの選手だったトレーナーが先、いなければトレーナー、いなければ身内）
  List<String> successorNames() => [for (final t in gym.trainers) t.fullName];

  /// 会長を退き、後継ぎが次の代の会長になる
  void retireBoss() {
    final old = bossName;
    lg.pastBosses.add('$old|${lg.bossAge}');
    era('$oldが会長を退いた（${lg.gen}代目・${lg.bossAge}歳）', '$old stepped down as boss (generation ${lg.gen}, age ${lg.bossAge})');
    Trainer? heir;
    for (final t in gym.trainers) {
      if (heir == null || t.skill > heir.skill) heir = t;
    }
    lg.gen++;
    if (heir != null) {
      boss = heir.fullName;
      lg.bossAge = math.max(35, heir.age);
      gym.trainers.remove(heir);
      // 担当していた選手は他のトレーナーへ
      if (gym.trainers.isNotEmpty) gym.trainers.first.fighters.addAll(heir.fighters);
    } else {
      // 後継ぎもトレーナーもいない：ジムを手放す（ゲームの終わり。歴代の記録を見る）
      x['ended'] = 1;
      era('後を継ぐ人がおらず、ジムを手放した', 'With no one to take over, the gym was handed back');
      final n = PersonName.random(rng);
      boss = Lang.ja ? '${n.familyJa} ${n.givenJa}' : '${n.givenEn} ${n.familyEn}';
      lg.bossAge = 32;
    }
    lg.exp = lg.exp * 0.4; // 先代の教えは少しだけ残る
    note('$bossNameが${lg.gen}代目の会長になった', '$bossName became the boss — generation ${lg.gen}', good: true);
    era('$bossNameが${lg.gen}代目の会長になった', '$bossName became boss, generation ${lg.gen}');
  }
}

/// 会長の腕が口説き・信頼に効く分
double bossPersuade(Game g) => g.legacy.level * 1.5;
double bossTrust(Game g) => 1 + g.legacy.level * 0.03;
