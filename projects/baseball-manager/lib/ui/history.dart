import '../game/game.dart';
import '../game/heritage.dart';
import '../game/player.dart';
import '../game/records.dart';
import '../game/snapshot.dart';

/// 殿堂: 過去に育てた選手の記録。引退のたびに1件増える(端末ごと)。
class HistoryEntry {
  const HistoryEntry({
    required this.name,
    required this.title,
    required this.role,
    required this.madePro,
    required this.proYears,
    required this.peakOverall,
    required this.championships,
    required this.married,
    required this.wasTwoWay,
    this.summary = '',
    this.snapshot,
    this.number = 0,
  });

  final String name;
  final String title;
  final Role role;
  final bool madePro;
  final int proYears;
  final int peakOverall;
  final int championships;
  final bool married;
  final bool wasTwoWay;

  /// 通算成績の短い説明(プロ通算。プロに入れなければ大会通算)。
  final String summary;

  /// 選手情報の写し(能力・特性・成績・経歴)。古い記録には無い。
  final PlayerSnapshot? snapshot;

  /// 何人目の選手か(1から)。古い記録は0で、読み込むときに `numberHistory` が振る。
  final int number;

  HistoryEntry withNumber(int n) => HistoryEntry(
        name: name,
        title: title,
        role: role,
        madePro: madePro,
        proYears: proYears,
        peakOverall: peakOverall,
        championships: championships,
        married: married,
        wasTwoWay: wasTwoWay,
        summary: summary,
        snapshot: snapshot,
        number: n,
      );

  factory HistoryEntry.of(Game g, {int number = 0}) {
    final e = g.ending!;
    return HistoryEntry(
      name: g.player.name,
      title: e.title,
      role: g.player.role,
      madePro: e.madePro,
      proYears: e.proYears,
      peakOverall: e.peakOverall,
      championships: e.championships,
      married: e.married,
      wasTwoWay: e.wasTwoWay,
      summary: careerSummary(g.records) +
          (careerEarnings(g.records) > 0
              ? '\n通算収入 ${fmtSalary(careerEarnings(g.records))}'
              : ''),
      snapshot: PlayerSnapshot.fromGame(g),
      number: number,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'title': title,
        'role': role.name,
        'madePro': madePro,
        'proYears': proYears,
        'peakOverall': peakOverall,
        'championships': championships,
        'married': married,
        'wasTwoWay': wasTwoWay,
        'summary': summary,
        'snapshot': snapshot?.toJson(),
        'number': number,
      };

  /// 項目を足すときは既定値を置く。
  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
        name: (j['name'] as String?) ?? '名無し',
        title: (j['title'] as String?) ?? '',
        role: Role.values
            .firstWhere((r) => r.name == j['role'], orElse: () => Role.batter),
        madePro: (j['madePro'] as bool?) ?? false,
        proYears: (j['proYears'] as num?)?.toInt() ?? 0,
        peakOverall: (j['peakOverall'] as num?)?.toInt() ?? 0,
        championships: (j['championships'] as num?)?.toInt() ?? 0,
        married: (j['married'] as bool?) ?? false,
        wasTwoWay: (j['wasTwoWay'] as bool?) ?? false,
        summary: (j['summary'] as String?) ?? '',
        snapshot: j['snapshot'] is Map
            ? PlayerSnapshot.fromJson(
                (j['snapshot'] as Map).cast<String, dynamic>())
            : null,
        number: (j['number'] as num?)?.toInt() ?? 0,
      );
}

/// 殿堂に残す最大件数。
const historyLimit = 30;

/// 番号の無い古い記録に「何人目」を振る(新しい順の並びで、古いほど小さい)。
/// 古い記録は番号のある記録より必ず前の一生なので、下から 1, 2, … と振る。
List<HistoryEntry> numberHistory(List<HistoryEntry> h) => [
      for (var i = 0; i < h.length; i++)
        h[i].number > 0 ? h[i] : h[i].withNumber(h.length - i),
    ];

/// 次の選手の番号。
int nextNumber(List<HistoryEntry> h) =>
    h.fold<int>(0, (a, e) => e.number > a ? e.number : a) + 1;

/// 殿堂の先輩(プロ入りした歴代の選手)。次の選手に渡す。
List<Senpai> senpaiOf(List<HistoryEntry> h) => [
      for (final e in h)
        if (e.snapshot != null)
          if (Senpai.of(e.snapshot!, e.number,
                  madePro: e.madePro, title: e.title)
              case final s?)
            s,
    ];

/// 二世の親にできる、殿堂の選手(結婚して引退した選手)。
List<HistoryEntry> heirCandidatesOf(List<HistoryEntry> history) => [
      for (final e in history)
        if (e.snapshot?.married ?? false) e
    ];
