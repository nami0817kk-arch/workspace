import 'package:flutter/material.dart';
import '../art/title_art.dart';

import '../../gm/career.dart';
import '../../gm/draft.dart';
import '../../gm/draft_show.dart';
import '../../gm/player.dart';
import '../../l10n/lang.dart';
import '../gm_controller.dart';
import 'common.dart';
import 'motion.dart';
import 'style.dart';

/// ドラフトくじの発表。1巡目の上位(くじで決まる4つ)を、4番目から1つずつ開ける。
class LotteryScreen extends StatefulWidget {
  const LotteryScreen({super.key, required this.c});
  final GmController c;

  @override
  State<LotteryScreen> createState() => _LotteryScreenState();
}

class _LotteryScreenState extends State<LotteryScreen> {
  /// 開けた数(下から)。
  int _open = 0;

  @override
  Widget build(BuildContext context) {
    final car = widget.c.career!;
    final rows = lotteryRows(car);
    final hidden = rows.length < lotteryPicks ? 0 : lotteryPicks - _open;
    final done = hidden <= 0;
    final mineRow = rows.where((r) => r.owner == car.mine).toList();
    final next = lotteryPicks - _open;
    return Scaffold(
      appBar: AppBar(title: Text(tr('${car.season}年目 ドラフトくじ', 'Year ${car.season} draft lottery'))),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 16), children: [
              SceneStrip('assets/art/scene_draft.jpg', tr('上位4つの指名は、くじで決まる', 'The top 4 picks are set by lottery'), height: 84),
              const SizedBox(height: 8),
              Text(
                tr('プレーオフに出なかった${rows.length}チームで、1〜$lotteryPicks番目の指名をくじで決める。残りは成績の悪い順。', 'The lottery sets picks 1 to $lotteryPicks among the ${rows.length} non-playoff teams. The rest go by record, worst first.'),
                style: const TextStyle(color: GmColors.sub, fontSize: 12, height: 1.5),
              ),
              if (mineRow.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(tr('自分のチームはくじに入っていない(プレーオフに出たか、1巡目の指名権を手放している)。', 'Your team is not in the lottery (made the playoffs or traded its 1st-round pick).'),
                      style: const TextStyle(color: GmColors.gold, fontSize: 12)),
                ),
              const SizedBox(height: 8),
              for (final r in rows)
                _row(car, r, covered: r.slot <= hidden),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Row(children: [
              if (!done)
                Expanded(
                  child: OutlinedButton(onPressed: () => setState(() => _open = lotteryPicks), child: Text(tr('全部開ける', 'Reveal all'))),
                ),
              if (!done) const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () => done ? Navigator.of(context).pop() : setState(() => _open++),
                  child: Text(done ? tr('ドラフトへ', 'To the draft') : tr('$next番目を開ける', 'Reveal #$next')),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _row(Career car, LotteryRow r, {required bool covered}) {
    final mine = r.owner == car.mine;
    final short = car.teams[r.from].def.short;
    final owner = car.teams[r.owner].def.short;
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: mine && !covered ? GmColors.ball.withValues(alpha: 0.18) : GmColors.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: mine && !covered ? GmColors.ball : (r.slot <= lotteryPicks ? GmColors.gold.withValues(alpha: 0.5) : GmColors.line)),
      ),
      child: Row(children: [
        SizedBox(width: 44, child: Text(tr('${r.slot}番', '#${r.slot}'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
        // 開けると、札がめくれるように回って中身が出る
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 520),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (child, a) => AnimatedBuilder(
              animation: a,
              builder: (context, child) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..rotateX((1 - a.value) * 1.4),
                child: Opacity(opacity: a.value.clamp(0.0, 1.0), child: child),
              ),
              child: child,
            ),
            layoutBuilder: (current, previous) => Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
            child: Row(key: ValueKey(covered), children: [
        if (covered) ...[
          const Icon(Icons.help_outline_rounded, color: GmColors.gold, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text(tr('まだ開けていない', 'Not revealed yet'), style: const TextStyle(color: GmColors.sub))),
        ] else ...[
          TeamBadge(team: r.from, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              r.owner == r.from ? short : tr('$short(権利は$owner)', '$short (pick owned by $owner)'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.bold, color: mine ? GmColors.ball : null),
            ),
          ),
          if (r.jump > 0) Tag(tr('${r.jump}つ上がった', 'Up ${r.jump}'), color: GmColors.good),
          if (r.jump < 0) Tag(tr('${-r.jump}つ下がった', 'Down ${-r.jump}'), color: GmColors.bad),
          const SizedBox(width: 8),
          SizedBox(
            width: 92,
            child: Text(
              tr('くじ前${r.preRank}位・${(r.odds * 100).toStringAsFixed(1)}%', 'Pre-lottery #${r.preRank}, ${(r.odds * 100).toStringAsFixed(1)}%'),
              textAlign: TextAlign.right,
              style: const TextStyle(color: GmColors.sub, fontSize: 11),
            ),
          ),
        ],
            ]),
          ),
        ),
      ]),
    );
  }
}

/// 自分の指名のあと: 本当の力の答え合わせと、次の自分の番までの他チームの指名。
Future<void> showPickReveal(NavigatorState nav, GmController c, Prospect mine, List<Prospect> others) {
  final car = c.career!;
  final board = car.board.toSet();
  final g = pickGrade(car.prospects, mine);
  final pl = mine.player;
  final lost = others.where((p) => board.contains(p.player.id)).toList();
  return showDialog<void>(
    context: nav.context,
    builder: (ctx) => AlertDialog(
      title: Text(tr('${mine.pickNo}番目で ${pl.name} を指名', 'Picked ${pl.name} at #${mine.pickNo}')),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              PopIn(delay: 0.25, ms: 1100, child: _gradeBadge(g.grade)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(pl.made != null ? tr('${pl.pos.short}・${pl.age}歳', '${pl.pos.short}, age ${pl.age}') : tr('${pl.pos.short}・${pl.age}歳 ${revealOf(mine)}', '${pl.pos.short}, age ${pl.age} / ${revealOf(mine)}'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    pl.made != null ? 'OVR ${shown(pl.ovr)} / POT ${shown(pl.pot)}' : tr('本当の力 OVR ${shown(pl.ovr)}・POT ${shown(pl.pot)}(見えていた幅 ${shown(mine.ovrLo)}〜${shown(mine.ovrHi)}・${shown(mine.potLo)}〜${shown(mine.potHi)})',
                        'True ratings: OVR ${shown(pl.ovr)}, POT ${shown(pl.pot)} (shown range ${shown(mine.ovrLo)}-${shown(mine.ovrHi)}, ${shown(mine.potLo)}-${shown(mine.potHi)})'),
                    style: const TextStyle(fontSize: 12, color: GmColors.sub, height: 1.4),
                  ),
                  Text(pl.made != null ? g.label : tr('評価: ${g.label}(今年の候補の中で力は${trueRankOf(car.prospects, mine)}番目)', 'Grade: ${g.label} (#${trueRankOf(car.prospects, mine)} by true talent this year)'), style: const TextStyle(fontSize: 12, height: 1.4)),
                ]),
              ),
            ]),
            if (others.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                car.phase == Phase.draft
                    ? tr('次の自分の番までに${others.length}人が指名された', '${plural(others.length, 'player')} picked before your next turn')
                    : tr('このあと${others.length}人が指名されてドラフトが終わった', '${plural(others.length, 'player')} picked after that; the draft is over'),
                style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.ball),
              ),
              if (lost.isNotEmpty)
                Text(tr('注目していた ${lost.map((p) => p.player.name).join('・')} は取られた', 'Your targets taken: ${lost.map((p) => p.player.name).join(', ')}'), style: const TextStyle(color: GmColors.bad, fontSize: 12)),
              const SizedBox(height: 4),
              for (final (i, p) in others.take(12).indexed)
                // 他チームの指名は上から順に流れ込む
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 300 + 70 * i),
                  builder: (context, t, child) {
                    final k = ((t * (300 + 70 * i) - 70 * i) / 300).clamp(0.0, 1.0);
                    return Opacity(opacity: k, child: Transform.translate(offset: Offset(16 * (1 - k), 0), child: child));
                  },
                  child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Row(children: [
                    SizedBox(width: 36, child: Text('${p.pickNo}', style: const TextStyle(color: GmColors.sub))),
                    TeamBadge(team: p.pickedBy!, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        tr('${p.player.name}(${p.player.pos.short})', '${p.player.name} (${p.player.pos.short})'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: board.contains(p.player.id) ? GmColors.bad : null),
                      ),
                    ),
                    if (board.contains(p.player.id)) const Icon(Icons.star_rounded, size: 16, color: GmColors.gold),
                  ]),
                  ),
                ),
              if (others.length > 12) Text(tr('ほか${others.length - 12}人', '+${others.length - 12} more'), style: const TextStyle(color: GmColors.sub, fontSize: 12)),
            ],
          ]),
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(tr('続ける', 'Continue')))],
    ),
  );
}

Widget _gradeBadge(String g) {
  final color = g.startsWith('A')
      ? GmColors.good
      : g == 'B' || g == '★'
          ? GmColors.gold
          : GmColors.bad;
  return Container(
    width: 52,
    height: 52,
    alignment: Alignment.center,
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 2.5)),
    child: Text(g, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
  );
}

/// ドラフトが終わったときのまとめ。自分の指名の評価・上位・掘り出し物。
class DraftSummaryScreen extends StatelessWidget {
  const DraftSummaryScreen({super.key, required this.c});
  final GmController c;

  @override
  Widget build(BuildContext context) {
    final car = c.career!;
    final s = draftSummary(car);
    Widget pickLine(Prospect p, {bool grade = false, String? note}) {
      final pl = p.player;
      final g = pickGrade(car.prospects, p);
      return Container(
        margin: const EdgeInsets.only(bottom: 5),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: GmColors.panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: GmColors.line)),
        child: Row(children: [
          SizedBox(width: 44, child: Text(tr('${p.pickNo}番', '#${p.pickNo}'), style: const TextStyle(fontWeight: FontWeight.bold))),
          TeamBadge(team: p.pickedBy!, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('${pl.name}(${pl.pos.short}・${pl.age}歳)', '${pl.name} (${pl.pos.short}, age ${pl.age})'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(
                note ?? tr('OVR ${shown(pl.ovr)}・POT ${shown(pl.pot)}・${revealOf(p)}', 'OVR ${shown(pl.ovr)}, POT ${shown(pl.pot)}, ${revealOf(p)}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: GmColors.sub),
              ),
            ]),
          ),
          if (grade) ...[
            Text(g.label, style: const TextStyle(fontSize: 12, color: GmColors.sub)),
            const SizedBox(width: 8),
            Text(g.grade, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: g.grade.startsWith('A') ? GmColors.good : g.grade == 'B' || pl.made != null ? GmColors.gold : GmColors.bad)),
          ],
        ]),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tr('${car.season}年目 ドラフトのまとめ', 'Year ${car.season} draft recap')), automaticallyImplyLeading: false),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 16), children: [
              SceneStrip('assets/art/event_draft.jpg', tr('ドラフトの夜', 'Draft night'), height: 84),
              const SizedBox(height: 4),
              SectionTitle(tr('自分の指名(${s.mine.length}人)', 'Your picks (${s.mine.length})')),
              for (final p in car.me.roster)
                if (p.made != null && p.exp == 0 && !s.mine.any((x) => x.player == p))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(tr('${p.name}(${p.pos.short})がドラフト外で入団した', '${p.name} (${p.pos.short}) joined as an undrafted rookie'), style: const TextStyle(fontWeight: FontWeight.bold, color: GmColors.gold)),
                  ),
              if (s.mine.isEmpty)
                Text(tr('今年は指名しなかった。', 'You made no picks this year.'), style: const TextStyle(color: GmColors.sub))
              else
                for (final p in s.mine) pickLine(p, grade: true),
              SectionTitle(tr('上位の指名', 'Top picks')),
              for (final p in s.top) pickLine(p),
              if (s.steal != null || s.bust != null) SectionTitle(tr('今年のドラフトの話題', 'Draft storylines')),
              if (s.steal != null)
                pickLine(s.steal!, note: tr('掘り出し物: 力は今年${trueRankOf(car.prospects, s.steal!)}番目なのに${s.steal!.pickNo}番目まで残っていた', 'Steal: #${trueRankOf(car.prospects, s.steal!)} by talent, yet he lasted until pick #${s.steal!.pickNo}')),
              if (s.bust != null)
                pickLine(s.bust!, note: tr('早すぎた指名: 力は今年${trueRankOf(car.prospects, s.bust!)}番目', 'Reach: only #${trueRankOf(car.prospects, s.bust!)} by talent this year')),
              if (s.undrafted > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(tr('指名されなかった${s.undrafted}人は、最低年俸の自由契約に出た(補強の画面で取れる)。', '${plural(s.undrafted, 'undrafted player')} hit free agency at the minimum salary (sign them on the Free Agents screen).'), style: const TextStyle(color: GmColors.sub, fontSize: 12)),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('契約へ', 'To contracts'))),
            ),
          ),
        ]),
      ),
    );
  }
}
