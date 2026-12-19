import 'dart:math' as math;

import 'career.dart';
import 'fighter.dart';
import 'game.dart';
import 'gym.dart';
import 'lang.dart';
import 'life.dart';
import 'living.dart';
import 'persona.dart';
import 'ringcraft.dart';
import 'rng.dart';
import 'scout.dart';
import 'spirit.dart';

/// ⑤イ 本人の周り（口説く相手）
enum Side {
  none('', ''),
  // 英語は文の中に「his ○○」「The ○○」の形で入れるので、小文字の名詞だけにする
  parents('親', 'parents'),
  coach('監督', 'coach'),
  gymBoss('今のジムの会長', 'gym boss'),
  boss('上司', 'boss');

  const Side(this.ja, this.en);
  final String ja, en;
  String get label => tr(ja, en);
}

/// 周りへの台詞（約束の種類・好み）
class SideLine {
  const SideLine(this.ja, this.en, this.promise, this.liked);
  final String ja, en;
  final String promise; // 約束の帳面に残す種類（空なら約束なし）
  final bool liked; // この相手に特に刺さる
  String get text => tr(ja, en);
}

List<SideLine> sideLines(Side s) => switch (s) {
      Side.parents => const [
          SideLine('学校は続けさせます。両立を約束します', 'He can stay in school. I promise', 'school', true),
          SideLine('うちのジムの実績を見てください', 'Look at what our gym has done', '', false),
          SideLine('寮と食事はこちらで用意します', 'We will house and feed him', 'dorm', false),
        ],
      Side.coach => const [
          SideLine('大会には出させます', 'He will still compete in tournaments', 'tourn', true),
          SideLine('将来のことまで責任を持ちます', 'I will take responsibility for his future', '', false),
          SideLine('うちのジムの実績を見てください', 'Look at what our gym has done', '', false),
        ],
      Side.gymBoss => const [
          SideLine('移籍金を20万円上乗せします', 'I will add 200,000 yen to the fee', 'fee', true),
          SideLine('育ててもらった恩は忘れさせません', 'He will never forget what you did for him', '', false),
          SideLine('うちのジムの実績を見てください', 'Look at what our gym has done', '', false),
        ],
      Side.boss => const [
          SideLine('仕事と両立させます', 'He can keep his job', 'job', true),
          SideLine('うちのジムの実績を見てください', 'Look at what our gym has done', '', false),
          SideLine('将来のことまで責任を持ちます', 'I will take responsibility for his future', '', false),
        ],
      Side.none => const [],
    };

/// 戦う理由に刺さる台詞（理由が分かると4つ目に出る）
const reasonLines = {
  Reason.family: Line('稼げるボクサーにしてやる。家族を楽にさせろ', 'I will make you a fighter who earns. Look after your family', null),
  Reason.prove: Line('バカにした奴らを、リングで黙らせよう', 'Let\'s shut them all up in the ring', null),
  Reason.father: Line('親父さんの夢、ここで一緒にかなえよう', 'Let\'s make your father\'s dream come true here', null),
  Reason.strength: Line('うちには強い奴が集まる。毎日強い相手とやれる', 'Strong fighters come here. You will spar the best every day', null),
  Reason.fame: Line('テレビに出られる試合を組む。名前を売ろう', 'I will get you on TV. Let\'s make your name', null),
  Reason.home: Line('ここを居場所にすればいい。いつでも来い', 'Make this place your home. Come any time', null),
  Reason.expect: Line('期待は俺が一緒に背負う', 'I will carry the expectations with you', null),
};

/// 見た目の印象（見る目で当たり外れ）
const impressionsJa = ['真面目そう', '生意気そう', 'おとなしそう', '明るい'], impressionsEn = ['Serious', 'Cocky', 'Quiet', 'Cheerful'];

/// 候補に見せる★（見立て。通うほど本当に近づく）。めくる演出・候補カード・図鑑はすべてこれで出す
int seenStarOf(Fighter f, {int watched = 0}) {
  final off = ((f.x['sst0'] as num?) ?? 0).toDouble() * math.max(0, 1 - watched * 0.3);
  return (f.stars + off.round()).clamp(1, 5);
}

extension ScoutPlus on Game {
  /// 一番腕のいいトレーナーの見る目（いなければ4）
  int get scoutEye => gym.trainers.isEmpty ? 4 : gym.trainers.map((t) => t.a('eye')).reduce(math.max).round();

  /// ⑤ア・イ・キ 見つけた子に、人となり・周り・見立ての外れを付ける
  void prepCandidate(Candidate c) {
    final f = c.f;
    giveReason(f, rng, place: c.place);
    giveLiving(f, place: c.place);
    final side = switch (c.place) {
      Place.school => Side.parents,
      Place.college => Side.coach,
      Place.crossover => Side.coach,
      Place.stalled => Side.gymBoss,
      Place.forces => Side.boss,
      _ => Side.none,
    };
    f.x['sd'] = side.index;
    if (side != Side.none) f.x['sup'] = rng.between(25, 60).round();
    // 印象：本当の性格から。見る目が低いと外れる
    final truth = f.has(Trait.cocky) || f.has(Trait.aggressive)
        ? 1
        : f.has(Trait.timid) || f.has(Trait.calm)
            ? 2
            : f.has(Trait.moodMaker) || f.has(Trait.showoff)
                ? 3
                : 0;
    f.x['imp'] = rng.chance(0.45 + scoutEye * 0.025) ? truth : rng.range(0, 3);
    // 化ける子（1割、★2〜3に見える）と、伸びない子（★4〜5の1割強）
    if (f.stars <= 3 && f.stars >= 2 && rng.chance(0.1)) f.x['blm'] = rng.between(1.8, 3.0);
    // 名伯楽の紹介（有料・必ず★5と約束）は、伸びない子にせず、見立ても外さない（カード・図鑑・演出すべて★5）
    final mentor = c.place == Place.mentor;
    if (!mentor && f.stars >= 4 && rng.chance(0.12)) f.x['bst'] = rng.between(1.5, 2.5);
    // 見立ての★：見る目が低いほど外れる（通うと縮む）
    f.x['sst0'] = mentor ? 0.0 : (rng.gauss() * (1.4 - scoutEye * 0.05)).clamp(-2.0, 2.0);
  }

  /// 候補に見せる★（見立て。通うほど本当に近づく）
  int seenStar(Fighter f, {int watched = 0}) => seenStarOf(f, watched: watched);

  Side sideOf(Candidate c) => Side.values[((c.f.x['sd'] as num?) ?? 0).toInt()];
  int supportOf(Candidate c) => ((c.f.x['sup'] as num?) ?? 100).toInt();

  /// 通った回数で見えるもの
  List<String> candidateReveals(Candidate c) {
    final f = c.f;
    final imp = ((f.x['imp'] as num?) ?? 0).toInt();
    final known = [for (final t in f.traits) if (f.traitsKnown.contains(t)) t];
    return [
      tr('暮らし：${f.living.ja}', 'Life: ${f.living.en}'),
      tr('印象：${impressionsJa[imp]}', 'First look: ${impressionsEn[imp]}'),
      if (c.watched >= 1) tr('戦う理由：${f.reason.ja}', 'Fights for: ${f.reason.en}'),
      if (c.watched >= 2 && known.isNotEmpty) tr('性格：${known.map((t) => t.ja).join('・')}', 'Character: ${known.map((t) => t.en).join(', ')}'),
      if (c.watched >= 3) tr('素行：${f.conductLabel}', 'Conduct: ${f.conductLabel}'),
    ];
  }

  /// 通うたびに性格が見える（2回目で1つ・3回目でもう1つ）
  void revealOnWatch(Candidate c) {
    if (c.watched == 2 || c.watched == 3) c.f.revealTrait(Rng(c.f.id * 31 + c.watched));
  }

  /// 周りを口説く（1週の1回を使う）
  bool talkSide(Candidate c, int i) {
    final s = sideOf(c);
    final lines = sideLines(s);
    if (s == Side.none || i >= lines.length || visitsLeft <= 0 || !scoutState.candidates.contains(c)) return false;
    final l = lines[i];
    if (l.promise == 'fee' && gym.money < 200000) return false;
    scoutState.visits--;
    if (l.promise == 'fee') gym.money -= 200000;
    var d = 12 + rng.gauss() * 6 + (l.liked ? 12 : 0);
    if (l.promise.isEmpty && l.ja.contains('実績')) d += gym.reputation / 5 - 4;
    c.f.x['sup'] = (supportOf(c) + d).round().clamp(0, 100);
    if (l.promise.isNotEmpty && l.promise != 'fee') c.f.x['pb0'] = {...(((c.f.x['pb0'] as List?) ?? []).cast<String>()), l.promise}.toList();
    note(d >= 15 ? '${s.ja}の表情がやわらいだ' : d >= 5 ? '${s.ja}は「考えておきます」と言った' : '${s.ja}は首を横に振った', d >= 15 ? 'His ${s.en} warmed to you' : d >= 5 ? 'His ${s.en} said they would think about it' : 'His ${s.en} shook their head',
        good: d >= 15, bad: d < 5);
    return true;
  }

  /// 周りの気持ちが口説きの点に効く（反対なら下がる）
  double sideScore(Candidate c) => sideOf(c) == Side.none ? 0 : (supportOf(c) - 50) * 0.2;

  /// 台詞の上乗せ（戦う理由に合う台詞）
  double reasonHit(Candidate c, Line line) => c.watched >= 1 && reasonLines[c.f.reason] == line ? 18 : 0;

  /// 断られた回数（入門したら信頼が高めに始まる）
  void persuadeFailed(Candidate c) => c.f.x['fails'] = ((c.f.x['fails'] as num?) ?? 0) + 1;

  /// ⑤カ 入門した：約束の帳面・出会いの年表・宿敵と競り合った・通い続けた
  void afterSign(Candidate c, Line line, Terms t) {
    final f = c.f;
    final pb = <Map<String, dynamic>>[
      if (t.debut) {'k': 'debut', 'due': week + 12, 's': 0},
      if (t.coach) {'k': 'coach', 'due': week + 12, 's': 0},
      if (t.dorm) {'k': 'dorm', 'due': week + 12, 's': 0},
      for (final p in ((f.x['pb0'] as List?) ?? []).cast<String>()) {'k': p, 'due': week + (p == 'dorm' ? 12 : p == 'job' ? 26 : 52), 's': 1},
    ];
    f.x.remove('pb0');
    if (pb.isNotEmpty) f.x['pb'] = pb;
    final s = sideOf(c);
    if (s != Side.none && supportOf(c) < 40) {
      f.x['opp'] = 1; // 周りが反対のまま
      x['evq'] = [...((x['evq'] as List?) ?? []), {'k': 'oppose', 'f': f.id, 'at': week + 6}];
    }
    if (c.rival >= 0) f.x['rvj'] = 1; // 宿敵と競り合って入った
    final fails = ((f.x['fails'] as num?) ?? 0).toInt();
    if (fails > 0) f.trust = math.min(100, f.trust + 8);
    f.x['st0'] = seenStar(f, watched: c.watched);
    lifeLog(f, '出会い：${c.place.ja}で見つけ、${c.watched}回通い、「${line.ja}」で入門${fails > 0 ? '（$fails回断られても通い続けた）' : ''}${t.bonus > 0 ? '。契約金${yen(t.bonus)}' : ''}',
        'How we met: found via ${c.place.en}, ${c.watched} visit${c.watched == 1 ? '' : 's'}, signed on "${line.en}"${fails > 0 ? ' (kept coming after $fails no\'s)' : ''}${t.bonus > 0 ? '. Bonus ${yen(t.bonus)}' : ''}',
        key: 'meet', atWeek: week - 1);
  }

  List<Map<String, dynamic>> promisesOf(Fighter f) => [for (final p in ((f.x['pb'] as List?) ?? [])) Map<String, dynamic>.from(p as Map)];

  static String promiseJa(String k) => const {'debut': 'デビューの時期', 'coach': '担当を付ける', 'dorm': '寮に入れる', 'school': '学校を続けさせる', 'tourn': '大会に出させる', 'job': '仕事と両立させる'}[k] ?? k;
  static String promiseEn(String k) => const {'debut': 'Debut on time', 'coach': 'Assign a coach', 'dorm': 'Put him in the dorm', 'school': 'Keep him in school', 'tourn': 'Let him compete', 'job': 'Let him keep his job'}[k] ?? k;

  bool _kept(Fighter f, String k) => switch (k) {
        'debut' => f.wins + f.losses + f.draws > 0,
        'coach' => trainerOf(f) != null,
        'dorm' => gym.dorm.contains(f.id),
        'school' => f.living == Living.student || f.age >= 19,
        'tourn' => f.wins + f.losses + f.draws >= 2,
        'job' => f.living != Living.full,
        _ => true,
      };

  /// 約束の期限を本人に話して延ばしてもらう（揺れ）
  bool extendPromise(Fighter f, int i) {
    final l = promisesOf(f);
    if (i >= l.length || l[i]['ext'] == 1) return false;
    l[i]['ext'] = 1;
    final ok = rng.chance(0.55 + f.trust / 300);
    if (ok) {
      l[i]['due'] = (l[i]['due'] as num).toInt() + 12;
      note('${f.shortName}は「分かりました」と待ってくれることになった', '${f.shortName} agreed to wait', good: true);
    } else {
      f.trust = (f.trust - 3).clamp(0, 100);
      note('${f.shortName}は不満そうだ', '${f.shortName} is not happy about it', bad: true);
    }
    f.x['pb'] = l;
    return ok;
  }

  /// 毎週：約束の帳面と、化ける子・伸びない子
  void scoutPlusWeek(void Function(String, String, {bool good, bool bad}) add) {
    for (final f in fighters) {
      final l = promisesOf(f);
      if (l.isNotEmpty) {
        final keep = <Map<String, dynamic>>[];
        for (final p in l) {
          final k = '${p['k']}';
          if (week < (p['due'] as num).toInt() && !(_kept(f, k) && k != 'school' && k != 'job')) {
            keep.add(p);
            continue;
          }
          if (_kept(f, k)) {
            f.trust = math.min(100, f.trust + 4);
            lifeLog(f, '約束を守った：${promiseJa(k)}', 'Kept a promise: ${promiseEn(k)}');
          } else {
            f.trust = (f.trust - 8).clamp(0, 100);
            f.motivation = (f.motivation - 6).clamp(0, 100);
            add('${f.shortName}との約束（${promiseJa(k)}）を守れなかった', 'You broke your promise to ${f.shortName} (${promiseEn(k)})', bad: true);
            if (p['s'] == 1) x['evq'] = [...((x['evq'] as List?) ?? []), {'k': 'promise', 'f': f.id, 'at': week + 1}];
          }
        }
        f.x['pb'] = keep;
      }
      // 化ける子：晩成の時期・良いトレーナー・大きな勝ち・戦う理由が見つかる
      final blm = (f.x['blm'] as num?)?.toDouble();
      if (blm != null) {
        final t = trainerOf(f);
        final cond = (f.growth == Growth.late && f.age >= 24) || (t != null && t.a('coach') >= 14) || beltsOf(f).isNotEmpty || (f.hasReason && f.reason != Reason.unknown && f.x['rh'] == null && f.age >= 20);
        if (cond && rng.chance(0.015)) {
          final before = f.stars;
          for (final s in f.ceil.keys.toList()) {
            f.ceil[s] = math.min(25, f.ceil[s]! + blm);
          }
          f.x.remove('blm');
          f.x['bloomed'] = 1;
          add('トレーナー「${f.shortName}、化けましたよ。本当は★${f.stars}の器だった」', 'Coach: "${f.shortName} has turned the corner. He was a ★${f.stars} all along"', good: true);
          lifeLog(f, '化けた（★$before→★${f.stars}）', 'Broke through (★$before → ★${f.stars})', big: true);
          if (f.stars - before >= 2) gym.reputation = math.min(100, gym.reputation + 1.5); // 見る目のあるジム
        }
      }
      final bst = (f.x['bst'] as num?)?.toDouble();
      if (bst != null && (f.age >= 23 || (f.growth == Growth.early && f.age >= 21)) && rng.chance(0.03)) {
        for (final s in f.ceil.keys.toList()) {
          f.ceil[s] = math.max(f.stats[s]! + 0.3, f.ceil[s]! - bst);
        }
        f.x.remove('bst');
        f.x['busted'] = 1;
        add('トレーナー「${f.shortName}の伸びが止まりました。見かけ倒しだったかもしれません」', 'Coach: "${f.shortName} has stalled. He may not be what we thought"', bad: true);
      }
    }
    // 図鑑：入門した子の今の★と、化けたか（引退・移籍した子は最後の★のまま）
    for (final m in sc.met.where((m) => m.fid != null)) {
      final f = fighter(m.fid!);
      if (f == null) continue;
      m.nowStar = f.stars;
      m.bloomed = f.x['bloomed'] == 1;
    }
  }
}
