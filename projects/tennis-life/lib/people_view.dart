import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';
import 'year_view.dart';

const _cream = Color(0xfffffdf4);

/// クリーム色の紙。
Widget _paper(List<Widget> children) => Container(
      color: _cream,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: DefaultTextStyle.merge(style: const TextStyle(color: inkColor), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
    );

Map<String, Object> townScene(Town t) => {
      'kind': 'off',
      'snap': 'street',
      'surface': Surface.hard.name,
      'who': '',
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

/// 育った町の、いまの姿。
class TownView extends StatelessWidget {
  const TownView(this.season, {super.key, required this.onBack});
  final Season season;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final s = season, t = townOf(s);
    return poster(
      back: [Backdrop(townScene(t), still: art('line')), shade(.2), sink(const Color(0xf20c1012), .5, .86)],
      top: _title(onBack, tr('${s.age}歳の町', 'Your town at ${s.age}')),
      bottom: [
        _paper([
          Text('${t.who}', style: bold(14, blueColor)),
          const SizedBox(height: 2),
          Text('${t.say}', style: bold(18).copyWith(height: 1.55)),
        ]),
        const SizedBox(height: 10),
        for (final c in t.changes) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(tr('・$c', '• $c'), style: const TextStyle(fontSize: 15, height: 1.45, color: Colors.white))),
      ],
    );
  }
}
