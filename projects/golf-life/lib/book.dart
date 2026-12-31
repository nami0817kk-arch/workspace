import 'package:flutter/material.dart' hide Text;

import 'game/life.dart';
import 'game/notes.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 大会の前の、コースの1行。回ったことがあれば、押すと、そのコースの攻略帳が開く。
class BookLine extends StatelessWidget {
  const BookLine(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) {
    final c = life.course, text = Text(courseTexts[c], style: bold(14));
    if (life.bookAt(c * 3) == 0) return text;
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BookScreen(life, course: c))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(child: text),
            const Icon(Icons.menu_book, size: 18, color: turf),
            const SizedBox(width: 4),
            Text(bookTitle, style: bold(14, turf)),
            const Icon(Icons.chevron_right, size: 20, color: turf),
          ],
        ),
      ),
    );
  }
}

/// 攻略帳への札。
class BookPanel extends StatelessWidget {
  const BookPanel(this.life, {super.key});
  final Life life;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.fromLTRB(14, 7, 8, 8),
    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BookScreen(life))),
    child: Row(
      children: [
        const Icon(Icons.menu_book, size: 20, color: turf),
        const SizedBox(width: 8),
        Expanded(child: Text(bookTitle, style: bold(14, navy))),
        const Icon(Icons.chevron_right, size: 20, color: turf),
      ],
    ),
  );
}

/// 攻略帳。自分で打ったコースの、ホールごとの成績とメモ。
class BookScreen extends StatelessWidget {
  const BookScreen(this.life, {super.key, this.course});
  final Life life;
  final int? course;

  @override
  Widget build(BuildContext context) {
    final all = [
      for (var c = 0; c < placeNames.length; c++)
        if (life.bookAt(c * 3) > 0 && (course == null || c == course)) c,
    ];
    return Scaffold(
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StatusBar(
              [bookTitle],
              end: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(backLabel, style: bold(15, Colors.white)),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + MediaQuery.paddingOf(context).bottom),
                children: [
                  Text(bookTitle, style: title(28)),
                  const Rule(),
                  Text(all.isEmpty ? bookEmpty : bookHow, style: small),
                  for (final c in all) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(artPath(placeArts[c]), width: 72, height: 46, fit: BoxFit.cover, excludeFromSemantics: true),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(placeNames[c], style: title(20, navy))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (var k = 0; k < 3; k++) Padding(padding: const EdgeInsets.only(bottom: 6), child: _hole(c * 3 + k, k)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hole(int h, int k) {
    final n = life.bookAt(h), tips = notesOf(h, n);
    if (n == 0) return const SizedBox();
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(bookHole(k, holeNotes[h][0]), style: bold(15))),
              Text(bookLine(n, life.book[h]![1], life.ponds[h] ?? 0), style: bold(13, gold)),
            ],
          ),
          for (final t in tips) Text(t, style: small.copyWith(color: ink)),
          if (tips.length < 3) const Text(bookMore, style: small),
        ],
      ),
    );
  }
}
