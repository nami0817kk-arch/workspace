import 'dart:math';

import 'package:flutter/material.dart';

import 'cast.dart';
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
                          Week.train => const Color(0xff3e6a80),
                          Week.side => const Color(0xffb7cbc3),
                          Week.event => Colors.white,
                          Week.work => const Color(0xff5d6669),
                        },
                        border: weeks[i] == Week.rest ? Border.all(color: const Color(0xff98a2a3), width: 1.5) : null,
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

/// 見込み（`Season.oddsOf`）の言葉と色。
(String, Color) oddsWord(int v) => switch (v) { 1 => (tr('有利', 'favored'), blueColor), 0 => (tr('五分', 'even'), inkColor), _ => (tr('不利', 'underdog'), redColor) };

/// コートの色。帯に使う。
Color surfaceColor(Surface s) => switch (s) { Surface.hard => const Color(0xff3e6a80), Surface.clay => const Color(0xffa0583a), Surface.grass => const Color(0xff4a7350) };

/// 大会の土地の絵（`cal_*`。場所の絵を横長に切り出したもの）。
String fairArt(Event e) => e.trait == Trait.indoor
    ? 'cal_indoor'
    : e.tier.grand || e.tier == Tier.slamJr
        ? 'cal_city_${e.surface.name}'
        : switch ((e.trait, e.surface)) {
            (Trait.altitude, Surface.clay) => 'cal_altitude',
            (Trait.heat, Surface.hard) => 'cal_heat',
            (Trait.wind, Surface.hard) => 'cal_wind',
            _ => 'cal_${e.tier.big && e.tier != Tier.t250 ? 'tour' : 'field'}_${e.surface.name}',
          };

/// 画面の上に敷く土地の絵。[from] から下は地の色に溶ける。[high] は画面の高さに対する割合。
Widget landTop(String picture, double high, {double from = .2}) => ColoredBox(
      color: deepColor,
      child: Align(
        alignment: Alignment.topCenter,
        child: FractionallySizedBox(
          heightFactor: high,
          widthFactor: 1,
          child: Stack(fit: StackFit.expand, children: [
            AnimatedSwitcher(duration: const Duration(milliseconds: 350), child: Push(art(picture), key: ValueKey(picture))),
            shade(from < .5 ? .45 : .2),
            sink(deepColor, from, 1),
          ]),
        ),
      ),
    );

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
  const _Slot(this.week, {this.title, this.tier, this.surface, this.stamp, this.event, this.start = true, this.goal = false});
  final Week week;
  final Say? title;
  final Tier? tier;
  final Surface? surface;
  final Stamp? stamp;
  final Event? event;
  final bool start, goal;

  bool get grand => tier == Tier.slam || tier == Tier.finals;
  bool get won => stamp?.won ?? false;
}

/// 予定の画面。月の表と1年の表を切り替え、週を押すとその週の大会が見られる。
class CalendarView extends StatefulWidget {
  const CalendarView(this.s, {super.key, required this.picks, this.onPick, required this.onBack});
  final Season s;

  /// いまの回の予定。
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

  int _kidStart(int slot) => slot == 0 ? max(0, kidWeek(s.months[0].$1) - 2) : kidWeek(s.months[slot - 1].$1) + 1;

  /// 1年ぶんの週の並び。過ぎた大会は記録から、これからはコーチの見込みから。
  List<_Slot> _weeks() {
    final out = List.filled(52, _Slot(s.junior ? Week.train : Week.rest));
    void band(int at, int weeks, Week w, Say title, Tier tier, Surface surface, {Stamp? stamp, Event? event, bool goal = false}) {
      for (var i = 0; i < weeks; i++) {
        out[at + i] = _Slot(w, title: title, tier: tier, surface: surface, stamp: stamp, event: event, start: i == 0, goal: goal);
      }
    }

    for (var slot = 0; slot < s.months.length; slot++) {
      if (s.junior) {
        final (month, events) = s.months[slot];
        if (slot < s.slot) continue;
        out[kidWeek(month)] = _Slot(Week.event, title: Say('大会（${events.length}つから選ぶ）', 'Event (pick from ${events.length})'), tier: events.first.tier, surface: s.me.nation.home, event: events.last, goal: slot == s.slot);
        continue;
      }
      final picks = slot < s.slot ? const <Fair>[] : slot == s.slot ? widget.picks : s.draft(slot);
      final weeks = s.weeksAt(slot, picks: slot < s.slot ? null : picks);
      for (final (i, w) in weeks.indexed) {
        out[startOf(slot) + i] = _Slot(w);
      }
      for (final f in picks) {
        band(startOf(slot) + f.at, f.weeks, f == picks.last ? Week.event : Week.side, f.event.title, f.event.tier, f.event.surface, event: f.event, goal: slot == s.slot && f == picks.last);
      }
    }
    if (!s.junior) out[51] = const _Slot(Week.train);
    for (final l in s.log.where((l) => l.year == s.year)) {
      band(l.week, l.weeks, Week.event, l.title, l.tier, l.surface, stamp: l, event: switch (_slotOf(l.week)) { final i? => s.fairs(i).where((f) => f.event.title.ja == l.title.ja).firstOrNull?.event, _ => null });
    }
    return out;
  }

  static const _dim = subColor;

  Color _fill(_Slot w) => w.grand
      ? deepColor
      : w.surface != null
      ? surfaceColor(w.surface!)
      : switch (w.week) { Week.train => const Color(0xffcdd2cb), Week.work => const Color(0xffb4b9b6), Week.event || Week.side => const Color(0xff3e6a80), Week.rest => const Color(0x00000000) };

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
        key: ValueKey('day$at'),
        onTap: slot == null
            ? null
            : () {
                // 月の一覧を閉じてから
                Navigator.pop(context);
                _openWeek(at, slot);
              },
        child: Container(
          decoration: BoxDecoration(
            color: now ? Colors.white : null,
            border: const Border(top: BorderSide(color: lineColor)),
          ),
          padding: const EdgeInsets.only(top: 2, bottom: 5),
          child: Column(children: [
            Row(children: [
              for (var i = 0; i < 7; i++)
                if (monday.add(Duration(days: i)) case final d)
                  Expanded(child: Text('${d.day}', textAlign: TextAlign.center, style: digits(15, d.month == _month ? inkColor : const Color(0xffb4b9b6)).copyWith(height: 1.3))),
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
                  border: w.goal ? Border.all(color: sunColor, width: 2) : null,
                ),
                child: Row(children: [
                  if (w.title != null && !s.junior)
                    Container(
                      margin: const EdgeInsets.only(right: 7),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      color: const Color(0x33ffffff),
                      child: Text(tierMark(w.tier!), style: bold(12, Colors.white).copyWith(height: 1.4)),
                    ),
                  Expanded(
                    child: Text(name,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: w.title != null ? bold(13.5, Colors.white).copyWith(height: 1.2) : const TextStyle(fontSize: 13, height: 1.2, color: _dim)),
                  ),
                  if (w.won) const Padding(padding: EdgeInsets.only(right: 3), child: Icon(Icons.emoji_events, size: 17, color: Colors.white)),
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
            onTap: () => _openMonth(m, weeks),
            child: Container(
              color: m == dayOf(_now).month ? Colors.white : null,
              padding: const EdgeInsets.symmetric(vertical: 1.5, horizontal: 4),
              child: Row(children: [
                SizedBox(width: 44, child: Text('${monthName(m)}', style: thick(12.5))),
                for (final (w, n, at) in _bands(weeks, _weeksIn(m))) Expanded(flex: n, child: _yearBox(w, n, at < _now)),
                if (_weeksIn(m).length < 5) const Expanded(child: SizedBox()),
              ]),
            ),
          ),
      ]);

  /// 2週続く大会を1つの帯にまとめる。（週, 続く数, 始まりの週）
  List<(_Slot, int, int)> _bands(List<_Slot> weeks, List<int> month) {
    final out = <(_Slot, int, int)>[];
    for (final at in month) {
      final w = weeks[at];
      if (w.title != null && !w.start && out.isNotEmpty) {
        final (first, n, from) = out.removeLast();
        out.add((first, n + 1, from));
      } else {
        out.add((w, 1, at));
      }
    }
    return out;
  }

  /// 練習と休みは色だけにして、大会を立たせる。4大大会は白。
  Widget _yearBox(_Slot w, int n, bool past) {
    const ink = Colors.white;
    return Semantics(
      label: w.tier == null ? '${w.week.label}' : '${w.title} ${w.stamp?.result ?? ''}',
      excludeSemantics: true,
      child: Container(
        height: 25,
        margin: const EdgeInsets.only(right: 2),
        padding: const EdgeInsets.symmetric(horizontal: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: w.tier != null && past && !w.won && !w.grand ? Color.lerp(_fill(w), paperColor, .35) : _fill(w),
          border: w.goal
              ? Border.all(color: sunColor, width: 2.5)
              : w.week == Week.rest && w.title == null
                  ? Border.all(color: lineColor)
                  : null,
        ),
        child: w.tier == null
            ? null
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (w.won) Icon(Icons.emoji_events, size: 14, color: ink),
                  Text(
                      w.grand && w.stamp != null
                          ? '${w.stamp!.result}'
                          : w.tier == Tier.slam && n > 1
                              ? '${w.tier!.label}'
                              : tierMark(w.tier!),
                      style: bold(12.5, ink)),
                ]),
              ),
      ),
    );
  }

  void _openMonth(int month, List<_Slot> weeks) {
    _month = month;
    sheet(context, '${monthName(month)}', (_) => [_monthTable(weeks)]);
  }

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
          final tips = s.draft(slot);
          final from = dateOf(dayOf(at)), to = dateOf(dayOf(at).add(const Duration(days: 6)));
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .78),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                  Text(tr('$from〜$toの大会', 'Events, $from to $to'), style: bold(16)),
                  Text(
                      slot < s.slot
                          ? tr('もう終わった週', 'This week is over')
                          : !here
                              ? tr('この時期が来たら、予定に入れられる', 'You can plan this when the time comes')
                                  : room > 0
                                      ? tr('合間の大会は、あと$roomつ入れられる', 'Room for $room more extra ${room == 1 ? 'event' : 'events'}')
                                      : tr('合間の大会は、これでいっぱい', 'No room for more extra events'),
                      style: const TextStyle(fontSize: 12, color: subColor, height: 1.5)),
                  const SizedBox(height: 10),
                  for (final f in list) _FairCard(s, f, here: here, picked: here && picks.contains(f), last: here && picks.lastOrNull == f, tip: tips.contains(f) && slot >= s.slot ? s.adviceFor(f, tips.last) : null, onTap: !here ? null : _change(f, () => redraw(() {}))),
                ]),
              ),
            ),
          );
        }),
      );

  /// 入れる・外す。できないときは null。
  VoidCallback? _change(Fair f, VoidCallback redraw) {
    final picks = widget.picks, on = picks.contains(f);
    final next = on ? [for (final p in picks) if (p != f) p] : s.pick(picks, f);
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

  /// 合間の大会の候補。いま入れている大会と、コーチのすすめ。
  /// 外したものも、開いている間は並べておく。
  final _seen = <Fair>{};
  List<Fair> get _offers {
    if (s.junior || widget.onPick == null) return const [];
    final goal = widget.picks.lastOrNull;
    _seen.addAll([...widget.picks.take(max(0, widget.picks.length - 1)), ...s.draft(s.slot, main: goal?.event, count: mostSides(s.slot))]);
    return [for (final f in _seen) if (goal == null || f != goal && f.end <= goal.at) f]..sort((a, b) => a.at == b.at ? a.event.tier.index - b.event.tier.index : a.at - b.at);
  }

  Widget _offer(Fair f, Fair? goal) {
    final e = f.event, on = widget.picks.contains(f) && f != goal, set = _change(f, () {});
    final (word, color) = oddsWord(s.oddsOf(e, e.tier.main.first));
    return Item('${e.title}',
        key: ValueKey('side${e.title.ja}'),
        strong: true,
        note: [tr('${f.at + 1}週目', 'Week ${f.at + 1}'), '${e.tier.label}', '${e.surface.label}', '\$${Season.sideCost(e)}', if (!e.tier.label.ja.contains('${e.tier.points.last}')) whole(tr('優勝${e.tier.points.last}点', 'win ${e.tier.points.last}'))].join(tr('・', ' · ')),
        onTap: set,
        tail: [
          Text(word, style: TextStyle(color: color)),
          Cell(on ? tr('出る', 'Going') : tr('出ない', 'Skip'), 46, strong: true, color: on ? blueColor : subColor),
          Icon(on ? Icons.check_box : Icons.check_box_outline_blank, size: 20, color: on ? blueColor : subColor),
        ]);
  }

  /// この回の週の並び。押すと、その週の大会の一覧。
  Widget _strip(List<_Slot> weeks) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          for (var i = 0; i < weeksIn[s.slot]; i++)
            if (weeks[_now + i] case final w)
              Expanded(
                child: Semantics(
                  button: true,
                  child: InkWell(
                    key: ValueKey('week${_now + i}'),
                    onTap: () => _openWeek(_now + i, s.slot),
                    child: Container(
                      height: 44,
                      margin: const EdgeInsets.only(right: 3),
                      color: w.goal ? deepColor : w.title != null ? surfaceColor(w.surface!) : w.week == Week.train ? const Color(0xffe0e3de) : const Color(0xffeceeea),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(children: [
                          Text(tr('${i + 1}週', 'Wk ${i + 1}'), style: TextStyle(fontSize: 11, height: 1.3, color: w.title != null ? Colors.white : subColor)),
                          Text(w.goal ? tr('大会', 'Event') : w.title != null ? tr('合間', 'Extra') : '${w.week.label}', style: thick(12, w.title != null ? Colors.white : inkColor)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final weeks = _weeks(), goal = widget.picks.lastOrNull, offers = _offers;
    int count(bool Function(_Slot) f) => weeks.where(f).length;
    // 去年の点が消える回
    final from = s.now - calendar.length;
    final fading = [
      for (var at = from; at <= from + 2; at++)
        if ([for (final (x, p) in s.results) if (x == at) p].fold(0, (a, b) => a + b) case final sum when sum > 0) (at, sum),
    ];
    return board(
      key: ValueKey('calendar${s.now}'),
      title: tr('予定', 'Plan'),
      onBack: widget.onBack,
      bottom: [NextButton(s.junior ? tr('戻る', 'Back') : tr('この予定で進む', 'Go with this plan'), widget.onBack)],
      children: [
        if (!s.junior) ...[
          Head(tr('自分で戦う大会', 'The event you play')),
          if (goal == null)
            Item(tr('まだ決めていない。下の週を押して選ぶ', 'Not set. Tap a week below to choose'))
          else
            Item('${goal.event.title}', strong: true, note: [tr('${goal.at + 1}週目', 'Week ${goal.at + 1}'), '${goal.event.tier.label}', '${goal.event.surface.label}', if (s.lastTime(goal.event) case final was?) tr('去年は${was.result}', 'last year: ${was.result}')].join(tr('・', ' · ')), tail: [
              if (oddsWord(s.oddsOf(goal.event, goal.event.tier.main.first)) case (final word, final color)) Text(word, style: thick(null, color)),
            ]),
          Head(tr('合間の大会', 'Extra events'), tr('空いている週 ${s.framesFor(goal?.event, widget.picks) ~/ 2}', 'free weeks: ${s.framesFor(goal?.event, widget.picks) ~/ 2}')),
          Builder(builder: (context) => Padding(padding: const EdgeInsets.only(top: 5), child: Text(tr('結果だけで進む。点とお金が増え、その週は練習できない。', 'Played for you. Each adds points and money, but you cannot train that week.'), style: smallOn(context)))),
          if (offers.isEmpty) Item(tr('この時期に、出られる合間の大会は無い', 'No extra events fit this time')),
          for (final f in offers) _offer(f, goal),
          Head(tr('この回の週', 'These weeks'), tr('押すと、ほかの大会も選べる', 'tap for more events')),
          _strip(weeks),
        ],
        Head(tr('1年の予定', 'Your year'), tr('大会 ${count((w) => w.title != null && w.start)}・練習 ${count((w) => w.week == Week.train)}週・休み ${count((w) => w.week == Week.rest)}週', '${count((w) => w.title != null && w.start)} events, ${count((w) => w.week == Week.train)} wk training, ${count((w) => w.week == Week.rest)} wk rest')),
        const SizedBox(height: 4),
        _yearTable(weeks),
        const SizedBox(height: 6),
        Wrap(runSpacing: 2, children: [
          for (final (name, color) in [
            for (final f in Surface.values) ('${f.label}', surfaceColor(f)),
            if (!s.junior) ('${Tier.slam.label}', deepColor),
            (tr('練習', 'Training'), const Color(0xffcdd2cb)),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 11, height: 11, color: color), const SizedBox(width: 4), Text(name, style: const TextStyle(fontSize: 11.5, color: subColor))]),
            ),
        ]),
        Builder(builder: (context) => Text(s.junior ? tr('大会までは、毎日コートに通う。', 'Until the event, you train every day.') : tr('月を押すと、くわしく見られる。先の予定は見込み。', 'Tap a month for details. Later plans are only a guess.'), style: smallOn(context))),
        if (!s.junior) ...[
          Head(tr('消える点', 'Points dropping off'), tr('いま ${s.points}点', 'now ${s.points} pts')),
          if (fading.isEmpty) Item(tr('しばらく、消える点は無い', 'None for a while')),
          for (final (at, p) in fading) Pair(at == s.now - calendar.length ? tr('この回で', 'This time') : tr('${monthName(calendar[(at + calendar.length) % calendar.length].$1)}に', 'In ${monthName(calendar[(at + calendar.length) % calendar.length].$1)}'), tr('−$p点', '−$p'), color: redColor),
        ],
      ],
    );
  }
}

/// 週の一覧の1つ。
class _FairCard extends StatelessWidget {
  const _FairCard(this.s, this.f, {required this.here, required this.picked, required this.last, this.tip, this.onTap});
  final Season s;
  final Fair f;
  final bool here, picked, last;
  final VoidCallback? onTap;

  /// コーチがすすめるわけ。
  final Say? tip;

  @override
  Widget build(BuildContext context) {
    final e = f.event, was = s.lastTime(e), done = s.log.where((l) => l.year == s.year && l.title.ja == e.title.ja).firstOrNull, dot = tr('・', ' · ');
    final enter = e.tier == Tier.finals
        ? tr('今年の上位8人だけ', 'Top eight of the year only')
        : s.inMain(e)
            ? tr('本戦から出られる', 'Straight into the main draw')
            : s.canEnter(e)
                ? s.sideOpen(e)
                    ? tr('合間なら本戦から、最後なら予選から', 'Main draw as an extra, qualifying as your main event')
                    : tr('予選から。入れると、このあとの大会は外れる', 'Via qualifying. Adding it drops later events')
                : tr('${e.tier.qualifyingRank}位以内で、予選に出られる', 'Qualifying opens at No. ${e.tier.qualifyingRank}');
    final small = smallOn(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(color: Colors.white, border: Border(left: BorderSide(color: surfaceColor(e.surface), width: 4))),
      padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${e.title}', style: thick(14)),
            Text(['${e.tier.label}', '${e.surface.label}', if (f.weeks > 1) tr('2週間', '2 weeks'), e.far ? tr('遠い', 'far') : tr('近い', 'near')].join(dot), style: small),
            if (tip case final t?) Text(s.coach == Coach.alone ? tr('おすすめ：$t', 'A good fit: $t') : tr('${s.nameOf(Who.coach)}のすすめ：$t', '${s.nameOf(Who.coach)}: $t'), style: thick(12, blueColor)),
            Text(done != null ? tr('結果：${done.result}（+${done.points}点）', 'Result: ${done.result} (+${done.points} pts)') : enter, style: small),
            Text(
                [
                  tr('優勝 ${e.tier.points.last}点', 'Win: ${e.tier.points.last} pts'),
                  '\$${picked && !last ? Season.sideCost(e) : s.costOf(e)}',
                  if (was != null) tr('去年 ${was.result}（${was.points}点）', 'Last year: ${was.result} (${was.points} pts)'),
                ].join(dot),
                style: small),
            if (done == null && e == peakOf(f.slot) && s.mustPlay(e)) Text(tr('出る義務がある。休むと0点が1年残る', 'Required. Skipping leaves a zero for a year'), style: thick(12, redColor)),
            if (last) Text(tr('自分で戦う大会', 'The one you play yourself'), style: thick(12, blueColor)),
          ]),
        ),
        if (here) ...[const SizedBox(width: 8), SizedBox(width: 74, child: Flat(picked ? tr('外す', 'Remove') : tr('入れる', 'Add'), onTap, key: ValueKey('fair${e.title.ja}'), on: picked))],
      ]),
    );
  }
}
