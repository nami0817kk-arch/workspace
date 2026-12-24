import 'dart:math';

import 'package:flutter/material.dart' hide Hero;
import 'package:flutter/services.dart';

import 'game/data.dart';
import 'text.dart';
import 'theme.dart';

/// 名前を決める。候補から選んでも、打ち込んでもよい。名字は、子なら受け継ぐ。
class NameView extends StatefulWidget {
  const NameView(this.hero, {super.key, required this.old, required this.onDone});
  final Hero hero;

  /// 名前の無かった版の続きか。
  final bool old;
  final void Function(String family, String given) onDone;

  @override
  State<NameView> createState() => _NameViewState();
}

class _NameViewState extends State<NameView> {
  final _rng = Random();
  late final bool _born = widget.hero.family.isNotEmpty;
  late List<String> _families = _some(familyNames), _givens = _some(givenNames[widget.hero.female ? 1 : 0]);
  late final _family = TextEditingController(text: _born ? widget.hero.family : _families.first), _given = TextEditingController(text: _givens.first);

  List<String> _some(List<String> all) => ([...all]..shuffle(_rng)).take(6).toList();

  @override
  void dispose() {
    _family.dispose();
    _given.dispose();
    super.dispose();
  }

  Widget _field(String label, TextEditingController c, List<String> names, VoidCallback more) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text(label, style: title(17)),
          const Spacer(),
          TextButton(onPressed: () => setState(more), child: Text(nameOther, style: bold(13.5, turf))),
        ]),
        TextField(
          controller: c,
          onChanged: (_) => setState(() {}),
          inputFormatters: [LengthLimitingTextInputFormatter(6), FilteringTextInputFormatter.singleLineFormatter],
          style: bold(20),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: card,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: line)),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final n in names)
            Panel(
              selected: c.text == n,
              onTap: () => setState(() => c.text = n),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(n, style: bold(16)),
            ),
        ]),
        const SizedBox(height: 14),
      ]);

  @override
  Widget build(BuildContext context) {
    final h = widget.hero, family = _family.text.trim(), given = _given.text.trim(), ok = family.isNotEmpty && given.isNotEmpty;
    return LayoutBuilder(
      builder: (_, box) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: [
            ArtHeader(widget.old ? h.art('lesson') : h.female ? 'child_f' : 'child', height: (box.maxHeight * .28).clamp(90, 340)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(widget.old ? nameAsk : nameTitle, style: title(26)),
                Text(widget.old ? nameOld : h.legacy == null ? nameText : nameTextHeir),
                const SizedBox(height: 10),
                if (_born) ...[
                  Text(familyLabel, style: title(17)),
                  Text(family, style: bold(24)),
                  const SizedBox(height: 10),
                ] else
                  _field(familyLabel, _family, _families, () => _families = _some(familyNames)),
                _field(givenLabel, _given, _givens, () => _givens = _some(givenNames[h.female ? 1 : 0])),
              ]),
            ),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: FilledButton(onPressed: ok ? () => widget.onDone(family, given) : null, child: Text(ok ? nameDone : nameEmpty)),
          ),
        ),
      ]),
    );
  }
}
