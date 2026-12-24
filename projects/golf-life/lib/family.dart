import 'package:flutter/material.dart' hide Hero;

import 'game/data.dart';
import 'text.dart';
import 'theme.dart';

/// 家系図。上が初代。子は実線、弟子は点線でつながる。いちばん下に、次の人の席が空いている。
class FamilyTree extends StatelessWidget {
  const FamilyTree(this.tree, {super.key, this.here = false});

  /// [Legacy.tree] と同じ形。
  final List<List<Object>> tree;

  /// いちばん下の人が、まだ歩いている途中か。
  final bool here;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, x) in tree.indexed) ...[
          if (i > 0) _Link(dashed: x[3] == 2, text: x[3] == 2 ? heirPupil : heirChildLine),
          _person(i, x),
        ],
        if (!here) ...[
          const _Link(dashed: true, text: ''),
          CustomPaint(
            painter: _SeatPainter(),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                Text(genLabel(tree.length + 1), style: title(17)),
                if (_leftOf(tree.last) case final e?) Text(seatHomework(e), textAlign: TextAlign.center, style: small.copyWith(color: clay)),
              ]),
            ),
          ),
        ],
      ]);

  static String? _leftOf(List<Object> x) => x[6] == -1 ? null : events[x[6] as int].name;

  Widget _person(int i, List<Object> x) {
    final now = here && i == tree.length - 1, name = '${x[0]} ${x[1]}'.trim(), life = x[4] as int, kind = x[5] as int, girl = x[2] == 1;
    return Panel(
      selected: now,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(children: [
        Portrait(now ? (girl ? 'hero_f' : 'hero') : (girl ? 'elder_f' : 'elder'), size: 50),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(children: [
              TextSpan(text: '${genLabel(i + 1)}　', style: bold(12.5, clay)),
              TextSpan(text: name.isEmpty ? treeNoName : name, style: bold(17)),
            ])),
            if (kind >= 0) Text(kindText(kind, false), style: bold(13, turf)),
            Text(now ? treeWalking : life < 0 ? treeOld : lifeTitles[life], style: small),
          ]),
        ),
      ]),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.dashed, required this.text});
  final bool dashed;
  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 30,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(size: const Size(2, 30), painter: _LinkPainter(dashed)),
          if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 70), child: Text(text, style: small.copyWith(fontSize: 12))),
        ]),
      );
}

final _ink = Paint()
  ..color = const Color(0xff9a8b63)
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2;

void _dashes(Canvas canvas, Path path) {
  for (final m in path.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += 9) {
      canvas.drawPath(m.extractPath(d, d + 5), _ink);
    }
  }
}

class _LinkPainter extends CustomPainter {
  const _LinkPainter(this.dashed);
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width / 2, size.height);
    dashed ? _dashes(canvas, path) : canvas.drawPath(path, _ink);
  }

  @override
  bool shouldRepaint(_LinkPainter o) => o.dashed != dashed;
}

/// 次の人の、空いた席。
class _SeatPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => _dashes(canvas, Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(1), const Radius.circular(14))));

  @override
  bool shouldRepaint(_SeatPainter o) => false;
}
