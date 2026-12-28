part of 'game_state.dart';

/// 「この子を迎える」の結果。
enum RookieResult { ok, noTicket, full, notSaved }

/// 新人選手チケット。自分で作った若手([RookiePlan])を、次の新人の加入で
/// ユースに迎える。
extension GameStateRookie on GameState {
  /// 加入を待っている若手(普段は0〜1人。控えに戻したときだけ増えうる)。
  List<RookiePlan> get waitingRookies => [
        for (final r in _save?.rookies ?? const <RookiePlan>[])
          if (!r.joined) r
      ];

  /// 埋まっているユースの枠。自分で作った若手は枠の外に置く(満員でも入り、
  /// ほかの子の枠も減らさない)。
  int get youthPlacesUsed =>
      _save?.youthProspects.where((p) => p.made == null).length ?? 0;

  /// [token] のチケットを使った子が、どれかのセーブに保存されているか。
  /// 開いているセーブにまだ書いていなければ、書いてから確かめる。書けなければ
  /// その子を外して false(チケットを戻す)。読めなければ投げる(使ったかどうか
  /// 決められないので、次の機会に確かめる)。
  Future<bool> isRookieSaved(String token) async {
    final save = _save;
    if (save != null && save.rookies.any((r) => r.token == token)) {
      await _persistNow();
    }
    final store = await GameState._store();
    for (var i = 0; i < GameState.maxSaveSlots; i++) {
      final raw = await store.read(GameState._slotKey(i));
      if (raw != null && raw.contains('"mt":"$token"')) return true;
    }
    save?.rookies.removeWhere((r) => r.token == token);
    return false;
  }

  /// チケットを1枚使い、[plan] の子を次の加入に入れる。1年に1人まで。
  /// セーブに書けたのを確かめてから使ったことにし、書けなければ1枚戻す。
  Future<RookieResult> sendRookie(RookiePlan plan, Tickets tickets) async {
    if (_save == null || plan.nameProblem != null) return RookieResult.notSaved;
    // まとめて進めている間は、すぐに書けない。
    if (_bulkSaveDepth > 0) return RookieResult.notSaved;
    if (waitingRookies.isNotEmpty) return RookieResult.full;
    try {
      await tickets.settle(isRookieSaved);
      final token = await tickets.use();
      if (token == null) return RookieResult.noTicket;
      final save = _save;
      if (save == null || waitingRookies.isNotEmpty) {
        await tickets.settle((_) async => false);
        return save == null ? RookieResult.notSaved : RookieResult.full;
      }
      final sent = plan.copy()
        ..token = token
        ..joined = false;
      save.rookies.add(sent);
      await tickets.settle(isRookieSaved);
      if (!save.rookies.contains(sent)) return RookieResult.notSaved;
      _notify();
      return RookieResult.ok;
    } catch (_) {
      // 端末に書けない。使いかけの印が残っていれば、次に開いたときに片付く。
      return RookieResult.notSaved;
    }
  }

  /// 加入を待っている子を作り直す(無料・何度でも)。
  Future<bool> editRookie(RookiePlan plan) async {
    final save = _save;
    if (save == null || plan.nameProblem != null) return false;
    final i =
        save.rookies.indexWhere((r) => !r.joined && r.token == plan.token);
    if (i < 0) return false;
    save.rookies[i] = plan.copy();
    _notify();
    await _persistNow();
    return lastSaveError == null;
  }

  /// 新人の加入: 待っている子をユースに入れる(選抜なし・枠が満員でも入る)。
  /// 入ったときの力は、同じ年の新人のうち一番良い子にそろえる。
  void _admitRookies() {
    final save = _save!;
    final waiting = waitingRookies;
    if (waiting.isEmpty) return;
    final best = save.pendingYouthIntake
        .fold<int>(1, (m, p) => p.overall > m ? p.overall : m);
    for (final plan in waiting) {
      plan.joined = true;
      final p = RookieEngine.create(plan.copy(), overall: best)
        ..nation = currentLeagueTheme.name;
      save.youthProspects.add(p);
      _logNews(
          Tr.pick('${p.name}がユースに加わった。あなたが作った若手です。',
              '${p.name} has joined the academy. He is the youngster you created.'),
          context: Tr.pick('選手', 'Players'));
    }
  }

  /// 控え [restored] に戻すと消えてしまう若手。もう一度、加入を待つ形で返す
  /// (控えを取った後に使ったチケットを無駄にしない)。
  List<RookiePlan> _rookiesMissingFrom(SaveGame restored) {
    final has = {for (final r in restored.rookies) r.token};
    return [
      for (final r in _save?.rookies ?? const <RookiePlan>[])
        if (!has.contains(r.token)) r.copy()..joined = false
    ];
  }

  /// クラブを手放す前に、自分で作った選手を今のクラブから外して返す。
  List<Player> _takeMadePlayers() {
    final old = userTeam;
    final made = [
      for (final p in old.players)
        if (p.staysWithClub && !p.isLoan) p
    ];
    for (final p in made) {
      _fixNationality(p);
      _clearPlayerRoleReferences(old, p.id);
      old.players.remove(p);
      old.startingXI.remove(p.id);
      if (old.players.length < minSquadSize) {
        old.players.add(_generatingFor(
            old,
            () => RetirementEngine.cpuRecruitFor(old, p.position,
                replacedOverall: p.overall, tier: _cpuTierOf(old))));
      }
    }
    if (made.isNotEmpty) LineupUtils.autoFill(old);
    return made;
  }

  /// [made] を新しいクラブに入れる。国が替わるときは、ユースの子も含めて
  /// 週俸を新しい国の水準で付け直す。
  void _bringMadePlayers(List<Player> made, {bool newCountry = false}) {
    for (final p in made) {
      p
        ..isTransferListed = false
        ..squadNumber = YouthPromotionEngine.nextSquadNumber(userTeam, p);
      userTeam.players.add(p);
    }
    if (!newCountry) return;
    for (final p in [
      ...made,
      ..._save!.youthProspects.where((p) => p.staysWithClub),
    ]) {
      p.wage = p.fairWeeklyWage();
    }
  }
}
