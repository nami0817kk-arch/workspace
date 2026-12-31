import 'dart:math';

import '../l10n.dart';
import 'data.dart';
import 'match.dart';
import 'season.dart';

export 'deeds.dart';

/// 成し遂げた日の控え。
class Feat {
  Feat(this.at, this.age, this.rank, this.event, this.foe, this.score, this.n);
  Feat.fromJson(List<dynamic> j)
      : at = j[0] as int,
        age = j[1] as int,
        rank = j[2] as int,
        event = Say(j[3] as String, j[4] as String),
        foe = Say(j[5] as String, j[6] as String),
        score = j[7] as String,
        n = j[8] as int;
  final int at, age, rank, n;
  final Say event, foe;
  final String score;
  List<Object> toJson() => [at, age, rank, event.ja, event.en, foe.ja, foe.en, score, n];
}

/// 数えているもの。名前は保存に使うので変えない。
enum Tally { clay, clayBest, grass, roof, home, saves, kings, lostFinals, third, hurts, noaRow, ones, top10, longAt, shoes, shoesYear, old }

/// プロになってからの記録と異名。勝ち負けには何も足さない。
class Fame {
  Fame();
  Fame.fromJson(Map<String, dynamic> j) {
    for (final e in (j['n'] as Map).entries) {
      n[Tally.values.byName(e.key as String)] = e.value as int;
    }
    for (final e in (j['feats'] as Map).entries) {
      feats[Deed.values.byName(e.key as String)] = Feat.fromJson(e.value as List);
    }
    nicks = [for (final d in j['nicks'] as List) Deed.values.byName(d as String)];
    dub = j['dub'] == null ? null : Deed.values.byName(j['dub'] as String);
    lastWon = {for (final e in (j['lastWon'] as Map).entries) int.parse(e.key as String): e.value as bool};
    toldFifth = {for (final id in j['toldFifth'] as List) id as int};
    if (j['heard'] case final List<dynamic> h) heard = (Say(h[0] as String, h[1] as String), Say(h[2] as String, h[3] as String));
  }

  final Map<Tally, int> n = {};
  final Map<Deed, Feat> feats = {};

  /// これまでの異名。最後のものが、いまの呼び名。
  List<Deed> nicks = [];

  /// まだ見せていない、異名の付いた場面。
  Deed? dub;

  /// 相手ごとの、前の対戦に勝ったか。
  Map<int, bool> lastWon = {};

  /// 5回目からのひとことを、もう聞いた相手。
  Set<int> toldFifth = {};

  /// 直前の大会での（だれが, 何と言ったか）。だれの言葉でもないときは、名前が空。
  (Say, Say)? heard;

  /// この大会で、負ける1点前をしのいで勝った。王者に勝った。保存しない。
  bool _saved = false, _upset = false;

  Map<String, dynamic> toJson() => {
        'n': {for (final e in n.entries) e.key.name: e.value},
        'feats': {for (final e in feats.entries) e.key.name: e.value.toJson()},
        'nicks': [for (final d in nicks) d.name],
        'dub': dub?.name,
        'lastWon': {for (final e in lastWon.entries) '${e.key}': e.value},
        'toldFifth': [...toldFifth],
        'heard': heard == null ? null : [heard!.$1.ja, heard!.$1.en, heard!.$2.ja, heard!.$2.en],
      };

  int of(Tally t) => n[t] ?? 0;
  int _add(Tally t) => n[t] = of(t) + 1;

  void _do(Season s, Deed d, [Run? r, int count = 0]) {
    if (feats.containsKey(d)) return;
    // 数え始める前からの保存では、もう済んでいるかもしれない
    if (of(Tally.old) == 1 && const {Deed.win, Deed.hundred, Deed.late, Deed.iron}.contains(d)) return;
    final p = r?.played.last;
    feats[d] = Feat(s.now, s.age, s.rank, r?.event.title ?? const Say('', ''), p?.foe ?? const Say('', ''), p?.score ?? '', count);
    if (d.weight > (nicks.lastOrNull?.weight ?? 0)) {
      // 同じ日に2つ成し遂げたら、大きいほうの名だけが残る
      if (nicks.isNotEmpty && feats[nicks.last]!.at == s.now) {
        final small = nicks.removeLast(), gone = '「${wordsOf(s, small, small.nick!).ja}」と呼ばれ始めた';
        s.timeline.removeWhere((t) => t.$2.ja == gone);
      }
      nicks.add(d);
      dub = d;
      final name = wordsOf(s, d, d.nick!);
      s.timeline.add((min(s.now, (s.year + 1) * calendar.length - 1), Say('「${name.ja}」と呼ばれ始めた', 'People began to call you "${name.en}"')));
    } else {
      heard = (const Say('', ''), d.world);
    }
  }

  /// 1試合のあと。[Season.met] に入れたあとで呼ぶ。
  void match(Season s, Run r, TennisMatch m, {required bool auto}) {
    final won = m.winner == Side.me, id = m.opponent.id;
    if (r.played.length == 1) {
      heard = null;
      _saved = _upset = false;
    }
    lastWon[id] = won;
    if (!auto && s.met[id]!.$1 + s.met[id]!.$2 >= 5) toldFifth.add(id);
    if (r.event.surface == Surface.clay) {
      n[Tally.clay] = won ? of(Tally.clay) + 1 : 0;
      n[Tally.clayBest] = max(of(Tally.clayBest), of(Tally.clay));
      if (of(Tally.clayBest) >= 20) _do(s, Deed.clayKing, r);
    }
    if (id == Roster.rivalId) {
      if (won && of(Tally.noaRow) >= 4) _do(s, Deed.noa, r, of(Tally.noaRow));
      n[Tally.noaRow] = won ? 0 : of(Tally.noaRow) + 1;
    }
    if (!won) return;
    _do(s, Deed.win, r);
    if (m.sets.length == 3 && _add(Tally.third) >= 30) _do(s, Deed.third, r);
    if (m.saved > 0) {
      _saved = true;
      if (_add(Tally.saves) >= 9) _do(s, Deed.saves, r);
    }
    if (s.rank > 1 && id == s.topId) {
      _upset = true;
      if (_add(Tally.kings) >= 2) _do(s, Deed.king, r);
    }
  }

  /// 大会のあと。順位と優勝を入れたあとで呼ぶ。
  void run(Season s, Run r) {
    final e = r.event, slam = e.tier == Tier.slam, lostFinal = !r.champion && r.round == r.rounds - 1;
    if (r.champion) {
      if (e.surface == Surface.grass && _add(Tally.grass) >= 3) _do(s, Deed.grass, r);
      if (e.trait == Trait.indoor && _add(Tally.roof) >= 3) _do(s, Deed.roof, r);
      if (e.trait == Trait.home && _add(Tally.home) >= 2) _do(s, Deed.home, r);
      if (s.titles == 1) _do(s, Deed.cup, r);
      if (slam) _do(s, e.surface == Surface.clay ? Deed.clay : Deed.slam, r);
      if (slam && s.slams >= 5) _do(s, Deed.stage, r);
      if (slam && s.age <= 21) _do(s, Deed.early, r);
      if (slam && {for (final t in s.trophies) if (slamTitles.contains(t.ja)) t.ja}.length == 4) _do(s, Deed.four, r);
      if (n[Tally.longAt] case final at? when s.now - at <= calendar.length) _do(s, Deed.back, r);
      if (n[Tally.shoesYear] != s.year) n[Tally.shoes] = 0;
      n[Tally.shoesYear] = s.year;
      n[Tally.shoes] = of(Tally.shoes) | 1 << e.surface.index;
      if (n[Tally.shoes] == 7) _do(s, Deed.shoes, r);
    } else if (lostFinal) {
      _do(s, Deed.lostFinal, r);
      if (_add(Tally.lostFinals) >= 3 && s.titles == 0) _do(s, Deed.almost, r);
    }
    if (slam && r.qualifying && !r.lucky && r.mainWins >= 3) _do(s, Deed.qualifier, r);
    if (s.rank < 100) _do(s, Deed.hundred, r);
    if (s.rank <= 10) {
      if (of(Tally.top10) == 0 && s.age >= 30) _do(s, Deed.late, r);
      n[Tally.top10] = 1;
    }
    if (heard != null) return;
    final fits = [
      if (_upset) ...upsetVoices,
      if (_saved) ...escapeVoices,
      if (r.champion) ...[if (e.trait == Trait.home) townVoice, if (e.surface == Surface.clay) clayVoice, ...cheerVoices],
      if (lostFinal) ...sighVoices,
    ];
    if (fits.isNotEmpty) heard = fits[r.seed % fits.length];
  }

  void hurt(Season s, {required bool long}) {
    _add(Tally.hurts);
    if (long) n[Tally.longAt] = s.now;
  }

  /// 1回が過ぎた。
  void tick(Season s) {
    if (s.rank == 1 && weeksOnTop(_add(Tally.ones)) >= 100) _do(s, Deed.throne);
  }

  void yearEnd(Season s) {
    if (s.year >= 14 && of(Tally.hurts) == 0) _do(s, Deed.iron);
  }

  static int weeksOnTop(int stops) => stops * 52 ~/ calendar.length;

  /// 文の中の印を、この人の記録で埋める。
  Say wordsOf(Season s, Deed d, Say text) {
    final f = feats[d];
    final count = switch (d) {
      Deed.road || Deed.iron => s.events,
      Deed.third => of(Tally.third),
      Deed.home => of(Tally.home),
      Deed.almost => of(Tally.lostFinals),
      Deed.roof => of(Tally.roof),
      Deed.grass => of(Tally.grass),
      Deed.saves => of(Tally.saves),
      Deed.king => of(Tally.kings),
      Deed.clayKing => of(Tally.clayBest),
      Deed.throne => weeksOnTop(of(Tally.ones)),
      Deed.stage => s.slams,
      _ => f?.n ?? 0,
    };
    String put(String t, String Function(Say) lang) => t
        .replaceAll('{e}', f == null ? '' : lang(f.event))
        .replaceAll('{f}', f == null ? '' : lang(f.foe))
        .replaceAll('{s}', f?.score ?? '')
        .replaceAll('{a}', '${f?.age ?? s.age}')
        .replaceAll('{r}', '${f?.rank ?? s.rank}')
        .replaceAll('{n}', '$count')
        .replaceAll('{me}', lang(s.me.family));
    return Say(put(text.ja, (x) => x.ja), put(text.en, (x) => x.en));
  }
}

/// 本の1ページ。[lines] は（大きな字か, 文）。
class Leaf {
  const Leaf(this.title, this.lines);
  Leaf.fromJson(List<dynamic> j)
      : title = Say(j[0] as String, j[1] as String),
        lines = [for (final l in j[2] as List) ((l as List)[0] as bool, Say(l[1] as String, l[2] as String))];
  final Say title;
  final List<(bool, Say)> lines;
  List<Object> toJson() => [
        title.ja,
        title.en,
        [for (final (big, t) in lines) [big, t.ja, t.en]],
      ];
}

/// 記者テオ・ランベールが書いた、1人の一生の本。
///
/// 名前の置き換え（[settled]）まで済ませた文を持つ。次の人生ではライバルの名前が変わるので、もう一度 `tr` を通さず [plain] で出す。
class Book {
  Book(this.title, this.sub, this.record, this.shelf, this.art, this.leaves);

  factory Book.of(Season s) {
    final f = s.fame, nick = f.nicks.lastOrNull ?? Deed.road;
    Say put(Deed d, Say t) => settled(f.wordsOf(s, d, t));
    int at(Deed d) => f.feats[d]?.at ?? s.now;
    // 異名の1章と、あとは大きいものから2つ。同じ日の話は1つだけ。足りなければ、どの人生にもある1章で埋まる
    final chapters = [nick];
    for (final d in Deed.values.reversed) {
      if (chapters.length < 3 && (d == Deed.road || f.feats.containsKey(d)) && !chapters.any((c) => at(c) == at(d))) chapters.add(d);
    }
    chapters.sort((a, b) => at(a).compareTo(at(b)));
    int times(Face x) => s.met[x.id]!.$1 + s.met[x.id]!.$2;
    // 必ず会うユッカは、1代おきに語る
    final friends = [for (final x in Face.values) if (s.met.containsKey(x.id) && (x != Face.jukka || s.generation.isOdd)) x]..sort((a, b) => times(b).compareTo(times(a)));
    final me = s.me.family;
    List<(bool, Say)> voice(int id, Say name, Say up, Say down) {
      final (w, l) = s.met[id]!;
      return [(true, settled(w >= l ? up : down)), (false, settled(Say('${name.ja}　${me.ja}の$w勝$l敗', '${name.en} (${me.en} $w-$l)')))];
    }

    return Book(
      put(nick, nick.nick!),
      put(nick, nick.sub!),
      Say('最高位 世界${s.bestRank}位・優勝${s.allTitles}回・${s.events}大会', 'Best ranking No. ${s.bestRank} · ${s.allTitles} ${s.allTitles == 1 ? 'title' : 'titles'} · ${s.events} events'),
      put(nick, nick.shelf!),
      nick.art,
      [
        for (final d in chapters) Leaf(put(d, d.title), [(false, put(d, d.before)), (true, put(d, d.quote)), (false, put(d, d.after))]),
        Leaf(const Say('あの人を語る', 'In Their Words'), [
          for (final x in friends.take(2)) ...voice(x.id, x.full, x.up, x.down),
          if (s.met.containsKey(Roster.rivalId)) ...voice(Roster.rivalId, Roster.rivalName, noaUp, noaDown),
        ]),
        Leaf(const Say('おわりに', 'One Last Thing'), [(false, put(nick, nick.end!)), const (false, Say('テオ・ランベール', 'Theo Lambert'))]),
      ],
    );
  }

  Book.fromJson(Map<String, dynamic> j)
      : title = _say(j['title']),
        sub = _say(j['sub']),
        record = _say(j['record']),
        shelf = _say(j['shelf']),
        art = j['art'] as String,
        leaves = [for (final l in j['leaves'] as List) Leaf.fromJson(l as List)];

  static Say _say(dynamic v) => Say((v as List)[0] as String, v[1] as String);

  final Say title, sub, record, shelf;
  final String art;
  final List<Leaf> leaves;

  Map<String, dynamic> toJson() => {
        'title': [title.ja, title.en],
        'sub': [sub.ja, sub.en],
        'record': [record.ja, record.en],
        'shelf': [shelf.ja, shelf.en],
        'art': art,
        'leaves': [for (final l in leaves) l.toJson()],
      };
}
