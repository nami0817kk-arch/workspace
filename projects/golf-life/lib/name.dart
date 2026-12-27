import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/life.dart';
import 'life_screen.dart';
import 'save.dart';
import 'text.dart';
import 'theme.dart';

/// 男子か女子かと、名前を決める。候補から選んでも、打ち込んでもよい。
class NameScreen extends StatefulWidget {
  const NameScreen({super.key});

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final _rng = Random();
  bool _female = false;
  late List<String> _families = _some(familyNames), _givens = _some(givenNames[0]);
  late final _family = TextEditingController(text: _families.first), _given = TextEditingController(text: _givens.first);

  List<String> _some(List<String> all) => ([...all]..shuffle(_rng)).take(6).toList();

  void _gender(bool female) => setState(() {
        _female = female;
        _givens = _some(givenNames[female ? 1 : 0]);
        _given.text = _givens.first;
      });

  void _begin() {
    final life = Life(family: _family.text.trim(), given: _given.text.trim(), female: _female);
    Save.update(life);
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => LifeScreen(life)));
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
    final ok = _family.text.trim().isNotEmpty && _given.text.trim().isNotEmpty;
    return PageFrame(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: [
            ArtHeader(_female ? 'child_f' : 'child', height: (MediaQuery.sizeOf(context).height * .26).clamp(90, 340)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(nameTitle, style: title(28)),
                const Rule(),
                const Text(nameText),
                const SizedBox(height: 10),
                Row(children: [
                  for (final (i, g) in genders.indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Panel(selected: _female == (i == 1), onTap: () => _gender(i == 1), child: Center(child: Text(g, style: bold(16)))),
                    ),
                  ],
                ]),
                const SizedBox(height: 14),
                _field(familyLabel, _family, _families, () => _families = _some(familyNames)),
                _field(givenLabel, _given, _givens, () => _givens = _some(givenNames[_female ? 1 : 0])),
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
