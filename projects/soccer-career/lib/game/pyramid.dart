import 'dart:math';

import '../models/career.dart';
import '../models/club.dart';
import '../models/country.dart';
import 'formulas.dart';
import 'world.dart';

/// どのクラブが、どの部のどの強さに居るか（2.0）。
///
/// **強さのはしごは国ごとに動かさない。** 動くのは、そこに居るクラブだけ。
/// リーグ全体の強さが毎年同じなので、世界の釣り合いはずれない。
/// 並びだけを保存し、クラブそのものは [World.buildLeague] から作り直す。
class Pyramid {
  Pyramid._(this._order);

  /// 誰も動いていない世界。
  static final Pyramid base = Pyramid._(const {});

  /// 国ID → 強い段から順に、そこに居るクラブのID（全部の部を続けて並べる）。
  /// 動いていない国は持たない。
  final Map<String, List<String>> _order;

  final Map<String, List<List<Club>>> _built = {};

  List<List<Club>> _tiers(String countryId) =>
      _built.putIfAbsent(World.byId(countryId).id, () {
        final country = World.byId(countryId);
        final order = _order[country.id];
        var at = 0;
        return [
          for (var t = 1; t <= country.tiers; t++)
            [
              for (final slot in World.buildLeague(country.id, t))
                if (order == null)
                  slot
                else
                  _seat(order[at++], slot),
            ],
        ];
      });

  static Club _seat(String id, Club slot) => Club(
    id: id,
    name: World.clubNameFor(id) ?? slot.name,
    strength: slot.strength,
    tier: slot.tier,
    countryId: slot.countryId,
  );

  /// その部のクラブ。強い順。
  List<Club> league(String countryId, int tier) {
    final tiers = _tiers(countryId);
    return tiers[(tier - 1).clamp(0, tiers.length - 1)];
  }

  late final List<Club> _all = [
    for (final c in World.countries) ..._tiers(c.id).expand((t) => t),
  ];

  late final Map<String, Club> _byId = {for (final c in _all) c.id: c};

  Club? club(String id) => _byId[id];

  late final Map<Confederation, List<Club>> _byConfederation = {
    for (final confederation in Confederation.values)
      confederation: [
        for (final c in _all)
          if (World.byId(c.countryId).confederation == confederation) c,
      ],
  };

  List<Club> within(Confederation confederation) =>
      _byConfederation[confederation]!;

  /// 今のリーグの顔ぶれに合わせる。
  ///
  /// 2.0 より前の保存データは並びを持たず、昇格した自分のクラブは
  /// 名簿の1クラブと入れ替わっているだけなので、その2つを入れ替えて読む。
  Pyramid _alignedTo(CareerState s) {
    final id = World.byId(s.club.countryId).id;
    final flat = [for (final t in _tiers(id)) ...t.map((c) => c.id)];
    final here = league(id, s.club.tier).map((c) => c.id).toSet();
    final real = s.league.map((c) => c.id).toSet();
    final gone = here.difference(real).toList();
    final came = real.difference(here).where(flat.contains).toList();
    if (gone.isEmpty || gone.length != came.length) return this;
    for (var i = 0; i < gone.length; i++) {
      final a = flat.indexOf(gone[i]), b = flat.indexOf(came[i]);
      flat[a] = came[i];
      flat[b] = gone[i];
    }
    return Pyramid._({..._order, id: flat});
  }

  /// 1季を終えた後の世界。[up] は自分のクラブの部の動き（1 昇格・-1 降格）。
  ///
  /// **キャリアの乱数は引かない。** 同じ状態からは何度呼んでも同じ世界になる
  /// ので、移籍の話に出たクラブの部と、入った後の部がずれない。
  Pyramid after(CareerState s, {required int up}) {
    final from = _alignedTo(s);
    return Pyramid._({
      for (final c in World.countries) c.id: from._season(c, s, up: up),
    });
  }

  List<String> _season(Country country, CareerState s, {required int up}) {
    final r = Random(seedOf('${s.player.name}|${s.year}|${country.id}'));
    final mine = country.id == World.byId(s.club.countryId).id;
    final tiers = [
      for (final t in _tiers(country.id)) [for (final c in t) c.id],
    ];
    final power = <String, double>{};
    final finish = <List<String>>[];
    for (final (i, clubs) in _tiers(country.id).indexed) {
      final here = mine && s.club.tier == i + 1;
      final List<String> order;
      if (here) {
        order = [for (final row in s.sortedTable) row.clubId];
      } else {
        final score = {
          for (final c in clubs)
            c.id: c.strength + (r.nextDouble() + r.nextDouble() - 1) * 14,
        };
        order = [...tiers[i]]..sort((a, b) => score[b]!.compareTo(score[a]!));
      }
      finish.add(order);
      for (final (slot, c) in clubs.indexed) {
        final place = order.indexOf(c.id);
        final strength = c.id == s.club.id ? s.club.strength : c.strength;
        power[c.id] =
            strength +
            (r.nextDouble() * 2 - 1) * Formulas.clubDrift +
            (place < 0 ? 0 : (slot - place) / clubs.length) *
                Formulas.clubFormDrift;
      }
    }

    void move(String id, int from, int to, int bonus) {
      if (!tiers[from].remove(id)) return;
      tiers[to].add(id);
      power[id] = power[id]! + bonus;
    }

    for (var t = 1; t < country.tiers; t++) {
      // 下の部から3つ上がり、上の部から3つ落ちる。
      // 自分のクラブだけは、画面に出した結果のとおりに動かす。
      final own = s.club.id;
      final ownBelow = mine && s.club.tier == t + 1;
      final ownAbove = mine && s.club.tier == t;
      final playoff = finish[t].skip(2).take(4).toList();
      final rising = [
        ...finish[t].take(2),
        if (ownBelow && up > 0 && playoff.contains(own))
          own
        else
          ([
            for (final id in playoff)
              if (!ownBelow || id != own) id,
          ]..shuffle(r)).first,
      ];
      final above = finish[t - 1];
      final falling = [
        if (ownAbove && up < 0) own,
        for (final id in above.reversed)
          if (!ownAbove || id != own) id,
      ].take(3);
      for (final id in rising) {
        move(id, t, t - 1, id == own ? Formulas.promotionStrengthBonus : 3);
      }
      for (final id in falling.toList()) {
        move(id, t - 1, t, id == own ? -Formulas.promotionStrengthBonus : -3);
      }
    }
    return [
      for (final t in tiers)
        ...t..sort((a, b) => power[b]!.compareTo(power[a]!)),
    ];
  }

  /// 文字列から決まる種。`String.hashCode` は実行ごとに変わるので使わない。
  static int seedOf(String s) =>
      s.codeUnits.fold<int>(17, (a, b) => (a * 31 + b) & 0x3fffffff);

  /// 国ごとの並びを番号で書く。全部で2KBほど。
  Map<String, dynamic> toJson() => {
    for (final MapEntry(:key, :value) in _order.entries)
      key: [for (final id in value) _ids(key).indexOf(id)],
  };

  static List<String> _ids(String countryId) => [
    for (var t = 1; t <= World.byId(countryId).tiers; t++)
      ...World.buildLeague(countryId, t).map((c) => c.id),
  ];

  /// 読めない国は動いていないものとして読む。
  static Pyramid fromJson(Object? raw) {
    if (raw is! Map) return base;
    final order = <String, List<String>>{};
    for (final country in World.countries) {
      final list = raw[country.id];
      if (list is! List) continue;
      final ids = _ids(country.id);
      final slots = [
        for (final i in list)
          if (i is int && i >= 0 && i < ids.length) ids[i],
      ];
      if (slots.length == ids.length && slots.toSet().length == ids.length) {
        order[country.id] = slots;
      }
    }
    return order.isEmpty ? base : Pyramid._(order);
  }
}
