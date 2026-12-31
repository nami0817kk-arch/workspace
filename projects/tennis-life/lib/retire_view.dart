import 'dart:math';

import 'package:flutter/material.dart';

import 'after_view.dart';
import 'cast.dart';
import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'ui.dart';
import 'year_view.dart';

/// 30歳からの年末。体の声を聞いて、続けるかを決める。
class DecideView extends StatelessWidget {
  const DecideView(this.season, {super.key, required this.onChoose});
  final Season season;
  final void Function(Road) onChoose;

  String _fade(Ability a) => season.fadeOf(a, season.age + 1, season.tended).round().toString();

  @override
  Widget build(BuildContext context) {
    final s = season, left = s.bodyLimit - s.age;
    return page(
      key: const ValueKey('decide'),
      banner: Scenery('trainer', title: tr('${s.age}歳の年末', 'Year\'s end, age ${s.age}'), alignment: const Alignment(0, -.4)),
      children: [
        Text(
            left > 4
                ? tr('${s.trainerName}が、足を長いこと見ていた。「まだまだ走れる足だよ」。', '${s.trainerName} studies your legs for a long time. "Plenty of running left in these."')
                : left > 1
                    ? tr('${s.trainerName}が、足を長いこと見ていた。「走れるよ。ただ、何年もは約束できない」。', '${s.trainerName} studies your legs for a long time. "They\'ll run. But I can\'t promise you many years."')
                    : left == 1
                        ? tr('${s.trainerName}が、静かに言った。「もってあと1年だ。それ以上は、わたしが止める」。', '${s.trainerName} speaks quietly. "One more year at most. After that, I\'ll stop you myself."')
                        : tr('${s.trainerName}が、首を横に振った。「よくここまでもった。もう、休ませてやろう」。', '${s.trainerName} shakes their head. "It lasted longer than anyone could ask. Let it rest now."'),
            style: const TextStyle(fontSize: 17, height: 1.75)),
        const SizedBox(height: 14),
        Head(tr('今年のあなた', 'Your year')),
        Numbers([
          (tr('順位', 'Ranking'), tr('${s.rank}位', 'No. ${s.rank}'), null),
          (tr('今年の最高', 'Best this year'), tr('${s.yearBest}位', 'No. ${s.yearBest}'), null),
          (tr('勝敗', 'Record'), tr('${s.wins - s.since[0]}勝${s.losses - s.since[1]}敗', '${s.wins - s.since[0]}-${s.losses - s.since[1]}'), null),
          (tr('優勝', 'Titles'), tr('${s.yearTitles}回', '${s.yearTitles}'), null),
        ]),
        Pair(tr('来年の衰え', 'Next year'),
            tr('足と体力 −${_fade(Ability.footwork)}・サーブなど −${_fade(Ability.serve)}', 'legs −${_fade(Ability.footwork)}, strokes −${_fade(Ability.serve)}')),
        const SizedBox(height: 14),
        for (final r in Road.values)
          if (r == Road.go ? s.canGoOn : r == Road.last ? s.canLast : true)
            Tile(title: '${r.label}', note: '${r.note}', trailing: const Icon(Icons.chevron_right, color: subColor), onTap: () => onChoose(r)),
      ],
    );
  }
}

/// 引退の場面 → 人生のアルバム → 一生の記録 → これからのこと。
class RetireView extends StatefulWidget {
  const RetireView(this.season, {super.key, required this.onNew});
  final Season season;
  final void Function(Legend) onNew;

  @override
  State<RetireView> createState() => _RetireViewState();
}

class _RetireViewState extends State<RetireView> {
  /// 0 は引退の場面、そのあと写真、そのあと記録、最後にこれからのこと。
  int _step = 0;
  late final _album = lifeAlbum(widget.season.album);

  void _next() => setState(() => _step++);

  @override
  Widget build(BuildContext context) {
    // 写真の中では、その年の姿に戻る
    final s = widget.season, photo = _step > 0 && _step <= _album.length;
    if (_step > _album.length + 1) return AfterView(s, onDone: widget.onNew);
    dressAs(s.me, photo ? _album[_step - 1].age.toDouble() : s.exactAge, elder: s.elder, kit: photo && _album[_step - 1].age < 18 ? null : s.kit);
    return _step == 0
        ? _farewell()
        : photo
            ? PhotoView(_album[_step - 1], key: ValueKey('life$_step'), home: widget.season.me.nation.home, way: widget.season.way, count: '$_step / ${_album.length}', last: _step == _album.length, onNext: _next)
            : _record();
  }

  Widget _farewell() {
    final s = widget.season;
    return poster(
      back: [
        ...heroAt({'kind': 'home', 'surface': 'hard', 'venue': homeOf(s.base, s.month, eve: true), 'pose': 'carry', 'mood': 'smile'},
            art('home', alignment: const Alignment(0, 1))),
        shade(.3),
        sink(const Color(0xf20c1012), .5, .84),
      ],
      bottom: [
        Text(tr('${s.age}歳、引退', 'Retired at ${s.age}'), style: bold(34, Colors.white)),
        const SizedBox(height: 8),
        Text(
            switch (s.ending!) {
              End.chosen => tr('誰にも言わずに決めた。最後の試合のあと、いつもと同じようにグリップを巻き直してから、ラケットを置いた。',
                  'You told no one. After the last match you rewrapped the grip, the way you always did, and then put the racket down.'),
              End.last when s.sendoff == 2 => s.sendoffWon
                  ? tr('最後の1球が、線の上に落ちた。握手のあと、しばらく誰もコートを出ようとしなかった。母が、客席でいちばん最後まで立っていた。',
                      'The last ball landed on the line. After the handshake nobody wanted to leave the court. Mom was the last one in the stands still on her feet.')
                  : tr('最後の1球は、ネットにかかった。悔しくて、笑ってしまった。負けて笑ったのは、12歳から数えて初めてだった。',
                      'The last ball hit the net. It stung, and you laughed. You hadn\'t laughed after a loss since you were twelve.'),
              End.last => tr('最後の1年が終わった。どの町でも、知らない人が「おつかれさま」と言ってくれた。',
                  'The last year is over. In every town, strangers stopped you to say thank you.'),
              End.limit => tr('体が、先に答えを出した。まだ打ちたい球が残っている。それでいい、と思えた。',
                  'Your body gave the answer first. There were still balls you wanted to hit. And that felt all right.'),
              End.injury => tr('担架の上で、空が青かった。あの1球が最後になるとは、思っていなかった。でも、いい1球だった。',
                  'The sky was blue from the stretcher. You never thought that ball would be the last. It was a good one, though.'),
            },
            style: const TextStyle(fontSize: 17, height: 1.8, color: Colors.white)),
        if (s.love case final w?)
          Text(s.voice(w, s.sendoff == 2 ? const Say('その隣で、{n}が、泣きながら笑っていた。', 'Beside her was {n}, laughing and crying at once.') : const Say('{n}が、何も言わずに隣に座ってくれた。', '{n} sat down next to you without a word.')), style: const TextStyle(fontSize: 17, height: 1.8, color: Colors.white)),
        const SizedBox(height: 14),
        NextButton(tr('アルバムを開く', 'Open the album'), _next),
      ],
    );
  }

  Widget _record() {
    final s = widget.season, shelf = <String, int>{};
    for (final t in s.trophies) {
      shelf['$t'] = (shelf['$t'] ?? 0) + 1;
    }
    return page(
      key: const ValueKey('record'),
      bottom: [NextButton(tr('これからのこと', 'What comes next'), _next)],
      children: [
        if (s.me.given.ja.isNotEmpty) Text(english ? s.me.full.en : s.me.full.ja, style: bold(20, blueColor)),
        Text(tr('プロ${s.history.length}年の記録', '${s.history.length} years as a pro'), style: bold(28)),
        const SizedBox(height: 10),
        Text(tr('いちばん高かった順位', 'Career-high ranking'), style: bold(16)),
        Text(tr('${s.bestRank}位', 'No. ${s.bestRank}'), style: digits(56, blueColor)),
        if (s.elder case final e?)
          Text(s.firsts.contains(First.beyond) ? tr('{elder}の${e.best}位を超えた', 'Past {elder}, who reached No. ${e.best}') : tr('{elder}のいちばん高い所は、${e.best}位', '{elder} reached No. ${e.best}'), style: bold(15, blueColor)),
        const SizedBox(height: 6),
        Semantics(
          label: tr('年齢ごとの順位の線', 'Ranking by age'),
          child: SizedBox(height: 170, child: CustomPaint(painter: _RankLine(s.history), size: Size.infinite)),
        ),
        const SizedBox(height: 14),
        if (s.fame.nicks.isNotEmpty) _line(tr('呼び名', 'Known as'), [for (final d in s.fame.nicks) '${s.fame.wordsOf(s, d, d.nick!)}'].join(' → ')),
        _line(tr('勝敗', 'Record'), tr('${s.wins}勝 ${s.losses}敗', '${s.wins}-${s.losses}')),
        _line(tr('優勝', 'Titles'), tr('${s.allTitles}回', '${s.allTitles}')),
        _line(tr('ノアとの対戦', 'Against Noa'), tr('${s.lifeRival.$1}勝 ${s.lifeRival.$2}敗', '${s.lifeRival.$1}-${s.lifeRival.$2}')),
        if (s.love case final w?) _line(tr('大切な人', 'The one beside you'), [s.nameOf(w), ?s.kid?.name].join(tr('・', ' & '))),
        _line(tr('稼いだお金', 'Career earnings'), '\$${'${s.earned}'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',')}'),
        const SizedBox(height: 18),
        Text(tr('トロフィーの棚', 'Trophy shelf'), style: bold(18)),
        if (shelf.isEmpty && s.minorTitles == 0) Text(tr('大会の優勝はなかった。それでも、最後まで打ち切った。', 'No titles. But you hit every ball to the end.')),
        for (final e in shelf.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              const Icon(Icons.emoji_events, color: Color(0xffb08a3c)),
              const SizedBox(width: 8),
              Expanded(child: Text(e.key, style: bold(16))),
              if (e.value > 1) Text('×${e.value}', style: digits(18)),
            ]),
          ),
        if (s.minorTitles > 0) Text(tr('合間の大会の優勝：${s.minorTitles}回', 'Titles in between: ${s.minorTitles}')),
        const SizedBox(height: 18),
        Text(tr('一生の年表', 'Your whole story'), style: bold(18)),
        if (s.timeline.any((t) => t.$1 < 0)) ...[
          Padding(padding: const EdgeInsets.only(top: 12, bottom: 2), child: Text(tr('プロになる前', 'Before turning pro'), style: bold(16, blueColor))),
          for (final (at, t) in s.timeline)
            if (at < 0) Text('${tr('${yearOf(at) + 18}歳　', '${yearOf(at) + 18}: ')}$t', style: const TextStyle(fontSize: 14, height: 1.6)),
        ],
        for (final (i, y) in s.history.indexed) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 2),
            child: Text(
                [
                  tr('${y[0]}歳', 'Age ${y[0]}'),
                  tr('世界${y[1]}位', 'No. ${y[1]}'),
                  if (y[4] > 0) tr('優勝${y[4]}回', y[4] == 1 ? '1 title' : '${y[4]} titles'),
                ].join(tr('・', ' · ')),
                style: bold(16, blueColor)),
          ),
          for (final (at, t) in s.timeline)
            if (yearOf(at) == i) Text('$t', style: const TextStyle(fontSize: 14, height: 1.6)),
        ],
      ],
    );
  }

  Widget _line(String a, String b) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: lineColor))),
        child: Row(children: [Expanded(child: Text(a)), const SizedBox(width: 8), Expanded(child: Text(b, textAlign: TextAlign.right, style: digits(21)))]),
      );
}

/// 年齢ごとの順位。上へ行くほど1つの重みが増すので、対数の目盛り。
class _RankLine extends CustomPainter {
  _RankLine(this.history);
  final List<List<int>> history;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 44.0, foot = 22.0;
    final w = size.width - left - 10, h = size.height - foot - 10;
    double y(num rank) => 10 + h * log(rank) / log(1000);
    double x(int i) => left + (history.length < 2 ? w / 2 : w * i / (history.length - 1));
    void text(String t, Offset at, {bool center = false}) {
      final p = TextPainter(text: TextSpan(text: t, style: digits(13, subColor)), textDirection: TextDirection.ltr)..layout();
      p.paint(canvas, at.translate(center ? -p.width / 2 : 0, center ? 0 : -p.height / 2));
    }

    for (final r in const [1, 10, 100, 1000]) {
      canvas.drawLine(Offset(left, y(r)), Offset(size.width, y(r)), Paint()..color = lineColor);
      text('$r', Offset(4, y(r)));
    }
    for (var i = 0; i < history.length; i++) {
      if (history[i][0] % 5 == 0 || i == 0) text('${history[i][0]}', Offset(x(i), size.height - foot + 4), center: true);
    }
    final path = Path();
    for (final (i, v) in history.indexed) {
      i == 0 ? path.moveTo(x(i), y(v[1])) : path.lineTo(x(i), y(v[1]));
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = blueColor
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke);
    // 優勝した年は印を付ける
    for (final (i, v) in history.indexed) {
      if (v[4] > 0) canvas.drawCircle(Offset(x(i), y(v[1])), 5, Paint()..color = blueColor);
    }
  }

  @override
  bool shouldRepaint(_RankLine old) => old.history != history;
}
