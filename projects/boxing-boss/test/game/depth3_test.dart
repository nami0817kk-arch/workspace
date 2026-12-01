import 'package:boxing_boss/game/bout.dart';
import 'package:boxing_boss/game/fighter.dart';
import 'package:boxing_boss/game/persona.dart';
import 'package:boxing_boss/game/ringsense.dart';
import 'package:boxing_boss/game/training.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('③の土台：型10・技50・性格15・素質20', () {
    expect(Style.values.length, 10);
    expect(Tech.values.length, 50);
    expect(Trait.values.length, 15);
    expect(RingTrait.values.length, 20);
    // 型の苦手：プレッシャーファイターはカウンターに、ヒットアンドアウェイ型はボディ屋に
    expect(styleEdge(Style.counter, Style.pressure), 1);
    expect(styleEdge(Style.bodyPuncher, Style.hitAway), 1);
    expect(styleEdge(Style.pressure, Style.outBoxer), 1);
    expect(styleEdge(Style.hitAway, Style.slugger), 1);
    // すべての型に苦手が1つ以上
    for (final s in Style.values) {
      expect(losesTo(s), isNotEmpty, reason: s.name);
    }
    // 一緒に持たない性格
    expect(traitClash(Trait.timid, [Trait.aggressive]), isTrue);
    expect(traitClash(Trait.calm, [Trait.coachable]), isFalse);
  });
  test('戦い方10・手当て6・声かけ12', () {
    expect(Way.values.length, 10);
    expect(Care.values.length, 6);
    expect(Shout.values.length, 13); // 今と同じ7つ（組みつけ・仕留めろを含む）＋新しい6つ
    for (final w in Way.values) {
      expect(w.plan().way, w);
    }
    expect(Way.cutOff.plan().range, Range.inside);
    expect(Way.hitRun.plan().range, Range.outside);
  });
}
