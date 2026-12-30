import 'package:flutter/material.dart';

import 'cast.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';
import 'year_view.dart';

/// 目の前の人と話す場面。せりふ → 返事を選ぶ → 反応 → 結び。押せばすぐ次へ進む。
class TalkView extends StatefulWidget {
  const TalkView(this.season, {super.key, required this.onDone});
  final Season season;
  final void Function(Reply) onDone;

  @override
  State<TalkView> createState() => _TalkViewState();
}

class _TalkViewState extends State<TalkView> {
  final _stage = Stage.instance;
  late final Talk _talk = widget.season.talk!;
  late final String _body = widget.season.bodyOf(_talk.who);
  late final bool _drawn = painted(_body);
  late final Map<String, Object> _scene;
  String _mood = 'warm';
  bool _near = false;
  Reply? _reply;
  int _at = 0;

  List<Line> get _lines => _reply?.back ?? _talk.lines;
  bool get _over => _reply != null && _at == _lines.length;
  bool get _asking => _reply == null && _at == _lines.length - 1;

  @override
  void initState() {
    super.initState();
    final l = _lines.first, s = widget.season;
    _scene = {'kind': 'talk', 'surface': s.groundSurface.name, 'venue': homeOf(s.ground, s.month), 'who': _body, 'place': _talk.place.name, 'pose': l.pose, 'mood': l.mood, if (_drawn) 'bare': true};
    if (!_drawn) _stage.scene(this, _scene);
    _act();
  }

  @override
  void dispose() {
    _stage.stop(this);
    super.dispose();
  }

  void _act() {
    if (_over) return;
    final l = _lines[_at];
    if (_drawn) {
      _mood = l.mood;
      _near = l.shot == 'close';
      return;
    }
    _stage.talk({'pose': l.pose, 'mood': l.mood, 'shot': l.shot, 'secs': l.secs, 'away': l.away});
  }

  void _next() {
    setState(() => _at++);
    _act();
  }

  void _answer(Reply r) {
    setState(() {
      _reply = r;
      _at = 0;
    });
    _act();
  }

  /// 結び。近さは数字にせず、言葉で残す。
  String _ending(Reply r) {
    final s = widget.season, w = s.nameOf(_talk.who);
    if (r.end case final e?) return s.voice(_talk.who, e);
    return r.warm > 1
        ? tr('${w.ja}との間が、少し近くなった。', 'You and ${w.en} feel a little closer.')
        : tr('${w.ja}は、あなたの言葉を覚えている。', '${w.en} will remember what you said.');
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.season, still = ColoredBox(color: deepColor, child: art(_drawn ? 'court' : 'line'));
    return Stack(children: [
      poster(
        back: [if (_drawn) Backdrop(_scene, still: still) else IgnorePointer(child: _stage.view(still)), if (_drawn) ...duo(_body, mood: _mood, near: _near, phone: _talk.place == Place.phone, sport: sporty.contains(_talk.place.name)), shade(.2), sink(deepColor, _drawn ? .46 : .36, .74)],
        top: SizedBox(width: double.infinity, child: Text('${_talk.place.label}', style: bold(14, Colors.white).copyWith(shadows: inkShadow))),
        bottom: _over
            ? [
                Text(_ending(_reply!), style: bold(23, sunColor)),
                const SizedBox(height: 16),
                NextButton(tr('話を終える', 'End the talk'), () => widget.onDone(_reply!)),
              ]
            : [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 3, 18, 4),
                    decoration: const BoxDecoration(color: blueColor),
                    child: Text('${s.nameOf(_talk.who)}', style: bold(15, Colors.white)),
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 68),
                  child: Text(s.voice(_talk.who, Say(_lines[_at].ja, _lines[_at].en)), style: bold(21, Colors.white).copyWith(height: 1.55, shadows: inkShadow)),
                ),
                const SizedBox(height: 6),
                if (_asking)
                  for (final r in _talk.replies)
                    Pressable(
                      onTap: () => _answer(r),
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 52),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        alignment: Alignment.centerLeft,
                        child: Text('${r.say}', style: bold(17)),
                      ),
                    )
                else
                  Text(tr('押すと次へ', 'Tap to continue'), textAlign: TextAlign.right, style: bold(14, Colors.white)),
              ],
      ),
      if (!_asking && !_over)
        Positioned.fill(
          child: Semantics(button: true, label: tr('次のせりふへ', 'Next line'), child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _next)),
        ),
    ]);
  }
}
