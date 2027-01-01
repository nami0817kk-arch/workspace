import 'dart:math';

import 'package:flutter/material.dart' hide Step, Text;

import 'flair.dart';
import 'game/life.dart';
import 'grew.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';
import 'waza.dart';
import 'wrap.dart';

/// 点を振る画面。上の札で分野か技を選び、能力ごとのつまみを動かす。決めるまでは、何度でも戻せる。
class SpendScreen extends StatefulWidget {
  const SpendScreen(this.life, {super.key, this.area = Area.far});
  final Life life;

  /// はじめに開く分野。null なら技。
  final Area? area;

  @override
  State<SpendScreen> createState() => _SpendScreenState();
}

class _SpendScreenState extends State<SpendScreen> {
  Life get life => widget.life;
  late Area? _area = widget.area;
  var _add = List.filled(36, 0);
  final _arts = <String, int>{};

  @override
  void initState() {
    super.initState();
    life.guided.add(Guide.points); // ここを開いたら、点の案内は済み
  }

  int get _left => life.pts - life.priceOf(_add) - life.artPrice(_arts);
  int get _wide => life.room - life.weightOf(_add);
  int _now(Part p) => life.at(p) + _add[p.index];
  bool _canUp(Part p) => _now(p) < life.limit && life.costOf(p, _now(p)) <= _left && Life.weightAt(_now(p)) <= _wide;
  bool get _touched => _add.any((n) => n > 0) || _arts.values.any((n) => n > 0);

  /// [to] まで動かす。点か、伸ばせる量か、上限が足りなければ、そこで止まる。今の値より下へは行かない。
  void _move(Part p, int to) => setState(() {
        while (_now(p) > max(to, life.at(p))) {
          _add[p.index]--;
        }
        while (_now(p) < to && _canUp(p)) {
          _add[p.index]++;
        }
      });

  void _auto([Area? a]) => setState(() => _add = life.suggest(life.pts - life.artPrice(_arts), a, _add));

  void _done() {
    final had = [...life.skills], arts = {for (final MapEntry(:key, :value) in _arts.entries) if (value > 0) key: value};
    life.spend(_add, arts);
    Save.update(life);
    final nav = Navigator.of(context);
    nav.pop();
    if (_touched) showSpent(nav.context, life, had, arts.keys.toList());
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // 見出しと分野の札は、流しても見えたまま
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(spendTitle, style: title(23))),
                  Text(ptsLeft(_left), style: bold(20, gold)),
                ]),
                Row(children: [
                  Expanded(child: Text('$capHeading　${capLeft(_wide)}', style: small)),
                  if (_touched) _small(spendBack, () => setState(() {
                        _add = List.filled(36, 0);
                        _arts.clear();
                      })),
                  _small(spendAll, _auto),
                ]),
                for (final row in const [[Area.far, Area.straight, Area.short, Area.putt], [Area.field, Area.body, null]])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(spacing: 6, children: [for (final a in row) Expanded(child: _tab(a))]),
                  ),
              ]),
            ),
            Expanded(
              child: ListView(key: ValueKey(_area), padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), children: [
                if (_area case final a?) for (final p in a.parts) _row(p) else ...[const Text(artsHow, style: small), for (final w in wazas) _art(w)],
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Row(spacing: 8, children: [
                IconButton(onPressed: () => Navigator.of(context).pop(), tooltip: backLabel, icon: const Icon(Icons.arrow_back, color: turf)),
                if (_area case final a?)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 54), padding: const EdgeInsets.symmetric(horizontal: 12)),
                    onPressed: () => _auto(a),
                    child: Text(spendAuto, textAlign: TextAlign.center, style: bold(13, turf)),
                  ),
                Expanded(child: FilledButton(onPressed: _done, child: FittedBox(child: Text(_left < 20 ? spendDone : spendKeep)))),
              ]),
            ),
          ]),
        ),
      );

  Widget _small(String label, VoidCallback act) => TextButton(style: TextButton.styleFrom(visualDensity: VisualDensity.compact), onPressed: act, child: Text(label, style: bold(14, turf)));

  Widget _tab(Area? a) {
    final on = a == null ? _arts.values.any((n) => n > 0) : a.parts.any((p) => _add[p.index] > 0);
    // 振っている途中の値で、段も変わる
    final grade = a == null ? 0 : Life.gradeOf(Life.scoreAt((a.parts.fold(0, (n, p) => n + _now(p)) / 6).round()));
    return Panel(
      selected: a == _area,
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
      onTap: () => setState(() => _area = a),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 4, children: [
          Text(a == null ? artsTab : areaTexts[a.index], style: bold(14, on ? gold : navy)),
          a == null ? const SizedBox(height: 20) : GradeBadge(gradeMarks[grade], grade, size: 20),
        ]),
      ),
    );
  }

  Widget _knob(IconData icon, String label, VoidCallback? act) => Semantics(
        button: true,
        enabled: act != null,
        label: label,
        child: InkResponse(onTap: act, child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, size: 30, color: act != null ? turf : const Color(0xffcfc9b6)))),
      );

  Widget _row(Part p) {
    final at = life.at(p), n = _now(p), up = n > at, full = n >= life.limit, name = partTexts[p.index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Panel(
        selected: up,
        padding: const EdgeInsets.fromLTRB(12, 5, 6, 2),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('${talentMarks[life.talents[p.index]]} $name', maxLines: 1, overflow: TextOverflow.ellipsis, style: bold(14.5))),
            Text(up ? '${Life.scoreAt(at)}→${Life.scoreAt(n)}' : '${Life.scoreAt(n)}', style: bold(18, up ? gold : ink)),
            const SizedBox(width: 6),
          ]),
          Text(effectFrom(life, p, at, n), maxLines: 1, overflow: TextOverflow.ellipsis, style: small.copyWith(fontSize: 12, color: up ? ink : sub)),
          Row(children: [
            _knob(Icons.remove_circle_outline, '$name −', up ? () => _move(p, n - 1) : null),
            Expanded(
              child: SliderTheme(
                data: const SliderThemeData(trackHeight: 8, activeTrackColor: turf, inactiveTrackColor: Color(0xffe9e2cd), thumbColor: gold, overlayShape: RoundSliderOverlayShape(overlayRadius: 16), showValueIndicator: ShowValueIndicator.never),
                child: Slider(
                  value: n.toDouble(),
                  max: Life.top.toDouble(),
                  semanticFormatterCallback: (v) => '$name ${Life.scoreAt(v.round())}',
                  onChanged: (v) => _move(p, v.round()),
                ),
              ),
            ),
            _knob(Icons.add_circle, '$name ＋', _canUp(p) ? () => _move(p, n + 1) : null),
          ]),
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 3),
            child: Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(!full ? costText(life.costOf(p, n)) : n >= Life.top ? talentFull : limitText, style: bold(12, full ? gold : turf)),
              if (life.helped(p)) const Tag(guestFit, clay),
              if (life.gifts.any((t) => t.area == p.area || t.fit.contains(p))) const Tag(traitFit, navy),
              if (life.suitsNext(p)) const Tag(needNext, gold) else if (life.aims(p)) const Tag(flairTag, turf),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _art(String id) {
    final had = life.waza[id] ?? 0, up = _arts[id] ?? 0, n = had + up, cost = n < Life.artCost.length ? Life.artCost[n] : null;
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Panel(
        selected: up > 0,
        padding: const EdgeInsets.fromLTRB(12, 7, 4, 7),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              WazaLine(id, max(1, n), tag: n == 0 ? wazaNone : null),
              if (cost != null) Text(artCostText(cost, n > 0), style: bold(12, turf)),
            ]),
          ),
          _knob(Icons.remove_circle_outline, '${wazaTexts[id]!.$1} −', up > 0 ? () => setState(() => _arts[id] = up - 1) : null),
          _knob(Icons.add_circle, '${wazaTexts[id]!.$1} ＋', cost != null && cost <= _left ? () => setState(() => _arts[id] = up + 1) : null),
        ]),
      ),
    );
  }
}

/// 振り終えたあとの、まとめ。上がった能力と、届いた節目。
Future<void> showSpent(BuildContext context, Life life, List<int> had, List<String> arts) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: paper,
      isScrollControlled: true,
      constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .8),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
            Text(spentTitle, style: title(24)),
            Flexible(
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final id in arts) Text(wazaLearned(wazaTexts[id]!.$1, life.waza[id] == 2), style: bold(16, gold)),
                  for (final a in Area.values) if (RankUp.of(life, a)) RankUp(life, a),
                  for (final (p, c) in life.reached) Learned(p, c),
                  for (final id in life.freshFlair) FlairUp(life, id),
                  if (grewFrom(life, had) case final t when t.isNotEmpty) Items(t, bold(15, turf)),
                ]),
              ),
            ),
            FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text(continueLabel)),
          ]),
        ),
      ),
    );

/// 残っている点の札。押すと、振る画面が開く。
class PointsPanel extends StatelessWidget {
  const PointsPanel(this.life, {super.key, required this.changed});
  final Life life;
  final VoidCallback changed;

  @override
  Widget build(BuildContext context) => Panel(
        selected: true,
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 9),
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SpendScreen(life)));
          changed();
        },
        child: Row(children: [
          Expanded(child: Text(ptsHave(life.pts), style: bold(14))),
          Text(spendTitle, style: bold(14, turf)),
          const Icon(Icons.chevron_right, size: 20, color: turf),
        ]),
      );
}
