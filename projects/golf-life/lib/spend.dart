import 'package:flutter/material.dart' hide Text;

import 'game/life.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 点を振る。上の札で分野を選び、能力ごとに ＋ − で決める。[budget] は振れる点、[done] には能力ごとに上げる数が届く。
class SpendView extends StatefulWidget {
  const SpendView(this.life, {super.key, required this.heading, required this.budget, required this.done, this.note, this.warn = false, this.back, this.extra});
  final Life life;
  final String heading;
  final String? note;
  final bool warn;
  final int budget;
  final void Function(List<int> add) done;
  final VoidCallback? back;

  /// 見出しのすぐ下に置くもの（練習の3球）。
  final Widget? extra;

  @override
  State<SpendView> createState() => _SpendViewState();
}

class _SpendViewState extends State<SpendView> {
  Life get life => widget.life;
  var _area = Area.far;
  var _add = List.filled(36, 0);
  int get _left => widget.budget - life.priceOf(_add);
  int _now(Part p) => life.at(p) + _add[p.index];

  /// [by] だけ動かす。点が足りないか、上限なら、そこで止まる。
  void _move(Part p, int by) => setState(() {
        for (var i = 0; i < by.abs(); i++) {
          if (by < 0 ? _add[p.index] == 0 : _now(p) >= Life.top || life.costOf(p, _now(p)) > _left) return;
          _add[p.index] += by.sign;
        }
      });

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // 見出しと分野の札は、流しても見えたまま
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(widget.heading, style: title(23))),
              Text(ptsLeft(_left), style: bold(20, gold)),
            ]),
            Row(children: [
              Expanded(child: Text(widget.note ?? '', style: widget.warn ? bold(13, clay) : small)),
              TextButton(
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: () => setState(() => _add = life.suggest(widget.budget, null, _add)),
                child: Text(spendAll, style: bold(14, turf)),
              ),
            ]),
            ?widget.extra,
            for (final row in [Area.values.take(3), Area.values.skip(3)])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(spacing: 6, children: [
                  for (final a in row)
                    Expanded(
                      child: Panel(
                        selected: a == _area,
                        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                        onTap: () => setState(() => _area = a),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 5, children: [
                          Text(areaTexts[a.index], style: bold(14, a.parts.any((p) => _add[p.index] > 0) ? gold : navy)),
                          GradeBadge(gradeMarks[Life.gradeOf(life.areaOf(a))], Life.gradeOf(life.areaOf(a)), size: 20),
                        ]),
                      ),
                    ),
                ]),
              ),
          ]),
        ),
        Expanded(child: ListView(key: ValueKey(_area), padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), children: [for (final p in _area.parts) _row(p)])),
        SafeArea(
          top: false,
          bottom: widget.back == null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(spacing: 8, children: [
              if (widget.back case final back?) IconButton(onPressed: back, tooltip: backLabel, icon: const Icon(Icons.arrow_back, color: turf)),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 54), padding: const EdgeInsets.symmetric(horizontal: 12)),
                onPressed: () => setState(() => _add = life.suggest(widget.budget, _area, _add)),
                child: Text(spendAuto, textAlign: TextAlign.center, style: bold(13, turf)),
              ),
              Expanded(child: FilledButton(onPressed: () => widget.done(_add), child: FittedBox(child: Text(_left < 20 ? spendDone : spendKeep)))),
            ]),
          ),
        ),
      ]);

  Widget _row(Part p) {
    final up = _add[p.index], n = _now(p), full = n >= Life.top, cost = life.costOf(p, n);
    Widget knob(IconData icon, int by, bool on, String label) => Semantics(
          button: true,
          enabled: on,
          label: '${partTexts[p.index]} $label',
          child: InkResponse(
            onTap: on ? () => _move(p, by) : null,
            onLongPress: on ? () => _move(p, by * 5) : null,
            child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, size: 32, color: on ? turf : const Color(0xffcfc9b6))),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Panel(
        selected: up > 0,
        padding: const EdgeInsets.fromLTRB(12, 5, 4, 5),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text('${talentMarks[life.talents[p.index]]} ${partTexts[p.index]}', maxLines: 1, overflow: TextOverflow.ellipsis, style: bold(14))),
                const SizedBox(width: 6),
                Text('${Life.scoreAt(n)}', style: bold(16, up > 0 ? gold : ink)),
              ]),
              Text(partEffect(life, p, n), maxLines: 1, overflow: TextOverflow.ellipsis, style: small.copyWith(fontSize: 12)),
              Row(children: [
                Text(full ? talentFull : costText(cost), style: bold(12, full ? gold : turf)),
                if (life.suitsNext(p)) ...[const SizedBox(width: 6), const Tag(needNext, gold)] else if (life.aims(p)) ...[const SizedBox(width: 6), const Tag(flairTag, turf)],
              ]),
            ]),
          ),
          knob(Icons.remove_circle_outline, -1, up > 0, '−'),
          knob(Icons.add_circle, 1, !full && cost <= _left, '＋'),
        ]),
      ),
    );
  }
}

/// ためておいた点を振る画面。ホーム・自分の札・大会のあとから開く。
class SpendScreen extends StatelessWidget {
  const SpendScreen(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) => PageFrame(
        child: SafeArea(
          bottom: false,
          child: SpendView(
            life,
            heading: spendTitle,
            note: spendHow,
            budget: life.pts,
            back: () => Navigator.of(context).pop(),
            done: (add) {
              life.spend(add);
              Save.update(life);
              Navigator.of(context).pop();
            },
          ),
        ),
      );
}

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
