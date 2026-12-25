import 'package:flutter/material.dart';

import '../../game/club_legend.dart';
import '../../game/formulas.dart';
import '../../game/match_engine.dart';
import '../../game/match_target.dart';
import '../../game/newsroom.dart';
import '../../game/scenarios.dart';
import '../../models/highlight.dart';
import '../../l10n/lang.dart';
import '../../models/attributes.dart';
import '../../models/club.dart';
import '../../models/development.dart';
import '../../models/injury.dart';
import '../../models/news.dart';
import '../../models/season.dart';
import '../../models/training.dart';
import '../../state/career_controller.dart';
import '../final_cards.dart';
import '../fixture_banner.dart';
import '../pitch_view.dart';
import '../stat_tile.dart';
import '../readable_width.dart';
import '../scene_art.dart';
import '../story_cards.dart';

/// 1試合を進める画面。局面 → 結果 → 次の局面、を繰り返す。
class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key, required this.controller});

  final CareerController controller;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  ScenarioResolution? _last;
  MatchResult? _result;
  bool _busy = false;

  /// 決勝の入場を見たか。
  bool _entered = false;

  /// 決勝だったか（まとめ画面で場面を添える）。
  bool _final = false;

  /// 局面の合間の1文（ハーフタイムの返事・延長に入った）。
  String? _note;

  Future<void> _choose(int index) async {
    if (_busy) return;
    final match = widget.controller.currentMatch;
    final before = match?.extraTime ?? false;
    setState(() {
      _last = widget.controller.choose(index);
      _note = !before && match != null && match.extraTime && !match.isFinished
          ? tr('90分では決まらなかった。延長へ。足が重い。', 'Ninety minutes could not settle it. Extra time, and your legs are heavy.')
          : null;
    });
  }

  void _halfTime(HalfTime choice) =>
      setState(() => _note = widget.controller.callHalfTime(choice));

  Future<void> _finish() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _final = widget.controller.currentMatch?.isFinal ?? false;
    });
    final result = await widget.controller.finishMatch();
    if (!mounted) return;
    setState(() {
      _result = result;
      _busy = false;
    });
  }

  Future<void> _simulateRest() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _final = widget.controller.currentMatch?.isFinal ?? false;
    });
    final result = await widget.controller.simulateMatch();
    if (!mounted) return;
    setState(() {
      _result = result;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 試合の途中で「戻る」（Android の戻るボタン・ブラウザの戻る）を
    // 押しても抜けられない。抜けると次に「試合へ」を押した瞬間に
    // 同じ節が引き直され、選んだ手が消える。結果が出てからは戻れる。
    return PopScope(canPop: _result != null, child: _body(context));
  }

  /// 連続の添え書き。切れているあいだは出さない。
  ///
  /// 「あと何試合で経験点か」まで書く。**節目が見えないと、続けている
  /// ことに値打ちが無い**——お金は毎回同じ額しか入らない。
  String _streakNote(int streak) {
    if (streak < 1) return '';
    final toStep = MatchTarget.streakStep - (streak % MatchTarget.streakStep);
    if (toStep == MatchTarget.streakStep) return tr(' ・ $streak連続', ' - $streak in a row');
    return tr(' ・ $streak連続、あと$toStepで経験点', ' - $streak in a row, $toStep more for a point');
  }

  Widget _entrance(MatchInProgress match) => FinalCard(
    club: match.club,
    asset: 'assets/art/scene/supporters.webp',
    title: match.title,
    text: match.appearance == Appearance.start
        ? tr('通路の先が、白く光っている。隣に${match.opponent.name}の選手が並んだ。誰も目を合わせない。', 'The end of the tunnel glows white. ${match.opponent.name} line up beside you. Nobody looks across.')
        : tr('ベンチから、入場を見送った。出番は後半に来る。', 'You watch them walk out from the bench. Your time will come in the second half.'),
    children: [
      FilledButton(
        onPressed: () => setState(() => _entered = true),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(tr('ピッチへ', 'Onto the pitch')),
        ),
      ),
    ],
  );

  Widget _halfTimeCard(MatchInProgress match) => FinalCard(
    club: match.club,
    asset: 'assets/art/scene/locker.webp',
    title: tr('ハーフタイム', 'Half-time'),
    text: tr('残り45分。1つだけ、できることがある。', 'Forty-five minutes left. There is one thing you can do.'),
    children: [
      for (final c in HalfTime.values)
        ChoiceButton(
          label: c.label,
          effect: c.effect,
          onPressed: () => _halfTime(c),
        ),
    ],
  );

  /// 応援歌。代表戦のスタンドはクラブの歌を歌わない。
  String? _songFor(bool international) {
    final state = widget.controller.state;
    return state == null || international ? null : ClubLegend.chantFor(state);
  }

  Widget _body(BuildContext context) {
    final match = widget.controller.currentMatch;
    final result = _result;

    if (result != null) {
      return _MatchSummary(
        result: result,
        art: !_final
            ? null
            : result.won
            ? Moment.champion.asset
            : 'assets/art/scene/locker.webp',
        club: widget.controller.state?.club,
        song: result.goals > 0 ? _songFor(result.international) : null,
        week: widget.controller.lastWeek,
        // 今節の的を達成したか。試合が終わった場所で言う。
        targetMet: widget.controller.lastTargetMet,
        streak: widget.controller.state?.targetStreak ?? 0,
        targetPoints: widget.controller.lastTargetPoints,
        highlight: widget.controller.lastHighlight,
        // その試合について書かれた見出しがあれば、結果と一緒に見せる。
        headline: widget.controller.news
            .where(
              (n) =>
                  n.year == widget.controller.state?.year &&
                  n.matchday == result.matchday,
            )
            .take(1)
            .toList(),
      );
    }
    if (match == null) return const SizedBox.shrink();

    if (match.appearance == Appearance.benched) {
      return _BenchedView(
        onDone: _finish,
        busy: _busy,
        // 何試合続けて外れているか。戻り道を数字で見せる。
        idle: MatchEngine.idleRun(widget.controller.state!.leagueResults),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          match.title.isEmpty
              ? tr('第${match.matchday}節  vs ${match.opponent.name}', 'Round ${match.matchday}  vs ${match.opponent.name}')
              // 相手はすぐ下の対戦カードに出ている。
              : match.title,
        ),
        automaticallyImplyLeading: false,
      ),
      // **今節の的。** 次節カードには余白が無い（1行増やすと
      // 「今の状態」が画面の外に出る）ので、試合に入ったここで出す。
      // リーグ戦だけで数えるので、ほかの試合では出さない。
      bottomNavigationBar: match.title.isNotEmpty
          ? null
          : SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            tr('今節の的: ${MatchTarget.of(widget.controller.state!).label}'
            '（達成で${MatchTarget.reward}万円）'
            '${_streakNote(widget.controller.state!.targetStreak)}', 'Target: ${MatchTarget.of(widget.controller.state!).label} (JPY ${MatchTarget.reward}0K if you hit it)${_streakNote(widget.controller.state!.targetStreak)}'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ReadableWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MatchHeader(match: match),
                const SizedBox(height: 12),
                Expanded(
                  child: match.shootout != null
                      ? ShootoutCard(
                          match: match,
                          // この画面は controller を購読していない。
                          onTurn: (turn) => setState(
                            () => widget.controller.beginShootout(turn),
                          ),
                          onTake: (side) => setState(
                            () => widget.controller.takePenalty(side),
                          ),
                          onDone: _busy ? null : _finish,
                        )
                      : match.isFinal &&
                            !_entered &&
                            match.currentIndex == 0 &&
                            !match.isFinished
                      ? _entrance(match)
                      : match.atHalfTime
                      ? _halfTimeCard(match)
                      : match.isFinished
                      ? _ReadyToFinish(
                          last: _last,
                          match: match,
                          song: _songFor(match.international),
                          onFinish: _finish,
                          busy: _busy,
                        )
                      : _ScenarioView(
                          match: match,
                          song: _songFor(match.international),
                          note: _note,
                          last: _last,
                          seasonStart: widget.controller.state!.seasonStart,
                          focus: widget.controller.state!.focus,
                          objectiveReach:
                              widget.controller.state!.objectiveReach,
                          scorerChase: ScorerRace.chaseFor(
                            widget.controller.state!,
                          ),
                          promiseReach: widget.controller.state!.promiseReach,
                          onChoose: _choose,
                          onArm: widget.controller.armSignature,
                        ),
                ),
                if (!match.isFinished || match.inShootout)
                  TextButton(
                    onPressed: _busy ? null : _simulateRest,
                    child: Text(
                      tr('残りを自動で進める（${widget.controller.state!.simStyle.label}）', 'Play out the rest (${widget.controller.state!.simStyle.label})'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchHeader extends StatelessWidget {
  const _MatchHeader({required this.match});

  final MatchInProgress match;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 今どうなっているか。1点負けている終盤の1本と、
    // 3点リードでの1本は、同じ手でも意味が違う。
    final minute = match.isFinished ? match.fullTime : match.currentMinute;
    final score = match.home
        ? match.scoreLine
        : '${match.concededBy(minute)} - ${match.scoredBy(minute)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FixtureBanner(
          club: match.club,
          opponent: match.opponent,
          home: match.home,
          centre: Text(
            score,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF14140F),
              height: 1,
            ),
          ),
          caption: match.neutral
              ? tr('中立地・${match.appearance.label}', 'Neutral - ${match.appearance.label}')
              : match.home
              ? tr('ホーム・${match.appearance.label}', 'Home - ${match.appearance.label}')
              : tr('アウェイ・${match.appearance.label}', 'Away - ${match.appearance.label}'),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            StatTile(
              small: true,
              label: tr('局面', 'Moments'),
              value: '${match.currentIndex}/${match.scenarios.length}',
            ),
            StatTile(
              small: true,
              label: tr('評価点', 'Rating'),
              value: match.rating.toStringAsFixed(1),
              accent: ratingColor(theme, match.rating),
            ),
            StatTile(
              small: true,
              label: 'G / A',
              value: '${match.goals} / ${match.assists}',
            ),
            StatTile(
              small: true,
              label: tr('調子', 'Form'),
              value: '${match.player.condition}',
            ),
          ],
        ),
      ],
    );
  }
}

class _ScenarioView extends StatelessWidget {
  const _ScenarioView({
    required this.match,
    this.note,
    required this.last,
    required this.seasonStart,
    required this.focus,
    required this.objectiveReach,
    required this.scorerChase,
    required this.promiseReach,
    required this.onChoose,
    required this.onArm,
    this.song,
  });

  final String? song;

  final MatchInProgress match;
  final ScenarioResolution? last;

  /// 今季の開幕時の能力値。局面のたびに、練習ぶんの伸びを添える。
  final Attributes? seasonStart;

  /// 局面の合間の1文。
  final String? note;

  /// 育てる方向。その手が方向に乗っているかを、選ぶその場で見せる。
  final List<Detail> focus;

  /// 監督の期待に、あと一歩で届くなら、その一言。
  ///
  /// 「得点関与 あと1」はクラブタブにあるだけで、局面を選ぶ画面には無かった。
  /// 同じ局面が、シーズンのどこにいるかで意味を変える。
  final String? objectiveReach;

  /// 得点王に手が届くなら、その一言。
  ///
  /// 得点ランキングは他人の数字を眺めるだけの表で、試合の中には無かった。
  /// 終盤の1本が「得点王への1本」になる。
  final String? scorerChase;

  /// 自分から口にした約束に、あと1で届くなら、その一言。
  ///
  /// 監督に言われた数字より、自分で言った数字のほうが重い。
  final String? promiseReach;

  final void Function(int) onChoose;

  /// 切り札を構える／外す。
  final void Function(Signature?) onArm;

  /// その手に使う能力が、今季どれだけ伸びたか。記録が無ければ 0。
  int _growthOf(ScenarioOption option) {
    final before = seasonStart;
    if (before == null) return 0;
    final was = option.detail != null
        ? before.detail(option.detail!)
        : before[option.key];
    return match.attributeFor(option) - was;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scenario = match.current;
    // 今日の自分と相手。どの手を選んでも同じだけ効く。
    final shared = match.sharedFactors.where((f) => f.notable).toList();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (last != null) _ResolutionCard(resolution: last!, match: match, song: song),
          if (note != null) ...[
            const SizedBox(height: 12),
            Text(note!, style: theme.textTheme.titleMedium),
          ],
          if (last != null || note != null) const SizedBox(height: 20),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 局面の場面の絵（1.5.0）。**低く置く**——手が画面の外へ押し出される。
                if (PlayArt.forScenario(scenario.id) case final art?)
                  InkArt(asset: art, club: match.club, aspectRatio: 4.8),
                // 局面の絵。文章の中にしか無かった「どこで」を、読まずに分かる形にする。
                PitchView(
                  spot: scenario.spot,
                  club: match.club,
                  opponent: match.opponent,
                  style: match.opponentStyle,
                  aspectRatio: 2.7,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('${MatchInProgress.minuteLabel(match.currentMinute)}'
                        ' ・ ${match.scoreLine}', '${MatchInProgress.minuteLabel(match.currentMinute)} - ${match.scoreLine}'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        scenario.situation,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          // 絵の中の白い丸がどこなのかを、言葉でも1つだけ添える。
                          Tag(scenario.spot.label),
                          Tag(match.opponentStyle.label),
                          // ノリ。成功を重ねるほど決まるようになる。
                          // 出さないと「なぜ決まったのか」が分からない。
                          if (match.momentum > 0)
                            Tag(
                              tr('ノリ ${'●' * match.momentum}'
                              '${'○' * (Formulas.momentumMax - match.momentum)}'
                              ' 決まる確率 ×'
                              '${match.momentumFactor.toStringAsFixed(2)}', 'Momentum ${'●' * match.momentum}${'○' * (Formulas.momentumMax - match.momentum)} conversion ×${match.momentumFactor.toStringAsFixed(2)}'),
                              background: theme.colorScheme.tertiaryContainer,
                              foreground: theme.colorScheme.onTertiaryContainer,
                            ),
                          // 状況が何を変えているかまで、同じ札に書く。
                          // 「1点ビハインド」だけでは、なぜ手の印が変わったのか
                          // 分からない。札を増やすと行が増えるので、1枚に収める。
                          if (match.situationLabel != null)
                            Tag(
                              match.stakesLabel == null
                                  ? match.situationLabel!
                                  : tr('${match.situationLabel!} ・ '
                                        '${match.stakesLabel!}', '${match.situationLabel!} - ${match.stakesLabel!}'),
                              background: match.margin < 0
                                  ? theme.colorScheme.errorContainer
                                  : theme.colorScheme.secondaryContainer,
                              foreground: match.margin < 0
                                  ? theme.colorScheme.onErrorContainer
                                  : theme.colorScheme.onSecondaryContainer,
                            ),
                          // 監督の期待にあと一歩なら、局面の側に出す。
                          // 終盤の1本が「シーズンの1本」になる。
                          if (objectiveReach != null)
                            Tag(
                              objectiveReach!,
                              background: theme.colorScheme.primaryContainer,
                              foreground: theme.colorScheme.onPrimaryContainer,
                            ),
                          if (scorerChase != null)
                            Tag(
                              scorerChase!,
                              background: theme.colorScheme.primaryContainer,
                              foreground: theme.colorScheme.onPrimaryContainer,
                            ),
                          if (promiseReach != null)
                            Tag(
                              promiseReach!,
                              background: theme.colorScheme.tertiaryContainer,
                              foreground: theme.colorScheme.onTertiaryContainer,
                            ),
                          if (match.bigMatch)
                            Tag(
                              tr('大一番', 'Big game'),
                              background: theme.colorScheme.tertiaryContainer,
                              foreground: theme.colorScheme.onTertiaryContainer,
                            ),
                          if (match.weakFootMoment)
                            Tag(
                              tr('逆足で対応', 'Weak foot'),
                              background: theme.colorScheme.errorContainer,
                              foreground: theme.colorScheme.onErrorContainer,
                            ),
                        ],
                      ),
                      // どの手にも同じだけ効いているもの。手ごとには出さない。
                      if (shared.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 10,
                          runSpacing: 2,
                          children: [for (final f in shared) _FactorText(f)],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          // 切り札。積み上げた個人技を、ここで出すと決める手。
          if (match.armable.isNotEmpty) ...[
            const SizedBox(height: 12),
            _TrumpCard(match: match, onArm: onArm),
          ],
          const SizedBox(height: 12),
          for (var i = 0; i < scenario.options.length; i++) ...[
            _OptionButton(
              option: scenario.options[i],
              attribute: match.attributeFor(scenario.options[i]),
              growth: _growthOf(scenario.options[i]),
              focused:
                  scenario.options[i].detail != null &&
                  focus.contains(scenario.options[i].detail),
              favoured: match.isFavoured(scenario.options[i]),
              role: scenario.roleOf(scenario.options[i]),
              setupReady: match.setupReady,
              chance: match.chanceFor(scenario.options[i]),
              assistConversion: match.assistConversionAt(match.currentMinute),
              factors: match.distinctFactorsFor(scenario.options[i]),
              stakesNote: match.stakesNoteFor(scenario.options[i]),
              concedeNote: MatchInProgress.concedeNoteFor(scenario.options[i]),
              onPressed: () => onChoose(i),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

/// 切り札。1試合に1回だけ、覚えた個人技を「ここで出す」と決める。
///
/// 個人技はこれまで、身に付くと**常に少しだけ効く**だけだった
/// （実測: 1人あたり2.83個・局面の70%に乗って平均 +3.1%）。
/// 誰でも3つ揃い、選ぶ余地も使いどころの判断も無い。
class _TrumpCard extends StatelessWidget {
  const _TrumpCard({required this.match, required this.onArm});

  final MatchInProgress match;
  final void Function(Signature?) onArm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final armed = match.armed;
    // 窪んだ受け皿。周りのカードが紙として浮いたので、ここだけ平らな箱だと
    // 貼り付けた色紙に見える。切り札は「盤にはめ込んである」ほうが、
    // 構えるものらしい。
    final tray = armed != null
        ? theme.colorScheme.tertiaryContainer
        : theme.colorScheme.surfaceContainerHighest;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      // **窪んだ受け皿にする。** 周りのカードが紙として浮いたので、
      // ここだけ平らな箱だと貼り付けた色紙に見える。切り札は
      // 「盤にはめ込んである」ほうが、構えるものらしい。
      // **`BoxDecoration` は `color` と `gradient` を併記すると色が捨てられる。**
      // 下地の色をグラデーションの中に混ぜて作る。
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            // **上端を強く落とす。** 0x1F では地との差が小さく、
            // 窪みではなく「少し暗い板」に見えていた。
            Color.alphaBlend(const Color(0x3D000000), tray),
            tray,
            Color.alphaBlend(
              theme.colorScheme.surface.withValues(alpha: 0.45),
              tray,
            ),
          ],
          stops: const [0.0, 0.35, 1.0],
        ),
        borderRadius: BorderRadius.circular(12),
        // 縁。窪みの口を1本の線で締める。
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // **見出しと但し書きを1行に畳む。** 2行の説明を下に置いていた頃、
          // このカードは 140px あって、出た局面では3つの手が全部
          // 画面の外に出ていた（`scroll_sim` の「match screen fold」）。
          // 毎回同じ文を2行読ませるより、決める材料を見せるほうが先。
          // **見出しと但し書きを段で分ける。** 1つの文に畳んでいた頃は
          // 「乗る手に +15% / 外すと残り」で折り返していて、2行なのに
          // 段が無いぶん走り書きに見えた。行数は同じで、読む順だけ付ける。
          Row(
            children: [
              Text(
                armed == null ? tr('切り札', 'Trump card') : tr('${armed.label}を構えた', 'Holding ${armed.label}'),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: armed == null
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onTertiaryContainer,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  armed == null ? tr('この試合に1回', 'Once a match') : tr('${armed.detail.label}の手に乗る', 'Applies to ${armed.detail.label} choices'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          if (armed == null)
            Text(
              tr('乗る手に +${(Formulas.signatureArmedBonus * 100).round()}%'
              ' ／ 外すと残り -'
              '${(Formulas.signatureMissPenalty * 100).round()}%', '+${(Formulas.signatureArmedBonus * 100).round()}% on a choice it fits / −${(Formulas.signatureMissPenalty * 100).round()}% for the rest if it misses'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final signature in match.armable)
                ChoiceChip(
                  label: Text(signature.label),
                  selected: armed == signature,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onSelected: (on) => onArm(on ? signature : null),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.option,
    required this.attribute,
    required this.growth,
    required this.focused,
    required this.favoured,
    required this.role,
    required this.setupReady,
    required this.chance,
    required this.assistConversion,
    required this.factors,
    required this.stakesNote,
    required this.concedeNote,
    required this.onPressed,
  });

  final ScenarioOption option;
  final int attribute;

  /// 今季の開幕からの伸び。練習がこの局面に効いていることを、
  /// 選ぶその場で見せるためのもの。0 なら何も出さない。
  final int growth;

  /// 育てる方向に入っている手か。選ぶほど、その方向に伸びる。
  final bool focused;

  /// 監督の求める形に沿った手か。沿えば信頼が上がり、逆らえば下がる。
  ///
  /// 監督はこれまで能力値だけを見ていて、**何を選んだかは見ていなかった**。
  /// 印を出さないと、信頼が動いた理由が分からない。
  final bool favoured;

  /// **この局面での役どころ。布石か、仕留めか。**
  ///
  /// 布石はその場の見返りが小さいので、印を出さないと
  /// 「ただの無難な手」にしか見えない。何のために打つのかを画面に出す。
  final ComboRole role;

  /// すでに布石が通っているか。仕留めの印を出し分けるために使う。
  final bool setupReady;

  /// 特性とコンディションを含んだ成功率。判定と同じ値。
  final double chance;

  /// アシストの手が通ったとき、実際にアシストになる見込み。
  /// 終盤ほど低く、弱いクラブほど低い。
  final double assistConversion;

  /// その数字を作っているもの。積み上げたものが試合のどこで効いているかを、
  /// 選ぶその場で見せる。
  final List<ChanceFactor> factors;

  /// **試合の状況で、この手の値打ちが変わっているか**（今は重い／今は軽い／
  /// 外すと痛い）。判定と同じ式（`MatchInProgress.stakesNoteFor`）から引く。
  /// 見えない計算で答えが変わるだけだと、迷いではなく当てずっぽうになる。
  final String? stakesNote;

  /// **外したら、それがそのまま失点になる確率**（外すと失点30%）。
  /// 判定と同じ式（`MatchInProgress.concedeNoteFor`）から引く。
  /// 守る選手の3つの手は、ここでしか見分けが付かないことが多い。
  final String? concedeNote;

  final VoidCallback onPressed;

  /// 画面に出す数。並べすぎると、どれが効いているのか分からなくなる。
  static const int shownFactors = 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = (chance * 100).round();
    // 効いているものだけを、大きい順に少しだけ。
    final shown = factors.where((f) => f.notable).take(shownFactors).toList();
    // 数字だけだと、3つの手を見比べるのに毎回読む必要がある。
    // 帯があれば、どれが堅くてどれが賭けかが一目で分かる。
    final color = chance >= 0.6
        ? theme.colorScheme.primary
        : chance >= 0.4
        ? theme.colorScheme.tertiary
        : theme.colorScheme.error;

    // **このゲームで一番押す場所が、画面で一番平らだった。**
    // 白い角丸の枠だけで、周りのカードが紙として浮いたぶん逆に沈んで見える。
    // `OutlinedButton` はやめない——押せるものの見分けは M3 の形と
    // 波紋が担っているので、そこを自前に替えると失うものが大きい。
    // **面を紙と同じ白にして、左端に成功率の色の背骨を通す。**
    // 背骨は飾りではなく、3つの手を見比べるときに最初に目が行く情報
    // （堅い手か、賭けか）。
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.fromLTRB(0, 0, 16, 0),
        // **カードと同じ面を使う。** `surfaceContainerLowest` を直に書いて
        // いたら、暗いほうで地（#121210）より暗い面（#0B0B09）になり、
        // 明るいほうと逆に沈んで見えた。`cardTheme` から引けば、
        // テーマを触ったときに勝手に付いてくる。
        backgroundColor:
            theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLowest,
        shadowColor: theme.colorScheme.shadow,
        elevation: 1,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        // **角を締める。** 既定の丸さ（スタジアム型）だと、左端の背骨が
        // 丸みの外へ逃げて「縁に沿わせた線」に見える。周りのカードと
        // 同じ 12 にすると、背骨が面の一部として立つ。
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      // **`IntrinsicHeight` が要る。** ボタンは中身に合わせて高さが決まるので、
      // 素の `Row` に `stretch` を渡すと高さが無限のまま伸ばそうとして落ちる。
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 背骨。ボタンの高さいっぱいに通す。
            Container(
              width: 5,
              margin: const EdgeInsets.fromLTRB(0, 6, 12, 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.alphaBlend(const Color(0x40FFFFFF), color),
                    color,
                    Color.alphaBlend(const Color(0x33000000), color),
                  ],
                ),
              ),
            ),
            Expanded(child: _body(context, theme, percent, color, shown)),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    ThemeData theme,
    int percent,
    Color color,
    List<ChanceFactor> shown,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 題名と札を同じ行に置く。行を足すと3つ目の手が画面の外へ押し出される。
          //
          // **`Row` では入り切らない。** 札は幅を持たない子なので、要る幅を
          // 先に取り、残りが題名の `Expanded` に回る——英語は札が長いので
          // 残りが 0 になり、そこから先は横に溢れた（390px で 8.5px）。
          // かといって題名に `flex: 3` を振ると、今度は**日本語の題名が
          // 入り切らなくなって2行になる**（実測で手が 54px 伸びた）。
          //
          // `Wrap` なら、入るときは1行（`spaceBetween` で題名が左・札が右、
          // `Row` と同じ見た目）、入らないときだけ札が次の行へ落ちる。
          // 札は内側の `Wrap` にまとめて、固まりのまま落とす。
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 2,
            children: [
              Text(option.label, style: theme.textTheme.titleSmall),
              if (stakesNote != null ||
                  concedeNote != null ||
                  option.outcome != Outcome.play)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    if (stakesNote != null)
                      Tag(
                        stakesNote!,
                        background: stakesNote == tr('今は軽い', 'worth less now')
                            ? theme.colorScheme.surfaceContainerHighest
                            : theme.colorScheme.errorContainer,
                        foreground: stakesNote == tr('今は軽い', 'worth less now')
                            ? theme.colorScheme.onSurfaceVariant
                            : theme.colorScheme.onErrorContainer,
                      ),
                    if (concedeNote != null)
                      Tag(
                        concedeNote!,
                        background: theme.colorScheme.errorContainer,
                        foreground: theme.colorScheme.onErrorContainer,
                      ),
                    if (option.outcome != Outcome.play)
                      // 手が通る確率と、それが点になる確率は別。
                      // 「決まるのは半分ほど」を数字で見せておく。
                      Tag(
                        option.outcome == Outcome.goal
                            ? tr('ゴール ${(chance * Formulas.goalConversion * 100).round()}%', 'Goal ${(chance * Formulas.goalConversion * 100).round()}%')
                            : tr('アシスト ${(chance * assistConversion * 100).round()}%', 'Assist ${(chance * assistConversion * 100).round()}%'),
                        background: theme.colorScheme.secondaryContainer,
                        foreground: theme.colorScheme.onSecondaryContainer,
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              SizedBox(
                width: 42,
                child: Text(
                  '$percent%',
                  style: theme.textTheme.titleSmall?.copyWith(color: color),
                ),
              ),
              Expanded(
                flex: 2,
                child: GaugeBar(value: chance, height: 6, color: color),
              ),
              const SizedBox(width: 10),
              // **注記は折り返す。** 能力名・↑成長・重点・監督好み・
              // 通れば1点防ぐ・受け身・布石／仕留めが重なると、390px の
              // 実機幅では1行に入らない。**日本語でも入らない**が、
              // 重なる組み合わせが稀だったので表に出ていなかった。英語は
              // 1つ1つが長いので、よくある組み合わせで溢れた
              // （`scroll_sim` を `--dart-define=LANG=en` で回して出た）。
              // Row は折り返せないので、ここだけ Wrap にする。
              Flexible(
                flex: 3,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    Text(
                      '${option.detail?.label ?? option.key.label} $attribute',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (growth > 0)
                      Text(
                        '↑$growth',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    if (focused)
                      Text(
                        tr('重点', 'Focus'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.tertiary,
                        ),
                      ),
                    if (favoured)
                      Text(
                        tr('監督好み', 'Manager likes'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    // 通れば、この後に入るはずだった失点が1つ消える。
                    // 危ない手を選ぶ理由は、ここにしか書いていない。
                    if (option.preventsGoal)
                      Text(
                        tr('通れば1点防ぐ', 'Stops a goal'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    // 受け身の手は、通っても攻撃が終わらない。易しさの
                    // 代わりに払っているものを書かないと、いつも同じ手を
                    // 押すことになる。
                    if (option.lingering)
                      Text(
                        tr('通っても失点${(Formulas.concedeOnLinger * 100).round()}%', '${(Formulas.concedeOnLinger * 100).round()}% concede anyway'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    // **布石は印が無いとただの無難な手に見える。**
                    if (role == ComboRole.setup && !setupReady)
                      Text(
                        tr('布石', 'Set-up'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.tertiary,
                        ),
                      ),
                    if (role == ComboRole.finish)
                      Text(
                        setupReady ? tr('仕留め・布石あり', 'Finish - set up') : tr('仕留め', 'Finish'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: setupReady
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (shown.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 10,
              runSpacing: 2,
              children: [for (final f in shown) _FactorText(f)],
            ),
          ],
        ],
      ),
    );
  }
}

/// 選んだ手の結果。文字だけだったところに、ボールの行方を描く。
///
/// 今の局面の絵に前の結果を重ねると、2つの場所が混ざる。
/// 結果は結果で、**その局面の場所**に小さなピッチを添えて出す。
class _ResolutionCard extends StatelessWidget {
  const _ResolutionCard({
    required this.resolution,
    required this.match,
    this.song,
  });

  /// 点を取ったあとにスタンドから降ってくる言葉。無ければ null。
  final String? song;

  final ScenarioResolution resolution;
  final MatchInProgress match;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = resolution.success
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.errorContainer;
    final onColor = resolution.success
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onErrorContainer;
    // この結果が出た局面。選んだ瞬間に次へ進んでいるので、1つ前を見る。
    final index = match.currentIndex - 1;
    final spot = index >= 0 && index < match.scenarios.length
        ? match.scenarios[index].spot
        : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        color: color,
        child: Row(
          // 高さは中身に任せる。stretch にすると、スクロールの中（高さ無限）で落ちる。
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (spot != null)
              SizedBox(
                width: 128,
                height: 128 / 1.45,
                child: PitchView(
                  spot: spot,
                  club: match.club,
                  opponent: match.opponent,
                  style: match.opponentStyle,
                  aspectRatio: 1.45,
                  outcome: PitchOutcome(
                    success: resolution.success,
                    goal: resolution.isGoal,
                  ),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resolution.isGoal
                          ? tr('ゴール', 'Goal')
                          : resolution.isAssist
                          ? tr('アシスト', 'Assist')
                          : resolution.success
                          ? tr('成功', 'Came off')
                          : tr('失敗', 'Did not come off'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: onColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      resolution.text,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onColor,
                      ),
                    ),
                    if (song != null && resolution.isGoal) ...[
                      const SizedBox(height: 6),
                      SongLine(song: song!, color: onColor),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadyToFinish extends StatelessWidget {
  const _ReadyToFinish({
    required this.last,
    required this.match,
    required this.onFinish,
    required this.busy,
    this.song,
  });

  final String? song;

  final ScenarioResolution? last;
  final MatchInProgress match;
  final VoidCallback onFinish;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (last != null) _ResolutionCard(resolution: last!, match: match, song: song),
        const Spacer(),
        FilledButton(
          onPressed: busy ? null : onFinish,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(tr('試合終了', 'Full time')),
          ),
        ),
      ],
    );
  }
}

class _BenchedView extends StatelessWidget {
  const _BenchedView({required this.onDone, required this.busy, this.idle = 0});

  final VoidCallback onDone;
  final bool busy;

  /// 何試合続けて外れているか。
  final int idle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 次に外れると何試合連続になるか。そこで必ず一度は声がかかる。
    final remaining = Formulas.benchPatience - (idle + 1);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('ベンチ外', 'Out of the squad'), style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                tr('直近の評価点が低く、今節は招集されなかった。', 'Your recent ratings were low, so you were left out this round.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                remaining <= 0
                    ? tr('外れ続けている。次節は途中出場から声がかかる。', 'You have been left out for a while. Next round you come on from the bench.')
                    : tr('あと$remaining試合外れると、まずは途中出場から戻ることになる。'
                          '練習で調子を戻しておく。', 'Miss $remaining more and you come back from the bench first. Train your form back up.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: busy ? null : onDone,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(tr('結果を見る', 'See the result')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchSummary extends StatelessWidget {
  const _MatchSummary({
    required this.result,
    required this.week,
    this.headline = const [],
    this.targetMet = false,
    this.streak = 0,
    this.targetPoints = 0,
    this.highlight,
    this.art,
    this.club,
    this.song,
  });

  /// 点を取った日にだけ流れる応援歌。
  final String? song;

  /// 決勝の場面（掲げる／相手の表彰を見る）。ふつうの試合は null。
  final String? art;
  final Club? club;

  /// 名場面に残ったなら、その1つ。
  final Highlight? highlight;

  /// 今節の的を達成したか。
  final bool targetMet;

  /// 今季ここまでの連続達成数（この試合を含む）。
  final int streak;

  /// 節目で入った経験点。入らなければ 0。
  final int targetPoints;

  final MatchResult result;

  /// その1週間で起きたこと（練習の成果・負傷・復帰）。
  final WeekReport week;

  /// その試合について世に出た見出し。
  final List<NewsItem> headline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = result.won ? tr('勝利', 'Win') : (result.drawn ? tr('引き分け', 'Draw') : tr('敗戦', 'Loss'));
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (art != null) ...[
                InkArt(
                  asset: art!,
                  club: club,
                  aspectRatio: 2.4,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(height: 14),
                Text(
                  result.won
                      ? tr('紙吹雪の中で、重い杯を頭の上へ掲げた。', 'You lift the heavy cup over your head as the paper falls.')
                      : tr('相手が杯を掲げるのを、芝の上に立って見ていた。', 'You stand on the grass and watch them lift the cup.'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 14),
              ] else if (song != null) ...[
                InkArt(
                  asset: 'assets/art/scene/supporters.webp',
                  club: club,
                  aspectRatio: 3.2,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(height: 10),
                SongLine(song: song!, center: true),
                const SizedBox(height: 14),
              ],
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${result.scoreLine}   vs ${result.opponentName}',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (highlight != null) ...[
                const SizedBox(height: 10),
                Text(
                  tr(
                    '名場面に残った: ${highlight!.kind.label}',
                    'Saved to your highlights: ${highlight!.kind.label}',
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.tertiary,
                  ),
                ),
              ],
              // **達成したときだけ出す。** 外した回に「外した」と
              // 言われ続けると、38試合が責められ続ける場所になる。
              if (targetMet) ...[
                const SizedBox(height: 10),
                Text(
                  tr('今節の的を達成　+${MatchTarget.reward}万円'
                  '${streak > 1 ? '　$streak連続' : ''}', 'Target hit  +JPY ${MatchTarget.reward}0K${streak > 1 ? '  $streak in a row' : ''}'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                // **節目のぶんは別の行にする。** お金と一緒に並べると、
                // 値段の上がらない側（経験点）が誤差に見える。
                if (targetPoints > 0)
                  Text(
                    tr('$streak連続　経験点 +$targetPoints', '$streak in a row  +$targetPoints points'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
              ],
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _stat(theme, tr('評価点', 'Rating'), result.rating?.toStringAsFixed(1) ?? '—'),
                  _stat(theme, tr('ゴール', 'Goal'), '${result.goals}'),
                  _stat(theme, tr('アシスト', 'Assist'), '${result.assists}'),
                ],
              ),
              if (headline.isNotEmpty) ...[
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        headline.first.headline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (headline.first.body.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          headline.first.body,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (week.timeline.isNotEmpty) ...[
                const SizedBox(height: 24),
                _Timeline(events: week.timeline),
              ],
              if (week.deadBall != null) ...[
                const SizedBox(height: 20),
                Text(
                  week.deadBall!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (week.autoRested) ...[
                const SizedBox(height: 8),
                Text(
                  tr('疲れが残っていたので、今週は自動で休養にした。', 'You were still tired, so this week turned into rest on its own.'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              // その週の手応え。伸びなかった週が、運が悪かったのか
              // 踏み込みが足りなかったのかを分かるようにする。
              if (week.outcome != null) ...[
                const SizedBox(height: 20),
                Text(
                  week.companion == TrainingCompanion.alone
                      ? tr('練習: ${week.outcome!.label}', 'Training: ${week.outcome!.label}')
                      : tr('練習: ${week.outcome!.label}（${week.companion.label}）', 'Training: ${week.outcome!.label} (${week.companion.label})'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: switch (week.outcome!) {
                      TrainingOutcome.great => theme.colorScheme.primary,
                      TrainingOutcome.good => theme.colorScheme.onSurface,
                      TrainingOutcome.flat => theme.colorScheme.error,
                    },
                  ),
                ),
                Text(
                  week.outcome!.description,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (week.trained != null) ...[
                const SizedBox(height: 12),
                Text(
                  week.redirected
                      ? tr('土台から鍛え直した: ${week.trained!.label} が 1 伸びた', 'Back to the foundation: ${week.trained!.label} up 1')
                      : tr('練習の成果: ${week.trained!.label} が 1 伸びた', 'Training paid off: ${week.trained!.label} up 1'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
              // **衰えは、何を守ったかと一緒に出す。** 落ちたことだけ書くと、
              // 練習を選ぶ意味が見えない（2026-11-15）。
              if (week.declined != null) ...[
                const SizedBox(height: 12),
                Text(
                  week.shielded.isEmpty
                      ? tr('衰え: ${week.declined!.label} が 1 落ちた', 'Decline: ${week.declined!.label} down 1')
                      : tr('衰え: ${week.declined!.label} が 1 落ちた'
                            '（守ったのは ${week.shielded.map((k) => k.label).join('・')}）', 'Decline: ${week.declined!.label} down 1 (you were protecting ${week.shielded.map((k) => k.label).join(', ')})'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              if (week.drilled != null) ...[
                const SizedBox(height: 12),
                Text(
                  tr('居残りの成果: ${week.drilled!.label} の精度が上がった', 'Extra work paid off: ${week.drilled!.label} is sharper'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
              if (week.learned != null) ...[
                const SizedBox(height: 12),
                Text(
                  tr('個人技を覚えた: ${week.learned!.label}', 'Learned a trick: ${week.learned!.label}'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
              // **磨いた週は、必ず画面に出す。** 伸びなくなった歳に
              // 何が起きているのかが見えないと、練習を選ぶ意味が消える。
              if (week.polished != null) ...[
                const SizedBox(height: 12),
                Text(
                  tr('${week.polished!.label} に磨きがかかった', '${week.polished!.label} is more polished'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
              if (week.weakFootAwakened) ...[
                const SizedBox(height: 12),
                Text(
                  tr('逆足が形になってきた。両足で持てる選手になりつつある。', 'Your weaker foot is coming along. You are becoming two-footed.'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
              if (week.plateau) ...[
                const SizedBox(height: 12),
                Text(
                  tr('伸び悩んでいる。しばらくは積み上がらない。', 'You have hit a plateau. Nothing will stack up for a while.'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (week.recovered) ...[
                const SizedBox(height: 20),
                Text(
                  tr('離脱から復帰した。コンディションはまだ戻っていない。', 'Back from injury. Your condition has not come back yet.'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
              if (week.newInjury != null) ...[
                const SizedBox(height: 20),
                _InjuryNotice(injury: week.newInjury!),
              ],
              const SizedBox(height: 36),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(tr('戻る', 'Back')),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _stat(ThemeData theme, String label, String value) => Column(
    children: [
      Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      Text(value, style: theme.textTheme.headlineSmall),
    ],
  );
}

/// 負傷を伝えるカード。重傷は後遺症まで書く。
class _InjuryNotice extends StatelessWidget {
  const _InjuryNotice({required this.injury});

  final Injury injury;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final severe = injury.severity == InjurySeverity.severe;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            tr('負傷: ${injury.name}（${injury.severity.label}）', 'Injury: ${injury.name} (${injury.severity.label})'),
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onErrorContainer,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr('${injury.matchesOut}試合の離脱', 'Out for ${plural(injury.matchesOut, 'game')}'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onErrorContainer,
            ),
          ),
          if (severe) ...[
            const SizedBox(height: 4),
            Text(
              tr('長期離脱。体は元どおりにはならない。', 'A long lay-off. Your body will not be quite the same again.'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 試合で起きたことを時間順に並べる。
///
/// 数字だけの結果は、38試合ぶん並べても記憶に残らない。
/// 「78分に決めて追いついた」が残ると、シーズンが物語になる。
class _Timeline extends StatelessWidget {
  const _Timeline({required this.events});

  final List<MatchEvent> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr('試合の流れ', 'How the game went'),
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        for (final event in events)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  child: Text(
                    tr('${event.minute}分', '${event.minute}\''),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Icon(
                  switch (event.kind) {
                    MatchEventKind.conceded => Icons.remove_circle_outline,
                    MatchEventKind.ownGoal => Icons.sports_soccer,
                    MatchEventKind.ownAssist => Icons.trending_up,
                    // 退場は試合を動かした展開。得点と同じ列に並べる。
                    MatchEventKind.sentOffThem ||
                    MatchEventKind.sentOffUs => Icons.style_outlined,
                    MatchEventKind.teammateGoal => Icons.check_circle_outline,
                  },
                  size: 16,
                  color: event.kind.isOurs
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text(
                  event.kind.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight:
                        event.kind == MatchEventKind.ownGoal ||
                            event.kind == MatchEventKind.ownAssist
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 成功率を作っている1つを、**ラベルは静かに・数字だけ色で**出す。
///
/// 全部を色付きの文字で書いていた頃は、不利が重なった局面が
/// **赤い文字の壁**になって、どれが大きいのか読めなかった
/// （「格上の相手 -22% 大一番 -11% 気持ち・波 -5% …」が2行）。
/// 数字だけに色を残すと、同じ情報量で目が数字に行く。
class _FactorText extends StatelessWidget {
  const _FactorText(this.factor);

  final ChanceFactor factor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${factor.label} ', style: label),
          TextSpan(
            text: '${factor.percent > 0 ? '+' : ''}${factor.percent}%',
            style: label?.copyWith(
              fontWeight: FontWeight.w700,
              color: factor.value > 0
                  ? theme.colorScheme.primary
                  : theme.colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }
}
