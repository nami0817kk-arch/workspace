import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/lang.dart';
import '../game/scout.dart';
import '../game/scoutplus.dart';
import '../game/stats.dart';
import 'face.dart';
import 'sound.dart';
import 'theme.dart';

/// ★の色（★4は金、★5は虹のように明るい金）
Color starColor(int n) => n >= 5 ? const Color(0xFFFFE08A) : n >= 4 ? C.gold : n >= 3 ? C.text : C.sub;

/// ★の並び（文字）
class Stars extends StatelessWidget {
  const Stars(this.n, {super.key, this.size = 13});
  final int n;
  final double size;
  @override
  Widget build(BuildContext context) => Text(starText(n), style: ts(size, w: FontWeight.w800, c: starColor(n)).copyWith(letterSpacing: 1, shadows: n >= 4 ? [Shadow(color: starColor(n), blurRadius: 8)] : null));
}

/// 見に行った結果：候補のカードを1枚ずつめくって見せる（★4・★5は光って音が鳴る）
Future<void> showScoutReveal(BuildContext context, List<Candidate> list) => showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xE6000000),
      builder: (_) => _Reveal(list: list),
    );

class _Reveal extends StatefulWidget {
  const _Reveal({required this.list});
  final List<Candidate> list;
  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  int shown = 0; // めくった枚数

  void _flip() {
    if (shown >= widget.list.length) {
      Navigator.of(context).pop();
      return;
    }
    // 演出・音・「逸材！」は、候補カードと同じ見立ての★で決める（本当の★は通って見極める）
    final c = widget.list[shown], s = seenStarOf(c.f, watched: c.watched);
    if (s >= 5) {
      Sound.sfx('win');
    } else if (s >= 4) {
      Sound.sfx('heavy1');
    } else {
      Sound.sfx('punch1', volume: 0.5);
    }
    setState(() => shown++);
  }

  @override
  Widget build(BuildContext context) {
    final done = shown >= widget.list.length;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: GestureDetector(
        onTap: _flip,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('スカウトの結果', 'Scouting results'), style: tsH(22)),
          const SizedBox(height: 12),
          for (var i = 0; i < widget.list.length; i++) Padding(padding: const EdgeInsets.only(bottom: 10), child: _Card(c: widget.list[i], open: i < shown)),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: _flip,
            style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size(200, 48)),
            child: Text(done ? tr('閉じる', 'Close') : tr('めくる（${shown + 1}／${widget.list.length}）', 'Reveal (${shown + 1}/${widget.list.length})'), style: ts(15, w: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }
}

/// 1枚のカード：裏はジムの紋、めくると顔・名前・★
class _Card extends StatelessWidget {
  const _Card({required this.c, required this.open});
  final Candidate c;
  final bool open;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: open ? 1 : 0),
        duration: const Duration(milliseconds: 420),
        builder: (_, v, _) {
          final front = v >= 0.5;
          final angle = v * math.pi;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(front ? angle - math.pi : angle),
            child: front ? _front() : _back(),
          );
        },
      );

  Widget _back() => Container(
        height: 92,
        decoration: cardDeco(border: C.goldEdge),
        alignment: Alignment.center,
        child: Text(tr('？', '?'), style: tsH(34, c: C.faint)),
      );

  Widget _front() {
    final f = c.f, s = seenStarOf(f, watched: c.watched);
    return Container(
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: cardDeco(border: s >= 4 ? starColor(s) : C.goldEdge).copyWith(
        boxShadow: s >= 4 ? [BoxShadow(color: starColor(s).withValues(alpha: s >= 5 ? 0.8 : 0.45), blurRadius: s >= 5 ? 26 : 14, spreadRadius: s >= 5 ? 2 : 0)] : null,
      ),
      child: Row(children: [
        Face(seed: f.faceSeed, art: f.face, size: 60),
        const SizedBox(width: 12),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stars(s, size: 17),
            Text(f.fullName, style: ts(16, w: FontWeight.w800), overflow: TextOverflow.ellipsis),
            Text([tr('${f.age}歳', 'Age ${f.age}'), weightClasses[f.cls].label, f.style.label].join(tr('・', ' · ')), style: ts(11, c: C.sub), overflow: TextOverflow.ellipsis),
          ]),
        ),
        if (s >= 5) Text(tr('逸材！', 'GEM!'), style: tsH(18, c: starColor(5))),
      ]),
    );
  }
}

/// 図鑑：出会った子の記録（★ごとの人数と、新しい順の一覧）
Future<void> showScoutBook(BuildContext context, ScoutState sc, int week) => showSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final year = sc.met.where((m) => m.stars == 5 && week - m.week < 52).length;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), shrinkWrap: true, children: [
              Text(tr('スカウトの図鑑', 'Scouting log'), style: tsH(20)),
              const SizedBox(height: 4),
              Text(tr('出会った子 ${sc.met.length}人・この1年の★5 $year人', '${sc.met.length} met · $year five-stars this year'), style: ts(12, c: C.sub)),
              const SizedBox(height: 8),
              Wrap(spacing: 10, runSpacing: 4, children: [
                for (var s = 5; s >= 1; s--) Row(mainAxisSize: MainAxisSize.min, children: [Stars(s, size: 11), Text(' ${sc.met.where((m) => m.stars == s).length}', style: ts(12, w: FontWeight.w700))]),
              ]),
              if (sc.met.any((m) => m.nowStar != null))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(tr('入門した子は、入門時の見立ての★と今の★を並べる。化けた子 ${sc.met.where((m) => m.bloomed).length}人', 'Signed kids show the star you read at signing and the star now. Bloomed: ${sc.met.where((m) => m.bloomed).length}'),
                      style: ts(11, c: C.faint, h: 1.4)),
                ),
              const Divider(height: 20),
              for (final m in sc.met)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    SizedBox(width: 78, child: Stars(m.joinStar ?? m.stars, size: 11)),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(m.name, style: ts(13, w: (m.joinStar ?? m.stars) >= 4 ? FontWeight.w700 : FontWeight.w400), overflow: TextOverflow.ellipsis),
                        // 入門した子：入門時の見立ての★ → 今の★。化けた子には印
                        if (m.nowStar != null)
                          Row(children: [
                            Text(tr('入門時→今 ', 'Then → now '), style: ts(10, c: C.faint)),
                            Stars(m.nowStar!, size: 10),
                            if (m.bloomed) Padding(padding: const EdgeInsets.only(left: 4), child: Chip2(tr('化けた', 'Bloomed'), color: C.gold, fg: const Color(0xFF241A06))),
                          ]),
                      ]),
                    ),
                    Text(Place.values[m.place.clamp(0, Place.values.length - 1)].label, style: ts(10, c: C.faint)),
                    if (m.signed) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.check_circle, size: 14, color: C.good)),
                  ]),
                ),
            ]),
          ),
        );
      },
    );
