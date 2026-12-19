import 'career.dart';
import 'player.dart';
import 'records.dart';
import 'snapshot.dart';
import 'traits.dart';

// ── 周回(1.1.0): 殿堂の先輩が出てくる・受け継いだものを見せる ──

/// 殿堂にいる先輩(プロ入りした歴代の選手)。次の選手の人生にコーチ・監督・記録の相手として出てくる。
class Senpai {
  const Senpai({
    required this.name,
    required this.number,
    required this.role,
    required this.title,
    this.homeRuns = 0,
    this.wins = 0,
    this.manager = false,
  });

  final String name;

  /// 何人目の選手か。
  final int number;
  final Role role;
  final String title;

  /// プロ通算の本塁打と勝利(先輩の記録として目標に出す)。
  final int homeRuns;
  final int wins;

  /// 引退後に監督になった(`afterCareerOf` が監督の道)。
  final bool manager;

  /// 「殿堂の先輩・○○(3人目・一流選手)」
  String get label => '$name($number人目・$title)';

  Map<String, dynamic> toJson() => {
        'name': name,
        'number': number,
        'role': role.name,
        'title': title,
        'homeRuns': homeRuns,
        'wins': wins,
        'manager': manager,
      };

  factory Senpai.fromJson(Map<String, dynamic> j) => Senpai(
        name: (j['name'] as String?) ?? '名無し',
        number: (j['number'] as num?)?.toInt() ?? 0,
        role: Role.values
            .firstWhere((r) => r.name == j['role'], orElse: () => Role.batter),
        title: (j['title'] as String?) ?? '',
        homeRuns: (j['homeRuns'] as num?)?.toInt() ?? 0,
        wins: (j['wins'] as num?)?.toInt() ?? 0,
        manager: (j['manager'] as bool?) ?? false,
      );

  /// 殿堂の写しから作る。プロ入りしていなければ null。
  static Senpai? of(PlayerSnapshot s, int number,
      {required bool madePro, required String title}) {
    if (!madePro) return null;
    final pro = totalOf(s.records.where((r) => r.stage == Stage.pro));
    return Senpai(
      name: s.name,
      number: number,
      role: s.role,
      title: title,
      homeRuns: pro.homeRuns,
      wins: pro.wins,
      // 引退後の道で「監督」を選んだ先輩
      manager: s.afterPath == 'manager',
    );
  }
}

/// 先輩の記録: その役割で比べる数(打者・二刀流は本塁打、投手は勝利)。
bool recordIsWins(Role role) => role == Role.pitcher;

/// 目標にする先輩の記録(殿堂でいちばん多い人)。記録が0なら null。
Senpai? senpaiRecordHolder(List<Senpai> senpai, Role role) {
  final wins = recordIsWins(role);
  Senpai? best;
  for (final s in senpai) {
    final v = wins ? s.wins : s.homeRuns;
    if (v > 0 && (best == null || v > (wins ? best.wins : best.homeRuns))) {
      best = s;
    }
  }
  return best;
}

/// 乱数の並びを変えずに先輩を選ぶための数(チームの種と、場面ごとの塩から)。
int senpaiHash(int seed, int salt) => ((seed * 2654435761 + salt * 40503) >> 7) & 0x7fffffff;

/// 受け継いだもの(二世の親ゆずり・継承ポイントで持たせた特性)。生まれたときに決まり、変わらない。
class Heritage {
  const Heritage({
    this.potentialBonus = 0,
    this.parentTraits = const [],
    this.carried,
    this.giftAbility,
  });

  /// 親ゆずりで上がった素質(ふつうに生まれたときとの差)。
  final int potentialBonus;

  /// 親から受け継いだ特性。
  final List<Trait> parentTraits;

  /// 継承ポイントで持たせた特性。
  final Trait? carried;

  /// 親ゆずりで上がった天賦(得意)の能力。
  final Ability? giftAbility;

  bool get isEmpty =>
      potentialBonus == 0 &&
      parentTraits.isEmpty &&
      carried == null &&
      giftAbility == null;

  /// 受け継いだ特性(親ゆずりと継承ポイントの両方)。
  Set<Trait> get traits => {...parentTraits, if (carried != null) carried!};

  Map<String, dynamic> toJson() => {
        'potentialBonus': potentialBonus,
        'parentTraits': [for (final t in parentTraits) t.name],
        'carried': carried?.name,
        'giftAbility': giftAbility?.name,
      };

  factory Heritage.fromJson(Map<String, dynamic>? j) => j == null
      ? const Heritage()
      : Heritage(
          potentialBonus: (j['potentialBonus'] as num?)?.toInt() ?? 0,
          parentTraits: [
            for (final n in (j['parentTraits'] as List?) ?? const [])
              if (Trait.values.any((t) => t.name == n))
                Trait.values.firstWhere((t) => t.name == n),
          ],
          carried: Trait.values.where((t) => t.name == j['carried']).firstOrNull,
          giftAbility: Ability.parse((j['giftAbility'] as String?) ?? ''),
        );
}

/// 前の選手と比べた差(殿堂の一覧・引退画面)。
class Compare {
  const Compare(this.label, this.diff);
  final String label;
  final int diff;
  String get text => '$label ${diff > 0 ? '↑$diff' : diff < 0 ? '↓${-diff}' : '→'}';
}

/// 前の選手と比べる: 最高評価と、役割の通算(打者は本塁打、投手は勝利)。
List<Compare> compareWith(PlayerSnapshot now, int nowPeak, PlayerSnapshot? prev,
    int prevPeak) {
  final out = [Compare('最高評価', nowPeak - prevPeak)];
  if (prev == null) return out;
  int v(PlayerSnapshot s) {
    final pro = totalOf(s.records.where((r) => r.stage == Stage.pro));
    return recordIsWins(now.role) ? pro.wins : pro.homeRuns;
  }

  out.add(Compare(recordIsWins(now.role) ? '通算勝利' : '通算本塁打', v(now) - v(prev)));
  return out;
}
