import 'package:flutter/material.dart';

import 'cast.dart';
import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';
import 'year_view.dart';

const _cream = Color(0xfffffdf4);

/// クリーム色の紙。手帳・手紙・葉書に使う。
Widget _paper(List<Widget> children) => Container(
      color: _cream,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: DefaultTextStyle.merge(style: const TextStyle(color: inkColor), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
    );

/// 場面の中で、手に持って見せる葉書。
Widget postcard(String text) => _paper([Text(tr('葉書', 'A postcard'), style: bold(13, subColor)), Text(tr(text, text == 'デュース' ? 'Deuce' : text), style: bold(38, blueColor))]);

/// 横に流れる見出し。選んだものに黄色の線。
Widget tabs<T>(List<(T, String)> items, T now, void Function(T) onTap) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final (v, label) in items)
          Semantics(
            button: true,
            selected: v == now,
            child: InkWell(
              onTap: () => onTap(v),
              child: Container(
                constraints: const BoxConstraints(minHeight: 46, minWidth: 56),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: const Color(0xb3071a2c), border: Border(bottom: BorderSide(width: 4, color: v == now ? sunColor : Colors.transparent))),
                child: Text(label, style: bold(16, Colors.white)),
              ),
            ),
          ),
      ]),
    );

Map<String, Object> townScene(Town t, {bool mother = false, double? kid}) => {
      'kind': 'off',
      'snap': 'street',
      'surface': Surface.hard.name,
      'who': mother ? 'mother' : '',
      'child': ?(kid == null ? null : [kid, false]),
      'town': {
        'stage': t.stage,
        'title': '${t.title}',
        'street': '${t.street}',
        if (english) 'signs': {'bakery': 'BAKERY', 'shop': 'TENNIS', 'wanted': 'FOR RENT'},
      },
    };

/// サーブの前のしぐさから、サーブまでを繰り返す。[kid] がいれば、となりでまねる。[look] は、服を替えたときに映し直すための印。
Map<String, Object> ritualScene(Ritual r, Surface surface, int base, int month, {double? kid, String look = ''}) =>
    {'kind': 'ritual', 'snap': r.move, 'surface': surface.name, 'venue': homeOf(base, month), 'child': ?(kid == null ? null : [kid, false]), 'look': look};

Widget _title(VoidCallback onBack, String text) => Row(children: [
      RoundBack(onBack),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: bold(17, Colors.white).copyWith(shadows: inkShadow))),
    ]);

/// 会った人が1人1ページの手帳。見ても見なくても、何も変わらない。
class NotebookView extends StatefulWidget {
  const NotebookView(this.season, {super.key, required this.onBack});
  final Season season;
  final VoidCallback onBack;

  @override
  State<NotebookView> createState() => _NotebookViewState();
}

class _NotebookViewState extends State<NotebookView> {
  late final List<Entry> _met = [for (final e in entries) if (e.met(widget.season)) e];
  late Entry? _at = _met.first;

  Map<String, Object> _scene(Season s, Entry? e) {
    if (e == null || e.id == 'haru') {
      final t = townOf(s);
      return townScene(t, kid: e == null ? null : t.kid ?? .6);
    }
    if (e.face case final f?) return {'kind': 'versus', 'surface': s.groundSurface.name, 'venue': homeOf(s.ground, s.month), 'foe': f.id, 'style': f.style.name, 'noa': false};
    return {'kind': 'talk', 'surface': s.groundSurface.name, 'venue': homeOf(s.ground, s.month), 'who': e.who, 'place': e.place.name, 'pose': 'tHips', 'mood': 'warm', 'alone': true, if (painted(e.who)) 'bare': true};
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.season, e = _at, known = e?.known(s) ?? const <Say>[];
    final drawn = e != null && e.face == null && e.id != 'haru' && painted(e.who);
    return poster(
      back: [Backdrop(_scene(s, e), still: art(drawn ? 'court' : 'line')), if (drawn) Transform.translate(offset: const Offset(0, 36), child: Figure(e.who, key: ValueKey(e.id))), shade(.2), sink(const Color(0xf2071a2c), .5, .9)],
      top: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title(widget.onBack, tr('人の手帳', 'People')),
        const SizedBox(height: 8),
        tabs<Entry?>([
          for (final e in _met) (e, _short(e.name(s))),
          if (_met.length < entries.length) (null, tr('？？？', '???')),
        ], _at, (e) => setState(() => _at = e)),
      ]),
      bottom: [
        _paper([
          Text(e == null ? tr('？？？', '???') : '${e.name(s)}', style: bold(22)),
          if (e != null)
            Text(
                [
                  '${e.role}',
                  if (e.record?.call(s) case (final w, final l)) tr('$w勝$l敗', '$w-$l'),
                ].join(tr('　', '  ')),
                style: bold(14, subColor)),
          const SizedBox(height: 6),
          if (e == null) Text(tr('まだ、会っていない', 'You haven\'t met yet'), style: const TextStyle(fontSize: 16, height: 1.6, color: subColor)),
          for (final k in known)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 5),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: lineColor))),
              child: Text('$k', style: const TextStyle(fontSize: 16, height: 1.45, fontWeight: FontWeight.w600)),
            ),
          for (final t in _seen(s, e))
            Padding(padding: const EdgeInsets.only(top: 5), child: Text(t, style: bold(15, blueColor).copyWith(height: 1.45))),
          if (e != null && known.length < e.facts.length)
            Padding(padding: const EdgeInsets.only(top: 5), child: Text(tr('まだ、知らないことがある', 'There\'s more you don\'t know'), style: const TextStyle(fontSize: 16, height: 1.45, color: subColor))),
          if (e?.word(s) case final w?)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(tr('「${e!.id == 'noa' ? rivalVoice('$w') : '$w'}」', '"$w"'), style: bold(17, blueColor).copyWith(height: 1.5)),
            ),
        ]),
      ],
    );
  }

  /// 自分で戦って分かったことと、相手に覚えられたこと。
  List<String> _seen(Season s, Entry? e) {
    final id = e?.id == 'noa' ? Roster.rivalId : e?.face?.id;
    return [
      if (s.notes[id] case (final x, final n, final w)?) tr('前の試合は「${x.label}」で$n本中$w点', 'Last match: ${x.label} won $w of $n'),
      if (id == Roster.rivalId)
        if (s.noaSaw case final x?) tr('あなたの「${x.label}」を覚えている。次は備えてくる', 'Has learned your ${x.label} and will be ready for it'),
    ];
  }

  /// 見出しには名だけ。
  String _short(Say n) => tr(n.ja.split('・').first, n.en.split(' ').first);
}

/// 育った町の、いまの姿。
class TownView extends StatefulWidget {
  const TownView(this.season, {super.key, required this.onBack});
  final Season season;
  final VoidCallback onBack;

  @override
  State<TownView> createState() => _TownViewState();
}

class _TownViewState extends State<TownView> {
  /// 奥のコートで、町の子がしぐさをまねるのを見ている。
  bool _court = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.season, t = townOf(s), r = s.ritual, kid = t.kid;
    return poster(
      back: [
        Backdrop(_court ? ritualScene(r!, s.me.nation.home, 0, s.month, kid: kid) : townScene(t, mother: t.mother, kid: kid), still: art('line')),
        shade(.2),
        sink(const Color(0xf2071a2c), .5, .86),
      ],
      top: _title(_court ? () => setState(() => _court = false) : widget.onBack, tr('${s.age}歳の町', 'Your town at ${s.age}')),
      bottom: [
        _paper([
          Text(_court ? tr('ハル', 'Haru') : '${t.who}', style: bold(14, blueColor)),
          const SizedBox(height: 2),
          Text(
              _court
                  ? t.stage < 4
                      ? '${r!.copied}'
                      : tr('このしぐさ、癖になっちゃって。\nもう、直りません。', 'It\'s a habit of mine now.\nThere\'s no fixing it.')
                  : '${t.say}',
              style: bold(18).copyWith(height: 1.55)),
        ]),
        const SizedBox(height: 10),
        if (!_court)
          for (final c in t.changes) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('・$c', style: const TextStyle(fontSize: 15, height: 1.45, color: Colors.white))),
        if (!_court && r != null && kid != null) SideButton(tr('奥のコートをのぞく', 'Look in at the court'), () => setState(() => _court = true), color: Colors.white),
      ],
    );
  }
}

/// 別れたコーチからの手紙。
class LetterView extends StatelessWidget {
  const LetterView(this.season, {super.key, required this.onDone});
  final Season season;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final id = season.letter!, from = Coach.values.byName(id.split('_').first).label;
    return poster(
      key: ValueKey('letter$id'),
      back: [
        Backdrop({'kind': 'home', 'surface': season.groundSurface.name, 'venue': homeOf(season.ground, season.month, eve: true), 'bare': true}, still: art('home', alignment: const Alignment(0, -.7))),
        shade(.2),
        sink(const Color(0xf2071a2c), .5, .86),
      ],
      top: Text(tr('手紙が、届いていた', 'A letter was waiting for you'), style: bold(17, Colors.white).copyWith(shadows: inkShadow)),
      bottom: [
        _paper([
          Text('${letters[id]}', style: const TextStyle(fontSize: 17, height: 1.85, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: Text(tr(from.ja.split('・').first, from.en.split(' ').first), style: bold(17))),
        ]),
        const SizedBox(height: 14),
        NextButton(tr('引き出しにしまう', 'Put it away in the drawer'), onDone),
      ],
    );
  }
}
