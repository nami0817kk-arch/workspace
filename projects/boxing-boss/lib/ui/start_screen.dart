import 'package:flutter/material.dart';

import '../game/lang.dart';
import '../game/persona.dart';
import 'controller.dart';
import 'theme.dart';

/// 始め方の画面：ゼロから開くか継ぐか・会長の経歴・ジムと会長の名前
class StartScreen extends StatefulWidget {
  const StartScreen({super.key, required this.ctl});
  final GameController ctl;
  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  StartMode mode = StartMode.inherit;
  Background bg = Background.exTrainer;
  final gym = TextEditingController();
  final boss = TextEditingController();

  @override
  void dispose() {
    gym.dispose();
    boss.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
            SizedBox(
              height: 200,
              child: Stack(fit: StackFit.expand, children: [
                Image.asset('assets/gym/zakkyo.jpg', fit: BoxFit.cover),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), C.bg], stops: [0.4, 1.0]))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Row(children: [
                Expanded(child: Text(tr('ボクシング会長', 'Boxing Boss'), style: tsH(32, spacing: 3).copyWith(shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 12)]))),
                TextButton(
                  onPressed: () => setState(() => Lang.ja = !Lang.ja),
                  child: Text(Lang.ja ? 'English' : '日本語', style: ts(13, c: C.sub)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(tr('下町の小さなジムから、世界王者を育てる。', 'Build a world champion from a tiny backstreet gym.'), style: ts(14, c: C.sub, h: 1.5)),
            ),
            if (widget.ctl.saveBroken)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(8), border: Border.all(color: C.red)),
                child: Text(tr('前のジムの保存が読めなかった。保存は消さずに別に残してある（新しく始めても上書きしない）。', 'Your previous save could not be read. It has been kept aside, so starting a new game will not overwrite it.'), style: ts(13, h: 1.5)),
              ),
            SectionTitle(tr('始め方', 'How to start')),
            for (final m in StartMode.values) _Pick(selected: mode == m, title: m.label, body: m.desc, onTap: () => setState(() => mode = m)),
            SectionTitle(tr('会長の経歴', 'Your background')),
            for (final b in Background.values) _Pick(selected: bg == b, title: b.label, body: b.desc, onTap: () => setState(() => bg = b)),
            SectionTitle(tr('名前（空でもよい）', 'Names (optional)')),
            _field(gym, tr('ジムの名前', 'Gym name'), tr('下町ボクシングジム', 'Shitamachi Boxing Gym')),
            _field(boss, tr('会長の名前', 'Your name'), tr('会長', 'Boss')),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: FilledButton(
                key: const Key('start'),
                onPressed: () => widget.ctl.start(mode: mode, bg: bg, gymName: gym.text, boss: boss.text),
                style: FilledButton.styleFrom(backgroundColor: C.red, minimumSize: const Size.fromHeight(52)),
                child: Text(tr('ジムを始める', 'Open the gym'), style: ts(16, w: FontWeight.w800)),
              ),
            ),
          ]),
        ),
      );

  Widget _field(TextEditingController c, String label, String hint) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: TextField(
          controller: c,
          maxLength: 16,
          style: ts(15),
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            counterText: '',
            filled: true,
            fillColor: C.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          ),
        ),
      );
}

class _Pick extends StatelessWidget {
  const _Pick({required this.selected, required this.title, required this.body, required this.onTap});
  final bool selected;
  final String title, body;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected ? C.surface2 : C.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: selected ? C.red : C.line, width: selected ? 1.5 : 1),
            ),
            child: Row(children: [
              Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? C.red : C.faint, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: ts(15, w: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(body, style: ts(12, c: C.sub, h: 1.45)),
                ]),
              ),
            ]),
          ),
        ),
      );
}
