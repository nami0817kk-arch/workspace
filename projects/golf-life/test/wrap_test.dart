import 'package:flutter/material.dart' as m;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_life/wrap.dart';

void main() {
  test('言葉の途中で行を変えるほうが悪い', () {
    const t = '芝がぬれて、転がりにくい';
    expect(breakCost(t, 6), 0);
    expect(breakCost(t, 8), greaterThan(0));
    expect(wrapCost(t, [6, 12]), lessThan(wrapCost(t, [11, 12])));
  });

  testWidgets('段落ごとに、言葉の切れ目で行を変える', (tester) async {
    const a = '最後のグリーンで旗を抜いて、もう1度だけ、さした。', b = '「結局、追いつかれなかったな」と氷室が言った。';
    await tester.pumpWidget(const m.Directionality(textDirection: m.TextDirection.ltr, child: m.Align(alignment: m.Alignment.topLeft, child: m.SizedBox(width: 370, child: Text('$a\n$b', style: m.TextStyle(fontSize: 20))))));
    for (final (t, at) in [(a, 14), (b, 16)]) {
      expect(tester.renderObject<RenderParagraph>(find.text(t)).getPositionForOffset(const m.Offset(0, 30)).offset, at);
    }
  });

  testWidgets('終わりの行に1文字だけ残さず、行の数と場所の大きさは変えない', (tester) async {
    const t = '芝がぬれて、転がりにくい';
    m.Widget at(m.Widget w) => m.Directionality(textDirection: m.TextDirection.ltr, child: m.Align(alignment: m.Alignment.topLeft, child: m.SizedBox(width: 225, child: w)));
    const style = m.TextStyle(fontSize: 20);
    await tester.pumpWidget(at(const m.Text(t, style: style)));
    final plain = tester.getSize(find.text(t));
    await tester.pumpWidget(at(const Text(t, style: style)));
    expect(tester.getSize(find.byType(Text)), plain);
    final p = tester.renderObject<RenderParagraph>(find.text(t));
    expect(p.size.height, plain.height);
    expect(p.getPositionForOffset(const m.Offset(0, 30)).offset, 6);
  });
}
