import 'faces.dart';
import 'fighter.dart';
import 'lang.dart';
import 'names.dart';
import 'persona.dart';
import 'rng.dart';
import 'ringsense.dart';
import 'stats.dart';

/// ランキングの段（日本・東洋太平洋・世界）
enum Tier {
  japan('日本', 'Japan', 10, 10),
  asia('東洋太平洋', 'OPBF', 12, 15),
  world('世界', 'World', 12, 15);

  const Tier(this.ja, this.en, this.titleRounds, this.size);
  final String ja, en;
  final int titleRounds, size; // 王座戦のラウンド数・ランキングの人数
  String get label => tr(ja, en);
  String get belt => tr('$ja王座', '$en title');
}

/// 世界の4団体（架空）。実在の団体名は使わない
enum Org {
  ubc('UBC', '統一ボクシング評議会', 'Universal Boxing Council'),
  gba('GBA', '世界拳闘協会', 'Global Boxing Association'),
  ipbf('IPBF', '国際プロボクシング連盟', 'International Pro Boxing Federation'),
  wbl('WBL', '世界ボクシングリーグ', 'World Boxing League');

  const Org(this.short, this.ja, this.en);
  final String short, ja, en;
  String get label => tr(ja, en);
}

/// 王座（日本・東洋太平洋・世界4団体）
class Belt {
  const Belt(this.tier, [this.org = 0]);
  final Tier tier;
  final int org; // 世界だけ 0〜3

  static const japan = Belt(Tier.japan), asia = Belt(Tier.asia);
  static const all = [japan, asia, Belt(Tier.world, 0), Belt(Tier.world, 1), Belt(Tier.world, 2), Belt(Tier.world, 3)];
  static List<Belt> of(Tier t) => t == Tier.world ? all.sublist(2) : [Belt(t)];

  bool get world => tier == Tier.world;
  String get key => world ? 'w$org' : tier.name;
  String get name => key;
  String get ja => world ? '${Org.values[org].short}世界' : tier.ja;
  String get en => world ? '${Org.values[org].short} world' : tier.en;
  String get label => tr(ja, en);
  String get belt => tr('$ja王座', '$en title');
  int get titleRounds => tier.titleRounds;

  static Belt fromKey(String k) => all.firstWhere((t) => t.key == k, orElse: () => k == 'world' ? all[2] : japan);

  /// 保存から読む（古い保存は Tier の番号）
  static Belt read(dynamic v) => v is int ? (v == 0 ? japan : v == 1 ? asia : all[2]) : fromKey('$v');

  @override
  bool operator ==(Object other) => other is Belt && other.tier == tier && other.org == org;
  @override
  int get hashCode => tier.index * 10 + org;
}

/// 外国の選手の名前（カタカナとローマ字）
const _foreign = {
  'as': [
    ['ホセ', 'Jose'], ['マーク', 'Mark'], ['ジェリー', 'Jerry'], ['ソムチャイ', 'Somchai'], ['ナコーン', 'Nakhon'], ['キム・ドンヒョン', 'Kim Dong-hyun'],
    ['イ・ジュンソ', 'Lee Jun-seo'], ['チャン・ウェイ', 'Zhang Wei'], ['リー・ハオ', 'Li Hao'], ['アディ', 'Adi'], ['バトエルデネ', 'Bat-Erdene'], ['アルマン', 'Arman'],
    ['レイ', 'Rey'], ['ジョンリエル', 'Jonriel'], ['サクダー', 'Sakda'], ['パク・ミンス', 'Park Min-su'], ['ダニヤル', 'Daniyar'], ['ブディ', 'Budi'],
    ['ジェイソン', 'Jason'], ['アルビン', 'Alvin'], ['ロメル', 'Romel'], ['ジェラルド', 'Gerald'], ['パノム', 'Panom'],
    ['ソンポン', 'Somphong'], ['チャチャイ', 'Chatchai'], ['リズキ', 'Rizki'], ['ドルジ', 'Dorj'], ['アザマト', 'Azamat'],
    ['ビンセント', 'Vincent'], ['ノニト', 'Nonito'], ['ラルフ', 'Ralph'], ['ダニエル', 'Daniel'], ['アーネル', 'Arnel'],
    ['ウィサヌ', 'Wisanu'], ['エコ', 'Eko'], ['ベクザト', 'Bekzat'],
  ],
  'asFam': [
    ['カシメロ', 'Casimero'], ['ドネア', 'Donato'], ['ソー・ルンルアン', 'Sor Rungruang'], ['ゴーキャットジム', 'Kokiatgym'], ['ナルバエス', 'Narvaez'], ['サンチェス', 'Sanchez'],
    ['ブエナベントゥラ', 'Buenaventura'], ['マングバ', 'Mangubat'], ['シットサイトーン', 'Sitsaithong'], ['プラセティオ', 'Prasetyo'], ['', ''],
    ['レイエス', 'Reyes'], ['サントス', 'Santos'], ['クルス', 'Cruz'], ['バウティスタ', 'Bautista'], ['ビリャヌエバ', 'Villanueva'],
    ['メンドーサ', 'Mendoza'], ['アキノ', 'Aquino'], ['カスティーヨ', 'Castillo'], ['パンガニバン', 'Panganiban'], ['ウォンサワット', 'Wongsawat'],
    ['チャイヤプーム', 'Chaiyaphum'], ['シーサケット', 'Sisaket'], ['ペッチンディー', 'Phetchindee'], ['スギアント', 'Sugianto'], ['ハリム', 'Halim'],
    ['ガンバータル', 'Ganbaatar'], ['アフメトフ', 'Akhmetov'], ['セリクバエフ', 'Serikbayev'], ['ナザロフ', 'Nazarov'], ['デラペーニャ', 'Dela Pena'],
    ['マグサヨ', 'Magsayo'], ['タドゥラン', 'Taduran'], ['パラス', 'Palas'], ['ハオ', 'Jao'], ['スリヤ', 'Suriya'],
    ['ルアンロン', 'Ruangrong'], ['サプトラ', 'Saputra'], ['ウィボウォ', 'Wibowo'], ['ユスポフ', 'Yusupov'], ['トクタロフ', 'Toktarov'],
  ],
  'wd': [
    ['ミゲル', 'Miguel'], ['フアン', 'Juan'], ['カルロス', 'Carlos'], ['マーカス', 'Marcus'], ['デショーン', 'DeShawn'], ['トミー', 'Tommy'],
    ['オレクサンドル', 'Oleksandr'], ['クワメ', 'Kwame'], ['エミリアーノ', 'Emiliano'], ['ジェイク', 'Jake'], ['ルイス', 'Luis'], ['アンドレ', 'Andre'],
    ['アントニオ', 'Antonio'], ['ラファエル', 'Rafael'], ['ディエゴ', 'Diego'], ['ホルヘ', 'Jorge'], ['アレハンドロ', 'Alejandro'],
    ['ジェームズ', 'James'], ['マイケル', 'Michael'], ['クリス', 'Chris'], ['テレンス', 'Terrence'], ['ダリウス', 'Darius'],
    ['イワン', 'Ivan'], ['ドミトリー', 'Dmitry'], ['ケビン', 'Kevin'], ['サミュエル', 'Samuel'], ['エマニュエル', 'Emmanuel'],
    ['ルカ', 'Luca'],
  ],
  'wdFam': [
    ['ラミレス', 'Ramirez'], ['ガルシア', 'Garcia'], ['ロドリゲス', 'Rodriguez'], ['ジョンソン', 'Johnson'], ['ウォーカー', 'Walker'], ['ヒューズ', 'Hughes'],
    ['コワルチュク', 'Kovalchuk'], ['メンサー', 'Mensah'], ['フェルナンデス', 'Fernandez'], ['ベネット', 'Bennett'], ['オルティス', 'Ortiz'], ['ブルックス', 'Brooks'],
    ['マルティネス', 'Martinez'], ['ロペス', 'Lopez'], ['ゴンサレス', 'Gonzalez'], ['ペレス', 'Perez'], ['トーレス', 'Torres'],
    ['フローレス', 'Flores'], ['リベラ', 'Rivera'], ['モラレス', 'Morales'], ['バルガス', 'Vargas'], ['カストロ', 'Castro'],
    ['ソト', 'Soto'], ['ヘレラ', 'Herrera'], ['メディナ', 'Medina'], ['ウィリアムズ', 'Williams'], ['スミス', 'Smith'],
    ['ブラウン', 'Brown'], ['デイビス', 'Davis'], ['ミラー', 'Miller'], ['ウィルソン', 'Wilson'], ['テイラー', 'Taylor'],
    ['トーマス', 'Thomas'], ['ムーア', 'Moore'], ['ジャクソン', 'Jackson'], ['ハリス', 'Harris'], ['クラーク', 'Clark'],
    ['ヤング', 'Young'], ['キング', 'King'], ['ライト', 'Wright'], ['スコット', 'Scott'], ['グリーン', 'Green'],
    ['アダムス', 'Adams'], ['ペトロフ', 'Petrov'], ['イワノフ', 'Ivanov'], ['シェフチェンコ', 'Shevchenko'], ['ボンダレンコ', 'Bondarenko'],
    ['オコンクォ', 'Okonkwo'], ['アサンテ', 'Asante'], ['ンドゥール', 'Ndour'], ['デュボア', 'Dubois'], ['ロッシ', 'Rossi'],
    ['ミュラー', 'Muller'], ['ヤンセン', 'Jansen'], ['ノヴァク', 'Novak'], ['ナジ', 'Nagy'],
  ],
};

/// 外国の選手の名前（as / wd）
PersonName foreignName(Rng r, String region) {
  final g = r.pick(_foreign[region]!), f = r.pick(_foreign['${region}Fam']!);
  if (f[0].isEmpty) return PersonName(g[0], '', g[1], '');
  return PersonName(f[0], g[0], f[1], g[1]);
}

/// 名前のある選手（自分のジム以外）。能力は種と強さから毎回作り直す（保存を軽くする）
class Npc {
  Npc({required this.id, required this.seed, required this.cls, required this.region, required this.rating, required this.age,
      this.wins = 0, this.losses = 0, this.kos = 0, this.rival = -1, this.pts});

  final int id, seed, cls;
  final String region; // jp / as / wd
  double rating; // 強さ（総合の力 1〜20 のめやす）
  int age, wins, losses, kos;
  int rival; // 宿敵のジムの番号（-1 はなし）
  double? pts; // ランキングの点（null は強さと同じ）
  PersonName? fixedName; // 決まった名前（宿敵に取られた子）
  int? fixedFace;

  double get points => pts ?? rating;

  PersonName get name {
    if (fixedName != null) return fixedName!;
    final r = Rng(seed ^ 0x5bd1e995);
    if (region == 'jp') return PersonName.random(r);
    return foreignName(r, region);
  }

  String get fullName {
    final n = name;
    if (region == 'jp') return Lang.ja ? '${n.familyJa} ${n.givenJa}' : '${n.givenEn} ${n.familyEn}';
    if (n.givenJa.isEmpty) return tr(n.familyJa, n.familyEn);
    return Lang.ja ? '${n.givenJa}・${n.familyJa}' : '${n.givenEn} ${n.familyEn}';
  }

  String get record => tr('$wins勝$losses敗（$kos KO）', '$wins-$losses ($kos KO)');

  int get face {
    if (fixedFace != null) return fixedFace!;
    final pool = [for (var i = 0; i < faceArts.length; i++) if (faceArts[i].region == region) i];
    if (pool.isEmpty) return -1;
    return pool[seed % pool.length];
  }

  String get regionLabel => switch (region) { 'jp' => tr('日本', 'Japan'), 'as' => tr('アジア', 'Asia'), _ => tr('海外', 'Overseas') };

  /// 戦い方の型（体を作って見る）
  Style get style => toFighter().style;

  /// 試合に使う体（強さに合わせた能力）
  Fighter toFighter() {
    final r = Rng(seed);
    final f = Fighter.create(r, -id, age: age, level: rating, talent: rating + 1);
    // 強さの平均がちょうど rating になるよう寄せる
    final d = rating - f.overall;
    for (final s in Stat.values) {
      f.stats[s] = (f.stats[s]! + d).clamp(1.0, statMax);
    }
    // 体格はその階級に合わせる（普段の体重は階級の上限の少し上、身長とリーチはそこから）
    final walk = weightClasses[cls].limit.clamp(40.0, 110.0) / 0.93 - r.between(0, 2.5);
    final h = heightFor(walk, r);
    final j = f.toJson()
      ..['x'] = {'rt': [for (final t in npcRingTraits(seed)) t.index]}
      ..['walk'] = walk
      ..['cls'] = cls
      ..['h'] = h
      ..['rc'] = reachFor(h, r, outBoxer: f.style == Style.outBoxer)
      ..['name'] = name.toJson()
      ..['w'] = wins
      ..['l'] = losses
      ..['ko'] = kos
      ..['art'] = face;
    return Fighter.fromJson(j);
  }

  Map<String, dynamic> toJson() => {'id': id, 's': seed, 'c': cls, 'r': region, 'ra': rating, 'a': age, 'w': wins, 'l': losses, 'k': kos, 'rv': rival, if (pts != null) 'p': pts,
        if (fixedName != null) 'fn': fixedName!.toJson(), if (fixedFace != null) 'ff': fixedFace};
  factory Npc.fromJson(Map<String, dynamic> j) => Npc(
        id: j['id'] ?? 0, seed: j['s'] ?? 1, cls: j['c'] ?? 8, region: j['r'] ?? 'jp', rating: ((j['ra'] as num?) ?? 8).toDouble(), age: j['a'] ?? 25,
        wins: j['w'] ?? 0, losses: j['l'] ?? 0, kos: j['k'] ?? 0, rival: j['rv'] ?? -1, pts: (j['p'] as num?)?.toDouble())
      ..fixedName = j['fn'] == null ? null : PersonName.fromJson((j['fn'] as Map).cast<String, dynamic>())
      ..fixedFace = j['ff'];

  static Npc make(Rng r, int id, int cls, String region, double rating, {bool journeyman = false}) {
    final age = journeyman ? r.range(18, 30) : r.range(21, 33);
    final fights = journeyman ? (rating * 0.6 + r.range(0, 5) - 2).round().clamp(0, 30) : (rating * 1.3 + r.range(0, 8)).round();
    final losses = (fights * r.between(0.05, 0.3)).round();
    final wins = fights - losses;
    return Npc(id: id, seed: r.range(1, 1 << 30), cls: cls, region: region, rating: rating, age: age, wins: wins, losses: losses, kos: (wins * r.between(0.3, 0.7)).round());
  }
}

/// 1つの階級の世界：日本・東洋太平洋・世界のランキングと王者
class ClassWorld {
  ClassWorld(this.cls, this.ranked, this.champs);
  final int cls;
  final Map<Tier, List<Npc>> ranked; // 王者を除いたランキング（上から）
  final Map<Belt, int> champs; // 王者の id（負の数は自分のジムの選手 = -fighterId、0 は空位）

  /// その段の王者の id（世界は4人）
  Set<int> champIds(Tier t) => {for (final x in Belt.of(t)) champs[x] ?? 0}..remove(0);
  bool isChamp(int id) => champs.values.contains(id);

  /// その人が持っている王座（なければ null）
  Belt? titleOf(int id) {
    for (final e in champs.entries) {
      if (e.value == id) return e.key;
    }
    return null;
  }

  /// 空いた王座を、その段のランキングで一番上の（王者でない）選手に渡す
  void vacate(Belt t) {
    final next = ranked[t.tier]!.where((n) => !isChamp(n.id)).toList()..sort((a, b) => b.points.compareTo(a.points));
    champs[t] = next.isEmpty ? 0 : next.first.id;
  }

  Map<String, dynamic> toJson() => {
        'c': cls,
        'r': {for (final t in Tier.values) t.name: ranked[t]!.map((n) => n.toJson()).toList()},
        'ch': {for (final t in Belt.all) t.key: champs[t] ?? 0},
      };
  factory ClassWorld.fromJson(Map<String, dynamic> j) {
    final r = (j['r'] as Map?) ?? {}, ch = (j['ch'] as Map?) ?? {};
    final w = ClassWorld(j['c'] ?? 8, {
      for (final t in Tier.values) t: ((r[t.name] as List?) ?? []).map((n) => Npc.fromJson((n as Map).cast<String, dynamic>())).toList(),
    }, {
      for (final t in Belt.all) t: (ch[t.key] as int?) ?? (t == Belt.all[2] ? (ch['world'] as int?) ?? 0 : 0),
    });
    // 古い保存（世界王座が1つ）：残りの団体の王者を世界ランキングの上から埋める
    for (final t in Belt.of(Tier.world)) {
      if ((w.champs[t] ?? 0) == 0) w.vacate(t);
    }
    return w;
  }
}

/// 宿敵のジム（日本・東洋・世界に1つずつ）
class Rival {
  const Rival(this.nameJa, this.nameEn, this.bossJa, this.bossEn, this.tier, this.manJa, this.manEn);
  final String nameJa, nameEn, bossJa, bossEn, manJa, manEn;
  final Tier tier;
  String get name => tr(nameJa, nameEn);
  String get boss => tr(bossJa, bossEn);
  String get manner => tr(manJa, manEn);
}

const rivals = [
  Rival('黒崎ボクシングジム', 'Kurosaki Boxing Gym', '黒崎 剛三', 'Gozo Kurosaki', Tier.japan, '金で有望な若手を集める老舗の会長。口が悪い', 'Old-school boss who buys up prospects. Sharp tongue'),
  Rival('サンライズ・プロモーション', 'Sunrise Promotions', 'ラモン・デラクルス', 'Ramon Dela Cruz', Tier.asia, 'マニラの興行主。強い選手を安く連れてくる', 'Manila promoter who brings tough fighters cheap'),
  Rival('アイアン・クラウン', 'Iron Crown', 'ヴィクター・ヘイル', 'Victor Hale', Tier.world, 'ラスベガスの大手。世界王者を何人も抱える', 'Las Vegas powerhouse with a stable of world champions'),
];

/// 段ごとの強さのめやす（ランキングの下〜王者）。日本王者12.5・東洋王者14・世界王者16
double tierFloor(Tier t) => switch (t) { Tier.japan => 9.0, Tier.asia => 11.3, Tier.world => 14.0 };
double tierTop(Tier t) => switch (t) { Tier.japan => 12.5, Tier.asia => 14.0, Tier.world => 16.3 };

/// 階級の差：軽量級は日本人が世界でも戦え、重い階級ほど世界と東洋の層が厚い
double classDepth(int cls, Tier t) {
  if (t == Tier.japan) return 0;
  final k = t == Tier.world ? 1.0 : 0.5;
  if (cls <= 4) return -0.5 * k; // ミニマム〜バンタム
  if (cls <= 7) return 0; // スーパーバンタム〜スーパーフェザー
  if (cls <= 10) return 0.6 * k; // ライト〜ウェルター
  return 1.2 * k; // スーパーウェルターより上
}

/// 名前のある選手の戦績を、段と強さに合わせて作り直す
void shapeRecord(Rng r, Npc n, Tier t, {bool champ = false}) {
  final rel = ((n.rating - tierFloor(t)) / (tierTop(t) - tierFloor(t))).clamp(0.0, 1.4);
  final base = switch (t) { Tier.japan => 11, Tier.asia => 16, Tier.world => 21 };
  final fights = base + r.range(0, 9) + (n.age - 26).clamp(-3, 6);
  var losses = (fights * (0.24 - rel * 0.17).clamp(0.0, 0.25) + r.gauss() * 0.8).round().clamp(0, 9);
  if (champ || rel > 1.05) losses = losses.clamp(0, 2);
  n.wins = fights - losses;
  n.losses = losses;
  n.kos = (n.wins * r.between(0.35, 0.75)).round();
}

ClassWorld buildClassWorld(Rng r, int cls, int Function() nextId) {
  final ranked = <Tier, List<Npc>>{};
  final champs = <Belt, int>{};
  for (final t in Tier.values) {
    final list = <Npc>[];
    final depth = classDepth(cls, t);
    final nChamps = Belt.of(t).length;
    for (var i = 0; i < t.size + nChamps; i++) {
      // 強さの並び：王者のすぐ下に上位5人がいて、6位からははっきり弱くなる（王者は選択防衛の相手にはたいてい勝てる）
      final gap = tierTop(t) - tierFloor(t), j = i - nChamps;
      var rating = (j < 0
              ? tierTop(t)
              : j < 5
                  ? tierTop(t) - 0.3 - j * gap * 0.05
                  : tierTop(t) - gap * 0.45 - (j - 5) * gap * 0.08) +
          r.gauss() * 0.2 +
          depth;
      // 王者の幅：世界王者は弱めの王者から絶対王者まで（7%で絶対王者）
      if (i < nChamps && t == Tier.world) rating = r.chance(0.07) ? 18.0 + r.next() * 4.0 + depth * 0.5 : tierTop(t) + depth + 0.5 + r.gauss() * 0.5;
      // 日本のランキングには、日本王座を素通りして上へ行く器が混じる
      if (t == Tier.japan && i > 0 && r.chance(0.08)) rating += 1.6;
      final region = t == Tier.japan ? 'jp' : t == Tier.asia ? (r.chance(0.35) ? 'jp' : 'as') : (r.chance(0.12) ? 'jp' : r.chance(0.3) ? 'as' : 'wd');
      list.add(Npc.make(r, nextId(), cls, region, rating));
    }
    list.sort((a, b) => b.rating.compareTo(a.rating));
    // 王者（世界は4団体に1人ずつ。団体の並びは混ぜる）
    final titles = [...Belt.of(t)];
    for (var i = titles.length - 1; i > 0; i--) {
      final k = r.range(0, i);
      final x = titles[i];
      titles[i] = titles[k];
      titles[k] = x;
    }
    final rv = rivals.indexWhere((x) => x.tier == t);
    for (var i = 0; i < titles.length; i++) {
      champs[titles[i]] = list[i].id;
      // 王者の一部は宿敵のジムの選手
      if (r.chance(0.5 / titles.length + (i == 0 ? 0.25 : 0))) list[i].rival = rv;
    }
    for (final n in list.skip(titles.length)) {
      if (r.chance(0.12)) n.rival = rv;
    }
    // 戦績は段と強さで作る：その段で強い選手ほど負けが少ない（日本ランキングに混じる王者級の器も負けが少ない）。王者は0〜2敗
    for (var i = 0; i < list.length; i++) {
      shapeRecord(Rng(list[i].seed ^ 0x9e37), list[i], t, champ: i < titles.length);
    }
    ranked[t] = list; // 王者も同じ一覧に入れておき、champs で見分ける
  }
  return ClassWorld(cls, ranked, champs);
}
