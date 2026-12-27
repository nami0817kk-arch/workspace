import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../engine/ending.dart';
import '../engine/game.dart';
import '../engine/life.dart';
import '../engine/life_record.dart';

/// 途中経過の保存。選択肢が出ていない区切りでだけ書く
/// （選択肢は関数を抱えているので保存できない）。
class SaveStore {
  static const _kSave = 'ranse.save.v1';

  /// 年の初めから選んだ手（`Game.choiceLog`）。本体の保存とは別に、手を選ぶたびに書く。
  static const _kChoices = 'ranse.choices.v1';

  Future<void> save(Game g) async {
    final life = g.life;
    if (life == null) return;
    // 終わった人生は、続きとしては残さない。
    final p = await SharedPreferences.getInstance();
    if (g.finished) {
      await p.remove(_kSave);
      await p.remove(_kChoices);
      return;
    }
    // 年の初めの保存。選んだ手はまだ無い。
    await p.setString(_kChoices, '[]');
    await p.setString(
      _kSave,
      jsonEncode({
        'life': life.toJson(),
        'world': g.fa.values.map((f) => f.toJson()).toList(),
        if (g.checkpointSeed != null) 'seed': g.checkpointSeed,
      }),
    );
  }

  /// いまの保存が、この印を持つ人生か（生まれ選びの札を使ったかを確かめる）。
  Future<bool> hasFlag(String flag) async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kSave)?.contains(jsonEncode(flag)) ?? false;
  }

  /// 年の途中で選んだ手を残す（アプリを閉じても、続きからその手を選び直せる）。
  Future<void> saveChoices(Game g) async {
    if (g.life == null) return;
    final p = await SharedPreferences.getInstance();
    if (g.finished) {
      await p.remove(_kSave);
      await p.remove(_kChoices);
      return;
    }
    await p.setString(
      _kChoices,
      jsonEncode([
        for (final (i, label) in g.choiceLog) [i, label],
      ]),
    );
  }

  /// 続きがあれば Game に復元して true を返す。壊れていたら捨てて false。
  Future<bool> restoreInto(Game g) async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kSave);
    if (raw == null) return false;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final life = Life.fromJson(j['life'] as Map<String, dynamic>);
      final world = {
        for (final e in (j['world'] as List))
          (e as Map<String, dynamic>)['n'] as String: Faction.fromJson(e),
      };
      // 種と選んだ手は、無い古い保存でも読める（その年の初めからやり直す）。
      final seed = j['seed'] as int?;
      final replay = <(int, String)>[];
      final rawChoices = p.getString(_kChoices);
      if (seed != null && rawChoices != null) {
        try {
          for (final e in jsonDecode(rawChoices) as List) {
            final x = e as List;
            replay.add((x[0] as int, x[1] as String));
          }
        } catch (_) {
          replay.clear();
        }
      }
      g.restore(life, world, seed: seed, replay: replay);
      return true;
    } catch (_) {
      await p.remove(_kSave);
      return false;
    }
  }

  Future<bool> hasSave() async {
    final p = await SharedPreferences.getInstance();
    return p.containsKey(_kSave);
  }

  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kSave);
    await p.remove(_kChoices);
  }

  static const _kDex = 'ranse.dex.v1';

  /// 今ある手書きの最期の鍵。図鑑はこれだけを数えて並べる
  /// （手書きの最期を入れる前の組み立ての最期や、消した最期の記録は読み飛ばす）。
  static final Set<String> _handKeys = {
    for (final d in kHandEndings) 'hand:${d.id}',
  };

  /// 図鑑（見た最期）。鍵 → 1件。
  Future<Map<String, DexEntry>> dex() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kDex);
    if (raw == null) return {};
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in j.entries)
          if (_handKeys.contains(e.key))
            e.key: DexEntry.fromJson(e.value as Map<String, dynamic>),
      };
    } catch (_) {
      return {};
    }
  }

  /// 終わった人生の結末を図鑑に記す。初めて見た最期なら true。
  Future<bool> recordEnding(Game g) async {
    // 保存を読み込むあいだに次の人生が始まることがあるので、先にこの人生の値を控える。
    final e = buildEnding(g);
    final name = g.l.name, age = g.age, year = g.year;
    final d = await dex();
    final old = d[e.key];
    final isNew = old == null;
    if (old != null) {
      old.count++;
    } else {
      d[e.key] = DexEntry(
        key: e.key,
        title: e.title,
        text: e.text,
        way: e.way,
        kind: e.kind,
        name: name,
        age: age,
        year: year,
      );
    }
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _kDex,
      jsonEncode({for (final x in d.values) x.key: x.toJson()}),
    );
    return isNew;
  }

  /// やり直した人生の最期を、図鑑から取り消す（記したときに初めてなら消し、そうでなければ回数を一つ減らす）。
  Future<void> unrecordEnding(String key, {required bool wasNew}) async {
    final d = await dex();
    final e = d[key];
    if (e == null) return;
    if (wasNew || e.count <= 1) {
      d.remove(key);
    } else {
      e.count--;
    }
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _kDex,
      jsonEncode({for (final x in d.values) x.key: x.toJson()}),
    );
  }

  /// やり直した人生を、これまでの人生から取り消す（先頭がその人生のときだけ）。取り消したあとの件数を返す。
  Future<int> unrecordLife(String id) async {
    final list = await lives();
    if (list.isNotEmpty && list.first.id == id) list.removeAt(0);
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLives, jsonEncode([for (final x in list) x.toJson()]));
    return list.length;
  }

  // ---------- これまでの人生（2026-11-25） ----------
  static const _kLives = 'ranse.lives.v1';

  /// これまでの人生（新しい順）。壊れていたら空。
  Future<List<LifeRecord>> lives() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kLives);
    if (raw == null) return [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          LifeRecord.fromJson(e as Map<String, dynamic>),
      ];
    } catch (_) {
      return [];
    }
  }

  /// 終わった人生を一件記す（先頭と同じ人生なら記さない。上限 `kMaxLifeRecords` を越えたら古いものから捨てる）。
  /// 記したあとの件数を返す。
  Future<int> recordLife(LifeRecord r) async {
    final list = addLifeRecord(await lives(), r);
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLives, jsonEncode([for (final x in list) x.toJson()]));
    return list.length;
  }

  // ---------- 遊び方（2026-11-25） ----------
  static const _kGuideSeen = 'ranse.guide_seen.v1';

  /// 初めの遊び方を一度見たか。
  Future<bool> guideSeen() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kGuideSeen) ?? false;
  }

  Future<void> markGuideSeen() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kGuideSeen, true);
  }
}

/// 図鑑の1件。初めて見たときの称号・最期の文と、見た回数。
class DexEntry {
  DexEntry({
    required this.key,
    required this.title,
    required this.text,
    required this.way,
    required this.kind,
    required this.name,
    required this.age,
    required this.year,
    this.count = 1,
  });

  final String key, title, text, way, kind, name;
  final int age, year;
  int count;

  Map<String, dynamic> toJson() => {
    'k': key,
    't': title,
    'x': text,
    'w': way,
    'd': kind,
    'n': name,
    'a': age,
    'y': year,
    'c': count,
  };

  factory DexEntry.fromJson(Map<String, dynamic> j) => DexEntry(
    key: j['k'] as String,
    title: j['t'] as String,
    text: j['x'] as String,
    way: j['w'] as String,
    kind: j['d'] as String,
    name: j['n'] as String,
    age: j['a'] as int,
    year: j['y'] as int,
    count: j['c'] as int,
  );
}
