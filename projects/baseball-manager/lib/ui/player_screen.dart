import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/flavor.dart';
import '../game/marks.dart';

import '../game/career.dart';
import '../game/exp.dart';
import '../game/difficulty.dart';
import '../game/game.dart';
import '../game/heritage.dart';
import '../game/life_log.dart';
import '../game/path.dart' show overall;
import '../game/player.dart';
import '../game/records.dart';
import '../game/snapshot.dart';
import 'art/avatar.dart';
import '../game/skills.dart';
import '../game/talent.dart';
import 'labels.dart';
import 'records_screen.dart';
import 'widgets.dart';

/// 選手情報: プロフィール・成績・経歴。育成中の選手も、殿堂に残った過去の選手も見られる。
class PlayerScreen extends StatelessWidget {
  const PlayerScreen({
    super.key,
    required this.snapshot,
    this.game,
    this.initialTab = 0,
  });

  final PlayerSnapshot snapshot;

  /// 育成中の選手なら渡す(体力・やる気・まわりの人たちも出す)。
  final Game? game;
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Text(snapshot.name),
          actions: [
            Builder(
              builder: (context) => IconButton(
                key: const Key('copy-profile'),
                tooltip: '選手カードをコピー',
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  final m = ScaffoldMessenger.of(context);
                  await Clipboard.setData(
                      ClipboardData(text: profileCardText(snapshot)));
                  m.showSnackBar(
                      const SnackBar(content: Text('選手カードをコピーしました')));
                },
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(
                  key: Key('tab-profile'),
                  child:
                      FittedBox(fit: BoxFit.scaleDown, child: Text('プロフィール'))),
              Tab(
                  key: Key('tab-records'),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('成績'))),
              Tab(
                  key: Key('tab-career'),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('経歴'))),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ProfileTab(snapshot: snapshot, game: game),
            _Scroll(child: RecordsView(snapshot: snapshot)),
            _Scroll(child: _CareerTab(snapshot: snapshot)),
          ],
        ),
      ),
    );
  }
}

/// コピーする選手カード。プロフィールに、本業の能力をランクと数字で添える
/// (「能力: ミートC61・パワーD55・…」。パワプロの選手カードのように)。
String profileCardText(PlayerSnapshot s) => [
      profileText(s),
      '能力: ${[
        for (final a in mainAbilitiesOf(s.role))
          '${abilityLabel(a)}${rankOf(s.of(a))}${s.of(a)}'
      ].join('・')}',
    ].join('\n');

class _Scroll extends StatelessWidget {
  const _Scroll({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(padding: const EdgeInsets.all(12), children: [child]),
      ),
    );
  }
}

/// 総合評価(能力の平均)。二刀流は得意なほう。
double overallOf(PlayerSnapshot s) => overall(Player(
      name: s.name,
      role: s.role,
      age: s.age,
      potential: s.potential,
      abilities: s.abilities,
    ));

/// 素質を星5つで。
String potentialStars(int potential) => talentStars(potential);

Player _playerOf(PlayerSnapshot s) => Player(
    name: s.name,
    role: s.role,
    age: s.age,
    potential: s.potential,
    abilities: s.abilities);

Ability _best(PlayerSnapshot s) {
  final a = mainAbilitiesOf(s.role);
  return a
      .reduce((x, y) => (s.abilities[y] ?? 0) > (s.abilities[x] ?? 0) ? y : x);
}

Ability _worst(PlayerSnapshot s) {
  final a = mainAbilitiesOf(s.role);
  return a
      .reduce((x, y) => (s.abilities[y] ?? 0) < (s.abilities[x] ?? 0) ? y : x);
}

/// 先の見通しを出す年齢(5年先、ただし25歳か30歳の区切りまで)。
int _toAge(int age) => age < 25 ? 25 : (age < 30 ? 30 : age + 5);

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.snapshot, required this.game});
  final PlayerSnapshot snapshot;
  final Game? game;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    final p = Player(
      name: s.name,
      role: s.role,
      age: s.age,
      potential: s.potential,
      abilities: s.abilities,
      traits: s.traits,
      skills: s.skills,
    );
    final ov = overallOf(s).round();
    final proYears = s.records.where((r) => r.stage == Stage.pro).length;
    return _Scroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: PlayerAvatar(
                    stage: s.stage == Stage.retired ? Stage.pro : s.stage,
                    role: s.role,
                    mood: Mood.happy,
                    height: 110,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(
                          '${s.age}歳 ${s.endingTitle == null ? stageNameOf(s.stage) : '引退'} ・ ${roleNameOf(s.role)}'),
                      if (s.parentName != null)
                        Text('${s.parentName}の子(二世)',
                            key: const Key('profile-parent')),
                      Text(
                          affiliationOf(
                              s.stage == Stage.retired ? Stage.pro : s.stage,
                              s.name,
                              proTeam: s.overseasTeam ?? s.proTeam,
                              seed: s.teamSeed,
                              corporate: s.corporate),
                          key: const Key('profile-affiliation')),
                      Text(
                          playerCardLine(
                              s.stage == Stage.retired ? Stage.pro : s.stage,
                              _playerOf(s),
                              position: s.position,
                              numberOverride:
                                  specialNumberOf(s.role, s.records)),
                          key: const Key('profile-card'),
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            RankBadge(value: ov),
                            Text('総合評価 $ov',
                                style: Theme.of(context).textTheme.titleSmall),
                          ]),
                      Text('才能 ${potentialStars(s.potential)}',
                          key: const Key('potential-stars')),
                      Text(
                          '人気 ${rankOf(popularityOf(s.records, s.worldRecords))}'
                          '(${popularityOf(s.records, s.worldRecords)})',
                          key: const Key('popularity')),
                      if (s.endingTitle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('称号: ${s.endingTitle}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          _AbilityPanel(snapshot: s, overall: ov),
          const SizedBox(height: 8),
          Card(
            child: ExpansionTile(
              key: const Key('profile-details'),
              initiallyExpanded: snapshot.endingTitle != null,
              shape: const Border(),
              collapsedShape: const Border(),
              title: const Text('くわしいプロフィール'),
              subtitle: Text(
                  '「${nicknameOf(_playerOf(s)).isEmpty ? '無し' : nicknameOf(_playerOf(s))}」 ・ ${s.role == Role.pitcher ? positionOf(_playerOf(s), s.position) : lineupRoleOf(_playerOf(s))}'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('出身: ${hometownOf(s.name)}',
                    key: const Key('profile-hometown')),
                Text('${bodyOf(s.name, s.age)} ・ 趣味: ${hobbyOf(s.name)}',
                    key: const Key('profile-body')),
                Text('座右の銘: ${mottoOf(_playerOf(s))}',
                    key: const Key('profile-motto')),
                Text(
                    '得意: ${abilityLabel(_best(s))} ・ 苦手: ${abilityLabel(_worst(s))}',
                    key: const Key('profile-strengths')),
                if (s.endingTitle == null && s.age < 40)
                  Text(
                      '弱点を鍛え続けると、${_toAge(s.age)}歳で総合${projectedOverall(_playerOf(s), _worst(s), _toAge(s.age))}ほど(めやす)',
                      key: const Key('projection')),
                if (popularityOf(s.records, s.worldRecords) >= 20)
                  Text(
                      'ファンクラブ ${fanClubOf(popularityOf(s.records, s.worldRecords))}万人',
                      key: const Key('fan-club')),
                Text('衰えが始まる目安: ${declineAge()}歳ごろ',
                    key: const Key('decline-hint')),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(spacing: 22, runSpacing: 10, children: [
                _Fact('年齢', '${s.age}歳'),
                _Fact(
                    'プロ入り', s.proStartAge == null ? 'なし' : '${s.proStartAge}歳'),
                _Fact('プロ年数', '$proYears年'),
                _Fact('記録された年', '${s.records.length}年'),
                if (s.difficulty != Difficulty.normal)
                  _Fact('難しさ', s.difficulty.label),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          _Traits(snapshot: s),
          if (!s.heritage.isEmpty ||
              (game != null && game!.senpaiRecord != null))
            _HeritageCard(snapshot: s, game: game),
          _Upbringing(snapshot: s),
          const SizedBox(height: 8),
          Card(
            key: const Key('aptitude-card'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ポジション適性',
                        style: Theme.of(context).textTheme.titleSmall),
                    Text(
                        '守っているのは「${positionOf(p, s.position)}」。'
                        '適性は、そのポジションに必要な能力から決まります。',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final pos in positionsFor(s.role))
                        Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: CircleAvatar(
                            radius: 10,
                            backgroundColor:
                                rankColor(rankOf(aptitudeOf(p, pos))),
                            child: Text(rankOf(aptitudeOf(p, pos)),
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)),
                          ),
                          label: Text(pos.label),
                          side: pos == effectivePosition(p, s.position)
                              ? BorderSide(
                                  color: Theme.of(context).colorScheme.primary,
                                  width: 2)
                              : null,
                        ),
                    ]),
                  ]),
            ),
          ),
          if (game != null) ...[
            const SizedBox(height: 8),
            _Condition(game: game!),
            const SizedBox(height: 8),
            CastCard(game: game!),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      );
}

class _Traits extends StatelessWidget {
  const _Traits({required this.snapshot});
  final PlayerSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final ts = snapshot.traits.toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('特性 (${ts.length})',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          if (ts.isEmpty) const Text('特性(生まれつきの体質・性格)はありません。'),
          for (final t in ts)
            ListTile(
              key: Key('trait-${t.name}'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                t.rare
                    ? Icons.stars
                    : (t.positive
                        ? Icons.auto_awesome
                        : Icons.warning_amber_rounded),
                color: traitIconColor(t),
              ),
              title: Text(
                  '${t.rare ? '${t.label}(レア)' : t.label}'
                  '${snapshot.heritage.traits.contains(t) ? ' 受' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(t.description),
            ),
          if (snapshot.skills.isNotEmpty) ...[
            const Divider(),
            Text('特殊能力 (${snapshot.skills.length})',
                key: const Key('profile-skills'),
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final k in snapshot.skills) _SkillPill(skill: k),
            ]),
          ],
        ]),
      ),
    );
  }
}

/// 幼少期の分かれ道で選んだこと(「育ち」)。選んでいなければ何も出さない。
class _Upbringing extends StatelessWidget {
  const _Upbringing({required this.snapshot});
  final PlayerSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final notes = [
      for (final e in snapshot.events)
        if (e.kind == 'childhood') e,
    ];
    if (notes.isEmpty) return const SizedBox.shrink();
    return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Card(
          key: const Key('upbringing'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('育ち(幼少期)', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              for (final e in notes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('${e.age}歳: ${e.text}'),
                ),
            ]),
          ),
        ));
  }
}

class _Condition extends StatelessWidget {
  const _Condition({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context) {
    final c = game.condition;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('いまの状態', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text(
              '体力 ${100 - c.fatigue}%   やる気 ${game.motivation.label}${c.injured ? '   怪我で安静中' : ''}'),
          Text('経験点  ${[
            for (final cat in Category.values)
              '${cat.label} ${game.exp.of(cat)}'
          ].join(' / ')}'),
        ]),
      ),
    );
  }
}

/// 経歴: 入学・進路・ドラフト・特性の習得・優勝・タイトル・引退を年表で。
class _CareerTab extends StatefulWidget {
  const _CareerTab({required this.snapshot});
  final PlayerSnapshot snapshot;

  @override
  State<_CareerTab> createState() => _CareerTabState();
}

class _CareerTabState extends State<_CareerTab> {
  PlayerSnapshot get snapshot => widget.snapshot;
  String _filter = 'all';

  static (IconData, Color) _style(String kind) => switch (kind) {
        'stage' => (Icons.school, const Color(0xFF2E7D32)),
        'route' => (Icons.alt_route, const Color(0xFF5E35B1)),
        'draft' => (Icons.star, const Color(0xFFFB8C00)),
        'trait' => (Icons.auto_awesome, const Color(0xFF7E57C2)),
        'childhood' => (Icons.child_care, const Color(0xFFFB8C00)),
        'role' => (Icons.swap_horiz, const Color(0xFF00897B)),
        'champion' => (Icons.emoji_events, const Color(0xFFF9A825)),
        'world' => (Icons.public, const Color(0xFFD32F2F)),
        'position' => (Icons.sports_baseball, const Color(0xFF2E7D32)),
        'overseas' => (Icons.flight, const Color(0xFF1E88E5)),
        'team' => (Icons.swap_horizontal_circle, const Color(0xFF1E88E5)),
        'injury' => (Icons.healing, const Color(0xFFE53935)),
        'title' => (Icons.workspace_premium, const Color(0xFFD4AF37)),
        'retire' => (Icons.flag, const Color(0xFF546E7A)),
        'senpai' => (Icons.groups, const Color(0xFF6D4C41)),
        _ => (Icons.circle, const Color(0xFF90A4AE)),
      };

  @override
  Widget build(BuildContext context) {
    final all = timelineOf(snapshot.events, snapshot.records);
    final entries = [
      for (final e in all)
        if (_filter == 'all' ||
            (_filter == 'title' &&
                (e.kind == 'title' || e.kind == 'champion')) ||
            (_filter == 'world' && e.kind == 'world') ||
            (_filter == 'injury' && e.kind == 'injury'))
          e
    ];
    if (all.isEmpty) {
      return const Card(
          child:
              Padding(padding: EdgeInsets.all(16), child: Text('まだ経歴がありません。')));
    }
    return Card(
      key: const Key('timeline'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Column(children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(spacing: 6, children: [
              for (final (k, label) in const [
                ('all', 'すべて'),
                ('title', '優勝・表彰'),
                ('world', '世界大会'),
                ('injury', '怪我'),
              ])
                ChoiceChip(
                  key: Key('timeline-$k'),
                  visualDensity: VisualDensity.compact,
                  label: Text(label),
                  selected: _filter == k,
                  onSelected: (_) => setState(() => _filter = k),
                ),
            ]),
          ),
          if (entries.isEmpty)
            const Padding(
                padding: EdgeInsets.all(12), child: Text('この種類の経歴はありません。')),
          for (var i = 0; i < entries.length; i++)
            _row(context, entries[i],
                first: i == 0, last: i == entries.length - 1),
        ]),
      ),
    );
  }

  Widget _row(BuildContext context, TimelineEntry e,
      {required bool first, required bool last}) {
    final (icon, color) = _style(e.kind);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
            width: 44,
            child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('${e.age}歳',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.bold)))),
        const SizedBox(width: 8),
        SizedBox(
          width: 28,
          child: Column(children: [
            Expanded(
                flex: 1,
                child: Container(
                    width: 2,
                    color: first
                        ? Colors.transparent
                        : Theme.of(context).colorScheme.outlineVariant)),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, size: 14, color: Colors.white),
            ),
            Expanded(
                flex: 3,
                child: Container(
                    width: 2,
                    color: last
                        ? Colors.transparent
                        : Theme.of(context).colorScheme.outlineVariant)),
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(e.text))),
      ]),
    );
  }
}

/// 弾道の段階(1〜4)。パワプロと同じく、数字の代わりに矢印の数で見せる。
int trajectoryLevel(int v) => v < 25 ? 1 : (v < 50 ? 2 : (v < 75 ? 3 : 4));

/// 文字の色(黄色い背景だけ黒にして読みやすくする)。
Color _rankInk(String r) => r == 'B' ? const Color(0xFF3E2723) : Colors.white;

/// パワプロの選手能力画面に近づけた、能力の一覧。濃い緑の見出し・大きなランク文字・太い数字・
/// ランクの色の棒。弾道は矢印の数、特殊能力は金・青・赤の札で見せる。
class _AbilityPanel extends StatelessWidget {
  const _AbilityPanel({required this.snapshot, required this.overall});
  final PlayerSnapshot snapshot;
  final int overall;

  static const _head = Color(0xFF1B5E20);

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    // 打者は打撃・守備、投手は投球が先で打撃・守備があと、二刀流は打者と投手。
    final groups = switch (s.role) {
      Role.batter => [('', batterAbilities)],
      Role.pitcher => [('投手', pitcherAbilities), ('打撃・守備', batterAbilities)],
      Role.twoWay => [('打者', batterAbilities), ('投手', pitcherAbilities)],
    };
    return Card(
      key: const Key('ability-panel'),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          color: _head,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            const Expanded(
              child: Text('基本能力',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
            ),
            const Text('総合 ',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
            _RankSquare(value: overall, size: 28),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(children: [
            for (final g in groups) ...[
              if (g.$1.isNotEmpty) _GroupLabel(g.$1),
              for (final a in g.$2) _AbilityRow(snapshot: s, ability: a),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: Text(text,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary)),
        ),
      );
}

/// 角の丸い四角に、ランクの文字。
class _RankSquare extends StatelessWidget {
  const _RankSquare({required this.value, this.size = 36});
  final int value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = rankOf(value);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: rankColor(r),
        borderRadius: BorderRadius.circular(size * 0.22),
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.5),
      ),
      child: Text(r,
          style: TextStyle(
              color: _rankInk(r),
              fontWeight: FontWeight.w900,
              fontSize: size * 0.62,
              height: 1.0)),
    );
  }
}

class _AbilityRow extends StatelessWidget {
  const _AbilityRow({required this.snapshot, required this.ability});
  final PlayerSnapshot snapshot;
  final Ability ability;

  @override
  Widget build(BuildContext context) {
    final a = ability;
    final v = snapshot.of(a);
    final gift = snapshot.gifts[a] ?? 0;
    // 読み上げでは「ミート Dランク 51。才能★3。…」の1つにまとめる(文字・星・数字がばらばらに読まれていた)
    return Semantics(
      container: true,
      label: '${abilityLabel(a)} ${rankOf(v)}ランク $v。才能${giftStarCount(gift)}つ星。'
          '${a == Ability.trajectory ? '弾道${trajectoryLevel(v)}。' : ''}${abilityHint(a)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          _RankSquare(value: v),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Tooltip(
                    message: gift == 0
                        ? abilityHint(a)
                        : '${abilityHint(a)} 才能: ${giftHint(gift)}',
                    triggerMode: TooltipTriggerMode.tap,
                    child: Text(
                        snapshot.heritage.giftAbility == a
                            ? '${abilityLabel(a)} 受'
                            : abilityLabel(a),
                        key: Key('gift-${a.name}'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                  const SizedBox(width: 4),
                  Text(giftStars(gift),
                      key: Key('gift-stars-${a.name}'),
                      style: const TextStyle(
                          fontSize: 10, color: Color(0xFFF9A825))),
                  if (a == Ability.trajectory) ...[
                    const SizedBox(width: 4),
                    for (var i = 0; i < trajectoryLevel(v); i++)
                      const Icon(Icons.north_east,
                          size: 14, color: Color(0xFFEF6C00)),
                  ],
                ]),
              ),
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: v / 99,
                  minHeight: 8,
                  color: rankColor(rankOf(v)),
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
              ),
            ]),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 44,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text('$v',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                      fontFeatures: [FontFeature.tabularFigures()])),
            ),
          ),
        ]),
      ),
    );
  }
}

/// 特殊能力の札。金は金色、ふつうは青、弱点は赤(パワプロの金特・青特・赤特)。
class _SkillPill extends StatelessWidget {
  const _SkillPill({required this.skill});
  final Skill skill;

  @override
  Widget build(BuildContext context) {
    final k = skill;
    final (bg, fg) = k.negative
        ? (const Color(0xFFFFCDD2), const Color(0xFFB71C1C))
        : (k.gold
            ? (const Color(0xFFFFE082), const Color(0xFF5D4037))
            : (const Color(0xFFBBDEFB), const Color(0xFF0D47A1)));
    return Tooltip(
      message: '${k.description} ${effectText(k)}',
      triggerMode: TooltipTriggerMode.tap,
      child: Container(
        key: Key('profile-skill-${k.name}'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color:
                  k.gold ? const Color(0xFFC9A227) : fg.withValues(alpha: 0.5)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(
              k.negative
                  ? Icons.trending_down
                  : (k.gold ? Icons.workspace_premium : Icons.bolt),
              size: 15,
              color: fg),
          const SizedBox(width: 4),
          Text(k.label,
              style: TextStyle(
                  color: fg, fontWeight: FontWeight.bold, fontSize: 13)),
        ]),
      ),
    );
  }
}

/// 受け継いだもの(親ゆずり・継承ポイント)と、先輩の記録(育成中だけ)。
class _HeritageCard extends StatelessWidget {
  const _HeritageCard({required this.snapshot, this.game});
  final PlayerSnapshot snapshot;
  final Game? game;

  @override
  Widget build(BuildContext context) {
    final lines = heritageLines(snapshot.heritage, snapshot.parentName);
    final g = game;
    final r = g?.senpaiRecord;
    return Card(
      key: const Key('heritage'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (lines.isNotEmpty) ...[
            Text('受け継いだもの', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            for (final l in lines) Text('・$l'),
            Text('「受」の印が、受け継いだ特性・得意です。',
                style: Theme.of(context).textTheme.bodySmall),
          ],
          if (g != null && r != null) ...[
            if (lines.isNotEmpty) const Divider(),
            Text(
                '先輩の記録: ${r.label}の'
                '${recordIsWins(g.player.role) ? '通算${r.wins}勝' : '通算${r.homeRuns}本塁打'}'
                '(いま ${g.senpaiRecordProgress}${recordIsWins(g.player.role) ? '勝' : '本'}'
                '${g.senpaiPassed ? '・超えた!' : ''})',
                key: const Key('senpai-record')),
          ],
        ]),
      ),
    );
  }
}
