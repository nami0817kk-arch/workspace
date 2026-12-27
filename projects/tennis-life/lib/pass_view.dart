import 'package:flutter/material.dart';

import 'calendar_view.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'ui.dart';

/// 練習を終えてから大会が始まるまで、週が1つずつ過ぎる2〜3秒。終わるか、画面を押すと先へ進む。
class PassView extends StatefulWidget {
  const PassView(this.s, {super.key, required this.onDone});
  final Season s;
  final VoidCallback onDone;

  @override
  State<PassView> createState() => _PassViewState();
}

class _PassViewState extends State<PassView> with SingleTickerProviderStateMixin {
  Season get s => widget.s;
  late final Fair _goal = s.fairOf(s.run!.event);
  late final int _start = startOf(s.slot);
  late final List<Week> _weeks = s.weeksAt(s.slot);
  late final _time = AnimationController(vsync: this, duration: Duration(milliseconds: _goal.at * _step + 1300));
  static const _step = 400;

  @override
  void initState() {
    super.initState();
    _time.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  /// その週に戦った、合間の大会。
  Stamp? _side(int i) => s.log.where((l) => l.year == s.year && l.week <= _start + i && _start + i < l.week + l.weeks).firstOrNull;

  String _artAt(int i) => i >= _goal.at
      ? fairArt(_goal.event)
      : switch (_side(i)) {
          final l? => fairArt(s.fairs(s.slot).firstWhere((f) => f.event.title.ja == l.title.ja).event),
          _ => 'cal_home',
        };

  Widget _row(int i, int at) {
    final side = _side(i), goal = i == _goal.at, here = i == at, surface = goal ? _goal.event.surface : side?.surface;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: i > at ? .35 : here ? 1 : .75,
      child: Container(
        height: 40,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        color: surface != null ? surfaceColor(surface) : const Color(0x66245680),
        child: Row(children: [
          SizedBox(width: 52, child: Text(dateOf(dayOf(_start + i)), style: digits(18, Colors.white))),
          Expanded(
            child: Text(goal ? '${_goal.event.title}' : '${side?.title ?? _weeks[i].label}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: surface != null ? bold(16, Colors.white) : const TextStyle(fontSize: 15, color: Colors.white)),
          ),
          // 結果は、その週が過ぎてから
          if (side != null && i < at) Text('${side.result}', style: bold(15, Colors.white)),
          if (here) const Padding(padding: EdgeInsets.only(left: 8), child: Icon(Icons.sports_tennis, size: 20, color: Colors.white)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tr('大会の週まで進める', 'Go to the event week'),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onDone,
          child: AnimatedBuilder(
            animation: _time,
            builder: (context, _) {
              final at = (_time.value * _time.duration!.inMilliseconds ~/ _step).clamp(0, _goal.at), there = at == _goal.at;
              return poster(
                back: [landTop(_artAt(at), .62, from: .55)],
                bottom: [
                  Text(there ? tr('大会の週が来た', 'Event week is here') : tr('大会まで、あと${_goal.at - at}週', '${_goal.at - at} ${_goal.at - at == 1 ? 'week' : 'weeks'} to go'),
                      style: bold(16, const Color(0xff8fe0ff)).copyWith(shadows: inkShadow)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('${_goal.event.title}', style: bold(32, Colors.white).copyWith(height: 1.3, shadows: inkShadow)),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i <= _goal.at; i++) _row(i, at),
                  const SizedBox(height: 10),
                  Text(tr('押すと飛ばせる', 'Tap to skip'), textAlign: TextAlign.center, style: bold(14, Colors.white)),
                ],
              );
            },
          ),
        ),
      );
}
