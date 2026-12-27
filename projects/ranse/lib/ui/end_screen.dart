import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/controller.dart';
import '../engine/data.dart' show kChosenText;
import '../engine/ending.dart';
import '../engine/game.dart';
import '../engine/remembrance.dart';
import '../engine/rng.dart';
import '../monetization/monetization.dart';
import 'share.dart';
import 'theme.dart';
import 'widgets.dart';

/// 一生の終わり。人生の振り返りを見せる。
class EndScreen extends StatefulWidget {
  const EndScreen(this.c, {super.key});
  final AppController c;

  @override
  State<EndScreen> createState() => _EndScreenState();
}

class _EndScreenState extends State<EndScreen> {
  /// 結果カードを画像にするための鍵。
  final _cardKey = GlobalKey();
  bool _sharing = false;

  /// 結果をシェアする（2026-11-24、ユーザー「シェアボタンにする」）。結果カードを画像にして、
  /// 文と一緒に共有シートで送る。共有シートの無い所（Web 版）では、前どおり文を写す。
  Future<void> _share(BuildContext button, String text) async {
    if (_sharing) return;
    if (!canShare) {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('結果を写した。SNS に貼り付けられる。')),
      );
      return;
    }
    setState(() => _sharing = true);
    final box = button.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final png = await captureCard(_cardKey);
    await shareResult(text: text, image: png, origin: origin);
    if (mounted) setState(() => _sharing = false);
  }

  bool _waiting = false;

  /// 亡くなる前の年からやり直す（動画と引き換え。広告を消した人はそのまま）。
  Future<void> _redo() async {
    final c = widget.c;
    final r = await c.redo(
      onWaiting: () {
        if (mounted) setState(() => _waiting = true);
      },
    );
    if (mounted) setState(() => _waiting = false);
    // やり直せたときは、遊ぶ画面に戻る（この画面は消える）ので何も出さない
    if (r == RedoGate.granted || !mounted) return;
    final msg = switch (r) {
      RedoGate.declined => '動画を最後まで見ると、やり直せる。',
      _ => '動画を読み込めなかった。少し置いて、もう一度押してほしい。',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final g = c.game;
    final l = g.l;
    final child = g.age < 15;
    final e = buildEnding(g);
    final aj = g.avgJoy;
    final remembered = remembrances(g);
    final head = child ? '幼き命' : (l.victory ? '天下統一' : '一生の終わり');
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 28, 16, 28),
          children: [
            Text(
              head,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                letterSpacing: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            // 画像にして送る範囲。地の色を敷いて、透けないようにする。
            RepaintBoundary(
              key: _cardKey,
              child: ColoredBox(
                color: Pal.bg,
                child: Column(
                  children: [
                    _ResultCard(g: g, e: e),
                    const ShareFooter(),
                  ],
                ),
              ),
            ),
            if (c.newEnding)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '図鑑に、新しい最期が記された（${c.dexCount} ／ ${kHandEndings.length}）。',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Pal.good),
                ),
              ),
            const SizedBox(height: 8),
            Align(
              child: Builder(
                builder: (button) => OutlinedButton.icon(
                  onPressed: _sharing
                      ? null
                      : () => _share(button, shareText(g, e)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Pal.gold,
                    side: const BorderSide(color: Pal.gold),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: const Text('結果をシェア'),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Panel(
              title: '人生の軌跡',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LifeChart(l.hist),
                  const SizedBox(height: 10),
                  Text(
                    '平均の幸福度は${aj.round()}。',
                    style: const TextStyle(color: Pal.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  KV('最高位', child ? '—' : g.rk[l.maxRank]),
                  KV('功', '${l.merit}'),
                  KV('名声', '${l.fame}'),
                  KV('滅ぼした家', '${l.conq}'),
                  KV('子', '${l.kids}人'),
                  KV('銭', '${l.gold}貫'),
                  const SizedBox(height: 8),
                  Text(
                    '${l.chosen ? kChosenText : '生まれの稀少度：約${fmtN(l.rarity)}分の1'}／同じ身分の者は約${fmtN(l.sameClass)}人',
                    style: const TextStyle(color: Pal.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (l.path.isNotEmpty) ...[
              const SizedBox(height: 14),
              Panel(
                title: '歩んだ道',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final p in l.path)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          p,
                          style: const TextStyle(fontSize: 14, height: 1.5),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            // 人々が覚えていたこと（`remembrance.dart`）。何もなければ出さない。結果をシェアする文には入れない。
            if (remembered.isNotEmpty) ...[
              const SizedBox(height: 14),
              Panel(
                title: '遺されたもの',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final r in remembered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          r,
                          style: const TextStyle(fontSize: 14, height: 1.6),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Panel(title: '最期のころ', child: LogList(l.log.take(8).toList())),
            const SizedBox(height: 20),
            if (c.canRedo) ...[
              _RedoButton(
                needsAd: c.redoNeedsAd,
                busy: c.redoing || _waiting,
                onTap: _redo,
              ),
              const SizedBox(height: 10),
            ],
            BigButton('新たな生を引く', () => c.nextLife()),
            const SizedBox(height: 10),
            BigButton('生まれを選ぶ（札）', c.openChoose, secondary: true),
            const SizedBox(height: 10),
            BigButton('タイトルへ', c.toTitle, secondary: true),
          ],
        ),
      ),
    );
  }
}

/// 結果カード。生まれの稀少度・選んだ道・結末の称号（共有する一枚）。
/// 歩んだ道（`kWays` のキー）ごとの絵。Gemini で作り、assets/images/way_<道>.jpg に置く。
/// 10の道すべてにある（2026-11-23）。
const kWayArt = <String, String>{
  'young': 'assets/images/way_young.jpg',
  'village': 'assets/images/way_village.jpg',
  'merchant': 'assets/images/way_merchant.jpg',
  'priest': 'assets/images/way_priest.jpg',
  'shadow': 'assets/images/way_shadow.jpg',
  'samurai': 'assets/images/way_samurai.jpg',
  'castle': 'assets/images/way_castle.jpg',
  'daimyo': 'assets/images/way_daimyo.jpg',
  'tenka': 'assets/images/way_tenka.jpg',
  'woman': 'assets/images/way_woman.jpg',
};

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.g, required this.e});
  final Game g;
  final Ending e;

  @override
  Widget build(BuildContext context) {
    final l = g.l;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: Pal.panel,
        border: Border.all(color: Pal.gold.withValues(alpha: .6)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // 歩んだ道の絵（Gemini で作ったドット絵。絵のある道だけ）。
          if (kWayArt[e.way] case final art?) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                art,
                width: double.infinity,
                height: 150,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                errorBuilder: (context, error, stack) =>
                    const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            l.chosen ? kChosenText : '約 ${fmtN(l.rarity)} 分の 1 の生まれ',
            style: const TextStyle(color: Pal.muted, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            '${l.region}国・${l.clsName}　${l.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          if (e.highlights.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final h in e.highlights)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  h,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, height: 1.5),
                ),
              ),
          ],
          const SizedBox(height: 14),
          // 称号が一行に少しだけ収まらないと、最後の一、二字だけが次の行に落ちる。
          // 16まで字を小さくして一行に収まるなら、そうする（もっと長い称号は二行に折る）。
          LayoutBuilder(
            builder: (context, box) {
              final n = e.title.length;
              final scale = MediaQuery.textScalerOf(context).scale(1);
              final oneLine = box.maxWidth / (n * scale) - .5;
              final size = oneLine < 22 && oneLine >= 16 ? oneLine : 22.0;
              return Text(
                e.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: size,
                  color: Pal.gold,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            '${e.wayName}・${e.kindName}${e.tierName == null ? '' : '　${e.tierName}'}',
            style: const TextStyle(color: Pal.muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          // いつ・何歳で・なぜ亡くなったか。最期の文が死因に触れないことがあるので、必ず出す。
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Pal.panel2,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              deathLine(g),
              style: const TextStyle(fontSize: 13.5, height: 1.5),
            ),
          ),
          const SizedBox(height: 12),
          Text(e.text, style: const TextStyle(fontSize: 14, height: 1.8)),
        ],
      ),
    );
  }
}

/// やり直しの釦（一つの人生に一度。動画を見る人には印を付ける）。
class _RedoButton extends StatelessWidget {
  const _RedoButton({
    required this.needsAd,
    required this.busy,
    required this.onTap,
  });
  final bool needsAd, busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        OutlinedButton.icon(
          onPressed: busy ? null : onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: Pal.gold,
            side: const BorderSide(color: Pal.gold),
            minimumSize: const Size.fromHeight(48),
          ),
          icon: Icon(
            needsAd ? Icons.smart_display_outlined : Icons.replay,
            size: 20,
          ),
          label: Text(busy ? '動画を読み込んでいる…' : '亡くなった年の始めからやり直す'),
        ),
        const SizedBox(height: 4),
        Text(
          needsAd
              ? '動画を一本見ると、一度だけやり直せる。その先の運は変わる。'
              : '一度だけやり直せる。その先の運は変わる。',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Pal.muted, fontSize: 12),
        ),
      ],
    );
  }
}
