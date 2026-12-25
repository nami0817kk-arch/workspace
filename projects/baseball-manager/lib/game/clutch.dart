import 'dart:math';

import 'career.dart';
import 'life.dart';
import 'player.dart';
import 'season.dart';
import 'skills.dart';

/// 試合の山場。勝負を決める1打席(1人)を、最大2回の選択で決める(2.0。2026-12-25 にユーザーと決めた)。
///
/// - 相手の球(投手のときは、相手の待つ球)は決まっている。手がかりの文(`tell`)は4回に3回は本当。
/// - 1回目で読みが当たれば決着。外れたら追い込まれて(投手はピンチが広がって)2回目。
/// - 打率は出さない。自分の得意は ◎○△ と能力値で見せる。終わったら、読みどおりか裏をかかれたかを一言。
/// - 結果は個人成績(1打席ぶん)と、試合の勝ち負けになる(`ClutchScene` ごとに、かかっているものが違う)。
const clutchId = 'clutch';

/// 1.1.0 までの「決勝の見せ場」の id(古いセーブの読み込みだけに使う)。
const oldFinalMomentId = 'final-moment';

/// 山場のある試合の種類。
enum ClutchKind { tournament, rival, race, series }

/// かかっているもの。`tie` 以外は、打者と投手で点差の向きが違う。
enum ClutchScene {
  behind, // 打者だけ: 1点負け。打てなければ負け
  tie, // 同点。打者は打てばサヨナラ、投手は打たれたらサヨナラ負け
  lead, // 投手だけ: 1点リード。抑えれば勝ち
  ahead, // 3点リード。だめ押し・逃げきり
}

enum Pitch { fast, breaking }

enum _Read { right, neutral, wrong, sure }

/// 山場で選べる手。`read` は、打者なら待つ球、投手なら投げる球(null は、どちらにも張らない手)。
class ClutchMove {
  const ClutchMove(this.label, this.ability,
      {this.read, this.skill, this.step, this.scene, this.long = false});
  final String label;
  final Ability ability;
  final Pitch? read;

  /// この特殊能力を持っているときだけ出る「★の手」。
  final Skill? skill;

  /// 出る場面(null はいつでも)。
  final int? step;
  final ClutchScene? scene;

  /// 長打(投手は三振)になりやすい。
  final bool long;
}

/// ★の手。上にあるほど優先(一度に1つだけ出す)。
const _batterStars = [
  ClutchMove('大一番の一振りに懸ける', Ability.contact, skill: Skill.gambler),
  ClutchMove('スタンドまで運ぶ', Ability.power, skill: Skill.artist, long: true),
  ClutchMove('ここで決める。サヨナラの一打', Ability.contact,
      skill: Skill.walkOff, scene: ClutchScene.tie),
  ClutchMove('転がして、足で1点をもぎ取る', Ability.speed,
      skill: Skill.infieldHit, scene: ClutchScene.tie),
  ClutchMove('何球でもファウルにして、甘い球を待つ', Ability.contact,
      skill: Skill.tenacious, step: 1),
  ClutchMove('初球から迷わず振り抜く', Ability.contact, skill: Skill.firstPitch, step: 0),
  ClutchMove('思いきり引っ張って、長打をねらう', Ability.power,
      skill: Skill.pullHitter, step: 0, long: true),
  ClutchMove('くさい球は全部見送る', Ability.contact, skill: Skill.eyePlus, step: 0),
];
const _pitcherStars = [
  ClutchMove('何も考えず、腕を振る', Ability.control, skill: Skill.braveHeart),
  ClutchMove('三振だけをねらう', Ability.stuff, skill: Skill.doctorK, long: true),
  ClutchMove('決め球で三振をねらう', Ability.breaking,
      skill: Skill.strikeout, step: 1, long: true),
  ClutchMove('牽制で、走者を誘い出す', Ability.control, skill: Skill.pickoff, step: 0),
  ClutchMove('重い球で詰まらせる', Ability.stuff, skill: Skill.heavyBall, step: 0),
  ClutchMove('低めに沈めて、ゴロを打たせる', Ability.control, skill: Skill.lowBall),
];

/// ★の手がある特殊能力(図鑑や説明に使う)。
final Set<Skill> clutchSkills = {
  for (final m in [..._batterStars, ..._pitcherStars]) m.skill!
};

/// 1回の選択の結果。画面で大きく見せる(保存しない)。
/// 山場の絵に描かれている場面。少年・中高・大人の3つずつある(`story_image.dart`)。
enum ClutchShot { bat, hit, miss, mound, out, allow, win, lose }

class ClutchResult {
  const ClutchResult({
    required this.shot,
    required this.move,
    required this.headline,
    required this.detail,
    required this.note,
    required this.settled,
    required this.success,
    required this.asPitcher,
    this.win,
  });

  final ClutchShot shot;
  final String move;
  final String headline; // 「左中間、破った!」
  final String detail; // 試合の行方
  final String note; // 「読みどおり、真っすぐを待っていた。」
  final bool settled; // 決着したか(false なら2回目へ)
  final bool success;
  final bool asPitcher;

  /// 試合に勝ったか(決着したときだけ)。
  final bool? win;
}

/// ライバルとの前回の直接対決(`Cast.rivalLast` に残す)。負け方・勝ち方が、次の手がかりになる。
class RivalLast {
  const RivalLast(
      {required this.age,
      required this.won,
      required this.pitch,
      required this.asPitcher,
      required this.headline});
  final int age;
  final bool won;

  /// 決着したときの本当の球(投手のときは、相手の待っていた球)。
  final Pitch pitch;
  final bool asPitcher;
  final String headline;

  Map<String, dynamic> toJson() => {
        'age': age,
        'won': won,
        'pitch': pitch.name,
        'asPitcher': asPitcher,
        'headline': headline,
      };

  static RivalLast? fromJson(Object? v) => v is! Map
      ? null
      : RivalLast(
          age: (v['age'] as num?)?.toInt() ?? 0,
          won: v['won'] == true,
          pitch: Pitch.values.asNameMap()[v['pitch']] ?? Pitch.fast,
          asPitcher: v['asPitcher'] == true,
          headline: (v['headline'] as String?) ?? '',
        );
}

/// 山場の相手がライバルのときの、これまでの因縁。
class RivalTie {
  const RivalTie(
      {required this.name, this.wins = 0, this.losses = 0, this.last});
  final String name;
  final int wins;
  final int losses;
  final RivalLast? last;

  /// 「通算2勝3敗 ・ 前回は負け「空振り三振…」」。
  String get text => [
        wins + losses == 0 ? 'ライバルとの、はじめての対決' : 'ライバル対決 通算$wins勝$losses敗',
        if (last != null) '前回は${last!.won ? '勝ち' : '負け'}「${last!.headline}」',
      ].join(' ・ ');

  Map<String, dynamic> toJson() => {
        'name': name,
        'wins': wins,
        'losses': losses,
        'last': last?.toJson(),
      };

  static RivalTie? fromJson(Object? v) => v is! Map
      ? null
      : RivalTie(
          name: (v['name'] as String?) ?? 'ライバル',
          wins: (v['wins'] as num?)?.toInt() ?? 0,
          losses: (v['losses'] as num?)?.toInt() ?? 0,
          last: RivalLast.fromJson(v['last']));
}

class Clutch {
  const Clutch({
    required this.kind,
    required this.scene,
    required this.asPitcher,
    required this.foeName,
    required this.foeLevel,
    required this.heading,
    required this.lastInning,
    required this.teamChance,
    required this.actual,
    required this.hint,
    required this.flavor,
    this.kids = false,
    this.easy = false,
    this.rival,
    this.step = 0,
    this.line = const Line(),
  });

  final ClutchKind kind;
  final ClutchScene scene;
  final bool asPitcher;
  final String foeName;
  final int foeLevel;

  /// 「夏の大会 地方大会 決勝」。
  final String heading;
  final int lastInning;

  /// 自分の打席(投球)のあと、仲間しだいになったときに勝つ確率。
  final double teamChance;

  /// 本当の球(投手のときは、相手の待つ球)と、手がかりの指す球。回ごとに1つ。
  final List<Pitch> actual;
  final List<Pitch> hint;

  /// 文の言い回しと点数を選ぶ種。
  final int flavor;

  /// 少年(変化球ではなく「ゆるい球」と呼ぶ)。
  final bool kids;

  /// はじめての大会。監督が、答えに近い手がかりをくれる。
  final bool easy;

  /// 相手がライバルのとき。
  final RivalTie? rival;

  /// 前回の対決から読める手がかりがあるか(打者と投手で役目が替わっていたら使わない)。
  RivalLast? get _grudge =>
      !easy && rival?.last?.asPitcher == asPitcher ? rival!.last : null;

  /// 0=1回目、1=2回目。
  final int step;

  /// ここまでに付いた個人成績(投手が1回目で歩かせたぶん)。
  final Line line;

  /// 山場を作る。`autoMargin` は、自動で計算した試合の余裕(0以上なら勝ち)。余裕が小さいほど際どい場面になる。
  factory Clutch.create(
    Random rng, {
    required ClutchKind kind,
    required bool asPitcher,
    required double autoMargin,
    required String foeName,
    required int foeLevel,
    required int teamLevel,
    required String heading,
    required Stage stage,
    bool easy = false,
    RivalTie? rival,
  }) {
    // はじめての大会は、必ず接戦にする(最初の打席に、勝ち負けがかかるように)
    final close = easy || autoMargin < _closeMargin;
    final actual = [
      for (var i = 0; i < 2; i++) rng.nextBool() ? Pitch.fast : Pitch.breaking
    ];
    final hint = [
      for (final p in actual)
        easy || rng.nextDouble() < _tellTruth ? p : _other(p)
    ];
    final last = rival?.last;
    if (!easy && last != null && last.asPitcher == asPitcher) {
      // 負けた相手は同じ手で、勝った相手は手を替えてくる(4回に3回は本当。ふだんの手がかりと同じ)
      final truth = hint[0] == actual[0];
      hint[0] = last.won ? _other(last.pitch) : last.pitch;
      actual[0] = truth ? hint[0] : _other(hint[0]);
    }
    return Clutch(
      kind: kind,
      rival: rival,
      asPitcher: asPitcher,
      scene: autoMargin < 0
          ? (asPitcher ? ClutchScene.tie : ClutchScene.behind)
          : close
              ? (asPitcher ? ClutchScene.lead : ClutchScene.tie)
              : ClutchScene.ahead,
      foeName: foeName,
      foeLevel: foeLevel,
      heading: heading,
      lastInning: stage == Stage.youth || stage == Stage.juniorHigh ? 7 : 9,
      teamChance: (0.5 + (teamLevel - foeLevel) / 100).clamp(0.2, 0.8),
      actual: actual,
      hint: hint,
      flavor: rng.nextInt(1 << 20),
      kids: stage == Stage.youth,
      easy: easy,
    );
  }

  static const _closeMargin =
      int.fromEnvironment('BAL_CLOSE', defaultValue: 40) / 100;
  static const _tellTruth = 0.75;

  /// 打つ・抑える確率の土台のずらし(`tool/balance.dart` で、山場の前後の釣り合いを合わせる)。
  static const _batBase =
      int.fromEnvironment('BAL_CLBAT', defaultValue: 0) / 100;
  static const _pitBase =
      int.fromEnvironment('BAL_CLPIT', defaultValue: 0) / 100;

  static Pitch _other(Pitch p) => p == Pitch.fast ? Pitch.breaking : Pitch.fast;

  String _ball(Pitch p) => p == Pitch.fast ? '真っすぐ' : (kids ? 'ゆるい球' : '変化球');

  // ── 画面に出す文 ──

  /// 「9回裏 2アウト 一・二塁 ・ 2対3」。
  String get situation {
    final b = flavor % 4 + 1;
    final inning = scene == ClutchScene.ahead ? lastInning - 1 : lastInning;
    final widened = asPitcher && step == 1;
    final runners = switch (scene) {
      ClutchScene.behind => '一・二塁',
      ClutchScene.tie => widened ? '一・三塁' : '三塁',
      ClutchScene.lead => widened ? '満塁' : '一・二塁',
      ClutchScene.ahead => asPitcher && !widened ? '二・三塁' : '満塁',
    };
    final (mine, foe) = switch (scene) {
      ClutchScene.behind => (b, b + 1),
      ClutchScene.tie => (b, b),
      ClutchScene.lead => (b + 1, b),
      ClutchScene.ahead => (b + 3, b),
    };
    return '$inning回裏 2アウト $runners ・ $mine対$foe';
  }

  /// かかっているもの。
  String get stake => switch (scene) {
        ClutchScene.behind => '1点負け。打てなければ負け',
        ClutchScene.tie => asPitcher ? '同点。打たれたらサヨナラ負け' : '同点。打てばサヨナラ勝ち',
        ClutchScene.lead => '1点リード。抑えれば勝ち',
        ClutchScene.ahead => asPitcher ? '3点リード。抑えれば勝ちは目の前' : '3点リード。だめ押しの場面',
      };

  /// 相手の手がかり。
  String get tell {
    final p = hint[step];
    T pick<T>(List<T> xs) => xs[(flavor ~/ 7 + step) % xs.length];
    final g = step == 0 ? _grudge : null;
    if (g != null) {
      final n = rival!.name;
      final b = _ball(p);
      return asPitcher
          ? (g.won
              ? '前回おさえられた$nは、今度は$bにねらいをしぼっている'
              : '前回は$bをねらわれた。$nは、今度も$bを待っているようだ')
          : (g.won ? '前回やられた$nは、今度は$bで勝負してくる気だ' : '前回は$bにやられた。$nは、今度も$bで来る気だ');
    }
    if (asPitcher) {
      if (easy) {
        return p == Pitch.fast
            ? '監督「あの子は速い球が大好きだ。ゆるい球を投げてごらん」'
            : '監督「あの子、ゆるい球ばかり待っているぞ。真っすぐで勝負だ」';
      }
      final who = step == 0 ? '打席の選手' : '次の打者';
      return p == Pitch.fast
          ? pick([
              '$whoは真っすぐに強い。きょうも速い球を2本打っている',
              '$whoは、いつも速い球をねらって振ってくる',
              '$whoは構えを小さくした。速い球に合わせる気だ',
            ])
          : pick([
              '$whoは${_ball(p)}にタイミングが合っている',
              '$whoは速い球に振り遅れている。待っているのは${_ball(p)}のようだ',
              '$whoは、前の打席も${_ball(p)}を打った',
            ]);
    }
    if (easy) {
      return p == Pitch.fast
          ? '監督「あの子、さっきから真っすぐしか投げてないぞ」'
          : '監督「あの子、疲れてゆるい球ばかりになってきたぞ」';
    }
    if (step == 0) {
      return p == Pitch.fast
          ? pick([
              '相手の投手は、初球に真っすぐを投げることが多い',
              '相手の投手は、ピンチになると力で押してくる',
              '捕手がミットを高めに構えた。速い球のようだ',
            ])
          : pick([
              '相手の投手は、初球に${_ball(p)}でストライクを取りにくる',
              '相手の投手はきょう、真っすぐが走っていない',
              '捕手が低めに構えた。${_ball(p)}のようだ',
            ]);
    }
    return p == Pitch.fast
        ? pick([
            '相手の決め球は、高めの速い球',
            '相手の投手は、最後は真っすぐで決めたがる',
          ])
        : pick([
            '相手の投手は、追い込むと${_ball(p)}で空振りをねらう',
            '相手の決め球は、低めに落とす${_ball(p)}',
          ]);
  }

  /// いま選べる手(ふつうの3つと、あれば★の手)。
  List<ClutchMove> moves(Player p) {
    final slow = _ball(Pitch.breaking);
    final star = (asPitcher ? _pitcherStars : _batterStars)
        .where((m) =>
            p.skills.contains(m.skill) &&
            (m.step == null || m.step == step) &&
            (m.scene == null || m.scene == scene))
        .firstOrNull;
    return [
      if (asPitcher) ...[
        const ClutchMove('真っすぐで押す', Ability.stuff,
            read: Pitch.fast, long: true),
        ClutchMove('$slowでかわす', Ability.breaking,
            read: Pitch.breaking, long: true),
        const ClutchMove('きわどいコースを突く', Ability.control),
      ] else if (step == 0) ...[
        const ClutchMove('真っすぐを待って、思いきり振る', Ability.power,
            read: Pitch.fast, long: true),
        ClutchMove('$slowを待って、引きつけて打つ', Ability.contact, read: Pitch.breaking),
        const ClutchMove('手を出さず、よく見る', Ability.contact),
      ] else ...[
        const ClutchMove('真っすぐに合わせて、振り抜く', Ability.power,
            read: Pitch.fast, long: true),
        ClutchMove('$slowを、うまくすくい上げる', Ability.trajectory,
            read: Pitch.breaking),
        const ClutchMove('短く持って、当てにいく', Ability.contact),
      ],
      if (star != null) star,
    ];
  }

  /// 自分の得意(相手との力の差)。◎○△。
  String aptitude(Player p, ClutchMove m) {
    final d = p.of(m.ability) - foeLevel;
    return d >= 8 ? '◎' : (d >= -8 ? '○' : '△');
  }

  /// 出来事の形にする(選択肢の並びは `moves` と同じ)。`p` は試合の間の能力(`traitAdjusted`)。
  GameEvent event(Player p) => GameEvent(
        clutchId,
        '$heading vs $foeName\n$situation\n$stake',
        [
          for (final m in moves(p))
            EventChoice(
                '${m.skill == null ? '' : '★'}${m.label} '
                '${aptitude(p, m)}${_abilityShort(m.ability)}${p.of(m.ability)}',
                (pl, c, f) => (player: pl, condition: c)),
        ],
      );

  /// おまかせで選ぶ手。手がかりは読まず、いちばん得意な手を選ぶ。
  int autoMove(Player p) {
    final ms = moves(p);
    var best = 0;
    for (var i = 1; i < ms.length; i++) {
      if (p.of(ms[i].ability) > p.of(ms[best].ability)) best = i;
    }
    return best;
  }

  // ── 決着 ──

  /// 手を選ぶ。決着しなければ `next` に2回目が入る。`runs` は投手が許した点。
  ({Clutch? next, ClutchResult result, Line line, int runs}) play(
      int index, Player p, Random rng) {
    final m = moves(p)[index];
    final edge = ((p.of(m.ability) - foeLevel) / 100).clamp(-0.5, 0.5);
    final nerve = (matchBonus(p) / 400).clamp(-0.06, 0.06);
    final read = m.skill != null
        ? _Read.sure
        : m.read == null
            ? _Read.neutral
            // 打者は待った球が来れば当たり。投手は、相手の待っていない球なら当たり
            : (m.read == actual[step]) != asPitcher
                ? _Read.right
                : _Read.wrong;
    return asPitcher
        ? _pitch(m, read, edge, nerve, rng)
        : _bat(m, read, edge, nerve, rng);
  }

  Clutch _second({required bool sureTell, Line line = const Line()}) => Clutch(
        kind: kind,
        scene: scene,
        asPitcher: asPitcher,
        foeName: foeName,
        foeLevel: foeLevel,
        heading: heading,
        lastInning: lastInning,
        teamChance: teamChance,
        actual: actual,
        hint: sureTell ? [hint[0], actual[1]] : hint,
        flavor: flavor,
        kids: kids,
        easy: easy,
        rival: rival,
        step: 1,
        line: line,
      );

  String _batReadNote(_Read r, bool ok) => switch (r) {
        _Read.right =>
          ok ? '読みどおり、${_ball(actual[step])}を待っていた。' : '読みは当たっていた。相手の球の力が上だった。',
        _Read.wrong => ok
            ? '裏をかかれて${_ball(actual[step])}。それでも体が反応した。'
            : '裏をかかれた。来たのは${_ball(actual[step])}だった。',
        _Read.neutral =>
          ok ? '張らずに待って、うまく合わせた。' : '来たのは${_ball(actual[step])}。とらえきれなかった。',
        _Read.sure => ok ? '自分の武器で勝負して、打ち勝った。' : '自分の武器で勝負したが、及ばなかった。',
      };

  ({Clutch? next, ClutchResult result, Line line, int runs}) _bat(
      ClutchMove m, _Read read, double edge, double nerve, Random rng) {
    ({Clutch? next, ClutchResult result, Line line, int runs}) again(
            ClutchShot shot, String headline, String note,
            {bool sureTell = false}) =>
        (
          next: _second(sureTell: sureTell),
          result: ClutchResult(
              shot: shot,
              move: m.label,
              headline: headline,
              detail: '追い込まれた。次の球で決まる。',
              note: note,
              settled: false,
              success: false,
              asPitcher: false),
          line: line,
          runs: 0
        );

    final x = rng.nextDouble();
    final looking = step == 0 &&
        (m.skill == Skill.eyePlus || m.skill == null && m.read == null);
    if (looking) {
      final walk = (m.skill == null ? 0.22 : 0.5) + 0.4 * edge;
      if (x < walk) return _batDone(AtBat.walk, m, 'ボール球をしっかり見きわめた。', rng);
      return again(ClutchShot.bat, '見送って、ストライク', '球筋は見えた。次の手がかりは信じていい。',
          sureTell: true);
    }
    if (step == 0 && read == _Read.wrong) {
      return again(ClutchShot.miss, '空振り!', _batReadNote(read, false));
    }
    final hit = switch (read) {
          _Read.right => 0.56 + 0.5 * edge,
          _Read.sure => (m.skill!.gold ? 0.58 : 0.50) + 0.5 * edge,
          _Read.neutral => 0.36 + 0.5 * edge,
          _Read.wrong => 0.14 + 0.3 * edge,
        } +
        nerve +
        _batBase;
    if (x >= hit.clamp(0.05, 0.92)) {
      final k = read == _Read.wrong || rng.nextDouble() < 0.25;
      return _batDone(
          k ? AtBat.strikeout : AtBat.out, m, _batReadNote(read, false), rng);
    }
    final y = rng.nextDouble();
    // 当てにいく・足でかせぐ手は単打だけ。長打をねらう手は、力の差のぶん本塁打が増える
    final short = read == _Read.neutral || m.skill == Skill.infieldHit;
    final hr =
        short ? 0.0 : (m.long ? 0.16 + 0.3 * edge : 0.05).clamp(0.02, 0.35);
    final r = y < hr
        ? AtBat.homeRun
        : (!short && y < hr + 0.28 ? AtBat.double : AtBat.single);
    return _batDone(r, m, _batReadNote(read, true), rng);
  }

  ({Clutch? next, ClutchResult result, Line line, int runs}) _batDone(
      AtBat r, ClutchMove m, String note, Random rng) {
    final long = r == AtBat.double || r == AtBat.homeRun;
    final onBase = r != AtBat.out && r != AtBat.strikeout;
    final t = rng.nextDouble();
    final (win, detail) = switch (scene) {
      ClutchScene.behind when long => (true, '走者が2人かえって、逆転サヨナラ勝ち!'),
      ClutchScene.behind when r == AtBat.single => t < teamChance
          ? (true, '同点打! 延長の末、仲間が決めて勝った。')
          : (false, '同点に追いついたが、延長で力尽きた。'),
      ClutchScene.behind when r == AtBat.walk => t < teamChance * 0.8
          ? (true, '満塁に広げ、次の打者がサヨナラ打!')
          : (false, '満塁に広げたが、あと1本が出なかった。'),
      ClutchScene.behind => (false, 'ここで試合終了。1点に泣いた。'),
      ClutchScene.tie when onBase && r != AtBat.walk => (
          true,
          '走者がかえって、サヨナラ勝ち!'
        ),
      ClutchScene.tie => t < teamChance
          ? (true, '勝負は延長へ。仲間の一打で勝った。')
          : (false, '勝負は延長へ。最後は力尽きた。'),
      ClutchScene.ahead when r == AtBat.homeRun => (true, '満塁ホームラン! 試合を決めた。'),
      ClutchScene.ahead when onBase => (true, '追加点が入り、そのまま逃げきった。'),
      _ => t < 0.93
          ? (true, '追加点はならず。それでも仲間が守りきった。')
          : (false, '追加点を逃したあと、まさかの逆転を許した。'),
    };
    final bases = switch (r) {
      AtBat.single => 1,
      AtBat.double => 2,
      AtBat.homeRun => 4,
      _ => 0,
    };
    final rbi = switch (scene) {
      ClutchScene.behind => r == AtBat.homeRun ? 3 : (long ? 2 : bases),
      ClutchScene.tie => r == AtBat.homeRun ? 2 : (bases > 0 ? 1 : 0),
      _ => switch (r) {
          AtBat.homeRun => 4,
          AtBat.double || AtBat.single => 2,
          AtBat.walk => 1,
          _ => 0,
        },
    };
    return (
      next: null,
      result: ClutchResult(
        // 四球と「いい当たり、しかし正面」は、振った絵が合わないので、勝ち負けの絵
        shot: switch (r) {
          AtBat.strikeout => ClutchShot.miss,
          AtBat.walk || AtBat.out => win ? ClutchShot.win : ClutchShot.lose,
          _ => ClutchShot.hit,
        },
        move: m.label,
        headline: switch (r) {
          AtBat.homeRun => '打球はスタンドへ!',
          AtBat.double => '左中間、破った!',
          AtBat.single =>
            m.skill == Skill.infieldHit ? '一塁へ、かけ抜けた!' : 'センター前へ!',
          AtBat.walk => 'フォアボール!',
          AtBat.strikeout => '空振り三振…',
          AtBat.out => 'いい当たり、しかし正面…',
        },
        detail: detail,
        note: note,
        settled: true,
        success: onBase,
        asPitcher: false,
        win: win,
      ),
      line: line +
          Line(
            atBats: r == AtBat.walk ? 0 : 1,
            hits: bases > 0 ? 1 : 0,
            totalBases: bases,
            walks: r == AtBat.walk ? 1 : 0,
            homeRuns: r == AtBat.homeRun ? 1 : 0,
            doubles: r == AtBat.double ? 1 : 0,
            battingStrikeouts: r == AtBat.strikeout ? 1 : 0,
            rbi: rbi,
          ),
      runs: 0
    );
  }

  String _pitchReadNote(_Read r, bool ok) => switch (r) {
        _Read.right =>
          ok ? '読みどおり。相手は${_ball(actual[step])}を待っていた。' : '裏はかいた。それでも食らいつかれた。',
        _Read.wrong => ok
            ? 'ねらわれていた球。それでも力でねじ伏せた。'
            : 'ねらわれていた。相手は${_ball(actual[step])}を待っていた。',
        _Read.neutral => ok ? 'コースいっぱい。相手は手が出なかった。' : 'きわどいコースを、うまく運ばれた。',
        _Read.sure => ok ? '自分の武器で勝負して、抑えこんだ。' : '自分の武器で勝負したが、打たれた。',
      };

  ({Clutch? next, ClutchResult result, Line line, int runs}) _pitch(
      ClutchMove m, _Read read, double edge, double nerve, Random rng) {
    final x = rng.nextDouble();
    // 1回目: ねらわれていた球は大きなファウルのあと四球。コースを突いて外れても四球
    final cornerMiss =
        step == 0 && read == _Read.neutral && x >= 0.52 + 0.4 * edge + _pitBase;
    if (step == 0 && read == _Read.wrong || cornerMiss) {
      return (
        next: _second(
            sureTell: false,
            line: const Line(faced: 1, walksGiven: 1, runsRaw: 0.33)),
        result: ClutchResult(
            shot: ClutchShot.mound,
            move: m.label,
            headline: cornerMiss ? '惜しくも外れて、四球' : '大きなファウル。そして四球',
            detail: 'ピンチが広がった。次の打者で決まる。',
            note: cornerMiss ? 'きわどいコースを、よく見られた。' : _pitchReadNote(read, false),
            settled: false,
            success: false,
            asPitcher: true),
        line: line,
        runs: 0
      );
    }
    final out = cornerMiss == false && step == 0 && read == _Read.neutral
        ? 1.0
        : switch (read) {
              _Read.right => 0.78 + 0.4 * edge,
              _Read.sure => (m.skill!.gold ? 0.82 : 0.75) + 0.4 * edge,
              _Read.neutral => 0.62 + 0.4 * edge,
              _Read.wrong => 0.44 + 0.4 * edge,
            } +
            nerve +
            _pitBase;
    final ok = step == 0 && read == _Read.neutral ||
        rng.nextDouble() < out.clamp(0.1, 0.95);
    final t = rng.nextDouble();
    if (ok) {
      final picked = m.skill == Skill.pickoff;
      final k = !picked && rng.nextDouble() < (m.long ? 0.55 : 0.2);
      final (win, detail) = switch (scene) {
        ClutchScene.tie => t < teamChance
            ? (true, 'ピンチを切り抜けて延長へ。味方が勝ち越した!')
            : (false, 'ピンチは切り抜けたが、延長で力尽きた。'),
        _ => (
            true,
            scene == ClutchScene.lead ? '1点を守りきって、勝った!' : 'ピンチを断って、そのまま勝った!'
          ),
      };
      return (
        next: null,
        result: ClutchResult(
            shot: ClutchShot.out,
            move: m.label,
            headline: picked
                ? '牽制でアウト!'
                : (k ? '空振り三振!' : (m.long ? 'どん詰まりの内野フライ!' : '内野ゴロに打ち取った!')),
            detail: detail,
            note: _pitchReadNote(read, true),
            settled: true,
            success: true,
            asPitcher: true,
            win: win),
        line: line +
            Line(
                faced: picked ? 0 : 1,
                outs: 1,
                strikeouts: k ? 1 : 0,
                runsRaw: picked ? 0 : -0.27),
        runs: 0
      );
    }
    final y = rng.nextDouble();
    final hr = y < (m.skill == Skill.heavyBall ? 0.02 : 0.12);
    final dbl = !hr && y < 0.32;
    final wide = step == 1;
    final (win, detail, runs) = switch (scene) {
      ClutchScene.tie => (false, '走者がかえって、サヨナラ負け…', 1),
      ClutchScene.lead when hr || dbl => (false, '走者が次々かえって、逆転サヨナラ負け…', 2),
      ClutchScene.lead => t < teamChance
          ? (true, '同点に追いつかれたが、延長で味方が勝ち越した!', 1)
          : (false, '同点に追いつかれ、延長で力尽きた。', 1),
      _ when hr => t < teamChance * (wide ? 0.3 : 0.7)
          ? (true, 'リードは消えたが、最後は味方が打ち勝った!', wide ? 4 : 3)
          : (false, 'リードが消えて、そのまま逆転負け…', wide ? 4 : 3),
      _ => t < (dbl ? 0.75 : 0.9)
          ? (true, '点差をつめられたが、なんとか逃げきった。', dbl ? 2 : 1)
          : (false, '点差をつめられ、最後に逆転された…', dbl ? 3 : 2),
    };
    return (
      next: null,
      result: ClutchResult(
          shot: ClutchShot.allow,
          move: m.label,
          headline: hr ? 'スタンドまで運ばれた…' : (dbl ? '外野の間を抜かれた…' : 'センター前へ運ばれた…'),
          detail: detail,
          note: _pitchReadNote(read, false),
          settled: true,
          success: false,
          asPitcher: true,
          win: win),
      line: line +
          Line(
              faced: 1,
              hitsAllowed: hr ? 0 : 1,
              homeRunsAllowed: hr ? 1 : 0,
              runsRaw: hr ? 1.40 : (dbl ? 0.78 : 0.47)),
      runs: runs
    );
  }

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'scene': scene.name,
        'asPitcher': asPitcher,
        'foeName': foeName,
        'foeLevel': foeLevel,
        'heading': heading,
        'lastInning': lastInning,
        'teamChance': teamChance,
        'actual': [for (final p in actual) p.name],
        'hint': [for (final p in hint) p.name],
        'flavor': flavor,
        'kids': kids,
        'easy': easy,
        'rival': rival?.toJson(),
        'step': step,
        'line': line.toJson(),
      };

  /// 項目を足すときは既定値を置く。
  factory Clutch.fromJson(Map<String, dynamic> j) {
    List<Pitch> ps(Object? v) => [
          for (var i = 0; i < 2; i++)
            v is List && v.length > i && v[i] == Pitch.breaking.name
                ? Pitch.breaking
                : Pitch.fast
        ];
    return Clutch(
      kind: ClutchKind.values.asNameMap()[j['kind']] ?? ClutchKind.tournament,
      scene: ClutchScene.values.asNameMap()[j['scene']] ?? ClutchScene.tie,
      asPitcher: j['asPitcher'] == true,
      foeName: (j['foeName'] as String?) ?? '相手',
      foeLevel: (j['foeLevel'] as num?)?.toInt() ?? 50,
      heading: (j['heading'] as String?) ?? '',
      lastInning: (j['lastInning'] as num?)?.toInt() ?? 9,
      teamChance: (j['teamChance'] as num?)?.toDouble() ?? 0.5,
      actual: ps(j['actual']),
      hint: ps(j['hint']),
      flavor: (j['flavor'] as num?)?.toInt() ?? 0,
      kids: j['kids'] == true,
      easy: j['easy'] == true,
      rival: RivalTie.fromJson(j['rival']),
      step: ((j['step'] as num?)?.toInt() ?? 0).clamp(0, 1),
      line: Line.fromJson((j['line'] as Map?)?.cast<String, dynamic>() ?? {}),
    );
  }
}

/// 山場の打席の結果。
enum AtBat { homeRun, double, single, walk, out, strikeout }

/// 山場のぶんを、その試合の個人成績に足す。投手が点を取られたら、無失点のままにならないようにする。
Line addClutchLine(Line game, Line extra, int runs) {
  final sum = game + extra;
  final lack = runs - (sum.runsRaw + runBaseline * sum.faced);
  return runs > 0 && lack > 0 ? sum + Line(runsRaw: lack) : sum;
}

String _abilityShort(Ability a) => switch (a) {
      Ability.contact => 'ミート',
      Ability.power => 'パワー',
      Ability.trajectory => '弾道',
      Ability.speed => '走力',
      Ability.arm => '肩力',
      Ability.fielding => '守備',
      Ability.catching => '捕球',
      Ability.stuff => '球速',
      Ability.control => 'コントロール',
      Ability.stamina => 'スタミナ',
      Ability.breaking => '変化球',
    };
