import 'package:flutter/material.dart';

import 'calendar_view.dart';
import 'cast.dart';
import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';

/// 決めた練習の、4〜5秒の場面。終わるか画面を押すと、ひとことと成果が出る。
class LessonView extends StatefulWidget {
  const LessonView(this.lesson, {super.key, required this.venue, required this.drill, required this.art, required this.gains, this.honed = const [], this.noa = false, this.strip = true, required this.onDone});
  final Lesson lesson;
  final Map<String, Object> venue;
  final String drill, art;
  final List<Gain> gains, honed;

  /// ノアもコートにいる。
  final bool noa;

  /// 週が過ぎる帯を出すか。このあと大会まで進む場面があるときは出さない。
  final bool strip;
  final VoidCallback onDone;

  @override
  State<LessonView> createState() => _LessonViewState();
}

class _LessonViewState extends State<LessonView> {
  final _stage = Stage.instance;
  bool _over = false;

  @override
  void initState() {
    super.initState();
    _stage
        .lesson(this, {'kind': 'lesson', 'surface': Surface.hard.name, 'venue': widget.venue, 'drill': widget.drill, 'noa': widget.noa, 'day': widget.lesson.day.name})
        .then((_) => _finish());
  }

  @override
  void dispose() {
    _stage.stop(this);
    super.dispose();
  }

  void _finish() {
    if (mounted && !_over) setState(() => _over = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lesson;
    final head = switch (l.day) {
      Day.grasp => tr('つかんだ！', 'It clicked!'),
      Day.through => tr('壁を越えた！', 'Breakthrough!'),
      Day.off => tr('噛み合わない日', 'Not your day'),
      Day.plain => '${l.practice.label}',
    };
    return Stack(children: [
      poster(
        back: [
          IgnorePointer(child: _stage.view(ColoredBox(color: deepColor, child: art(widget.art, alignment: const Alignment(0, -.75))))),
          // 絵があるときは絵で見せる。後ろの 3D は、打球の音と終わりの合図だけに使う
          if (!kidLook || !herTour)
            Push(
              art(!_over || l.day == Day.plain ? widget.art : l.day == Day.off ? 'slump' : 'fist', alignment: const Alignment(0, -.75)),
              key: ValueKey(_over && l.day != Day.plain),
              seconds: 6,
            ),
          sink(deepColor, .45, .82),
        ],
        bottom: _over
            ? [
                Text(head, style: bold(32, l.day == Day.plain || l.day == Day.off ? Colors.white : sunColor).copyWith(height: 1.2)),
                const SizedBox(height: 6),
                Text('${l.word}', style: const TextStyle(fontSize: 17, height: 1.6)),
                const SizedBox(height: 8),
                if (widget.gains.isNotEmpty)
                  Text(widget.gains.map((g) => '${g.ability.label} +${g.amount}').join(tr('・', ' · ')), style: bold(16, const Color(0xff8fe0ff))),
                if (widget.honed.isNotEmpty)
                  Text(tr('${widget.honed.map((g) => '${g.ability.label}').join('・')}が仕上がった。次の大会で冴える', 'Tuned up for the next event: ${widget.honed.map((g) => '${g.ability.label}').join(', ')}'),
                      style: bold(16, const Color(0xff8fe0ff)).copyWith(height: 1.4)),
                for (final t in l.learned)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.fromLTRB(26, 10, 26, 12),
                    decoration: const ShapeDecoration(color: sunColor, shape: Slant(14)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr('できるようになった', 'You can now do this'), style: bold(14)),
                      Text('$t', style: bold(23).copyWith(height: 1.3)),
                      Text(tr('試合で、合う作戦のときに出る', 'Shows up when your tactics suit it'), style: const TextStyle(fontSize: 14, color: inkColor)),
                    ]),
                  ),
                if (l.scheme case final s?)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.fromLTRB(26, 10, 26, 12),
                    decoration: const ShapeDecoration(color: sunColor, shape: Slant(14)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.mastered ? tr('組み立てが得意になった', 'Game plan mastered') : tr('新しい組み立てを覚えた', 'New game plan'), style: bold(14)),
                      Text('${s.label}', style: bold(23).copyWith(height: 1.3)),
                      Text(l.mastered ? tr('使うと、点を取りやすくなる', 'You win more points with it') : tr('${s.beats.map((b) => '「${b.label}」').join()}に強い。試合で選べる', 'Beats ${s.beats.map((b) => '${b.label}').join(' and ')}. Pick it on the bench'),
                          style: const TextStyle(fontSize: 14, color: inkColor)),
                    ]),
                  ),
                const SizedBox(height: 16),
                NextButton(tr('練習を終える', 'Finish practice'), widget.onDone),
              ]
            : [
                // 場面のあいだに、大会までの週が1つずつ過ぎる
                if (widget.strip) TweenAnimationBuilder(
                  tween: IntTween(begin: 0, end: l.weeks.length - 1),
                  duration: const Duration(seconds: 4),
                  builder: (_, at, _) => WeekStrip(l.weeks, at: at),
                ),
                const SizedBox(height: 10),
                Text(tr('押すと飛ばせる', 'Tap to skip'), textAlign: TextAlign.center, style: bold(14, Colors.white)),
              ],
      ),
      if (!_over)
        Positioned.fill(
          child: Semantics(button: true, label: tr('練習の場面を飛ばす', 'Skip the practice scene'), child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _finish)),
        ),
    ]);
  }
}
