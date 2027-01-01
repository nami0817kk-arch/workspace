import 'dart:math';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import 'game/life.dart';
import 'life_screen.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';
import 'wrap.dart';

/// 名前を決める。候補から選んでも、打ち込んでもよい。
class NameScreen extends StatefulWidget {
  const NameScreen({super.key});

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final _rng = Random();
  late List<Trait> _traits = drawTraits(_rng);
  int? _alias;
  late List<String> _families = _some(familyNames), _givens = _some(givenNames);
  late final _family = TextEditingController(text: _families.first), _given = TextEditingController(text: _givens.first);

  List<String> _some(List<String> all) => ([...all]..shuffle(_rng)).take(6).toList();

  void _begin() {
    final given = _given.text.trim();
    final life = Life(family: _family.text.trim(), given: given, gifts: _traits);
    life.alias = _alias;
    Save.update(life);
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => LifeScreen(life)), (r) => r.isFirst);
  }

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
        Wrap(spacing: 6, runSpacing: 8, children: [
          for (final n in names)
            Panel(
              selected: c.text == n,
              onTap: () => setState(() => c.text = n),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              child: Text(n, style: bold(16)),
            ),
        ]),
        const SizedBox(height: 14),
      ]);

  @override
  Widget build(BuildContext context) {
    final mixes = mixOf(_traits);
    final ok = _family.text.trim().isNotEmpty && _given.text.trim().isNotEmpty;
    return PageFrame(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: [
            ArtHeader('spring', height: (MediaQuery.sizeOf(context).height * .26).clamp(90, 340)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(nameTitle, style: title(28)),
                const Rule(),
                const Text(nameText),
                const SizedBox(height: 10),
                Row(children: [
                  Text(traitLabel, style: title(17)),
                  const Spacer(),
                  TextButton(onPressed: () => setState(() {
                        _traits = drawTraits(_rng);
                        _alias = null;
                      }), child: Text(traitOther, style: bold(13.5, turf))),
                ]),
                for (final t in _traits) ...[
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(traitTexts[t.id]!.$1, style: title(20, navy)),
                      Text(traitTexts[t.id]!.$2, style: bold(14)),
                      if (t.fit.isNotEmpty) Text(fitHow(t), style: small.copyWith(color: turf)),
                      Text(wakeHow(traitTexts[t.id]!.$3), style: small),
                    ]),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_traits.length == 1) Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(soleName, style: title(20, gold)), const Text(soleHow, style: small)])),
                if (mixes.length > 1) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(comboPick, style: bold(14))),
                for (final c in mixes) ...[
                  Panel(
                    selected: mixes.length > 1 && c == (_alias ?? mixes.first),
                    onTap: mixes.length > 1 ? () => setState(() => _alias = c) : null,
                    child: Text(comboTexts[c].$1, style: title(20, gold)),
                  ),
                  const SizedBox(height: 8),
                ],
                if (mixes.isNotEmpty) const Text(comboHow, style: small),
                const SizedBox(height: 12),
                _field(familyLabel, _family, _families, () => _families = _some(familyNames)),
                _field(givenLabel, _given, _givens, () => _givens = _some(givenNames)),
              ]),
            ),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: FilledButton(onPressed: ok ? _begin : null, child: Text(ok ? nameDone : nameEmpty)),
          ),
        ),
      ]),
    );
  }
}
