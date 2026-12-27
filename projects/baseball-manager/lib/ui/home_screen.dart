import 'dart:math';

import 'package:flutter/material.dart';

import '../game/calendar.dart';
import '../game/career.dart';
import '../game/difficulty.dart';
import '../game/heritage.dart';
import '../game/high_start.dart';
import '../game/marks.dart';
import '../game/player.dart';
import '../game/talent.dart';
import '../game/skills.dart';
import '../game/snapshot.dart';
import '../game/traits.dart';
import 'art/avatar.dart';
import 'art/scene.dart';
import 'art/story_image.dart';
import '../game/achievements.dart';
import 'achievements_screen.dart';
import 'trait_book_screen.dart';
import 'controller.dart';
import 'game_screen.dart' show contentMaxWidth;
import 'genius_screen.dart';
import 'history.dart';
import 'player_screen.dart';
import 'settings_screen.dart';
import 'labels.dart';

/// はじまりの画面: 名前と、打者か投手かを選ぶ。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});
  final GameController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final name = TextEditingController(text: '');
  Role role = Role.batter;

  /// 二世として始めるときの親(殿堂の、結婚した選手)。なければ ふつうに始める。
  HistoryEntry? heir;

  /// 「高校1年の春から」の答え。null なら6歳から。
  HighStart? high;

  /// 継承ポイントで、生まれつき持たせる特性。
  Trait? carry;

  /// タイトルを素早く7回タップすると、管理者モードの入/切が切り替わる。
  void _tapTitle() {
    if (widget.controller.tapTitle()) {
      showAdminToggled(context, widget.controller);
    }
  }

  @override
  void initState() {
    super.initState();
    // 生まれ(才能・特性・弱点)の見本を引いておく。名前を変えると見本も変わる
    if (widget.controller.birthSeed == null) {
      widget.controller.rerollBirth(notify: false); // 画面を作っている最中なので知らせない
    }
    name.addListener(_nameChanged);
  }

  void _nameChanged() => setState(() {});

  @override
  void dispose() {
    name.removeListener(_nameChanged);
    name.dispose();
    super.dispose();
  }

  int _tipShift = 0;
  bool _byScore = false;

  List<HistoryEntry> get _sortedHistory {
    final h = [...widget.controller.history];
    if (_byScore) h.sort((a, b) => b.peakOverall.compareTo(a.peakOverall));
    return h;
  }

  /// その選手のひとつ前の選手(番号がすぐ下の人。消していれば、さらに前の人)。
  HistoryEntry? _previousOf(HistoryEntry e) {
    HistoryEntry? best;
    for (final h in widget.controller.history) {
      if (h.number < e.number && (best == null || h.number > best.number)) {
        best = h;
      }
    }
    return best;
  }

  Future<void> _confirmDelete(BuildContext context, HistoryEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${e.name}を殿堂から消しますか?'),
        content: const Text('この選手の記録が消えます。元には戻せません。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('やめる')),
          FilledButton(
              key: const Key('history-delete-confirm'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('消す')),
        ],
      ),
    );
    if (ok == true) widget.controller.deleteHistory(e);
  }

  void _start() => widget.controller
      .newGame(name.text, role, Difficulty.normal, heir?.snapshot, carry, high);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          key: const Key('title'),
          behavior: HitTestBehavior.opaque,
          onTap: _tapTitle,
          child: const Text('野球育成'),
        ),
        actions: [
          IconButton(
            key: const Key('settings-open'),
            tooltip: '設定',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsScreen(controller: widget.controller),
              ),
            ),
          ),
          IconButton(
            key: const Key('help'),
            tooltip: 'あそびかた',
            icon: const Icon(Icons.help_outline),
            onPressed: () => showHelp(context),
          ),
        ],
      ),
      // 「はじめる」は低い画面でもスクロールせずに押せるよう、下に固定する。
      bottomNavigationBar: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: contentMaxWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('start'),
                  onPressed: _start,
                  child: const Text('はじめる'),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: contentMaxWidth),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StoryImage(
                    key: const Key('home-hero'),
                    asset: homeHeroAsset,
                    semanticLabel: '夕焼けのグラウンドで素振りをする少年。奥にはプロの球場へ続く道が伸びている',
                    fallback: SceneBanner(
                      season: Season.spring,
                      stage: Stage.youth,
                      role: role,
                      mood: Mood.happy,
                      label: '6歳',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('6歳から、プロを引退するまで。',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text('1人の選手を育てて、その一生を見届けるゲームです。'),
                  const SizedBox(height: 24),
                  TextField(
                    key: const Key('name-field'),
                    controller: name,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _start(),
                    // 欄の外を押したらキーボードを閉じる(下の「はじめる」や一覧を触りやすく)
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    decoration: InputDecoration(
                      labelText: '選手の名前',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        key: const Key('random-name'),
                        tooltip: '名前をおまかせ',
                        icon: const Icon(Icons.casino),
                        onPressed: () =>
                            setState(() => name.text = randomNameOf(Random())),
                      ),
                    ),
                    maxLength: 10,
                  ),
                  const SizedBox(height: 8),
                  const Text('最初のポジション'),
                  const SizedBox(height: 8),
                  SegmentedButton<Role>(
                    segments: const [
                      ButtonSegment(value: Role.batter, label: Text('打者')),
                      ButtonSegment(value: Role.pitcher, label: Text('投手')),
                    ],
                    selected: {role},
                    onSelectionChanged: (s) => setState(() => role = s.first),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '二刀流は、プロになってからいつでも選べます。(いまは${roleLabel(role)}から)',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  StartPicker(
                      role: role,
                      high: high,
                      onChanged: (h) => setState(() => high = h)),
                  const SizedBox(height: 16),
                  _BirthPreview(
                    controller: widget.controller,
                    name: name.text,
                    role: role,
                    parent: heir?.snapshot,
                    carry: carry,
                  ),
                  if (widget.controller.money?.sellsTickets ?? false) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        key: const Key('genius-open'),
                        leading: const Icon(Icons.edit_note,
                            color: Color(0xFFF9A825)),
                        title: const Text('選手を自分で作る(天才チケット)'),
                        subtitle: const Text('才能・得意・特性・弱点を、全部決めて始める'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => GeniusScreen.open(
                            context, widget.controller,
                            name: name.text,
                            role: role,
                            heir: heir,
                            high: high),
                      ),
                    ),
                  ],
                  if (heirCandidatesOf(widget.controller.history).isNotEmpty) ...[
                    const SizedBox(height: 16),
                    HeirSelect(
                        history: widget.controller.history,
                        value: heir,
                        onChanged: (v) => setState(() => heir = v)),
                    const SizedBox(height: 4),
                    Text('親の素質を受け継ぎ、良い特性をもらえることがあります。',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                  if (widget.controller.carryCandidates(role).isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('継承ポイント ${widget.controller.legacyPoints}pt'
                        ' — 図鑑にある特性を、生まれつき持たせて始める'),
                    const SizedBox(height: 8),
                    Wrap(
                      key: const Key('carry-select'),
                      spacing: 6,
                      children: [
                        ChoiceChip(
                          key: const Key('carry-none'),
                          label: const Text('持たせない'),
                          selected: carry == null,
                          onSelected: (_) => setState(() => carry = null),
                        ),
                        for (final t in widget.controller.carryCandidates(role))
                          Tooltip(
                            message: t.description,
                            child: ChoiceChip(
                              key: Key('carry-${t.name}'),
                              label: Text('${t.label}(${legacyCost(t)}pt)'),
                              selected: carry == t,
                              onSelected: (_) => setState(() => carry = t),
                            ),
                          ),
                      ],
                    ),
                  ] else if (widget.controller.legacyPoints > 0) ...[
                    const SizedBox(height: 16),
                    Text(
                        '継承ポイント ${widget.controller.legacyPoints}pt'
                        '(図鑑にある特性を持たせるには、あと少し貯める)',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                  const SizedBox(height: 16),
                  Card(
                    key: const Key('daily-tip'),
                    child: ListTile(
                      leading: const Icon(Icons.lightbulb_outline,
                          color: Color(0xFFF9A825)),
                      title: const Text('今日のヒント'),
                      subtitle: Text(
                          tipOf(DateTime.now().add(Duration(days: _tipShift)))),
                      trailing: const Icon(Icons.refresh),
                      onTap: () => setState(() => _tipShift++),
                    ),
                  ),
                  if (widget.controller.history.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _LifeStats(history: widget.controller.history),
                    const SizedBox(height: 8),
                    _TitleBook(history: widget.controller.history),
                  ],
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      key: const Key('achievements-open'),
                      leading: const Icon(Icons.military_tech,
                          color: Color(0xFFE53935)),
                      title: const Text('実績'),
                      subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${widget.controller.unlocked.length} / ${achievements.length} 解除'),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              key: const Key('achievements-progress'),
                              value: widget.controller.unlocked.length /
                                  achievements.length,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ]),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              AchievementsScreen(controller: widget.controller),
                        ),
                      ),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      key: const Key('trait-book-open'),
                      leading: const Icon(Icons.auto_stories,
                          color: Color(0xFFD84315)),
                      title: const Text('特性図鑑'),
                      subtitle: Text(
                          '特性 ${widget.controller.seenTraitCount} / ${Trait.values.length}・特殊能力 ${widget.controller.seenSkills.length} / ${Skill.values.where((k) => !k.negative).length}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              TraitBookScreen(controller: widget.controller),
                        ),
                      ),
                    ),
                  ),
                  if (widget.controller.history.isNotEmpty) ...[
                    const SizedBox(height: 32),
                    Row(children: [
                      Expanded(
                        child: Text('殿堂(これまでの選手)',
                            style: Theme.of(context).textTheme.titleMedium),
                      ),
                      if (widget.controller.history.length >= 2)
                        SegmentedButton<bool>(
                          key: const Key('history-sort'),
                          showSelectedIcon: false,
                          style: const ButtonStyle(
                              visualDensity: VisualDensity.compact),
                          segments: const [
                            ButtonSegment(value: false, label: Text('新しい順')),
                            ButtonSegment(value: true, label: Text('評価順')),
                          ],
                          selected: {_byScore},
                          onSelectionChanged: (s) =>
                              setState(() => _byScore = s.first),
                        ),
                    ]),
                    const SizedBox(height: 4),
                    for (final h in _sortedHistory)
                      _HistoryTile(
                          entry: h,
                          prev: _previousOf(h),
                          onDelete: () => _confirmDelete(context, h)),
                  ],
                ],
              ))),
    );
  }
}

/// 殿堂の通算(これまでの人生の合計)。
class _LifeStats extends StatelessWidget {
  const _LifeStats({required this.history});
  final List<HistoryEntry> history;

  @override
  Widget build(BuildContext context) {
    final pros = history.where((h) => h.madePro).length;
    final best =
        history.fold<int>(0, (a, h) => h.peakOverall > a ? h.peakOverall : a);
    final titles = history.fold<int>(0, (a, h) => a + h.championships);
    final t = Theme.of(context).textTheme;
    return Card(
      key: const Key('life-stats'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('これまでの通算', style: t.titleSmall),
            const SizedBox(height: 6),
            Wrap(spacing: 18, runSpacing: 6, children: [
              Text('育てた選手 ${history.length}人'),
              Text('プロ入り $pros人(${(pros * 100 / history.length).round()}%)'),
              Text('最高の総合評価 $best'),
              Text('優勝 合計$titles回'),
            ]),
          ],
        ),
      ),
    );
  }
}

/// 称号の図鑑。手に入れた称号は色がつく。
class _TitleBook extends StatelessWidget {
  const _TitleBook({required this.history});
  final List<HistoryEntry> history;

  static const all = ['レジェンド', '一流選手', 'レギュラー', '無名の選手', 'プロにはなれなかった'];

  @override
  Widget build(BuildContext context) {
    final got = {for (final h in history) h.title};
    final t = Theme.of(context).textTheme;
    return Card(
      key: const Key('title-book'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('称号図鑑 (${all.where(got.contains).length}/${all.length})',
                style: t.titleSmall),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final a in all)
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(got.contains(a) ? a : '???'),
                  backgroundColor: got.contains(a)
                      ? Theme.of(context).colorScheme.tertiaryContainer
                      : null,
                ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry, this.prev, this.onDelete});
  final HistoryEntry entry;

  /// ひとつ前の選手(比べて ↑↓ を出す)。1人目は null。
  final HistoryEntry? prev;

  /// 長押しで、殿堂から消す。
  final VoidCallback? onDelete;

  /// 前の選手と比べた差(「前の選手より 最高評価 ↑5・通算本塁打 ↓10」)。
  String _compare() {
    final p = prev;
    final now = entry.snapshot;
    if (p == null || now == null) return '';
    final cs = compareWith(now, entry.peakOverall, p.snapshot, p.peakOverall);
    return '\n前の選手(${p.name})より ${[for (final c in cs) c.text].join('・')}';
  }

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final tags = [
      roleLabel(e.role),
      if (e.madePro) 'プロ${e.proYears}年' else 'プロ入りならず',
      if (e.championships > 0) '優勝${e.championships}回',
      if (e.snapshot?.fromHigh ?? false) '高校から',
      if (e.wasTwoWay) '二刀流',
      if (e.snapshot != null && e.snapshot!.difficulty != Difficulty.normal)
        e.snapshot!.difficulty.label,
      if (e.married) '結婚',
      // レア特性(生まれつき・覚醒)を持っていた選手
      if (e.snapshot != null && e.snapshot!.traits.any((t) => t.rare))
        '★${[
          for (final t in e.snapshot!.traits)
            if (t.rare) t.label
        ].join('・')}',
      // 金特(特殊能力の最上位)を持っていた選手
      if (e.snapshot != null && e.snapshot!.skills.any((k) => k.gold))
        '金特${e.snapshot!.skills.where((k) => k.gold).length}',
    ];
    return Card(
      key: Key('history-${e.number}'),
      child: ListTile(
        dense: true,
        title: Text('${e.number}人目  ${e.name}  ―  ${e.title}'),
        subtitle: Text('${tags.join(' / ')}   最高評価 ${e.peakOverall}'
            '${e.summary.isEmpty ? '' : '\n${e.summary}'}'
            '${_compare()}'),
        isThreeLine: e.summary.isNotEmpty,
        onLongPress: onDelete,
        trailing: e.snapshot == null ? null : const Icon(Icons.chevron_right),
        onTap: e.snapshot == null
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PlayerScreen(snapshot: e.snapshot!),
                  ),
                ),
      ),
    );
  }
}

/// あそびかた。
Future<void> showHelp(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('あそびかた'),
      content: const SingleChildScrollView(
        child: Text(
          '6歳から、プロを引退するまでを育てます。高校1年の春から始めることもできます。\n\n'
          '・季節(高校とプロは月)ごとに、練習・休養などを選びます。\n'
          '・練習すると「経験点」が貯まります。好きな能力に振り分けて強くします。\n'
          '・能力は、打者が弾道・ミート・パワー・走力・肩力・守備・捕球の7つ、投手が球速・コントロール・スタミナ・変化球の4つです。投手も打撃・守備の能力を持ち、先発した試合では打席に立ちます。能力はG〜Sのランクで見えます。\n'
          '・体力が減ると怪我しやすくなります。休養や交流で回復しましょう。\n'
          '・やる気が高いほど、経験点がたくさん貯まります。\n'
          '・仲間と組むと友情タッグ練習。コーチに4回教わると、コーチの特殊能力を習得できます。\n'
          '・特殊能力(チャンス○・奪三振など)は経験点で取ります。研究・特訓・練習試合・交流・コーチでコツをつかみ(1つ以上で取れる)、貯まるほど安くなります(コツ5で半額)。金特は16歳から。値段は幼いほど安く、大人になるほど高くなります。生まれつきの弱点(赤)は経験点で克服できます。特性(体質・性格)とは別の枠です。\n'
          '・大会の成績がドラフトの評価になります。高校卒業時に指名されなければ、大学か社会人で1度だけ再挑戦できます。\n'
          '・プロになったら二刀流にいつでも挑戦できます(伸びは0.75倍。両方を伸ばせば評価が上乗せされ、年俸と人気も上がる)。\n'
          '・アマチュアは夏の大会(高校は地方大会→全国大会、大学はリーグ戦→大学選手権、社会人は都市対抗)、プロは143試合のペナントレースのあとに成績が記録されます。プロは3位までがクライマックスシリーズに進み、勝ち抜けば日本シリーズです。右上のグラフのボタンで、成績表を見られます。\n'
          '・右上の人型ボタンで選手情報(プロフィール・成績・経歴)を、歯車で設定(文字の大きさ・効果音・バックアップなど)を開けます。殿堂の選手をタップすると、過去の選手の情報も見られます。\n'
          '・毎年「今年の目標」が出ます。達成すると経験点とやる気がもらえます。\n'
          '・プロは長いので、「おすすめで年末まで進める」で1年を一気に進められます(出来事や節目では止まります)。\n'
          '・12歳・15歳・18歳(U-12・U-15・U-18)、大学・社会人の21歳(U-23)、プロは22歳から4年おきに「世界大会」があります。実力があると日本代表に選ばれ、世界一を目指します。\n'
          '・中学・高校・進路の最初の年と、プロの毎年のはじめに、ポジションを決められます。ポジションごとに必要な能力が違い、適性はランクで見えます。適性の低い所を選ぶとチーム力が下がります。\n'
          '・特性は34種類(うちレア7種)。打者・投手向けのものは、その役割の選手にだけつきます。成績の「指標」(OPS+・WHIPなど)は、項目をタップすると意味が出ます。\n'
          '・才能は星5つで見えます。選手全体の才能と、能力ごとの才能(★が多いほど経験点が少なくて済む)があり、選手ごとに違います。幼少期の出来事で、才能が伸びることもあります。\n'
          '・レア特性は、生まれつき4%、またはプロでタイトルや優勝をしたときの「覚醒」(一生に一度)で手に入ります。持った特性は「特性図鑑」に残ります。\n'
          '・引退のたびに「継承ポイント」が貯まります(称号が高いほど多い)。次の選手を始めるとき、特性図鑑にある良い特性を生まれつき持たせられます(3pt、レアは8pt)。\n'
          '・殿堂の先輩(プロ入りした歴代の選手)は、次の選手のコーチや球団の監督として出てくることがあります。先輩の通算記録(本塁打・勝利)を超えると知らせます。受け継いだ特性・得意には「受」の印が付きます。\n'
          '・同じ能力を重点に練習を続けると、経験点が少し増え、ときどき「開眼」します。重点を変えると連続は戻ります。\n'
          '・プロでは、シーズン中の成績で月間MVPやオールスターに選ばれ、年の終わりに新人王・ベストナイン・エース賞・三冠王・トリプルスリーなど、実際の野球にもある表彰や大記録があります(アマの大会にも大会優秀選手・最優秀選手があります)。8年目からは一度だけ「FA権」で移籍を決められます。\n'
          '・一生を通した達成は「実績」に残ります。ホームの実績カードから見られます。\n'
          '・引退までの一生が、あなたの選手の物語です。',
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('閉じる'))
      ],
    ),
  );
}

/// 管理者モードを切り替えた知らせ。
void showAdminToggled(BuildContext context, GameController c) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('管理者モード: ${c.adminMode ? 'オン' : 'オフ'}')),
  );
}

/// 二世の親を選ぶ欄。
class HeirSelect extends StatelessWidget {
  const HeirSelect(
      {super.key,
      required this.history,
      required this.value,
      required this.onChanged});
  final List<HistoryEntry> history;
  final HistoryEntry? value;
  final ValueChanged<HistoryEntry?> onChanged;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('二世として始める'),
        const SizedBox(height: 8),
        DropdownButtonFormField<HistoryEntry?>(
          key: const Key('heir-select'),
          initialValue: value,
          isExpanded: true,
          decoration: const InputDecoration(
              border: OutlineInputBorder(), isDense: true),
          items: [
            const DropdownMenuItem<HistoryEntry?>(
                value: null, child: Text('ふつうに始める')),
            for (final e in heirCandidatesOf(history))
              DropdownMenuItem<HistoryEntry?>(
                  value: e,
                  child: Text('${e.name}(${e.title})の子',
                      overflow: TextOverflow.ellipsis)),
          ],
          onChanged: onChanged,
        ),
      ]);
}

/// どこから始めるか(6歳の春/高校1年の春)の札2枚と、高校からのときの3つの質問。
class StartPicker extends StatelessWidget {
  const StartPicker(
      {super.key,
      required this.role, required this.high, required this.onChanged});
  final Role role;
  final HighStart? high;
  final ValueChanged<HighStart?> onChanged;

  @override
  Widget build(BuildContext context) {
    final h = high;
    final t = Theme.of(context).textTheme;
    final pit = role == Role.pitcher;

    Widget question<T>(
            String title,
            List<T> all,
            T now,
            String Function(T) name,
            String effect,
            HighStart Function(T) pick) =>
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.titleSmall),
            const SizedBox(height: 4),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final v in all)
                ChoiceChip(
                  key: Key('start-${(v as Enum).name}'),
                  label: Text(name(v)),
                  selected: v == now,
                  onSelected: (_) => onChanged(pick(v)),
                ),
            ]),
            Text(effect, style: t.bodySmall),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _StartCard(
          key: const Key('start-kid'),
          title: '6歳の春から',
          text: '公園の壁あてから、一生を育てる',
          selected: h == null,
          onTap: () => onChanged(null)),
      const SizedBox(height: 8),
      _StartCard(
          key: const Key('start-high'),
          title: '高校1年の春から',
          text: '3つの質問に答えて、すぐ夏の地方大会へ',
          selected: h != null,
          onTap: () => onChanged(h ?? const HighStart())),
      if (h != null) ...[
        question(
            '小さいころ、夢中だったのは?',
            KidPlay.values,
            h.kid,
            (v) => v.label,
            '${abilityLabel(pit ? h.kid.pit : h.kid.bat)}が得意な選手に',
            (v) => HighStart(kid: v, junior: h.junior, school: h.school)),
        question(
            '中学では?',
            JuniorYears.values,
            h.junior,
            (v) => v.label,
            '${abilityLabel(pit ? h.junior.pit : h.junior.bat)}が得意な選手に',
            (v) => HighStart(kid: h.kid, junior: v, school: h.school)),
        question(
            '高校はどこへ?',
            highStartSchools.keys.toList(),
            h.school,
            (v) => highStartSchools[v]!,
            h.school.description,
            (v) => HighStart(kid: h.kid, junior: h.junior, school: v)),
      ],
    ]);
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard(
      {super.key,
      required this.title,
      required this.text,
      required this.selected,
      required this.onTap});
  final String title;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Card(
        color: selected ? cs.primaryContainer : null,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
              color: selected ? cs.primary : cs.outlineVariant,
              width: selected ? 2 : 1),
        ),
        child: ListTile(
          onTap: onTap,
          leading: Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? cs.primary : null),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(text),
        ),
      ),
    );
  }
}

/// 新規開始画面: この選手の「生まれ」(才能・生まれつきの特性・弱点・天賦の目立つもの)の見本と、引き直すボタン。
/// 2026-10-25 ユーザー「最初の選手画面で、初期に保持している特性をランダムで決められるように」。
class _BirthPreview extends StatelessWidget {
  const _BirthPreview({
    required this.controller,
    required this.name,
    required this.role,
    this.parent,
    this.carry,
  });
  final GameController controller;
  final String name;
  final Role role;
  final PlayerSnapshot? parent;
  final Trait? carry;

  @override
  Widget build(BuildContext context) {
    final p = controller
        .previewBirth(name, role, parent: parent, carry: carry)
        .player;
    final weak = [
      for (final k in weaknessesFor(role))
        if (p.skills.contains(k)) k
    ];
    final good = [
      for (final a in mainAbilitiesOf(role))
        if (p.gift(a) >= 1) a
    ];
    final bad = [
      for (final a in mainAbilitiesOf(role))
        if (p.gift(a) <= -1) a
    ];
    return Card(
      key: const Key('birth-preview'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.child_care, color: Color(0xFF6D4C41)),
            const SizedBox(width: 6),
            const Expanded(
              child: Text('生まれ持ったもの',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            FilledButton.tonalIcon(
              key: const Key('birth-reroll'),
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  visualDensity: VisualDensity.compact),
              onPressed: controller.rerollBirth,
              icon: const Icon(Icons.casino, size: 18),
              label: const Text('引き直す'),
            ),
          ]),
          const SizedBox(height: 6),
          Text('才能 ${talentStars(p.potential)}',
              key: const Key('birth-talent'),
              style: const TextStyle(color: Color(0xFFF9A825))),
          const SizedBox(height: 4),
          Wrap(spacing: 6, runSpacing: 4, children: [
            if (p.traits.isEmpty)
              const Chip(
                  key: Key('birth-no-trait'),
                  visualDensity: VisualDensity.compact,
                  label: Text('特性なし')),
            for (final t in p.traits)
              Tooltip(
                message: t.description,
                triggerMode: TooltipTriggerMode.tap,
                child: Chip(
                  key: Key('birth-trait-${t.name}'),
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(t.rare ? Icons.stars : Icons.auto_awesome,
                      size: 16, color: traitIconColor(t)),
                  label: Text(t.rare ? '★${t.label}' : t.label),
                ),
              ),
            for (final k in weak)
              Tooltip(
                message: '弱点。${effectText(k)}(経験点で克服できる。幼いうちほど安い)',
                triggerMode: TooltipTriggerMode.tap,
                child: Chip(
                  key: Key('birth-weak-${k.name}'),
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.trending_down,
                      size: 16, color: Color(0xFFC62828)),
                  label: Text(k.label,
                      style: const TextStyle(color: Color(0xFFC62828))),
                ),
              ),
          ]),
          if (good.isNotEmpty || bad.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
                [
                  if (good.isNotEmpty)
                    '得意: ${good.map(abilityLabel).join('・')}',
                  if (bad.isNotEmpty) '苦手: ${bad.map(abilityLabel).join('・')}',
                ].join('  '),
                key: const Key('birth-gifts'),
                style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 4),
          Text('気に入るまで引き直せます(名前や役割を変えても変わります)。',
              style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
    );
  }
}
