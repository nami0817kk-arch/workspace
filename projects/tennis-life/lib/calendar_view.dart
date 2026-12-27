import 'dart:math';

import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'ui.dart';

/// 1マスが1週間の帯。[at] はいま過ごしている週。
class WeekStrip extends StatelessWidget {
  const WeekStrip(this.weeks, {super.key, this.at});
  final List<Week> weeks;
  final int? at;

  static const _most = 8;

  @override
  Widget build(BuildContext context) => Semantics(
        label: [for (final w in Week.values) if (weeks.where((x) => x == w).length case final n when n > 0) tr('${w.label}$n週', '${w.label} $n')].join(tr('、', ', ')),
        excludeSemantics: true,
        child: Row(children: [
          for (var i = 0; i < _most; i++)
            Expanded(
              child: i >= weeks.length
                  ? const SizedBox()
                  : Opacity(
                      opacity: at == null || at == i ? 1 : .4,
                      child: Container(
                      height: 34,
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: switch (weeks[i]) {
                          Week.rest => const Color(0x00000000),
                          Week.train => const Color(0xff2470ba),
                          Week.side => const Color(0xff9fdcff),
                          Week.event => Colors.white,
                          Week.work => const Color(0xff4c5d6c),
                        },
                        border: weeks[i] == Week.rest ? Border.all(color: const Color(0xff6f94b8), width: 1.5) : null,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('${weeks[i].label}', style: bold(14, weeks[i] == Week.side || weeks[i] == Week.event ? inkColor : Colors.white)),
                      ),
                    )),
            ),
        ]),
      );
}

/// コートの色。帯に使う。
Color surfaceColor(Surface s) => switch (s) { Surface.hard => const Color(0xff2470ba), Surface.clay => const Color(0xffb4532a), Surface.grass => const Color(0xff2f7d43) };

/// 1年の表のマスに入る、段の短い名前。
String tierMark(Tier t) => switch (t) {
      Tier.slam || Tier.slamJr => tr('4大', 'Slam'),
      Tier.t1000 => '1000',
      Tier.t500 => '500',
      Tier.t250 => '250',
      Tier.finals => tr('最終', 'Final'),
      Tier.challenger => tr('挑戦', 'Chal'),
      Tier.futures => tr('下部', 'Entry'),
      _ => tr('大会', 'Event'),
    };

/// 1週間ぶんの予定。[start] は2週続く大会の1週目。
class _Slot {
  const _Slot(this.week, {this.title, this.tier, this.surface, this.stamp, this.start = true, this.goal = false});
  final Week week;
  final Say? title;
  final Tier? tier;
  final Surface? surface;
  final Stamp? stamp;
  final bool start, goal;
}

/// 予定の画面。月の表と1年の表を切り替え、週を押すとその週の大会が見られる。
class CalendarView extends StatefulWidget {
  const CalendarView(this.s, {super.key, this.practice, required this.picks, this.onPick, required this.onBack});
  final Season s;

  /// 決めてある練習と、いまの回の予定。
  final Practice? practice;
  final List<Fair> picks;

  /// いまの回の予定を変える。無ければ見るだけ。
  final void Function(List<Fair>)? onPick;
  final VoidCallback onBack;

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  Season get s => widget.s;

  /// いまの週（0〜51）。
  late final int _now = s.junior ? _kidStart(s.slot) : startOf(s.slot);
  late int _month = s.junior ? s.month : dayOf(_now).month;
  bool _year = false;

  int _kidStart(int slot) => slot == 0 ? max(0, kidWeek(s.months[0].$1) - 2) : kidWeek(s.months[slot - 1].$1) + 1;

  /// 1年ぶんの週の並び。過ぎた大会は記録から、これからはコーチの見込みから。
  List<_Slot> _weeks() {
    final out = List.filled(52, _Slot(s.junior ? Week.train : Week.rest));
    void band(int at, int weeks, Week w, Say title, Tier tier, Surface surface, {Stamp? stamp, bool goal = false}) {
      for (var i = 0; i < weeks; i++) {
        out[at + i] = _Slot(w, title: title, tier: tier, surface: surface, stamp: stamp, start: i == 0, goal: goal);
      }
    }

    for (var slot = 0; slot < s.months.length; slot++) {
      if (s.junior) {
        final (month, events) = s.months[slot];
        if (slot < s.slot) continue;
        out[kidWeek(month)] = _Slot(Week.event, title: Say('大会（${events.length}つから選ぶ）', 'Event (pick from ${events.length})'), tier: events.first.tier, surface: s.me.nation.home, goal: slot == s.slot);
        continue;
      }
      final picks = slot < s.slot ? const <Fair>[] : slot == s.slot ? widget.picks : s.draft(slot);
      final weeks = s.weeksAt(slot, practice: slot == s.slot ? widget.practice : null, picks: slot < s.slot ? null : picks);
      for (final (i, w) in weeks.indexed) {
        out[startOf(slot) + i] = _Slot(w);
      }
      for (final f in picks) {
        band(startOf(slot) + f.at, f.weeks, f == picks.last ? Week.event : Week.side, f.event.title, f.event.tier, f.event.surface, goal: slot == s.slot && f == picks.last);
      }
    }
    if (!s.junior) out[51] = const _Slot(Week.train);
    for (final l in s.log.where((l) => l.year == s.year)) {
      band(l.week, l.weeks, Week.event, l.title, l.tier, l.surface, stamp: l);
    }
    return out;
  }

  static const _dim = Color(0xff9fbdd6);

  Color _fill(_Slot w) => w.surface != null
      ? surfaceColor(w.surface!)
      : switch (w.week) { Week.train => const Color(0xff1d4263), Week.work => const Color(0xff4c5d6c), Week.event || Week.side => const Color(0xff2470ba), Week.rest => const Color(0x00000000) };

  /// 1か月ぶんの表。1行が1週間で、大会は帯で見せる。
  Widget _monthTable(List<_Slot> weeks) {
    final first = DateTime.utc(2026, _month), from = first.subtract(Duration(days: first.weekday - 1));
    final names = english ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S'] : const ['月', '火', '水', '木', '金', '土', '日'];
    return Column(children: [
      Row(children: [for (final n in names) Expanded(child: Text(n, textAlign: TextAlign.center, style: bold(13, _dim)))]),
      const SizedBox(height: 4),
      for (var d = from; d.isBefore(DateTime.utc(2026, _month + 1)); d = d.add(const Duration(days: 7))) _weekRow(weeks, d),
    ]);
  }

  Widget _weekRow(List<_Slot> weeks, DateTime monday) {
    final at = monday.difference(dayOf(0)).inDays ~/ 7, inside = at >= 0 && at < 52, w = inside ? weeks[at] : const _Slot(Week.rest);
    final now = at == _now, past = at < _now, slot = _slotOf(at);
    final name = switch (w.title) {
      final t? => w.start ? '$t' : tr('$t（2週目）', '$t (week 2)'),
      _ when !inside || !s.junior && at >= 52 - offWeeks && w.week == Week.rest => tr('オフ', 'Off-season'),
      _ => '${w.week.label}',
    };
    return Semantics(
      button: slot != null,
      label: '${dateOf(monday)} $name ${w.stamp?.result ?? ''}',
      excludeSemantics: true,
      onTap: slot == null ? null : () => _openWeek(at, slot),
      child: InkWell(
        key: ValueKey('week$at'),
        onTap: slot == null ? null : () => _openWeek(at, slot),
        child: Container(
          decoration: BoxDecoration(
            color: now ? const Color(0xff1a4f80) : null,
            border: const Border(top: BorderSide(color: Color(0x33ffffff))),
          ),
          padding: const EdgeInsets.only(top: 2, bottom: 5),
          child: Column(children: [
            Row(children: [
              for (var i = 0; i < 7; i++)
                if (monday.add(Duration(days: i)) case final d)
                  Expanded(child: Text('${d.day}', textAlign: TextAlign.center, style: digits(15, d.month == _month ? Colors.white : const Color(0x66ffffff)).copyWith(height: 1.3))),
            ]),
            Opacity(
              opacity: past && w.stamp == null ? .5 : 1,
              child: Container(
                height: 27,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: _fill(w),
                  borderRadius: BorderRadius.circular(3),
                  border: w.goal ? Border.all(color: Colors.white, width: 2) : null,
                ),
                child: Row(children: [
                  if (w.title != null && !s.junior) Padding(padding: const EdgeInsets.only(right: 6), child: Text(tierMark(w.tier!), style: bold(12, Colors.white).copyWith(height: 1.2))),
                  Expanded(
                    child: Text(name,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: w.title != null ? bold(13.5, Colors.white).copyWith(height: 1.2) : const TextStyle(fontSize: 13, height: 1.2, color: _dim)),
                  ),
                  if (w.stamp case final r?)
                    Text('${r.result}', style: bold(13.5, Colors.white).copyWith(height: 1.2))
                  else if (w.goal && w.start && !s.junior)
                    Text(tr('自分で戦う', 'You play'), style: bold(12, Colors.white).copyWith(height: 1.2)),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// その週が入る回。オフと17歳までは無い。
  int? _slotOf(int week) {
    if (s.junior || week < 0) return null;
    for (var i = 0; i < weeksIn.length; i++) {
      if (week < startOf(i) + weeksIn[i]) return i;
    }
    return null;
  }

  List<int> _weeksIn(int month) => [for (var w = 0; w < 52; w++) if (dayOf(w).month == month) w];

  /// 12か月を1画面で。マス1つが1週間。
  Widget _yearTable(List<_Slot> weeks) => Column(children: [
        for (var m = 1; m <= 12; m++)
          InkWell(
            key: ValueKey('month$m'),
            onTap: () => setState(() {
              _month = m;
              _year = false;
            }),
            child: Container(
              color: m == dayOf(_now).month ? const Color(0xff1a4f80) : null,
              padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
              child: Row(children: [
                SizedBox(width: 44, child: Text('${monthName(m)}', style: bold(15, Colors.white))),
                for (final at in _weeksIn(m)) Expanded(child: _yearBox(weeks[at], at < _now)),
                if (_weeksIn(m).length < 5) const Expanded(child: SizedBox()),
              ]),
            ),
          ),
      ]);

  Widget _yearBox(_Slot w, bool past) => Opacity(
        opacity: past ? .65 : 1,
        child: Container(
          height: 32,
          margin: const EdgeInsets.only(right: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _fill(w),
            border: w.goal
                ? Border.all(color: Colors.white, width: 2)
                : w.week == Week.rest && w.title == null
                    ? Border.all(color: const Color(0xff3d6385))
                    : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(w.tier != null ? tierMark(w.tier!) : '${w.week.label}', style: w.tier != null ? bold(13, Colors.white) : const TextStyle(fontSize: 13, color: _dim)),
          ),
        ),
      );

  /// その週に開かれる大会の一覧。いまの回なら、予定に入れたり外したりできる。
  void _openWeek(int at, int slot) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: paperColor,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(),
        builder: (context) => StatefulBuilder(builder: (context, redraw) {
          final week = at - startOf(slot), here = slot == s.slot && widget.onPick != null, picks = widget.picks, room = mostSides(slot) - max(0, picks.length - 1);
          final list = [
            for (final f in s.fairs(slot))
              if (f.at <= week && week < f.end && s.fits(f.event)) f,
          ]..sort((a, b) => b.event.tier.index - a.event.tier.index);
          final from = dateOf(dayOf(at)), to = dateOf(dayOf(at).add(const Duration(days: 6)));
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .78),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                  Text(tr('$from〜$toの大会', 'Events, $from to $to'), style: bold(20)),
                  Text(
                      slot < s.slot
                          ? tr('もう終わった週', 'This week is over')
                          : !here
                              ? tr('この時期が来たら、予定に入れられる', 'You can plan this when the time comes')
                              : widget.practice == Practice.rest
                                  ? tr('休むと決めた回は、出られる大会は1つだけ', 'While resting, you can enter just one event')
                                  : room > 0
                                      ? tr('合間の大会は、あと$roomつ入れられる', 'Room for $room more extra ${room == 1 ? 'event' : 'events'}')
                                      : tr('合間の大会は、これでいっぱい', 'No room for more extra events'),
                      style: const TextStyle(fontSize: 14, color: subColor, height: 1.5)),
                  const SizedBox(height: 10),
                  for (final f in list) _FairCard(s, f, here: here, picked: here && picks.contains(f), last: here && picks.lastOrNull == f, onTap: !here ? null : _change(f, () => redraw(() {}))),
                ]),
              ),
            ),
          );
        }),
      );

  /// 入れる・外す。できないときは null。
  VoidCallback? _change(Fair f, VoidCallback redraw) {
    final picks = widget.picks, on = picks.contains(f);
    final next = on ? [for (final p in picks) if (p != f) p] : s.pick(widget.practice == Practice.rest ? const [] : picks, f);
    // 最後の1つが、自分で戦う大会になる
    if (next.isNotEmpty && (!s.canEnter(next.last.event) || !s.canPay(next.last.event))) return null;
    if (!on && (!s.canEnter(f.event) || next.length - 1 > mostSides(s.slot))) return null;
    return () {
      widget.onPick!(next);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) redraw();
      });
    };
  }

  @override
  Widget build(BuildContext context) {
    final weeks = _weeks();
    int count(bool Function(_Slot) f) => weeks.where(f).length;
    Widget total(String name, int n, String unit) => Padding(
          padding: const EdgeInsets.only(right: 18),
          child: Text.rich(TextSpan(text: '$name ', children: [TextSpan(text: '$n', style: digits(25, Colors.white)), TextSpan(text: unit)]), style: const TextStyle(fontSize: 14)),
        );
    Widget tab(String name, bool year) => Semantics(
          button: true,
          selected: year == _year,
          child: Material(
            color: year == _year ? Colors.white : const Color(0x24ffffff),
            child: InkWell(
              onTap: () => setState(() => _year = year),
              child: Container(width: 62, height: 44, alignment: Alignment.center, child: Text(name, style: bold(15, year == _year ? inkColor : Colors.white))),
            ),
          ),
        );
    Widget turn(String tip, int by, IconData icon) => IconButton(
          tooltip: tip,
          onPressed: _month + by < 1 || _month + by > 12 ? null : () => setState(() => _month += by),
          color: Colors.white,
          disabledColor: const Color(0x55ffffff),
          icon: Icon(icon),
        );
    return poster(
      key: ValueKey('calendar${s.now}'),
      back: const [ColoredBox(color: deepColor)],
      top: Row(children: [
        RoundBack(widget.onBack),
        const SizedBox(width: 10),
        Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(tr('${s.age}歳の予定', 'Your plan at ${s.age}'), style: bold(22, Colors.white)))),
        const SizedBox(width: 8),
        tab(tr('月', 'Month'), false),
        tab(tr('1年', 'Year'), true),
      ]),
      bottom: [
        if (_year) ...[
          Wrap(children: [
            total(tr('大会', 'Events'), count((w) => w.title != null && w.start), ''),
            total(tr('練習', 'Training'), count((w) => w.week == Week.train), tr('週', ' wk')),
            total(tr('休み', 'Rest'), count((w) => w.week == Week.rest), tr('週', ' wk')),
          ]),
          const SizedBox(height: 6),
          _yearTable(weeks),
        ] else ...[
          Row(children: [
            turn(tr('前の月', 'Previous month'), -1, Icons.chevron_left),
            Expanded(child: Text('${monthName(_month)}', textAlign: TextAlign.center, style: bold(24, Colors.white))),
            turn(tr('次の月', 'Next month'), 1, Icons.chevron_right),
          ]),
          _monthTable(weeks),
        ],
        const SizedBox(height: 10),
        Wrap(alignment: WrapAlignment.center, children: [
          for (final f in Surface.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 13, height: 13, color: surfaceColor(f)), const SizedBox(width: 5), Text('${f.label}', style: const TextStyle(fontSize: 13))]),
            ),
        ]),
        const SizedBox(height: 6),
        Text(
            s.junior
                ? tr('大会までは、毎日コートに通う。', 'Until the event, you train every day.')
                : _year
                    ? tr('1マスが1週間。先の予定は見込みで、その時期が来たら変えられる。', 'One box is one week. Later plans are a guess you can change when the time comes.')
                    : tr('週を押すと、その週の大会が見られる。白い枠が、自分で戦う大会。', 'Tap a week to see its events. The white frame marks the one you play yourself.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, height: 1.45)),
        const SizedBox(height: 12),
        NextButton(tr('戻る', 'Back'), widget.onBack),
      ],
    );
  }
}

/// 週の一覧の1枚。
class _FairCard extends StatelessWidget {
  const _FairCard(this.s, this.f, {required this.here, required this.picked, required this.last, this.onTap});
  final Season s;
  final Fair f;
  final bool here, picked, last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final e = f.event, was = s.lastTime(e), done = s.log.where((l) => l.year == s.year && l.title.ja == e.title.ja).firstOrNull;
    final dot = tr('・', ' · ');
    final enter = e.tier == Tier.finals
        ? tr('今年の上位8人だけ', 'Top eight of the year only')
        : s.inMain(e)
            ? tr('本戦から出られる', 'Straight into the main draw')
            : s.canEnter(e)
                ? s.sideOpen(e)
                    ? tr('合間なら本戦から。最後の1つなら予選から', 'Main draw as an extra, qualifying as your main event')
                    : tr('予選から。入れると、このあとの大会は外れる', 'Via qualifying. Adding it drops later events')
                : tr('${e.tier.qualifyingRank}位以内で、予選に出られる', 'Qualifying opens at No. ${e.tier.qualifyingRank}');
    const line = TextStyle(fontSize: 13, height: 1.45);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, border: Border(left: BorderSide(color: surfaceColor(e.surface), width: 6))),
      padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(['${e.tier.label}', '${e.surface.label}', if (f.weeks > 1) tr('2週間', '2 weeks'), e.far ? tr('遠い', 'far') : tr('近い', 'near')].join(dot), style: line.copyWith(color: subColor)),
            Text('${e.title}', style: bold(17)),
            Text(done != null ? tr('結果：${done.result}（+${done.points}点）', 'Result: ${done.result} (+${done.points} pts)') : enter, style: line),
            Text(
                [
                  tr('優勝 ${e.tier.points.last}点', 'Win: ${e.tier.points.last} pts'),
                  '\$${picked && !last ? Season.sideCost(e) : s.costOf(e)}',
                  if (was != null) tr('去年 ${was.result}（${was.points}点）', 'Last year: ${was.result} (${was.points} pts)'),
                ].join(dot),
                style: line),
            if (done == null && e == peakOf(f.slot) && s.mustPlay(e)) Text(tr('出る義務がある。休むと0点が1年残る', 'Required. Skipping leaves a zero for a year'), style: bold(13, redColor)),
            if (last) Text(tr('自分で戦う大会', 'The one you play yourself'), style: bold(13, blueColor)),
          ]),
        ),
        if (here) ...[
          const SizedBox(width: 8),
          FilledButton(
            key: ValueKey('fair${e.title.ja}'),
            style: FilledButton.styleFrom(minimumSize: const Size(74, 48), padding: const EdgeInsets.symmetric(horizontal: 8), backgroundColor: picked ? lineColor : blueColor),
            onPressed: onTap,
            child: Text(picked ? tr('外す', 'Remove') : tr('入れる', 'Add'), style: bold(15, onTap == null ? subColor : picked ? inkColor : Colors.white)),
          ),
        ],
      ]),
    );
  }
}
