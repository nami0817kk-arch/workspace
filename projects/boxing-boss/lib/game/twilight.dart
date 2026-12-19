import 'dart:math' as math;

import 'bout.dart';
import 'career.dart';
import 'events.dart';
import 'fighter.dart';
import 'game.dart';
import 'goals.dart';
import 'gymplus.dart';
import 'persona.dart';
import 'coaching.dart';
import 'happen.dart';
import 'lang.dart';
import 'life.dart';
import 'spirit.dart';
import 'world.dart';

/// 引退した後の道
enum Path {
  coach('トレーナーとして残る', 'Stay on as a coach', '覚えた技を若手に教える', 'Teaches his moves to the youngsters'),
  scout('スカウト係として残る', 'Stay on as a scout', 'スカウトで1週に動ける回数が1回増える', 'One extra scouting move each week'),
  pundit('解説者になる', 'Become a TV analyst', 'ジムの評判が上がり、試合の解説に出てくる', 'Lifts the gym\'s name; you\'ll hear him on fight nights'),
  gym('自分のジムを開く', 'Open his own gym', '系列のジムになり、時々入門希望を紹介してくれる', 'A sister gym that sends you prospects now and then'),
  home('地元に帰る・別の仕事に就く', 'Go home / start a new life', '時々、便りが届く', 'He writes now and then'),
  // 1.1.0：スタッフとして残る（保存は番号なので後ろに足した）。腕と得意は選手時代の歩みで決まる。今の人とは入れ替わる
  mgr('マネージャーとして残る', 'Stay on as manager', '交渉と付き合いを任せる。腕と得意は歩んできた道しだい', 'Handles deals and promoters. His skill and knack come from his career'),
  cutman('カットマンとして残る', 'Stay on as cutman', '試合の傷の手当てを任せる。腕と得意は歩んできた道しだい', 'Works the corner on fight night. His skill and knack come from his career');

  const Path(this.ja, this.en, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

extension TwilightWork on Game {
  /// 引退した元選手（道・名前・引退した週・復帰の話をしたか・選手の中身）
  List<Map> get alumni => [for (final m in ((x['ob'] as List?) ?? [])) m as Map];

  int get scoutStaff => ((x['ss'] ?? 0) as num).toInt();
  List<String> get sisterGyms => [for (final s in ((x['aff'] as List?) ?? [])) '$s'];
  String? get punditName => x['pd'] as String?;

  /// その道を選べるか
  bool pathOk(Fighter f, Path p) => switch (p) {
        Path.coach => canHireCoach,
        Path.scout => week - ((f.x['jw'] ?? 0) as num).toInt() >= 156 || f.trust >= 70,
        Path.pundit => (f.belts.isNotEmpty || f.fans >= 50) && f.wear < 60,
        Path.gym => f.belts.isNotEmpty && f.trust >= 70,
        Path.home => true,
        // マネージャー：信頼が厚く、長くいたか、落ち着いた・研究熱心・ムードメーカーの性格
        Path.mgr => f.trust >= 60 && (tenureYears(f) >= 3 || f.traits.any((t) => t == Trait.calm || t == Trait.studious || t == Trait.moodMaker)),
        // カットマン：駅前のビルから。試合を重ねたか長くいて、信頼がある
        Path.cutman => Staff.cut.allowed(gym.premises) && f.trust >= 40 && (f.wins + f.losses + f.draws >= 15 || tenureYears(f) >= 4),
      };

  int tenureYears(Fighter f) => (week - ((f.x['jw'] ?? 0) as num).toInt()) ~/ 52;

  /// 元選手のスタッフ：腕の始まりと得意（'tg'）は選手時代の歩みから
  Map<String, dynamic> exFighterStaff(Fighter f, Staff s) {
    final yrs = math.min(10, tenureYears(f));
    final bouts = f.wins + f.losses + f.draws;
    final double sk;
    final String tg;
    if (s == Staff.mgr) {
      sk = 20 + f.trust * 0.25 + yrs * 3 + f.fans * 0.15 + (f.traits.any((t) => t == Trait.calm || t == Trait.studious) ? 8 : 0);
      tg = f.belts.isNotEmpty ? 'title' : 'young'; // 王座戦を知る人は大舞台の交渉、そうでなければ若手の気持ちが分かる
    } else {
      sk = 20 + math.min(40, bouts) * 1.0 + yrs * 2 + (f.parts[Part.brow] ?? 0) * 0.2;
      tg = (f.parts[Part.brow] ?? 0) >= 25 ? 'cut' : 'wt'; // 自分がよく切れた人は止血、そうでなければ計量後の戻し
    }
    final k = sk.round().clamp(15, 85);
    return {'k': s.name, 'n': '${f.name.familyJa} ${f.name.givenJa}', 'ne': '${f.name.givenEn} ${f.name.familyEn}', 's': k, 'w': ((s.payMin + (s.payMax - s.payMin) * k / 100) / 1000).round() * 1000, 'a': f.age, 'ob': 1, 'tg': tg};
  }

  /// 引退して、その道へ進む
  void retireTo(Fighter f, Path p) {
    final path = pathOk(f, p) ? p : Path.home;
    final nameJa = '${f.name.familyJa} ${f.name.givenJa}', nameEn = '${f.name.givenEn} ${f.name.familyEn}';
    lifeLog(f, '引退した。${path.ja}', 'Retired. ${path.en}', big: true);
    final json = f.toJson();
    switch (path) {
      case Path.coach:
        retire(f, asTrainer: true);
        return;
      case Path.scout:
        x['ss'] = scoutStaff + 1;
      case Path.pundit:
        x['pd'] = '$nameJa|$nameEn';
        gym.reputation = math.min(100, gym.reputation + 3);
      case Path.gym:
        x['aff'] = [...sisterGyms, '$nameJa|$nameEn'];
      case Path.home:
        break;
      case Path.mgr:
      case Path.cutman:
        final s = path == Path.mgr ? Staff.mgr : Staff.cut;
        final old = staffOf(s);
        if (old != null) {
          fireStaff(s);
          note('${s.ja}の${old['n']}は辞め、${f.shortName}が後を継いだ', '${old['ne']} stepped down as ${s.en.toLowerCase()}; ${f.shortName} takes over');
        }
        x['stf'] = staff..[s.name] = exFighterStaff(f, s);
    }
    x['ob'] = [
      ...alumni,
      {'nj': nameJa, 'ne': nameEn, 'p': path.index, 'w': week, 'j': json},
    ];
    retire(f);
  }

  /// 会長から引退を勧める：戦う理由・年・衰え・信頼で受け止め方が変わる（揺れあり）
  String adviseRetire(Fighter f) {
    var p = 0.25 + (f.age - 30) * 0.05 + (f.x['dc'] != null ? 0.2 : 0) + f.trust / 400 + f.wear / 300;
    if (f.trueReason == Reason.father) p *= 0.3;
    if (f.trueReason == Reason.family && f.belts.isNotEmpty) p *= 0.6;
    if (rng.chance(p.clamp(0.05, 0.9))) {
      pending = [...pending, Pending('retirePath', f.id, week)];
      return tr('${f.shortName}はしばらく黙っていた。「……分かりました。会長がそう言うなら」', '${f.shortName} is quiet for a long time. "...All right. If you say so, boss"');
    }
    f.trust = (f.trust - 3).clamp(0, 100);
    f.motivation = (f.motivation - 3).clamp(0, 100);
    return f.trueReason == Reason.father
        ? tr('${f.shortName}「まだです。親父との約束が残ってるんです」', '${f.shortName}: "Not yet. I made a promise to my father"')
        : tr('${f.shortName}「まだやれます。やらせてください」', '${f.shortName}: "I\'ve still got it. Let me keep going"');
  }

  /// 毎週：衰えに気づく・引退を言い出す・元選手が顔を出す・便り・復帰の話・系列ジムの紹介
  void twilightWeek(void Function(String, String, {bool good, bool bad}) add) {
    for (final f in fighters) {
      // 衰えに気づく（伸びる時期を過ぎた最初の年）
      if (f.x['dc'] == null && f.age >= f.growth.declineAge) {
        f.x['dc'] = week;
        final t = trainerOf(f);
        add('${t != null ? 'トレーナーの${t.name.familyJa}' : '会長'}が気づいた。「${f.shortName}、最近、反応が半拍遅れてます」', '${t != null ? 'Coach ${t.name.familyEn}' : 'You'} noticed: "${f.shortName} is half a beat slower lately"', bad: true);
        lifeLog(f, '衰えが見え始めた', 'The first signs of decline');
        f.motivation = (f.motivation - 3).clamp(0, 100);
      }
      // 本人が引退を言い出す
      final asked = pending.any((p) => p.fighterId == f.id && (p.key == 'retireAsk' || p.key == 'retirePath'));
      if (!asked && week - ((f.x['ra'] ?? -999) as num).toInt() > 26) {
        final worn = f.wear >= 60;
        final old = f.x['dc'] != null && f.age >= 30;
        final done = f.goalsMet >= 3 && f.belts.any((k) => k.startsWith('w')) && f.age >= 32;
        if ((worn || old || done) && rng.chance(worn ? 0.03 : 0.015)) {
          f.x['ra'] = week;
          pending = [...pending, Pending('retireAsk', f.id, week)];
          add('${f.shortName}が話があると言ってきた', '${f.shortName} wants a word with you');
        }
      }
    }
    // 元選手が顔を出して、若手を励ます
    final ob = alumni;
    if (ob.isNotEmpty && fighters.isNotEmpty && rng.chance(0.01 * ob.length)) {
      final m = rng.pick(ob);
      for (final f in fighters) {
        f.motivation = (f.motivation + 2).clamp(0, 100);
      }
      add('元選手の${m['nj']}が顔を出し、若手にミットを持ってくれた', 'Former fighter ${m['ne']} dropped by and held pads for the youngsters', good: true);
    }
    // 便り（地元に帰った元選手から）
    final home = ob.where((m) => m['p'] == Path.home.index).toList();
    if (home.isNotEmpty && rng.chance(0.004 * home.length)) {
      final m = rng.pick(home);
      add('${m['nj']}から便りが届いた。元気にやっているらしい', 'A letter from ${m['ne']}. He\'s doing well', good: true);
    }
    // 復帰の話（引退して1〜2年）
    for (var i = 0; i < ob.length; i++) {
      final m = ob[i];
      final since = week - (m['w'] as num).toInt();
      if (m['cb'] == null && since >= 52 && since <= 104 && m['p'] != Path.coach.index && m['p'] != Path.mgr.index && m['p'] != Path.cutman.index && rng.chance(0.006)) {
        m['cb'] = 1;
        x['ob'] = ob;
        pending = [...pending, Pending('comeback', alumId(m), week)]; // 元選手の番号で持つ（並びがずれても別人を指さない）
        add('元選手の${m['nj']}から電話があった。「もう一度、リングに上がりたいんです」', '${m['ne']} called: "I want to get back in the ring"');
      }
    }
  }

  /// 系列ジムからの紹介で、入門希望が来やすくなる
  double get sisterBonus => sisterGyms.length * 0.03;

  /// 引退試合（花道）を組む：地元で、少し格下の相手と
  void farewell(Fighter f) {
    if (booked(f)) return;
    final opp = Npc.make(rng, nextId++, f.cls, 'jp', (f.overall - 0.8).clamp(3.0, 20.0), journeyman: true)..pts = null;
    final at = week + 8;
    fixtures.add(Offer(fighterId: f.id, opp: opp, rounds: licenseRounds(f), purse: purseFor(licenseRounds(f), ranked: true, reputation: gym.reputation), week: at, expires: at, fromJa: '引退試合（地元の花道）', fromEn: 'Farewell fight (hometown send-off)', weak: Weak.values[rng.range(0, Weak.values.length - 1)])
      ..event = Ev.farewell);
    note('${f.shortName}の引退試合が決まった（${fightDay(at)}・地元の会場）', '${f.shortName}\'s farewell fight is set (${fightDay(at)}, his hometown)', good: true);
  }

  /// 引退試合の後：年表に残し、引退後の道を話し合う
  void farewellAfter(Fighter f, Offer o, int res) {
    if (o.event != Ev.farewell) return;
    lifeLog(f, res == 1 ? '引退試合を勝って飾り、リングを降りた' : '引退試合を戦い抜き、リングを降りた', res == 1 ? 'Won his farewell fight and walked away' : 'Fought his farewell fight and walked away', big: true);
    pending = [...pending, Pending('retirePath', f.id, week)];
  }

  /// 復帰の話の元選手（新しい話は元選手の番号、前の版で保存した話は並びの番号で引く）
  int comebackIndex(Pending p) {
    final ob = alumni;
    if (p.fighterId >= 0) return ob.indexWhere((m) => alumId(m) == p.fighterId);
    return p.other >= 0 && p.other < ob.length ? p.other : -1;
  }

  /// 復帰の話の元選手（いなければ null）
  Map? comebackOf(Pending p) {
    final i = comebackIndex(p);
    return i < 0 ? null : alumni[i];
  }

  /// 復帰を受け入れる：元の選手を、年と衰えを足して戻す
  String comebackAnswer(Pending p, bool yes) {
    final ob = alumni;
    final at = comebackIndex(p);
    if (at < 0) return '';
    final m = ob[at];
    if (!yes) return tr('${m['nj']}「……そうですよね。分かりました」', '${m['ne']}: "...Yeah. I understand"');
    if (slotsFull) return tr('選手の枠がいっぱいで、受け入れられなかった', 'No room on the roster');
    final f = Fighter.fromJson((m['j'] as Map).cast<String, dynamic>());
    final years = ((week - (m['w'] as num).toInt()) / 52).floor();
    f.age += years;
    for (final s in f.stats.keys.toList()) {
      f.stats[s] = math.max(1.0, f.stats[s]! - 0.6 * years);
    }
    f.pts = math.max(0, f.pts - 1.5);
    f.motivation = 75;
    f.lastFight = week;
    fighters.add(f);
    x['ob'] = [for (var i = 0; i < ob.length; i++) if (i != at) ob[i]];
    lifeLog(f, 'リングに戻ってきた', 'Came out of retirement', big: true);
    return tr('${f.shortName}「ありがとうございます。もう一花、咲かせます」', '${f.shortName}: "Thank you. I\'ve got one more run in me"');
  }

  /// 解説者の名前（試合の実況で使う）
  String punditLabel() {
    final n = punditName;
    if (n == null) return '';
    final p = n.split('|');
    return tr(p[0], p.length > 1 ? p[1] : p[0]);
  }

  /// 引退した選手の歩みを残す（殿堂から開ける）
  List<LifeLine> alumniLife(int i) {
    final ob = alumni;
    if (i < 0 || i >= ob.length) return const [];
    return Fighter.fromJson((ob[i]['j'] as Map).cast<String, dynamic>()).life;
  }
}

/// 元選手の番号（選手だったときの番号）
int alumId(Map m) => (((m['j'] as Map?)?['id'] ?? -1) as num).toInt();

/// 名前（殿堂などで使う）
String alumName(Map m) => tr('${m['nj']}', '${m['ne']}');

