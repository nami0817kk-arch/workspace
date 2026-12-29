import 'package:flutter/material.dart';

import 'book_view.dart';
import 'cast.dart';
import 'game/data.dart';
import 'game/match.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'match_screen.dart';
import 'stage.dart';
import 'ui.dart';
import 'year_view.dart';

/// 発表して終えた人の、引退試合。町のコートに、知っている顔が集まる。
class SendoffView extends StatelessWidget {
  const SendoffView(this.season, {super.key, required this.onDone});
  final Season season;
  final void Function(TennisMatch) onDone;

  @override
  Widget build(BuildContext context) {
    final s = season, foe = s.sendoffFoe, back = !s.noaPlays;
    return poster(
      key: const ValueKey('sendoff'),
      back: [
        Backdrop({'kind': 'versus', 'surface': s.groundSurface.name, 'venue': sendoffVenue, 'foe': foe.id, 'style': foe.player.style.name, 'noa': back, if (back) 'bare': true}, still: art(back ? 'court' : 'home', alignment: const Alignment(0, -.6))),
        if (back) const Figure('noa'),
        shade(.3),
        sink(deepColor, .42, .7),
      ],
      top: SizedBox(width: double.infinity, child: Text(tr('12月・町のコート', 'December, the town court'), style: bold(14, Colors.white).copyWith(shadows: inkShadow))),
      bottom: [
        Text(tr('引退試合', 'Your farewell match'), style: bold(31, Colors.white).copyWith(height: 1.2)),
        const SizedBox(height: 8),
        Text(
            back
                ? tr('相手は、1人しか思いつかなかった。先にコートを去ったノアが、古いラケットを1本だけ持って、線の向こうに立っている。',
                    'You could think of only one opponent. Noa, who left the game before you, stands across the net with a single old racket.')
                : tr('相手に名乗り出たのは、10歳下の${foe.player.name.ja.split('・').first}だった。「あなたの試合を見て、始めたんです」。声が、少し震えていた。',
                    '${foe.player.name.en.split(' ').first} is ten years younger, and asked to be the one. "I started because I watched you play." The voice shook a little.'),
            style: const TextStyle(fontSize: 17, height: 1.7, color: Colors.white)),
        if (s.love case final w?) Text(s.voice(w, const Say('{n}が、いちばん前の席にいる。', '{n} is in the front row.')), style: bold(16, Colors.white).copyWith(height: 1.7)),
        const SizedBox(height: 14),
        NextButton(tr('最後のコートへ', 'Step on court, one last time'), () {
          final m = s.sendoffMatch();
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MatchScreen(m, venue: sendoffVenue, cheer: cheerOf(s, sendoffVenue, s.groundSurface, here: true), onFinished: () => onDone(m))));
        }),
        SideButton(tr('試合は心の中にしまう（結果だけ見る）', 'Keep it to yourself (see the result only)'), () => onDone(s.sendoffMatch()..playOut()), color: Colors.white),
      ],
    );
  }
}

/// 引退したあと。道を選ぶ → 2つの場面 → 記者の本が届く → 誰に何を渡すか → 結び。
class AfterView extends StatefulWidget {
  const AfterView(this.season, {super.key, required this.onDone});
  final Season season;
  final void Function(Legend) onDone;

  @override
  State<AfterView> createState() => _AfterViewState();
}

class _AfterViewState extends State<AfterView> {
  /// 0 道を選ぶ、1〜2 場面、3 本、4 渡すもの、5 結び。
  int _step = 0;
  After _after = After.coach;
  Kin? _kin = Kin.child;
  late Shot _shot = heirlooms(widget.season).first;

  void _next() => setState(() => _step++);

  @override
  Widget build(BuildContext context) {
    final s = widget.season;
    dressAs(s.me, _step < 2 ? s.exactAge : 46, elder: s.elder, plain: true);
    return switch (_step) { 0 => _choose(s), 1 || 2 => _scene(s, '${_after.label}', '${_after.scenes[_step - 1]}', tr('そのあと', 'And then')), 3 => BookView(Book.of(s), s.me.full, gift: true, onDone: _next), 4 => _heir(s), _ => _farewell(s) };
  }

  Widget _choose(Season s) => page(
        key: const ValueKey('after'),
        bottom: [NextButton(tr('この道を行く', 'Take this path'), _next)],
        children: [
          Text(tr('これからのこと', 'What comes next'), style: bold(28)),
          Text(tr('選んだ道で、次の主人公の始まり方が変わる。', 'Your path shapes how the next player begins.'), style: const TextStyle(fontSize: 14, color: subColor, height: 1.45)),
          const SizedBox(height: 14),
          for (final a in After.values)
            Opacity(
              opacity: a.openTo(s) ? 1 : .55,
              child: Tile(title: '${a.label}', note: a.openTo(s) ? '${a.note}' : '${a.need}', selected: a == _after, onTap: a.openTo(s) ? () => setState(() => _after = a) : null),
            ),
        ],
      );

  Widget _scene(Season s, String title, String text, String next) {
    // 放送席の下には、大きな会場が広がる
    final booth = _after == After.booth, ground = switch (_after) { After.coach => 3, After.academy => 5, _ => 0 };
    return poster(
      key: ValueKey('after$_step$_kin'),
      back: [
        ...heroAt({
          'kind': 'home',
          'surface': (booth || _after == After.academy ? Surface.hard : s.me.nation.home).name,
          'venue': booth ? {'land': 'city', 'size': 2, 'title': '', 'fans': false} : homeOf(ground, _step == 1 ? 4 : _step == 2 ? 10 : 5),
          'pose': 'stand',
          'mood': _step == 1 ? 'focus' : 'smile',
        }, art(booth ? 'indoor' : 'line')),
        shade(.2),
        sink(deepColor, .4, .74),
      ],
      bottom: [
        Text(title, style: bold(28, Colors.white).copyWith(height: 1.25)),
        const SizedBox(height: 10),
        Text(text, style: const TextStyle(fontSize: 17, height: 1.8, color: Colors.white)),
        const SizedBox(height: 16),
        NextButton(next, _step < 3 ? _next : () => widget.onDone(Legend.of(s, after: _after, shot: _shot, kin: _kin))),
      ],
    );
  }

  Widget _heir(Season s) {
    final free = _after == After.away;
    final gift = Legend.of(s, after: _after, shot: _shot).gift;
    return page(
      key: const ValueKey('heir'),
      bottom: [NextButton(_kin == null ? tr('そっと、しまっておく', 'Put it away quietly') : tr('渡す', 'Pass it on'), _next)],
      children: [
        Text(tr('誰に、何を渡すか', 'Who comes after you?'), style: bold(28)),
        const SizedBox(height: 14),
        for (final k in Kin.values) Tile(title: k == Kin.child && s.kid != null ? tr('${s.kid!.name.ja}（${k.label.ja}）', '${s.kid!.name.en} (${k.label.en.toLowerCase()})') : '${k.label}', note: '${k.note}', selected: k == _kin, onTap: () => setState(() => _kin = k)),
        Tile(title: tr('誰にも渡さない', 'Nobody'), note: tr('殿堂にだけ残る。次は、別の人の人生', 'You live on only in the hall. The next life is a stranger\'s'), selected: _kin == null, onTap: () => setState(() => _kin = null)),
        if (_kin != null) ...[
          const SizedBox(height: 14),
          Text(tr('渡す決め技', 'The shot you pass on'), style: bold(18)),
          const SizedBox(height: 8),
          for (final x in heirlooms(s)) Tile(title: '${x.label}', note: '${x.style.label}', selected: x == _shot, onTap: () => setState(() => _shot = x)),
          Text(
              free
                  ? tr('テニスから離れたので、渡すのはこれだけ。', 'You walked away from tennis, so this is all you pass on.')
                  : tr('「${gift.label.ja}」の伸びやすさも、少しだけ受け継がれる。', 'A little of your gift for ${gift.label.en.toLowerCase()} is passed on too.'),
              style: const TextStyle(fontSize: 14, color: subColor, height: 1.45)),
        ],
      ],
    );
  }

  Widget _farewell(Season s) => switch (_kin) {
        Kin.child => _scene(
            s,
            tr('古いラケット', 'The old racket'),
            tr('ある朝、押し入れで物音がした。小さな手が、自分の背より長いラケットを引っぱり出していた。「これ、だれの？」',
                'One morning there was a noise from the closet. Small hands were pulling out a racket almost as tall as their owner. "Whose is this?"'),
            tr('次の物語へ', 'On to the next story')),
        Kin.pupil => _scene(
            s,
            tr('最後まで残った子', 'The one who stayed'),
            tr('みんなが帰ったあとも、壁打ちの音が続いていた。「もう1球だけ」。その言い方を、昔どこかで聞いたことがあった。自分の声だった。',
                'After everyone had gone, the sound against the wall went on. "Just one more ball." You had heard that somewhere, long ago. In your own voice.'),
            tr('次の物語へ', 'On to the next story')),
        null => _scene(
            s,
            tr('壁に掛けたラケット', 'The racket on the wall'),
            tr('ラケットは、町のコートの壁に掛けた。名前は書かなかった。雨の日に、だれかがそっと拭いてくれているらしい。',
                'You hung the racket on the wall of the town court. You didn\'t sign it. On rainy days, they say, someone wipes it dry.'),
            tr('この人生を閉じる', 'Close this life')),
      };
}

/// 歴代の選手。新しい人が上。
class HallView extends StatelessWidget {
  const HallView(this.hall, {super.key});
  final List<Legend> hall;

  @override
  Widget build(BuildContext context) => page(
        key: const ValueKey('hall'),
        bottom: [NextButton(tr('表紙へ戻る', 'Back to the cover'), () => Navigator.pop(context))],
        children: [
          Text(tr('殿堂', 'Hall of fame'), style: bold(28)),
          const SizedBox(height: 14),
          for (final (i, l) in hall.indexed.toList().reversed)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              color: Colors.white,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // 前の人から受け継いだ人だけ、つながりを書く
                if (l.generation > 1 && i > 0) Text(tr('${hall[i - 1].name}の${hall[i - 1].kin!.label.ja.replaceAll('自分の', '')}', '${hall[i - 1].kin == Kin.child ? 'Child' : 'Student'} of ${hall[i - 1].name}'), style: bold(14, blueColor)),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: Text('${l.me.full}', style: bold(20))),
                  const SizedBox(width: 8),
                  Text(tr('${l.best}位', 'No. ${l.best}'), style: digits(30, blueColor)),
                ]),
                if (l.museum case final m?) Text(tr('${m.label}を残した', 'Left behind: ${m.label.en.toLowerCase()}'), style: bold(14, subColor)),
                Text([
                  '${l.me.nation.label}',
                  tr('${l.age}歳で引退', 'retired at ${l.age}'),
                  tr('優勝${l.titles}回', l.titles == 1 ? '1 title' : '${l.titles} titles'),
                  if (l.slams > 0) tr('4大大会${l.slams}回', l.slams == 1 ? '1 slam' : '${l.slams} slams'),
                ].join(tr('・', ' · '))),
                if (l.partner case final p?)
                  Text(l.kid == null ? tr('${p.ja}と生きた', 'Shared a life with ${p.en}') : tr('${p.ja}と${l.kid!.name.ja}と生きた', 'Shared a life with ${p.en} and ${l.kid!.name.en}'), style: const TextStyle(fontSize: 14, color: subColor, height: 1.45)),
                Text(l.kin == null ? '${l.after.past}' : tr('${l.after.past}。「${l.shot.label}」を渡した', '${l.after.past}. Passed on: ${l.shot.label}'), style: const TextStyle(fontSize: 14, color: subColor, height: 1.45)),
                if (l.book case final b?) ...[
                  const SizedBox(height: 10),
                  Text(b.shelf.plain, style: const TextStyle(fontSize: 14, height: 1.5)),
                  SideButton(english ? 'Read "${b.title.plain}"' : '「${b.title.plain}」を読む', () => Navigator.push(context, MaterialPageRoute<void>(builder: (c) => BookView(b, l.me.full, onDone: () => Navigator.pop(c)))), color: blueColor),
                ],
              ]),
            ),
        ],
      );
}
