import 'dart:math' as math;

import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'lang.dart';
import 'life.dart';
import 'bonds.dart';
import 'rookie.dart';
import 'scout.dart';
import 'spirit.dart';
import 'world.dart';

/// 暮らし：仕事や学校の後に夜ジムへ来るので、専念している子より伸びが遅い
enum Living {
  student('学生', 'Student', 0.85, 0, '学校の後、夜に練習（試験の時期はもっと少ない）', 'Trains in the evenings after school (less during exams)'),
  partTime('アルバイト', 'Part-time job', 0.85, 3, 'アルバイトの後、夜に練習', 'Trains in the evenings after his shifts'),
  office('会社員', 'Office job', 0.75, 5, '会社の後、夜に練習', 'Trains in the evenings after work'),
  shop('後援者の店で働く', 'Works for a backer', 0.92, 2, '時間の融通がきき、昼の練習にも来られる', 'Flexible hours; makes daytime sessions too'),
  full('専念', 'Full-time', 1.0, 0, 'ボクシングだけに打ち込める', 'Boxing is all he does');

  const Living(this.ja, this.en, this.growth, this.tire, this.descJa, this.descEn);
  final String ja, en, descJa, descEn;
  final double growth; // 伸びの倍率
  final int tire; // 週に足される疲れ（働いた分）
  String get label => tr(ja, en);
  String get desc => tr(descJa, descEn);
}

/// 会長が出す生活費（週あたり。月8万円ほど）
const supportPerWeek = 18500;

extension FighterLiving on Fighter {
  Living get living => Living.values[((x['lv'] ?? Living.partTime.index) as num).toInt().clamp(0, Living.values.length - 1)];
  set living(Living l) => x['lv'] = l.index;
  bool get hasLiving => x['lv'] != null;
  bool get supported => x['sp'] == 1; // 会長が生活費を出している
  bool get highSchool => x['hs'] == 1; // 学生なら高校生（でなければ大学生）
}

extension LivingWork on Game {
  /// 試験の時期（7月の半ばと1月の終わり）
  bool get examSeason => const [14, 15, 42, 43].contains(yearWeek);

  /// 伸びの倍率（練習の伸びに掛ける）
  double livingGrowth(Fighter f) {
    final l = f.living;
    if (l == Living.student && examSeason) return 0.7;
    return l.growth;
  }

  /// 入門の時の暮らし：来た理由・年・行き先で決まる
  void giveLiving(Fighter f, {Place? place, String from = ''}) {
    if (f.hasLiving) return;
    if (place == Place.college && f.overall >= 10 || place == Place.abroad) {
      f.living = Living.full;
    } else if (from.contains('会社員')) {
      f.living = Living.office;
    } else if (f.age <= 18 || from.contains('高校') || place == Place.school) {
      f.living = Living.student;
      f.x['hs'] = f.age <= 18 ? 1 : 0;
    } else if (place == Place.college && f.age <= 22) {
      f.living = Living.student;
    } else {
      f.living = Living.partTime;
    }
  }

  /// 続きのセーブの選手：C級・B級はアルバイト、日本ランカー以上は専念、ライセンスの無い若い子は学生
  void _migrateLiving(Fighter f) {
    if (f.hasLiving) return;
    if (rankOf(f, Tier.japan) != null || f.belts.isNotEmpty) {
      f.living = Living.full;
    } else if (f.license == License.none && f.age <= 18) {
      f.living = Living.student;
      f.x['hs'] = 1;
    } else {
      f.living = Living.partTime;
    }
  }

  /// 生活費を出す・やめる
  void setSupport(Fighter f, bool on) {
    if (on == f.supported) return;
    if (on) {
      f.x['sp'] = 1;
      favoritism(f);
      if (f.living != Living.student) f.living = Living.full;
      f.trust = (f.trust + (f.trueReason == Reason.home ? 10 : 5)).clamp(0, 100);
      note('${f.shortName}の生活費をジムが出すことにした（月8万円ほど）。練習に専念できる', 'The gym now covers ${f.shortName}\'s living costs (about ¥80k a month). He can train full-time', good: true);
    } else {
      f.x.remove('sp');
      if (f.living == Living.full && rankOf(f, Tier.japan) == null && f.belts.isEmpty) f.living = Living.partTime;
      f.trust = (f.trust - 5).clamp(0, 100);
      note('${f.shortName}の生活費を打ち切った。またアルバイトに戻る', 'You stopped covering ${f.shortName}\'s living costs. He is back on shifts', bad: true);
    }
  }

  /// 仕事を紹介する（後援者の店）
  void introduceJob(Fighter f) {
    if (f.living == Living.full || f.living == Living.student || f.living == Living.shop) return;
    f.living = Living.shop;
    f.trust = (f.trust + 3).clamp(0, 100);
    note('${f.shortName}に後援者の店の仕事を紹介した。昼の練習にも来られる', 'You found ${f.shortName} a job with one of your backers. He can make daytime sessions now', good: true);
  }

  /// 学校を辞める（やる気は上がるが、親が反対しやすい）
  void quitSchool(Fighter f) {
    if (f.living != Living.student) return;
    final hs = f.highSchool;
    f.living = f.supported ? Living.full : Living.partTime;
    f.x.remove('hs');
    f.motivation = (f.motivation + 8).clamp(0, 100);
    f.x['po'] = hs ? 2 : 1; // 親の反対（出来事で出す。高校は強い）
    lifeLog(f, hs ? '高校を辞め、ボクシングに懸けた' : '大学を辞め、ボクシングに懸けた', hs ? 'Quit high school to go all-in on boxing' : 'Quit university to go all-in on boxing');
    note('${f.shortName}は${hs ? '高校' : '大学'}を辞めた。ボクシング一本でいく', '${f.shortName} left ${hs ? 'high school' : 'university'}. Boxing is everything now', good: true);
  }

  /// 毎週：働いた分の疲れ・生活費・稼げるようになったら仕事を辞める・卒業
  void livingWeek(Fighter f, void Function(String, String, {bool good, bool bad}) add) {
    _migrateLiving(f);
    if (f.supported) gym.money -= supportPerWeek;
    f.fatigue = math.min(100, f.fatigue + f.living.tire);
    // 稼げるようになった：日本ランキングに入るか王者になると、本人が辞めると言う
    if ((f.living == Living.partTime || f.living == Living.office || f.living == Living.shop) && (rankOf(f, Tier.japan) != null || f.belts.isNotEmpty)) {
      f.living = Living.full;
      if (f.supported) f.x.remove('sp');
      lifeLog(f, '仕事を辞め、ボクシングに専念した', 'Quit his job to box full-time');
      add('${f.shortName}「もうボクシングで食っていけます。仕事、辞めます」', '${f.shortName}: "I can live off boxing now. I\'m quitting my job"', good: true);
    }
    // 卒業：4月に高校生は18歳、大学生は22歳で卒業（その後どうするかは出来事で聞く）
    if (f.living == Living.student && yearWeek == 0 && f.age >= (f.highSchool ? 18 : 22)) {
      f.living = f.supported ? Living.full : Living.partTime;
      f.x['gr'] = 1; // 卒業の出来事
      lifeLog(f, f.highSchool ? '高校を卒業した' : '大学を卒業した', f.highSchool ? 'Graduated from high school' : 'Graduated from university');
      f.x.remove('hs');
    }
  }
}
