import 'package:flutter/material.dart';

import 'cast.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'people_view.dart';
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

  String get _art => switch (_talk.who) { Who.aki || Who.claire || Who.frida => 'line', _ when widget.season.junior && _talk.who != Who.noa && _talk.who != Who.mother => 'line', Who.elder => 'line', Who.coach => widget.season.coach == Coach.alone || widget.season.coach == Coach.elder ? 'line' : widget.season.coach.name, Who.noa => 'noa', Who.trainer => 'trainer', Who.mother => 'phone' };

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
    return switch (r.act) {
      Act.teach => tr('${w.ja}から、決め技「${s.lessonLeft!.label.ja}」を教わった。', '${w.en} taught you a signature shot: ${s.lessonLeft!.label.en}.'),
      Act.open => switch (_talk.who) {
          Who.noa => tr('試合形式の練習で、ノアと打てるようになった。互いの癖も、知られていく。', 'You can now train with Noa on practice set days. You\'ll learn each other\'s habits.'),
          Who.mother => tr('決勝と4大大会に、母が来てくれるようになった。', 'Mom will come to watch your finals and grand slams.'),
          _ => tr('${w.ja}が、痛みの前ぶれに気づいてくれるようになった。', '${w.en} will now look out for early signs of pain.'),
        },
      Act.promise => tr('「いつか、一緒に世界を回る」。${w.ja}と約束した。', 'You and ${w.en} made a promise: one day, the world together.'),
      Act.stay => tr('${w.ja}は、もう一度だけ待ってくれる。', '${w.en} will give you one more chance.'),
      Act.leave => tr('${w.ja}と、別々の道を行くことになった。', 'You and ${w.en} go your separate ways.'),
      Act.permit => tr('遠い大会に、行けることになった。', 'You can go to tournaments far away now.'),
      Act.pledge => tr('成績を守る約束で、遠い大会に行けることになった。', 'You can go, as long as your grades hold up.'),
      Act.none || Act.love || Act.child => r.warm > 1
          ? tr('${w.ja}との間が、少し近くなった。', 'You and ${w.en} feel a little closer.')
          : r.warm == 1
              ? tr('${w.ja}は、あなたの言葉を覚えている。', '${w.en} will remember what you said.')
              : r.warm == 0
                  ? tr('${w.ja}は、それ以上聞かなかった。', '${w.en} didn\'t ask any further.')
                  : tr('${w.ja}は、少しさびしそうに見えた。', '${w.en} looked a little sad.'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.season, still = ColoredBox(color: deepColor, child: _drawn ? art('court') : art(_art, alignment: const Alignment(0, -.75)));
    final role = switch (_talk.who) { Who.trainer when s.way == Way.school && s.junior => tr('チームの仲間　', 'Teammate '), Who.trainer when s.junior => tr('同室の仲間　', 'Roommate '), Who.coach when s.way == Way.school && s.junior => '', Who.coach => tr('コーチ　', 'Coach '), Who.trainer => tr('トレーナー　', 'Trainer '), Who.elder => '${s.elder!.kin!.elder} ', _ => '' };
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
                if (_lines[_at].card.isNotEmpty) ...[postcard(_lines[_at].card), const SizedBox(height: 10)],
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 3, 18, 4),
                    decoration: const ShapeDecoration(color: blueColor, shape: Slant(8)),
                    child: Text('$role${s.nameOf(_talk.who)}', style: bold(15, Colors.white)),
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 68),
                  child: Text(_talk.who == Who.noa ? rivalVoice(tr(_lines[_at].ja, _lines[_at].en)) : s.voice(_talk.who, Say(_lines[_at].ja, _lines[_at].en)), style: bold(21, Colors.white).copyWith(height: 1.55, shadows: inkShadow)),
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
