import 'package:flutter/material.dart';

import 'game/season.dart';
import 'l10n.dart';
import 'ui.dart';

/// 異名の付いた日。成し遂げたことと、新しい呼び名を大きく見せる。
class DubView extends StatelessWidget {
  const DubView(this.season, this.deed, {super.key, required this.onDone});
  final Season season;
  final Deed deed;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final f = season.fame, before = f.nicks.length > 1 ? f.nicks[f.nicks.length - 2] : null;
    return poster(
      key: ValueKey('dub${deed.name}'),
      back: [art(deed.art, alignment: const Alignment(0, -.4)), shade(.2), sink(deepColor, .3, .68)],
      bottom: [
        Text('${deed.world}', style: const TextStyle(fontSize: 17, height: 1.7, color: Colors.white)),
        const SizedBox(height: 14),
        Text(tr('世間が、こう呼び始めた', 'People have begun to call you'), style: bold(15, Colors.white)),
        Text(tr('「${f.wordsOf(season, deed, deed.nick!)}」', '"${f.wordsOf(season, deed, deed.nick!)}"'), style: bold(38, Colors.white).copyWith(height: 1.25)),
        const SizedBox(height: 6),
        Text(tr('成し遂げたこと：${f.wordsOf(season, deed, deed.why!)}', 'What you did: ${f.wordsOf(season, deed, deed.why!)}'), style: bold(15, Colors.white)),
        if (before != null) Text(tr('これまでの呼び名は「${f.wordsOf(season, before, before.nick!)}」', 'Until now: "${f.wordsOf(season, before, before.nick!)}"'), style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.white)),
        const SizedBox(height: 16),
        NextButton(tr('その名で歩き出す', 'Walk on with that name'), onDone),
      ],
    );
  }
}

/// 記者の本。表紙と、めくるページ。文は [Say.plain] で出す（名前の置き換えは済んでいる）。
class BookView extends StatefulWidget {
  const BookView(this.book, this.name, {super.key, required this.onDone, this.gift = false});
  final Book book;
  final Say name;
  final VoidCallback onDone;

  /// 引退の半年後に、包みで届いたところ。
  final bool gift;

  @override
  State<BookView> createState() => _BookViewState();
}

class _BookViewState extends State<BookView> {
  /// 0 は表紙。
  int _at = 0;

  @override
  Widget build(BuildContext context) => _at == 0 ? _cover() : _leaf(widget.book.leaves[_at - 1]);

  Widget _cover() {
    final b = widget.book;
    return poster(
      key: const ValueKey('book'),
      back: [art(b.art, alignment: const Alignment(0, -.4)), shade(.2), sink(deepColor, .3, .66)],
      bottom: [
        if (widget.gift) ...[
          Text(tr('引退から半年。重い包みが届いた。同い年の記者、テオ・ランベールからだった。中身は、本が1冊。', 'Half a year after you retired, a heavy parcel arrived. It was from Theo Lambert, a reporter your own age. Inside was a book.'),
              style: const TextStyle(fontSize: 16, height: 1.7, color: Colors.white)),
          const SizedBox(height: 14),
        ],
        Text(b.title.plain, style: bold(38, Colors.white).copyWith(height: 1.25)),
        Text(b.sub.plain, style: bold(16, Colors.white)),
        const SizedBox(height: 8),
        Text(widget.name.plain, style: bold(18, Colors.white)),
        Text(b.record.plain, style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.white)),
        Text(tr('テオ・ランベール 著', 'by Theo Lambert'), style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.white)),
        const SizedBox(height: 16),
        NextButton(tr('本を開く', 'Open the book'), () => setState(() => _at = 1)),
        SideButton(widget.gift ? tr('あとで読む（殿堂の本棚に置く）', 'Read it later (it stays in the hall)') : tr('棚に戻す', 'Back to the shelf'), widget.onDone, color: Colors.white),
      ],
    );
  }

  Widget _leaf(Leaf l) {
    final last = _at == widget.book.leaves.length;
    return page(
      key: ValueKey('leaf$_at'),
      bottom: [
        NextButton(last ? tr('本を閉じる', 'Close the book') : tr('めくる', 'Turn the page'), last ? widget.onDone : () => setState(() => _at++)),
        SideButton(tr('前へ', 'Back'), () => setState(() => _at--)),
      ],
      children: [
        Text('$_at / ${widget.book.leaves.length}', style: digits(16, subColor)),
        const SizedBox(height: 8),
        Text(l.title.plain, style: bold(28)),
        const SizedBox(height: 18),
        for (final (big, t) in l.lines)
          Padding(
            padding: EdgeInsets.only(bottom: big ? 14 : 22),
            child: Text(t.plain, style: big ? bold(21, blueColor).copyWith(height: 1.5) : const TextStyle(fontSize: 17, height: 1.9)),
          ),
      ],
    );
  }
}
