// 文の折り返し。日本語はどの字の間でも行が変わるので、行の数はそのままで、言葉の切れ目で変わる幅を選ぶ。
// 画面の Text は、material のものではなくこれを使う（置き場所の大きさは変わらない）。
import 'dart:math';

import 'package:flutter/material.dart' as m;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' hide Text;

import 'text.dart' show particles;

class Text extends StatelessWidget {
  const Text(String this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow, this.textScaler}) : span = null;
  const Text.rich(InlineSpan this.span, {super.key, this.style, this.textAlign, this.maxLines, this.overflow, this.textScaler}) : data = null;
  final String? data;
  final InlineSpan? span;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextScaler? textScaler;

  @override
  Widget build(BuildContext context) => data != null && data!.contains('\n') && textAlign == null && maxLines == null
      // 段落ごとに、行の変わる幅を選ぶ
      ? Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [for (final t in data!.split('\n')) Text(t, style: style, textScaler: textScaler)])
      : _Phrase(
        child: data != null
            ? m.Text(data!, style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow, textScaler: textScaler)
            : m.Text.rich(span!, style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow, textScaler: textScaler),
      );
}

/// 短い言葉の並び。1つの言葉の途中では、行を変えない。
class Items extends StatelessWidget {
  const Items(this.items, this.style, {super.key});
  final List<String> items;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Wrap(spacing: style.fontSize!, children: [for (final t in items) Text(t, style: style)]);
}

final _kana = RegExp(r'[\u3041-\u3093]'), _kata = RegExp(r'[\u30a1-\u30f6\u30fc]'), _kanji = RegExp(r'[\u4e00-\u9fa0\u3005]'), _word = RegExp('[0-9A-Za-z.%＋+−-]');

/// [t] の [i] 文字目の前で行を変える悪さ。0 は句読点や空白のあと、1 はかなのあとに漢字などが来る所。
int breakCost(String t, int i) {
  if (i <= 0 || i >= t.length) return 0;
  final a = t[i - 1], b = t[i];
  if ('」）'.contains(a) && _kana.hasMatch(b)) return 3; // 「おまかせ」でいい
  if ('、。，．　 ・：／」）！？\n'.contains(a) || '「（\n'.contains(b)) return 0;
  if (_kana.hasMatch(a)) return _kana.hasMatch(b) ? 3 : 1;
  if (_kata.hasMatch(a) && _kata.hasMatch(b) || _word.hasMatch(a)) return 5;
  if (_kanji.hasMatch(a) && _kana.hasMatch(b)) return particles.contains(b) ? 3 : 5;
  return _kanji.hasMatch(a) && _kanji.hasMatch(b) ? 4 : 2;
}

/// 行の終わり [ends] の悪さの合計。終わりの行が2文字までなら、さらに悪い。
int wrapCost(String t, List<int> ends) {
  var cost = 0;
  for (final e in ends.take(max(0, ends.length - 1))) { cost += breakCost(t, e); }
  return ends.length > 1 && ends.last - ends[ends.length - 2] < 3 ? cost + 6 : cost;
}

class _Phrase extends SingleChildRenderObjectWidget {
  const _Phrase({super.child});
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPhrase();
}

class _RenderPhrase extends RenderProxyBox {
  @override
  void performLayout() {
    super.performLayout();
    final p = child;
    if (p is! RenderParagraph || p.maxLines != null || p.textAlign != TextAlign.start || !constraints.hasBoundedWidth) return;
    final t = p.text.toPlainText();
    final tp = TextPainter(text: p.text, textDirection: p.textDirection, textScaler: p.textScaler, strutStyle: p.strutStyle, locale: p.locale, textHeightBehavior: p.textHeightBehavior);
    List<int> ends(double w) {
      tp.layout(maxWidth: w);
      final out = <int>[];
      for (var at = 0; at < t.length;) {
        final e = tp.getLineBoundary(TextPosition(offset: at)).end;
        if (e <= at) { at++; continue; } // 空の行
        out.add(e);
        at = e;
      }
      return out;
    }

    final full = constraints.maxWidth, first = ends(full), tall = tp.height;
    var best = wrapCost(t, first), width = full;
    if (first.length > 1 && best > 0) {
      for (var w = full - 6; w > full * .55 && best > 0; w -= 6) {
        final e = ends(w);
        if (tp.height > tall + .5) break;
        final cost = wrapCost(t, e);
        if (cost < best) { best = cost; width = w; }
      }
      if (width < full) p.layout(BoxConstraints(minWidth: min(constraints.minWidth, width), maxWidth: width), parentUsesSize: true);
    }
    tp.dispose();
  }
}
