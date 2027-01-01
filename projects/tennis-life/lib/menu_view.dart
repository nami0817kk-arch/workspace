import 'dart:math';

import 'package:flutter/material.dart';

import 'game/ball.dart';
import 'game/data.dart';
import 'game/pupil.dart';
import 'game/season.dart';
import 'game/tactic.dart';
import 'l10n.dart';
import 'tally_view.dart';
import 'ui.dart';

/// 成長ポイントの、ため方と使い道。
void openPoints(BuildContext context, Season s) => sheet(context, tr('成長ポイント', 'Growth points'), (context) => [
      Pair(tr('いま持っている', 'You have'), '${s.stock}'),
      Pair(tr('今年もらった', 'Earned this year'), '${s.flow[0]}'),
      Pair(tr('今年使った', 'Spent this year'), '${s.flow[1]}'),
      Item(tr('試合でもらえる。格上・大きな大会・接戦ほど多く、負けても入る', 'Earned in matches: more against stronger rivals, at bigger events and in close matches, even when you lose')),
      Item(tr('好きな能力を上げるか、スキルを覚える・磨くのに使う。高い能力ほど多く要り、得意な能力は安い', 'Spend them to raise any ability, or to learn and sharpen skills. High abilities cost more, and talents cost less')),
    ]);

/// 持っている成長ポイント。
class Stock extends StatelessWidget {
  const Stock(this.s, {super.key});
  final Season s;

  @override
  Widget build(BuildContext context) => Pair(tr('成長ポイント', 'Growth points'), '${s.stock}', onTap: () => openPoints(context, s));
}

/// ポイントが足りないとき、いちばん近い使い道まであといくつか。
String _short(Season s) {
  final near = s.nearest;
  return near == null
      ? tr('上げられるものは、もう無い', 'Nothing left to raise')
      : tr('あと${near.$2}で「${near.$1}」。試合でたまる', '${near.$2} more for ${near.$1}. Matches earn them');
}

/// 段を、塗った星と白い星で。
String starsOf(int step) => '★' * step + '☆' * (Skill.most - step);

/// 練習の画面。何を伸ばすかを1つ選ぶだけ。中身の練習はコーチが組む。
class WorkView extends StatelessWidget {
  const WorkView(this.s, {super.key, required this.work, required this.picks, required this.frames, required this.notes, required this.onWork, required this.change, required this.onPlan, required this.onDone, required this.onBack});
  final Season s;
  final Work work;

  /// この回の予定。最後の1つが、自分で戦う大会。
  final List<Fair> picks;

  /// 練習を置ける枠の数（1週に2つ）。
  final int frames;

  /// 選んだ練習の知らせ。true なら良い知らせ。
  final List<(String, bool)> notes;
  final void Function(Work) onWork;
  final void Function(VoidCallback) change;
  final VoidCallback onPlan, onDone, onBack;

  Event? get _main => picks.lastOrNull?.event;

  /// 備える組み立てを選ぶ。当たりそうな相手を添える。
  void _study(BuildContext context) {
    final e = _main;
    if (e == null) return;
    final path = [for (final (i, p) in s.preview(e)) (i, p, p.on(e.surface, e.title, 0).usual)], first = path.firstOrNull?.$1 ?? 0;
    String when(int i) => i == first ? tr('初戦', 'first match') : tr('${i - first + 1}試合目', 'match ${i - first + 1}');
    sheet(context, tr('どの組み立てに備える？', 'Prepare for which game plan?'), (context) => [
          Item(tr('${e.title}で、勝ち進むと当たりそうな相手の、ふだんの組み立て。その形で来た相手から点が取りやすくなり、早く読める。外れると効かない', 'The usual plans of those you may meet at the ${e.title}. When someone plays the one you pick, you win more points and read it sooner. If nobody does, it does nothing')),
          for (final c in Scheme.values)
            Item('${c.label}',
                key: ValueKey('study_${c.name}'),
                strong: true,
                now: c == s.studyOf(e),
                note: path.any((x) => x.$3 == c) ? [for (final (i, p, u) in path) if (u == c) '${when(i)} ${p.name}'].join(tr('・', ' · ')) : tr('当たりそうな人はいない', 'nobody on your path'),
                onTap: () {
                  Navigator.pop(context);
                  change(() => s.studyOn = c);
                }),
        ]);
  }

  /// 押すと何が起きるかを1行で。
  String _note(Work w) => switch (w) {
        Work.rest => tr('疲れがいちばん抜ける。能力は伸びない', 'Clears the most fatigue. No ability gains'),
        Work.home => tr('母のごはんで休む。沈んだ調子が戻る', 'Your mother\'s cooking. Lifts you out of a slump'),
        Work.study => _main == null ? tr('出る大会を決めると選べる', 'Choose an event first') : tr('「${s.studyOf(_main!).label}」に備える。当たると勝ちやすい', 'Prepare for ${s.studyOf(_main!).label}. Easier wins if they play it'),
        Work.special => s.nextFeat == null
            ? tr('スキルを★3まで磨くと、必殺技の特訓ができる', 'Sharpen a skill to three stars to train a special')
            : tr('「${s.featGoal(s.nextFeat!)}」の特訓（${s.nextFeat == s.feat ? s.featDone : 0}/${Season.featNeed}）', 'Train ${s.featGoal(s.nextFeat!)} (${s.nextFeat == s.feat ? s.featDone : 0}/${Season.featNeed})'),
        _ => [for (final f in Facet.inside(w.ability!)) whole('${f.label} ${s.facet(f)}')].join(tr('・', ' · ')),
      };

  @override
  Widget build(BuildContext context) {
    final (tip, why) = s.advice(_main);
    final menu = s.menuFor(work, frames), on = s.subjectOf(work) is Ability && menu.any((d) => d.trains(s.subjectOf(work)!)) ? s.subjectOf(work) : null;
    // 3つに分けた1つぶん。日によって、この半分にも倍にもなる
    final each = on == null ? 0.0 : s.forecast(menu, on) / 3;
    final e = _main, path = e == null ? const [] : s.preview(e), hits = {if (e != null) for (final a in Ability.values) a: s.openTo(a, e)};
    final aimed = hits[work.ability] ?? const [];
    final after = s.loadAfter(menu, picks.isEmpty ? 0 : picks.length - 1);
    Widget row(Work w) {
      final able = s.canDo(w, _main), a = w.ability;
      return Item(
        '${w.label}',
        key: ValueKey('work_${w.name}'),
        strong: true,
        now: w == work,
        color: able ? null : subColor,
        note: _note(w),
        onTap: !able
            ? null
            : () {
                onWork(w);
                if (w == Work.study) _study(context);
              },
        tail: [
          // 印が多いときは2段に折り返す
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 124),
            child: Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
              if (hits[a]?.length case final n? when n > 0) Text(tr('$n人に通る', 'hits $n'), style: thick(12, blueColor)),
              if (w == tip) Text(tr('すすめ', 'Tip'), style: thick(12, blueColor)),
              if (a != null && s.talentKnown(a) && s.talents[a.index].price < 1) Text('${s.talents[a.index].label}', style: thick(12, subColor)),
              if (a != null && a == s.flaw) Text(tr('課題', 'Flaw'), style: thick(12, redColor)),
            ]),
          ),
          if (a != null) Cell('${s.abilities[a.index]}', 30),
        ],
      );
    }

    return board(
      key: ValueKey('menu${s.now}'),
      title: tr('練習', 'Practice'),
      onBack: onBack,
      bottom: [
        if (on != null)
          Numbers([
            for (final f in Facet.inside(on))
              (
                '${f.label} ${s.facet(f)}',
                each / s.costToRaise(f) >= .95 ? tr('+${(each / s.costToRaise(f)).round()}前後', 'about +${(each / s.costToRaise(f)).round()}') : tr('+1の ${(each / s.costToRaise(f) * 100).round()}%', '${(each / s.costToRaise(f) * 100).round()}% of +1'),
                each / s.costToRaise(f) >= .95 || s.filled(f) == 0 ? null : tr('${s.filled(f)}% たまっている', '${s.filled(f)}% filled'),
              )
          ]),
        if (on == null && work.ability != null) Item(tr('体が重いので、この回は休みだけになり、能力は伸びない', 'Your body is too heavy. This will all be rest, with no gains'), color: redColor),
        Pair(tr('大会の前の体', 'Body before the event'), '${s.load.label} → ${after.label}', color: after.index >= Load.heavy.index ? redColor : null),
        NextButton(tr('「${work.label}」で行く', 'Confirm: ${work.label}'), onDone),
      ],
      children: [
        Head(tr('何を伸ばす？', 'What will you work on?'), tr('空いている週 ${frames ~/ 2}', 'free weeks: ${frames ~/ 2}')),
        Item(s.coach == Coach.alone ? tr('すすめは「${tip.label}」。$why', 'Suggested: ${tip.label}. $why') : tr('${s.nameOf(Who.coach)}のすすめは「${tip.label}」。$why', '${s.nameOf(Who.coach)} suggests: ${tip.label}. $why')),
        if (e != null)
          Item(tr('「◯人に通る」は、${e.title}で当たりそうな${path.length}人のうち、弱い所を突ける人数。その相手から、大会の間ずっと点が取りやすい',
              '"hits" is how many of your ${path.length} likely opponents at the ${e.title} it hurts. Points come easier against them all event')),
        for (final a in Ability.values) row(Work.of(a)),
        Head(tr('ほかの過ごし方', 'Or instead')),
        for (final w in const [Work.special, Work.study, Work.rest, Work.home]) row(w),
        if (notes.isNotEmpty || aimed.isNotEmpty || on != null) Head(tr('「${work.label}」を選ぶと', 'With ${work.label}')),
        if (aimed.isNotEmpty) Item(tr('弱い所を突ける：${[for (final (_, p) in aimed) p.name].join('・')}', 'Hits the weak spot of ${[for (final (_, p) in aimed) p.name].join(', ')}'), color: blueColor),
        if (on != null && work.ability == null) Item(tr('残りの時間は「${on.label}」の練習をする', 'The rest of the time goes to ${on.label}')),
        if (on != null && !s.junior)
          Item(tr('ときどき、スキルをひらめく：${[for (final k in Skill.of(on)) '${k.label}${s.stepOf(k) > 0 ? '（覚えた）' : ''}'].join('・')}', 'You may pick up a skill: ${[for (final k in Skill.of(on)) '${k.label}${s.stepOf(k) > 0 ? ' (known)' : ''}'].join(', ')}')),
        for (final (t, ok) in notes) Item(t, color: ok ? blueColor : redColor),
        Item(tr('合間の大会を減らすと、空いている週が増える', 'Fewer extra events means more practice'), onTap: onPlan, tail: [Text(tr('予定へ', 'Plan'), style: thick(null, blueColor))]),
      ],
    );
  }
}

/// 育てる画面。能力値・スキル・必殺技の3つを、上の札で切り替える。
class RaiseView extends StatefulWidget {
  const RaiseView(this.s, {super.key, required this.change, required this.onBack, required this.done, required this.onDone, this.open});
  final Season s;
  final void Function(VoidCallback) change;
  final VoidCallback onBack, onDone;

  /// 下のボタンの字。
  final String done;

  /// 始めから開いておく能力。
  final Ability? open;

  @override
  State<RaiseView> createState() => _RaiseViewState();
}

class _RaiseViewState extends State<RaiseView> {
  Season get s => widget.s;
  late Ability? _open = widget.open;
  int _tab = 0;

  /// 直前に上がったもの。
  String? _done;

  void _raise(Facet f) => widget.change(() {
        s.raise(f);
        _done = tr('${f.label}が ${s.facet(f)} になった', '${f.label} is now ${s.facet(f)}');
      });

  /// 型の組み立てか、効く場面。
  String _why(Facet f) {
    for (final c in Scheme.first(s.style)) {
      if (c.facets.contains(f)) return tr('試合の手「${c.label}」に効く', 'Powers your ${c.label} game');
    }
    return '${f.when}';
  }

  void _about(Facet f) => sheet(context, '${f.label}${tr('　', '  ')}${s.facet(f)}', (context) => [
        Pair(tr('効く場面', 'When it matters'), '${f.when}'),
        Pair(tr('1つ上げるのに使う', 'Cost of +1'), s.capped(f) ? '−' : '${s.costToRaise(f)}'),
        Pair(tr('「${f.of.label}」の才能', 'Talent for ${f.of.label}'), s.talentKnown(f.of) ? '${s.talents[f.of.index].label}' : tr('まだわからない', 'Not known yet')),
        for (final c in Scheme.values.where((c) => c.facets.contains(f))) Pair(tr('効く試合の手', 'Match plan'), '${c.label}'),
        if (s.lopsided(f)) Item(tr('同じ「${f.of.label}」のほかの2つを、先に上げよう', 'Raise the other two under ${f.of.label} first')),
      ]);

  String _fade(Ability a) => s.fadeOf(a, s.age + 1, s.tended).toStringAsFixed(1);

  Widget _up(Facet f, String key) => SizedBox(
        width: 96,
        child: Flat(
            s.capped(f)
                ? tr('最高', 'Max')
                : s.lopsided(f)
                    ? tr('ほかを先に', 'Others first')
                    : tr('+1（${s.costToRaise(f)}）', '+1 (${s.costToRaise(f)})'),
            s.canRaise(f) ? () => _raise(f) : null,
            key: ValueKey('$key${f.name}')),
      );

  List<Widget> _ability(BuildContext context, Ability a) {
    final on = _open == a, small = smallOn(context);
    return [
      Semantics(
        button: true,
        expanded: on,
        child: InkWell(
          key: ValueKey('ab_${a.name}'),
          onTap: () => setState(() => _open = on ? null : a),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: lineColor))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${a.label}', style: thick(13.5)),
                  Text.rich(
                      TextSpan(children: [
                        for (final (i, f) in Facet.inside(a).indexed) ...[
                          TextSpan(text: '${i > 0 ? tr('・', ' · ') : ''}${whole('${f.label} ')}'),
                          TextSpan(text: whole('${s.facet(f)}'), style: TextStyle(fontWeight: FontWeight.w700, color: s.canRaise(f) ? blueColor : inkColor)),
                        ],
                      ]),
                      style: small),
                ]),
              ),
              const SizedBox(width: 8),
              Text('${s.abilities[a.index]}', style: digits(20)),
              SizedBox(width: 72, child: Text(s.talentKnown(a) && s.talents[a.index] != Talent.normal ? '${s.talents[a.index].label}' : '', textAlign: TextAlign.end, style: small)),
              Icon(on ? Icons.remove : Icons.add, size: 18, color: subColor),
            ]),
          ),
        ),
      ),
      if (on)
        for (final f in Facet.inside(a))
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
            child: Row(children: [
              Expanded(
                child: InkWell(
                  onTap: () => _about(f),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${f.label}${tr('　', '  ')}${s.facet(f)}', style: thick()),
                    Text('${f.when}', style: small),
                    Text(tr('くわしく', 'More'), style: small.copyWith(color: blueColor, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              _up(f, 'facet_'),
            ]),
          ),
      if (on && Kind.of(a).isNotEmpty) ...ballRows(Arm(s.hero, tall: s.me.tall), only: Kind.of(a)),
    ];
  }

  Widget _act(String label, VoidCallback? go, String key) => SizedBox(width: 96, child: Flat(label, go, key: ValueKey(key)));

  // ---- 能力値 ----

  List<Widget> _abilities() {
    final tips = s.tips;
    return [
      Head(tr('おすすめ', 'Suggested'), tips.isEmpty ? '' : tr('先に上げるとよい順', 'best first')),
      if (tips.isEmpty) Item(_short(s)),
      for (final f in tips) Item('${f.label}${tr('　', '  ')}${s.facet(f)}', strong: true, note: _why(f), tail: [_up(f, 'tip_')]),
      if (s.tending) ...[
        Head(tr('長く戦うために', 'To play longer')),
        Item(tr('体の手入れ（${s.tended}／${Season.tendMost}）', 'Body care (${s.tended}/${Season.tendMost})'),
            strong: true,
            note: tr('年末の衰え：足と体力 −${_fade(Ability.footwork)}${_fade(Ability.serve) == '0.0' ? '' : '・サーブなど −${_fade(Ability.serve)}'}。1回で20%軽くなる', 'Year-end decline: feet and stamina −${_fade(Ability.footwork)}${_fade(Ability.serve) == '0.0' ? '' : ', serve and others −${_fade(Ability.serve)}'}. Each one eases it by 20%'),
            tail: [
              _act(
                  s.tended == Season.tendMost ? tr('今年は十分', 'Done this year') : tr('手入れ（${s.tendCost}）', 'Care (${s.tendCost})'),
                  s.canTend
                      ? () => widget.change(() {
                            s.tend();
                            _done = tr('体を手入れした。今年の衰えが軽くなる', 'You looked after your body. This year will take less out of you');
                          })
                      : null,
                  'tend'),
            ]),
        if (s.teaching)
          Item(tr('若手に教える', 'Teach a youngster'),
              strong: true,
              note: s.pupil == 0 ? tr('年に1度。強さは変わらない', 'Once a year. It does not change your strength') : s.pupilAt == s.year ? '${lessonsGiven[min(s.pupil, lessonsGiven.length) - 1].$1}' : tr('教え子のトマ・${s.pupil}回教えた', 'Your student Toma, taught ${s.pupil} time(s)'),
              tail: [_act(s.pupilAt == s.year ? tr('また来年', 'Next year') : tr('教える（${Season.teachCost}）', 'Teach (${Season.teachCost})'), s.canTeach ? () => widget.change(s.teach) : null, 'teach')]),
      ],
      Head(tr('すべての能力', 'All abilities'), tr('緑はいま上げられる', 'green: ready to raise')),
      for (final a in Ability.values) Builder(builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _ability(context, a))),
      const SizedBox(height: 8),
      Builder(builder: (context) => Text(tr('練習でその場で上がり、試合でもらう成長ポイントで好きな所を上げられる。高いほど上がりにくく、得意は上がりやすい。', 'Practice raises them on the spot, and growth points from matches raise any you like. Higher is harder, talents are easier.'), style: smallOn(context))),
    ];
  }

  // ---- スキル ----

  Widget _skill(Skill k) {
    final step = s.stepOf(k), hint = s.hints[k] ?? 0, x = k.shot;
    return Item('${k.label}${tr('　', '  ')}${starsOf(step)}',
        strong: true,
        note: [
          '${k.cue}',
          if (hint > 0) tr('コツ$hint（${hint * 10}%引き）', 'insight $hint (${hint * 10}% off)'),
          if (k.mate case final m?) tr('必殺技「${m.arts[s.stageOf(m)]}」と相性が良い', 'pairs with ${m.arts[s.stageOf(m)]}'),
          if (x != null) s.signatures.contains(x) ? tr('必殺技「${x.arts.first}」のもと', 'root of ${x.arts.first}') : tr('★3で必殺技「${x.arts.first}」の特訓へ', 'three stars unlock ${x.arts.first}'),
        ].join(tr('・', ' · ')),
        tail: [
          if (step == Skill.most)
            Text(tr('極めた', 'Mastered'), style: thick(12, blueColor))
          else
            _act(
                step == 0 ? tr('覚える（${s.skillCost(k)}）', 'Learn (${s.skillCost(k)})') : tr('磨く（${s.skillCost(k)}）', 'Sharpen (${s.skillCost(k)})'),
                s.canLearn(k)
                    ? () => widget.change(() {
                          s.learn(k);
                          _done = step == 0 ? tr('スキル「${k.label}」を覚えた', 'Learned ${k.label}') : tr('「${k.label}」が${starsOf(step + 1)}になった', '${k.label} is now ${starsOf(step + 1)}');
                        })
                    : null,
                'skill_${k.name}'),
        ]);
  }

  List<Widget> _skills(BuildContext context) => [
        const SizedBox(height: 10),
        Text(
            s.junior
                ? tr('スキルを磨けるのは、18歳から。', 'You can build skills from age 18.')
                : tr('覚えたスキルは、書いてある場面で全部効く。試合での戦い方で「コツ」が入り、入るほど安く覚えられる。練習中にひらめくこともある。', 'Every skill you know works in its own situation. The way you play earns insight, which makes a skill cheaper. Sometimes one clicks in practice.'),
            style: const TextStyle(fontSize: 12, color: subColor, height: 1.4)),
        for (final a in Ability.values) ...[
          Head('${a.label}', '${[for (final k in Skill.of(a)) s.stepOf(k)].reduce((x, y) => x + y)}/${Skill.most * 3}'),
          for (final k in Skill.of(a)) _skill(k),
        ],
      ];

  // ---- 必殺技 ----

  List<Widget> _art(Shot x) {
    final has = s.signatures.contains(x), stage = s.stageOf(x), feat = s.feat == x, can = s.canFeat(x), hits = s.mastery[x] ?? 0, root = x.root!;
    final left = has && stage < 2 ? Shot.steps[stage] - hits : 0;
    final state = feat && can
        ? tr('特訓中 ${s.featDone}／${Season.featNeed}', 'Training ${s.featDone}/${Season.featNeed}')
        : can
            ? tr('特訓できる', 'Ready to train')
            : has
                ? [tr('1段目', 'Stage 1'), tr('2段目', 'Stage 2'), tr('極めた', 'Mastered')][stage]
                : tr('あと★${Skill.most - s.stepOf(root)}', '${Skill.most - s.stepOf(root)} star(s) to go');
    final next = has
            ? stage == 2
                ? tr('もう、これ以上は無い', 'There is nothing beyond this')
                : can
                    ? tr('特訓すると「${s.featGoal(x)}」に進化する', 'Training evolves it into ${s.featGoal(x)}')
                    : tr('試合であと$left回決めると進化の特訓', 'Land it $left more time(s) in matches to train the next form')
            : s.meets(x)
                ? tr('練習で「必殺技の特訓」を選ぶと覚えられる', 'Choose Special training in practice to learn it')
                : tr('スキル「${root.label}」${starsOf(s.stepOf(root))} を★3にすると特訓できる', 'Take ${root.label} ${starsOf(s.stepOf(root))} to three stars to train it');
    final link = x.link(s.skills);
    return [
      Item('${x.arts[stage]}', strong: true, note: '${x.label}${tr('・', ' · ')}$next', tail: [
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(state, style: thick(12, has || can ? blueColor : subColor)),
          if (has) Text(tr('$hits回決めた', 'landed $hits'), style: const TextStyle(fontSize: 11.5, color: subColor)),
        ]),
        if (can && s.nextFeat != x) _act(tr('先に特訓', 'Train first'), () => widget.change(() => s.aimFeat(x)), 'feat_${x.name}'),
      ]),
      Item(tr('相性', 'Pairing'),
          key: ValueKey('mates_${x.name}'),
          note: [for (final k in x.mates) '${k.label} ${starsOf(s.stepOf(k))}'].join(tr('・', ' · ')),
          onTap: () => _mates(x),
          tail: [Text(link == 0 ? tr('まだ', 'None yet') : tr('流れ +$link点', '+$link points'), style: thick(12, link == 0 ? subColor : blueColor)), const Icon(Icons.chevron_right, size: 18, color: subColor)]),
    ];
  }

  /// 相性のくわしい説明。
  void _mates(Shot x) => sheet(context, tr('「${x.arts[s.stageOf(x)]}」と相性の良いスキル', 'Skills that pair with ${x.arts[s.stageOf(x)]}'), (context) => [
        for (final k in x.mates) Item('${k.label}${tr('　', '  ')}${starsOf(s.stepOf(k))}', strong: true, note: '${k.ability.label}${tr('・', ' · ')}${k.cue}'),
        Pair(tr('★の合計', 'Total stars'), '${x.mates.fold(0, (n, k) => n + s.stepOf(k))}/6'),
        Pair(tr('技のあとの流れ', 'Momentum after the special'), tr('${2 + s.stageOf(x) + x.link(s.skills)}点', '${2 + s.stageOf(x) + x.link(s.skills)} points')),
        Item(tr('★が2つたまるごとに、流れが1点長くなる。いちばん相性のそろった技が切り札になり、ふだんの1点も取りやすくなる', 'Every 2 stars add a point of momentum. Your best-paired special becomes your trump card and helps on ordinary points too')),
      ]);

  List<Widget> _arts() => [
        const SizedBox(height: 10),
        Text(
            s.junior
                ? tr('必殺技の特訓は、18歳から。', 'You can train specials from age 18.')
                : tr('覚えた技は全部使える。1試合に1回、大事な1点で出す。もとのスキルを★3まで磨くと特訓でき、試合で決めるほど次の技へ近づく。相性の良いスキルをそろえると、さらに強くなる。', 'Every special you know is ready to use, once a match on a big point. Take its root skill to three stars to train it, then land it in matches to reach the next form. Build the skills that pair with it to make it stronger still.'),
            style: const TextStyle(fontSize: 12, color: subColor, height: 1.4)),
        Head(tr('覚えている技', 'Learned'), '${s.signatures.length}/8'),
        if (s.signatures.isEmpty) Item(tr('まだ無い', 'None yet')),
        for (final x in s.signatures) ..._art(x),
        if (s.wishes.isNotEmpty) Head(tr('これから覚える技', 'Still to learn'), tr('近い順', 'closest first')),
        for (final x in s.wishes) ..._art(x),
      ];

  @override
  Widget build(BuildContext context) => board(
        key: ValueKey('raise${s.now}_$_tab'),
        title: tr('育てる', 'Grow'),
        onBack: widget.onBack,
        stick: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Stock(s),
          const SizedBox(height: 8),
          Row(spacing: 6, children: [
            for (final (i, t) in [tr('能力値', 'Abilities'), tr('スキル', 'Skills'), tr('必殺技', 'Specials')].indexed) Expanded(child: Flat(t, () => setState(() {
                  _tab = i;
                  _done = null;
                }), on: i == _tab, key: ValueKey('grow$i'))),
          ]),
        ]),
        bottom: [
          if (_done case final t?) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, textAlign: TextAlign.center, style: thick(13, blueColor))),
          if (_tab < 2) ...[
            Flat(
                tr('成長ポイントをコーチに任せる', 'Let your coach spend the points'),
                () => widget.change(() {
                      final (up, learned) = s.autoSpend();
                      final all = [for (final k in learned) '${k.label}${starsOf(s.stepOf(k))}', for (final e in up.entries) tr('${e.key.label}+${e.value}', '${e.key.label} +${e.value}')];
                      _done = all.isEmpty ? tr('今は、使えるものが無い', 'Nothing to spend on right now') : tr('育った：${all.join('・')}', 'Improved: ${all.join(', ')}');
                    }),
                key: const ValueKey('auto')),
            const SizedBox(height: 8),
          ],
          NextButton(widget.done, widget.onDone),
        ],
        children: _tab == 0 ? _abilities() : _tab == 1 ? _skills(context) : _arts(),
      );
}
