import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/season.dart';
import 'l10n.dart';
import 'stage.dart';
import 'ui.dart';

/// 会場の姿（`tool/match3d/land.js`）。[fans] は、名前を呼んでくれる町。
Map<String, Object> venueOf(Event e, {bool fans = false}) => {
      'land': e.trait?.name ?? (e.tier.grand || e.tier == Tier.slamJr ? 'city' : 'field'),
      'size': e.tier.grand ? 2 : e.tier.big || e.tier == Tier.slamJr ? 1 : 0,
      'title': '${e.title}',
      'fans': fans,
    };

/// 絵・名前・3D を、[age] 歳の主人公に合わせる。3D の場面より先に呼ぶ。
///
/// [elder] は前の主人公。[plain] は、引退して普段着になった姿。
void dressAs(Me me, double age, {bool cover = false, Legend? elder, bool plain = false}) {
  herTour = me.woman;
  generation = (elder?.generation ?? 0) + 1;
  elderName = elder?.name ?? const Say('', '');
  grandma = elder?.kin == Kin.child && elder!.me.woman;
  kidLook = age < 15 && !cover;
  townClub = me.nation != Nation.japan;
  final peers = .84 + .16 * ((age - 12) / 5).clamp(0, 1);
  Stage.instance.me({
    'woman': me.woman,
    'side': me.lefty ? -1 : 1,
    'size': me.heightAt(age) / (me.woman ? 170 : 180),
    'age': age.floor(),
    if (plain) 'plain': true,
    if (grandma) 'gran': true,
    if (elder case final e?) 'elder': e.me.woman,
    if (age < 18) ...{'noa': peers, 'foe': peers},
  });
}

/// 本拠地の姿（`tool/match3d/base.js`）。[month] で空と木が変わる。[base] は [Season.base] と、直した町のコートの 3、高校の 4、アカデミーの 5（[Season.ground]）。
Map<String, Object> homeOf(int base, int month, {bool eve = false}) => {
      'land': const ['home', 'field', 'hill', 'home', 'home', 'field'][base],
      'size': 3 + base,
      'season': Phase.of(month).name,
      'eve': eve,
    };

/// 引退試合の会場。町のコートに、知っている顔が集まる。
Map<String, Object> get sendoffVenue => {'land': 'home', 'size': 1, 'title': tr('引退試合', 'Farewell'), 'fans': true};

/// 出られない4大大会を、家のテレビで見る。
class TvView extends StatelessWidget {
  const TvView(this.slot, {super.key, required this.fresh, required this.onDone});
  final int slot;

  /// 母に贈った新しいテレビ。
  final bool fresh;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final slam = peakOf(slot);
    return poster(
      back: [
        Backdrop({'kind': 'tv', 'surface': slam.surface.name, 'fresh': fresh, 'venue': homeOf(0, calendar[slot].$1)}, still: art('phone')),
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
  const PhotoView(this.photo, {super.key, this.home = Surface.hard, this.way, required this.count, required this.last, required this.onNext});
  final Photo photo;

  /// 育った国のコート。
  final Surface home;

  /// 15〜17歳の道。月の並びが替わる。
  final Way? way;

  /// 「1/3」
  final String count;
  final bool last;
  final VoidCallback onNext;

  static const _paper = Color(0xfffbf8f0);

  (int, List<Event>) get _month => monthsOf(photo.age - 18, home: home, way: way)[photo.slot];

  Map<String, Object> get _scene {
    final p = photo, e = p.event == null ? null : _month.$2[p.event!];
    return {
      'kind': 'photo',
      'snap': switch (p.kind) { Snap.debut || Snap.summer => 'win', Snap.cup || Snap.crew => 'champion', Snap.nation => 'tour', Snap.center => 'through', Snap.slamJr => 'slam', Snap.lastRival => 'meet', Snap.beyond => 'title', final k => k.name },
      'surface': (e?.surface ?? Surface.hard).name,
      'venue': p.kind == Snap.sendoff ? sendoffVenue : e != null ? venueOf(e) : homeOf(switch (p.kind) { Snap.gift => 0, Snap.club => 1, Snap.own => 2, Snap.kids => 3, _ => p.base }, _month.$1),
      'who': ?p.who,
    };
  }

  String get _still => switch (photo.kind) {
        Snap.win || Snap.title || Snap.champion || Snap.slamWin || Snap.debut || Snap.cup || Snap.summer || Snap.crew || Snap.beyond || Snap.sendoff => 'win',
        Snap.through || Snap.club || Snap.center => 'fist',
        Snap.rival || Snap.meet || Snap.lastRival => 'rival',
        Snap.bitter => 'slump',
        Snap.gift => 'phone',
        Snap.tour || Snap.nation => 'indoor',
        Snap.slam || Snap.slamJr => stageArt,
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
                        Expanded(child: Text(tr('${photo.age}歳の${monthName(_month.$1)}', '${monthName(_month.$1)}, age ${photo.age}'), style: bold(14, subColor))),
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
