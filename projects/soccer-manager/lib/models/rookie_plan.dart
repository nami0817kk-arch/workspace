import '../l10n/tr.dart';
import 'attributes.dart';
import 'player.dart';

/// 作った若手の得意(入ったときに、ほかの能力より高い3つ)。
enum RookieStrength {
  speed([AttributeKeys.pace, AttributeKeys.acceleration, AttributeKeys.agility]),
  shooting([AttributeKeys.finishing, AttributeKeys.longShots, AttributeKeys.offTheBall]),
  dribbling([AttributeKeys.dribbling, AttributeKeys.flair, AttributeKeys.balance]),
  passing([AttributeKeys.passing, AttributeKeys.vision, AttributeKeys.technique]),
  aerial([AttributeKeys.heading, AttributeKeys.jumpingReach, AttributeKeys.strength]),
  defending([AttributeKeys.tackling, AttributeKeys.marking, AttributeKeys.positioning]),
  running([AttributeKeys.stamina, AttributeKeys.workRate, AttributeKeys.naturalFitness]),
  shotStopping([AttributeKeys.reflexes, AttributeKeys.handling, AttributeKeys.oneOnOnes]),
  crosses([AttributeKeys.aerialReach, AttributeKeys.commandOfArea, AttributeKeys.jumpingReach]),
  buildUp([AttributeKeys.kicking, AttributeKeys.passing, AttributeKeys.composure]);

  const RookieStrength(this.keys);
  final List<String> keys;

  bool get forKeeper => index >= shotStopping.index;

  static List<RookieStrength> choicesFor(Position p) => [
        for (final s in values)
          if (s.forKeeper == (p == Position.gk)) s
      ];

  String get label => switch (this) {
        speed => Tr.pick('スピード', 'Speed'),
        shooting => Tr.pick('シュート', 'Shooting'),
        dribbling => Tr.pick('ドリブル', 'Dribbling'),
        passing => Tr.pick('パス', 'Passing'),
        aerial => Tr.pick('空中戦', 'In the air'),
        defending => Tr.pick('守備', 'Defending'),
        running => Tr.pick('運動量', 'Work rate'),
        shotStopping => Tr.pick('シュートを止める', 'Shot stopping'),
        crosses => Tr.pick('ハイボール', 'High balls'),
        buildUp => Tr.pick('足もと', 'On the ball'),
      };
}

/// 自分で作った若手(新人選手チケット。2026-12-27 ユーザー決定)。
///
/// 作るのは無料で、「この子を迎える」で初めてチケットを1枚使う。次の新人の
/// 加入(シーズンの切り替え)で、必ず自分のクラブのユースに入る。1年に1人。
///
/// - **即戦力ではない**: 入ったときの総合力は、その年の新人のうち一番良い子と
///   同じ(RookieEngine)。試合に出すかは監督が決める。
/// - **運で中身が変わらない**: 同じものを選べば、同じ能力の形になる。
/// - **オーナーが売ると決めない限り出ていかない**: [Player.staysWithClub]。
///
/// 迎えた後も [Player.made] に残り、身長・利き足・特徴はここから読む。
class RookiePlan {
  RookiePlan({
    this.name = '',
    this.position = Position.st,
    this.leftFooted = false,
    this.height = 180,
    this.strength = RookieStrength.shooting,
    this.potential = 99,
    this.personality = PlayerPersonality.professional,
    List<PlayerTrait>? traits,
    this.token = '',
    this.joined = false,
  }) : traits = traits ?? [];

  /// 打ったままの名前(日英で同じ。国籍に合わせて付け替えない)。
  String name;
  Position position;
  bool leftFooted;

  /// 身長(cm)。
  int height;
  RookieStrength strength;

  /// 伸びしろの上限(潜在能力)。
  int potential;
  PlayerPersonality personality;
  List<PlayerTrait> traits;

  /// 使ったチケットの印。セーブに残っていれば、そのチケットは使い終わっている。
  String token;

  /// もうユースに入ったか(false は加入を待っている)。
  bool joined;

  static const age = 16;
  static const minHeight = 160, maxHeight = 205;
  static const potentials = [99, 90, 80, 70];
  static const maxTraits = 3;

  /// 名前の長さ(全角を2と数える)。表の欄に収まる長さ。
  static const maxNameWidth = 24;
  static int nameWidth(String s) =>
      s.runes.fold(0, (n, r) => n + (r < 0x100 ? 1 : 2));

  static String potentialLabel(int p) => switch (p) {
        99 => Tr.pick('99 世界一を狙える', '99 Best in the world'),
        90 => Tr.pick('90 世界で戦える', '90 World class'),
        80 => Tr.pick('80 1部の主力', '80 Top-flight regular'),
        _ => Tr.pick('$p 一軍の戦力', '$p First-team player'),
      };

  /// 名前の問題(無ければ null)。
  String? get nameProblem {
    final n = name.trim();
    if (n.isEmpty) return Tr.pick('名前を入れてください', 'Enter a name');
    if (nameWidth(n) > maxNameWidth) {
      return Tr.pick('名前が長すぎます(全角12文字・半角24文字まで)',
          'That name is too long (24 characters at most)');
    }
    return null;
  }

  String get footLabel =>
      leftFooted ? Tr.pick('左足', 'Left') : Tr.pick('右足', 'Right');

  /// 利き足と同じ側のサイドなら true、逆のサイドなら false、中央なら null。
  bool? get onNaturalSide => switch (position) {
        Position.dl || Position.wbl || Position.ml || Position.aml => leftFooted,
        Position.dr || Position.wbr || Position.mr || Position.amr => !leftFooted,
        _ => null,
      };

  /// 得意・身長・利き足による、能力ごとのずれ。
  Map<String, int> get attributeShifts {
    final out = <String, int>{};
    void add(String k, int v) => out[k] = (out[k] ?? 0) + v;
    for (final k in strength.keys) {
      add(k, 12);
    }
    // 高いほど空中戦と当たりに強く、低いほど動きが軽い。
    final tall = ((height - 180) / 3).round().clamp(-6, 6);
    for (final k in [
      AttributeKeys.jumpingReach,
      AttributeKeys.heading,
      AttributeKeys.strength,
      AttributeKeys.aerialReach,
    ]) {
      add(k, tall);
    }
    for (final k in [
      AttributeKeys.acceleration,
      AttributeKeys.agility,
      AttributeKeys.balance,
    ]) {
      add(k, -tall);
    }
    switch (onNaturalSide) {
      case true:
        add(AttributeKeys.crossing, 6);
      case false:
        add(AttributeKeys.finishing, 3);
        add(AttributeKeys.longShots, 3);
      case null:
        break;
    }
    return out;
  }

  /// [p] の能力に得意・身長・利き足のずれを足す。
  void shape(Player p) => attributeShifts
      .forEach((k, v) => p.setAttributeValue(k, p.attributeValue(k) + v));

  RookiePlan copy() => fromJson(toJson())!;

  Map<String, dynamic> toJson() => {
        'n': name,
        'p': position.name,
        if (leftFooted) 'l': true,
        'h': height,
        's': strength.name,
        'pot': potential,
        'c': personality.name,
        't': [for (final t in traits) t.name],
        'mt': token,
        if (joined) 'in': true,
      };

  /// 読めない・決まりに合わない値は、選べる値に直す。形が違えば null。
  static RookiePlan? fromJson(Object? j) {
    if (j is! Map) return null;
    T pick<T extends Enum>(List<T> from, Object? name, T or) =>
        from.where((e) => e.name == name).firstOrNull ?? or;
    final position = pick(Position.values, j['p'], Position.st);
    final strengths = RookieStrength.choicesFor(position);
    final h = j['h'], pot = j['pot'], t = j['t'];
    return RookiePlan(
      name: j['n'] is String ? j['n'] as String : '',
      position: position,
      leftFooted: j['l'] == true,
      height: h is int ? h.clamp(minHeight, maxHeight) : 180,
      strength: pick(strengths, j['s'], strengths.first),
      potential: potentials.contains(pot) ? pot as int : potentials.first,
      personality: pick(PlayerPersonality.values, j['c'],
          PlayerPersonality.professional),
      traits: {
        if (t is List)
          for (final x in t) ...PlayerTrait.values.where((e) => e.name == x),
      }.take(maxTraits).toList(),
      token: j['mt'] is String ? j['mt'] as String : '',
      joined: j['in'] == true,
    );
  }
}
