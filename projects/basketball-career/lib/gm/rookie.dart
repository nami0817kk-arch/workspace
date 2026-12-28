import '../l10n/lang.dart';
import 'combos.dart';
import 'draft.dart';
import 'personality.dart';
import 'player.dart';

/// 自分で作った新人(新人選手チケット。2026-12-27 ユーザー決定)。
///
/// 作るのは無料で、「この選手をドラフトに出す」で初めてチケットを1枚使う。1回のドラフトに1人、必ず自分のチームに入る
/// (他チームは指名しない。指名権が無ければドラフト外で入る。流れは career.dart の rookieNext)。
/// **即戦力ではない**: 入ったときの力はだれが作っても同じ([rookieOvr]、普通の新人なみ)。運で変わる所も無い(乱数を使わない)。
///
/// ふつうの選手は背番号・顔・体格・性格・伸び方が id から決まる。作った選手は [Player.made] にこれを持ち、そちらが先に見られる。
class RookiePlan {
  RookiePlan({
    this.name = '',
    this.jersey = 1,
    this.pos = Pos.sg,
    this.role = Role.scorer,
    int? height,
    this.face = 0,
    this.eyes = 0,
    this.tone = 0,
    this.hair = 0,
    this.grade = 'S',
    this.growth = GrowthType.normal,
    List<Trait>? traits,
    this.token = '',
  })  : height = height ?? baseHeight[pos]!,
        traits = traits ?? [];

  /// 名前(打ったまま。日英で同じ)。
  String name;
  int jersey;
  Pos pos;
  Role role;

  /// 身長(cm)。
  int height;

  /// 顔の型の番号(player_face.dart の faceTypes)・目・肌の色・髪(-1 は坊主)。画面が正しい組だけを入れる。
  int face, eyes, tone, hair;

  /// 伸びしろの等級(S・A・B・C)。
  String grade;
  GrowthType growth;
  List<Trait> traits;

  /// 使ったチケットの印(セーブに残っていれば、そのチケットは使い終わっている)。
  String token;

  /// 選べるもの。
  static const grades = ['S', 'A', 'B', 'C'];
  static const growths = [GrowthType.early, GrowthType.normal, GrowthType.late];
  static final traitChoices = [for (final t in Trait.values) if (t != Trait.lateBloomer) t];
  static const maxTraits = 3;

  /// 名前の長さ(全角を2と数える)。表の欄に収まる長さ。
  static const maxNameWidth = 24;
  static int nameWidth(String s) => s.runes.fold(0, (n, r) => n + (r < 0x100 ? 1 : 2));

  static const baseHeight = {Pos.pg: 187, Pos.sg: 193, Pos.sf: 201, Pos.pf: 206, Pos.c: 211};
  static int minHeight(Pos p) => baseHeight[p]! - 12;
  static int maxHeight(Pos p) => baseHeight[p]! + 12;

  /// そのポジションで選べる型。
  static List<Role> rolesFor(Pos p) => [for (final r in Role.values) if (_attrs[p]!.containsKey(r)) r];

  /// ポジションと型ごとの能力のずれ(外・中・パス・リバウンド・守り・運動)。合計はどの型でもそのポジションのふつうと同じ。
  /// 試合の組み合わせが見る型([roleOf])と一致することをテストが確かめる。
  static const _attrs = <Pos, Map<Role, List<int>>>{
    Pos.pg: {
      Role.playmaker: [4, -3, 11, -9, 0, 1],
      Role.scorer: [5, 4, 3, -9, 0, 1],
      Role.slasher: [1, 5, 0, -9, 1, 6],
      Role.shooter: [10, -4, 5, -9, 0, 2],
      Role.stopper: [4, -4, 2, -6, 6, 2],
    },
    Pos.sg: {
      Role.scorer: [5, 5, 2, -6, -1, 1],
      Role.slasher: [1, 6, 0, -5, -1, 5],
      Role.shooter: [11, -2, 1, -6, 0, 2],
      Role.stopper: [5, -3, 0, -4, 6, 2],
    },
    Pos.sf: {
      Role.scorer: [4, 5, 0, 0, -1, 0],
      Role.slasher: [0, 5, -1, 0, -1, 5],
      Role.shooter: [9, -1, -1, -1, 0, 2],
      Role.stopper: [4, -2, -1, 0, 6, 1],
    },
    Pos.pf: {
      Role.playmaker: [-5, 3, 4, 4, 0, 0],
      Role.scorer: [-5, 9, -3, 4, 0, 1],
      Role.stretch: [5, 0, -3, 5, -1, 0],
      Role.anchor: [-6, 1, -4, 8, 7, 0],
    },
    Pos.c: {
      Role.playmaker: [-9, 4, 4, 7, 1, -3],
      Role.scorer: [-9, 11, -5, 6, 2, -1],
      Role.stretch: [3, 2, -5, 7, 0, -3],
      Role.anchor: [-10, 2, -6, 10, 9, -1],
    },
  };

  /// 入ったときの力と年齢(だれが作っても同じ)。
  static const rookieOvr = 52, rookieAge = 19;

  /// 等級ごとの、伸びきったときの力の上限。
  static const _pot = {'S': 88, 'A': 70, 'B': 62, 'C': 57};

  /// いまの特性に [t] を足せない理由(足せるなら null)。
  String? traitProblem(Trait t) {
    if (traits.length >= maxTraits) return tr('特性は$maxTraitsつまで', 'Up to $maxTraits traits');
    for (final x in traits) {
      if (traitConflict(x, t)) return tr('「${x.label}」とは一緒に選べない', 'Cannot be combined with "${x.label}"');
    }
    return null;
  }

  /// 名前の問題(無ければ null)。
  String? get nameProblem {
    final n = name.trim();
    if (n.isEmpty) return tr('名前を入れてください', 'Enter a name');
    if (nameWidth(n) > maxNameWidth) return tr('名前が長すぎます(全角12文字・半角24文字まで)', 'Name is too long (max $maxNameWidth characters)');
    return null;
  }

  Player toPlayer(int id) => Player(
        id: id,
        name: name.trim(),
        pos: pos,
        age: rookieAge,
        ovr: rookieOvr,
        pot: _pot[grade]!,
        salary: minSalary,
        years: 2,
        attrs: [..._attrs[pos]![role]!],
        traitsKnown: true,
        made: this,
      );

  /// ドラフトの候補の形(自分で作ったので、力は初めから正確に分かる)。
  Prospect toProspect(int id) {
    final p = toPlayer(id);
    return Prospect(player: p, ovrLo: p.ovr, ovrHi: p.ovr, potLo: p.pot, potHi: p.pot, scouted: true);
  }

  RookiePlan copy() => fromJson(toJson())!;

  Map<String, dynamic> toJson() => {
        'n': name,
        'j': jersey,
        'p': pos.index,
        'r': role.index,
        'h': height,
        'f': [face, eyes, tone, hair],
        'g': grade,
        'gt': growth.index,
        't': [for (final t in traits) t.index],
        'mt': token,
      };

  /// 読めない・決まりに合わない値は、選べる値に直す。形が違えば null。
  static RookiePlan? fromJson(Object? j) {
    if (j is! Map) return null;
    int at(Object? v, int lo, int hi, int or) => v is int ? v.clamp(lo, hi) : or;
    final pos = Pos.values[at(j['p'], 0, Pos.values.length - 1, 1)];
    final role = Role.values[at(j['r'], 0, Role.values.length - 1, 1)];
    final growth = GrowthType.values[at(j['gt'], 0, GrowthType.values.length - 1, 0)];
    final f = j['f'] is List && (j['f'] as List).length == 4 ? j['f'] as List : const [0, 0, 2, 0];
    final out = RookiePlan(
      name: j['n'] is String ? j['n'] as String : '',
      jersey: at(j['j'], 0, 99, 1),
      pos: pos,
      role: rolesFor(pos).contains(role) ? role : rolesFor(pos).first,
      height: at(j['h'], minHeight(pos), maxHeight(pos), baseHeight[pos]!),
      face: at(f[0], 0, 99, 0),
      eyes: at(f[1], 0, 9, 0),
      tone: at(f[2], 0, 9, 0),
      hair: at(f[3], -1, 9, 0),
      grade: grades.contains(j['g']) ? j['g'] as String : 'S',
      growth: growths.contains(growth) ? growth : GrowthType.normal,
      token: j['mt'] is String ? j['mt'] as String : '',
    );
    for (final x in (j['t'] is List ? j['t'] as List : const [])) {
      if (x is! int || x < 0 || x >= Trait.values.length) continue;
      final t = Trait.values[x];
      if (traitChoices.contains(t) && !out.traits.contains(t) && out.traitProblem(t) == null) out.traits.add(t);
    }
    return out;
  }
}
