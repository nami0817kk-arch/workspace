import 'dart:math';

import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';

/// 会場の姿（`tool/match3d/land.js`）。[fans] は、名前を呼んでくれる町。
Map<String, Object> venueOf(Event e, {bool fans = false}) => {
      'land': e.trait?.name ?? (e.tier == Tier.slam ? 'city' : 'field'),
      'size': switch (e.tier) { Tier.slam => 2, Tier.tour => 1, _ => 0 },
      'title': '${e.title}',
      'fans': fans,
    };

/// 本拠地の姿（`tool/match3d/base.js`）。[base] は [Season.base] と、直した町のコートの 3。
Map<String, Object> homeOf(int base, int slot, {bool eve = false}) => {
      'land': const ['home', 'field', 'hill', 'home'][base],
      'size': 3 + base,
      // 年末は、最後の季節のまま
      'season': Phase.of(min(slot, calendar.length - 1)).name,
      'eve': eve,
    };

/// 出られない4大大会を、家のテレビで見る。
class TvView extends StatelessWidget {
  const TvView(this.slot, {super.key, required this.fresh, required this.onDone});
  final int slot;

  /// 母に贈った新しいテレビ。
  final bool fresh;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final slam = calendar[slot].$2.last;
    return poster(
      back: [
        Backdrop({'kind': 'tv', 'surface': slam.surface.name, 'fresh': fresh, 'venue': homeOf(0, slot)}, still: art('phone')),
        shade(.2),
        sink(deepColor, .42, .7),
      ],
      top: SizedBox(width: double.infinity, child: Text(tr('家・夜', 'Home, at night'), style: bold(14, Colors.white).copyWith(shadows: inkShadow))),
      bottom: [
        Text('${slam.title}', style: bold(27, Colors.white).copyWith(height: 1.2)),
        const SizedBox(height: 8),
        Text('${broadcasts[slot]}', style: const TextStyle(fontSize: 17, height: 1.7)),
        const SizedBox(height: 16),
        NextButton(tr('いつか、あそこへ', 'One day, there'), onDone),
      ],
    );
  }
}

/// 年末に見返す写真。白いふちの中で、その日の場面が少しだけ動く。
class PhotoView extends StatelessWidget {
  const PhotoView(this.photo, {super.key, required this.base, required this.count, required this.last, required this.onNext});
  final Photo photo;
  final int base;

  /// 「1/3」
  final String count;
  final bool last;
  final VoidCallback onNext;

  static const _paper = Color(0xfffbf8f0);

  Map<String, Object> get _scene {
    final p = photo, e = p.event == null ? null : calendar[p.slot].$2[p.event!];
    return {
      'kind': 'photo',
      'snap': p.kind.name,
      'surface': (e?.surface ?? Surface.hard).name,
      // shortcut: 朝と最後の写真は、撮った時ではなく今の本拠地で見せる。過去の年のアルバムを開けるようにするときは、写真に本拠地も残す
      'venue': e != null ? venueOf(e) : homeOf(switch (p.kind) { Snap.start || Snap.gift => 0, Snap.club => 1, Snap.own => 2, Snap.kids => 3, _ => base }, p.slot),
      'who': ?p.who,
    };
  }

  String get _still => switch (photo.kind) {
        Snap.win || Snap.title || Snap.champion || Snap.slamWin => 'win',
        Snap.through || Snap.club => 'fist',
        Snap.rival => 'rival',
        Snap.bitter => 'slump',
        Snap.gift => 'phone',
        Snap.tour => 'indoor',
        Snap.slam => 'cover',
        Snap.journey => photo.who!.startsWith('trainer') ? 'trainer' : photo.who!,
        _ => 'home',
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _paper,
        body: Stack(children: [
          Positioned.fill(child: Backdrop(_scene, still: art(_still, alignment: const Alignment(0, -.7)))),
          Positioned.fill(
            child: Column(children: [
              Container(color: _paper, height: MediaQuery.paddingOf(context).top + 14),
              const Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [SizedBox(width: 14, child: ColoredBox(color: _paper)), Spacer(), SizedBox(width: 14, child: ColoredBox(color: _paper))])),
              ColoredBox(
                color: _paper,
                child: SafeArea(
                  top: false,
                  child: narrow(Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        Expanded(child: Text(tr('${photo.age}歳の${monthName(calendar[photo.slot].$1)}', '${monthName(calendar[photo.slot].$1)}, age ${photo.age}'), style: bold(14, subColor))),
                        Text(count, style: digits(18, subColor)),
                      ]),
                      const SizedBox(height: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 88),
                        child: Text('${photo.text}', style: bold(19).copyWith(height: 1.55)),
                      ),
                      const SizedBox(height: 8),
                      NextButton(last ? tr('アルバムを閉じる', 'Close the album') : tr('次の写真', 'Next photo'), onNext),
                    ]),
                  )),
                ),
              ),
            ]),
          ),
        ]),
      );
}
