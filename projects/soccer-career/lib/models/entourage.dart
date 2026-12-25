// 名前（`_label` ほか）は private だが、**`this._label` には書けない**
// ——Dart は名前付き引数を `_` で始められない。
// ignore_for_file: prefer_initializing_formals

import '../l10n/lang.dart';
import 'dart:math';

import '../game/acquaintances.dart';
import '../game/formulas.dart';
import '../game/world.dart';
import 'acquaintance.dart';
import 'attributes.dart';
import 'club.dart';
import 'injury.dart';

/// 監督の戦術。
///
/// クラブごとに固定ではなく、監督に付く。監督が代われば、
/// 同じクラブでも求められるものが変わる。
enum Tactic {
  possession(Say('ポゼッション', 'Possession'), [AttributeKey.passing, AttributeKey.dribbling]),
  counter(Say('カウンター', 'Counter-attack'), [AttributeKey.pace, AttributeKey.shooting]),
  press(Say('ハイプレス', 'High press'), [AttributeKey.physical, AttributeKey.defending]),
  direct(Say('ロングボール', 'Long ball'), [AttributeKey.physical, AttributeKey.shooting]),
  balanced(Say('バランス', 'Balanced'), []);

  const Tactic(Say label, this.favours) : _label = label;

  final Say _label;

  String get label => _label.t;

  /// この戦術で重く見られる能力。
  final List<AttributeKey> favours;
}

/// 監督。
///
/// 名前も架空。戦術と要求の厳しさを持ち、選手との相性が出場機会に効く。
/// 監督が代わるのはキャリアで一番よくある転機なので、ここを飾りにしない。
class Manager {
  const Manager({
    required this.name,
    required this.tactic,
    required this.demand,
    this.tenure = 0,
    this.fromLegend = false,
  });

  final String name;
  final Tactic tactic;

  /// 自分が引退させた選手か。
  ///
  /// 殿堂は**見るだけの記録**だった。20年かけて育てた選手が、
  /// 次のキャリアのロッカールームにも監督室にも居ない。
  /// 名前を差し替えるだけでは「同姓同名」と区別が付かないので、印を持つ。
  final bool fromLegend;

  /// 殿堂の選手を、この役に据える。戦術も要求もそのまま。
  Manager asLegend(String legendName) => Manager(
    name: legendName,
    tactic: tactic,
    demand: demand,
    tenure: tenure,
    fromLegend: true,
  );

  /// 要求の厳しさ 1〜5。高いほど信頼が動きやすい。
  final int demand;

  /// 在任年数。
  final int tenure;

  static const List<Say> _firstNames = [
    Say('ラウル', 'Raul'),
    Say('ヨナス', 'Jonas'),
    Say('ミハイル', 'Mikhail'),
    Say('相原', 'Aihara'),
    Say('ディエゴ', 'Diego'),
    Say('アルフ', 'Alf'),
    Say('カルロ', 'Carlo'),
    Say('安永', 'Yasunaga'),
    Say('ヘンドリク', 'Hendrik'),
    Say('ソン', 'Son'),
    Say('ファビオ', 'Fabio'),
    Say('黒木', 'Kuroki'),
  ];
  static const List<Say> _lastNames = [
    Say('メンドーサ', 'Mendoza'),
    Say('ベルガー', 'Berger'),
    Say('ソコロフ', 'Sokolov'),
    Say('達郎', 'Tatsuro'),
    Say('アルベス', 'Alves'),
    Say('ソレンセン', 'Sorensen'),
    Say('ヴィターリ', 'Vitali'),
    Say('慎司', 'Shinji'),
    Say('デ・フリース', 'De Vries'),
    Say('ジュンホ', 'Junho'),
    Say('ロッシ', 'Rossi'),
    Say('亮平', 'Ryohei'),
  ];

  factory Manager.roll(Random random) => Manager(
    name:
        [
          _firstNames[random.nextInt(_firstNames.length)].t,
          _lastNames[random.nextInt(_lastNames.length)].t,
        ].join(tr('・', ' ')),
    tactic: Tactic.values[random.nextInt(Tactic.values.length)],
    demand: 1 + random.nextInt(5),
  );

  /// 戦術との噛み合い。−1.0〜1.0。
  ///
  /// 求められる能力が自分の得意と重なっているか。バランス型は誰でも中庸。
  double fitFor(Attributes attributes, Position position) {
    if (tactic.favours.isEmpty) return 0;
    final overall = attributes.overallFor(position);
    final favoured =
        tactic.favours.fold(0, (sum, key) => sum + attributes[key]) /
        tactic.favours.length;
    return ((favoured - overall) / 12).clamp(-1.0, 1.0);
  }

  /// 相性が出場機会に与える下駄。
  double appearanceBonus(Attributes attributes, Position position) =>
      fitFor(attributes, position) * 0.18;

  /// その手が、監督の求める形に沿っているか。
  ///
  /// バランス型は何も求めないので、どの手も中立。
  bool favours(AttributeKey key) => tactic.favours.contains(key);

  /// 1試合ぶんの選択が、信頼をどれだけ動かすか。
  ///
  /// 沿った手と逆らった手の差で見る。要求の厳しい監督ほど強く響く。
  double trustShift({required int followed, required int against}) {
    if (tactic.favours.isEmpty) return 0;
    final moments = followed + against;
    if (moments == 0) return 0;
    return (followed - against) /
        moments *
        Formulas.trustPerTacticFit *
        (1 + (demand - 3) * Formulas.trustPerDemand);
  }

  String fitLabel(Attributes attributes, Position position) {
    final fit = fitFor(attributes, position);
    if (fit >= 0.4) return tr('戦術に嵌まっている', 'Made for his system');
    if (fit >= 0.1) return tr('悪くない', 'Not bad');
    if (fit > -0.2) return tr('可も不可も無い', 'Neither here nor there');
    return tr('戦術に合っていない', 'Does not fit his system');
  }

  Manager aged() =>
      Manager(name: name, tactic: tactic, demand: demand, tenure: tenure + 1);

  Map<String, dynamic> toJson() => {
    'name': name,
    'tactic': tactic.name,
    'demand': demand,
    'tenure': tenure,
    'fromLegend': fromLegend,
  };

  factory Manager.fromJson(Map<String, dynamic>? json, Random random) {
    if (json == null) return Manager.roll(random);
    return Manager(
      name: json['name'] as String? ?? tr('監督', 'Manager'),
      tactic: Tactic.values.any((t) => t.name == json['tactic'])
          ? Tactic.values.byName(json['tactic'] as String)
          : Tactic.balanced,
      demand: json['demand'] as int? ?? 3,
      tenure: json['tenure'] as int? ?? 0,
      fromLegend: json['fromLegend'] as bool? ?? false,
    );
  }
}

/// クラブに自分から出す方針。
///
/// 何を優先したいかを伝える。通る通らないではなく、優先した分だけ
/// 別のものを諦める形にしてある。
/// 監督に何を求めるか。
///
/// **効きが小さすぎて、選んでも選ばなくても同じだった**（2026-09-23 に実測。
/// 4種すべてがピーク 73.3〜74.1 で、基準の 74.1 と変わらない）。
/// しかも「年俸交渉は通りやすく」と書いてある `negotiationBonus` は
/// **どこからも読まれていなかった**——表示と判定が食い違っていた。
///
/// 求めたものは手に入り、**そのぶん別のものを諦める**形に置き直す。
enum Directive {
  playingTime(Say('出場機会が欲しい', 'I want to play'), Say('身の丈のクラブから声がかかる。出て点も取れるが、上は狙えない', 'Clubs your own size come calling. You play and you score, but the top is out of reach')),
  winning(Say('勝ちたい', 'I want to win'), Say('格上から声がかかり、監督の信頼も厚い。そのぶん序列は下から', 'Bigger clubs call and the manager trusts you. You start at the back of the queue, though')),
  money(Say('条件を上げたい', 'I want better terms'), Say('年俸の提示も交渉も通りやすいが、ロッカールームでは浮く', 'Wages and talks go your way, but you do not fit in the dressing room')),
  develop(Say('育ててほしい', 'Bring me on'), Say('練習の効きが上がる。若いうちに伸びる代わりに、試合では我慢する', 'Training pays off more. You grow young, but you wait for your chances')),
  none(Say('特に伝えない', 'Nothing in particular'), Say('', ''));

  const Directive(Say label, Say effect)
    : _label = label,
      _effect = effect;

  final Say _label;
  final Say _effect;

  String get label => _label.t;
  String get effect => _effect.t;

  double get appearanceBonus => switch (this) {
    Directive.playingTime => 0.12,
    Directive.winning => -0.06,
    Directive.develop => -0.20,
    _ => 0,
  };

  /// **声がかかるクラブの強さの上限**（自分の総合力からの差）。
  ///
  /// 出場の軸は飽和していて、1キャリア550試合のうち531〜538は出ている。
  /// そこを何%動かしても、選んだ実感は出ない（実測で +0.26 にしても
  /// 出場は4試合しか増えなかった）。**効かせる先を「行き先」に変える。**
  /// 出場機会が欲しいと言った選手には、身の丈のクラブから声がかかる。
  int? get reachCap => this == Directive.playingTime ? 2 : null;

  /// **声がかかるクラブの強さの下限**（同上）。
  ///
  /// 勝ちたいと言えば、格下からの話は来なくなる。出番は保証されない。
  int? get reachFloor => this == Directive.winning ? -6 : null;

  /// 届く範囲そのものの上乗せ。
  ///
  /// 下限を上げるだけでは「弱い話が消える」だけで、**行ける先は増えない**
  /// （実測でリーグ優勝が 2.8 → 2.3 と、何も言わないより下がった）。
  /// 勝ちたいと言った選手には、格上からの話が来るようにする。
  int get reachBonus => this == Directive.winning ? 3 : 0;

  double get growthFactor => this == Directive.develop ? 1.40 : 1.0;

  /// 上乗せ交渉の通りやすさ。**使われていなかったので繋いだ。**
  double get negotiationBonus => this == Directive.money ? 0.20 : 0;

  /// 契約更改で提示される年俸への倍率。
  ///
  /// 出場を優先してくれと言った選手は、序列では優遇されるが
  /// **条件では後回しになる**。書いてあることを、そのまま数字にする。
  double get salaryFactor => switch (this) {
    Directive.playingTime => 0.88,
    Directive.money => 1.10,
    _ => 1.0,
  };

  /// 相方との呼吸の育ちやすさ。条件の話ばかりしていると、深まらない。
  double get synergyFactor => this == Directive.money ? 0.5 : 1.0;

  int get managerDrift => switch (this) {
    Directive.winning => 10,
    Directive.money => -8,
    _ => 0,
  };

  int get teammatesDrift => this == Directive.money ? -8 : 0;
}

/// チームメイトとの関係。
///
/// 3種類しか置かないのは、名前のある他人を増やしても管理が増えるだけで、
/// 効くのは「誰と競い、誰と組み、誰に学ぶか」の3つだけだから。
enum TeammateKind {
  rival(Say('同ポジションの競争相手', 'Rival for your place')),
  partner(Say('相方', 'Your partner')),
  mentor(Say('メンター', 'Your mentor'));

  const TeammateKind(Say label) : _label = label;

  final Say _label;

  String get label => _label.t;
}

/// クラブの中に居る、名前のある1人。
class Teammate {
  const Teammate({
    required this.name,
    required this.kind,
    required this.overall,
    required this.age,
    this.synergy = 0,
    this.fromLegend = false,
    this.seat,
  });

  final String name;
  final TeammateKind kind;
  final int overall;
  final int age;

  /// 相方との呼吸 0〜100。一緒に試合を重ねると上がる。
  final int synergy;

  /// 名簿の席（`SquadPlayer.seat`）。**名簿の実在の人なら持つ**。
  /// 乱数で引いた人・殿堂の人・古いセーブは null。
  final String? seat;

  static const List<Say> _names = [
    Say('カイル・ベネット', 'Kyle Bennett'),
    Say('ルカ・ドラガン', 'Luka Dragan'),
    Say('南 廉', 'Ren Minami'),
    Say('エミール・ノルド', 'Emil Nord'),
    Say('ジョアン・ピレス', 'Joao Pires'),
    Say('真木 遼', 'Ryo Maki'),
    Say('アダム・ケリー', 'Adam Kelly'),
    Say('ニコ・ヴァルタ', 'Niko Valta'),
    Say('サム・オコエ', 'Sam Okoe'),
    Say('早瀬 樹', 'Itsuki Hayase'),
    Say('マテオ・リカルド', 'Mateo Ricardo'),
    Say('イヴァン・ペトロフ', 'Ivan Petrov'),
  ];

  /// 自分が引退させた選手か（[Manager.fromLegend] と同じ）。
  final bool fromLegend;

  /// 殿堂の選手を、この役に据える。
  Teammate asLegend(String legendName) => Teammate(
    name: legendName,
    kind: kind,
    overall: overall,
    age: age,
    synergy: synergy,
    fromLegend: true,
  );

  /// 名簿の中の1人を、そのままこの役に据える。
  ///
  /// 競争相手だけは**別の世界の人では困る**——同じクラブの
  /// 同じポジションで先発を争っているはずなのに、
  /// 名簿とは無関係に引いた人だった。
  ///
  /// **⚠ これは書いてあったのに、どこからも呼ばれていなかった**
  /// （2026-11-22 に見つけた）。クラブタブの「同ポジション: ○○」は
  /// 乱数で引いた名前で、すぐ下の「同じ枠: 3番目」は本物の名簿から
  /// 数えていた——同じ画面に別々の「競争相手」が居た。
  factory Teammate.fromSquad({
    required String name,
    required TeammateKind kind,
    required int overall,
    required int age,
    String? seat,
    int synergy = 0,
  }) => Teammate(
    name: name,
    kind: kind,
    overall: overall,
    age: age,
    seat: seat,
    synergy: synergy,
  );

  factory Teammate.roll(
    Random random, {
    required TeammateKind kind,
    required int clubStrength,
  }) {
    final age = switch (kind) {
      TeammateKind.mentor => 31 + random.nextInt(5),
      TeammateKind.rival => 20 + random.nextInt(8),
      TeammateKind.partner => 22 + random.nextInt(9),
    };
    return Teammate(
      name: _names[random.nextInt(_names.length)].t,
      kind: kind,
      overall: (clubStrength + random.nextInt(9) - 4).clamp(40, 92),
      age: age,
    );
  }

  Teammate withSynergy(int value) => Teammate(
    name: name,
    kind: kind,
    overall: overall,
    age: age,
    synergy: value.clamp(0, 100),
    fromLegend: fromLegend,
    seat: seat,
  );

  /// 相方との呼吸が、味方を活かす手に与える上乗せ。
  double get synergyBonus =>
      kind == TeammateKind.partner ? synergy * 0.0005 : 0;

  /// メンターが練習の効きに与える倍率。若いうちだけ効く。
  double mentorFactor(int age) =>
      kind == TeammateKind.mentor && age <= 23 ? 1.12 : 1.0;

  String get synergyLabel => synergy >= 75
      ? tr('ほとんど見なくても分かる', 'You barely have to look')
      : synergy >= 40
      ? tr('呼吸が合ってきた', 'You are reading each other')
      : tr('まだ手探り', 'Still feeling it out');

  Map<String, dynamic> toJson() => {
    'name': name,
    'kind': kind.name,
    'overall': overall,
    'age': age,
    'synergy': synergy,
    'fromLegend': fromLegend,
    'seat': seat,
  };

  static Teammate? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    return Teammate(
      name: json['name'] as String? ?? tr('同僚', 'Teammates'),
      kind: TeammateKind.values.any((k) => k.name == json['kind'])
          ? TeammateKind.values.byName(json['kind'] as String)
          : TeammateKind.partner,
      overall: json['overall'] as int? ?? 60,
      age: json['age'] as int? ?? 25,
      synergy: json['synergy'] as int? ?? 0,
      fromLegend: json['fromLegend'] as bool? ?? false,
      seat: json['seat'] as String?,
    );
  }
}

/// 同期との節目のうち、答えを待つもの。
enum RivalBeat { duel, national, injury }

/// 同期との関係。選んだことで変わる。
enum RivalTie {
  nemesis(
    Say('宿敵', 'Nemesis'),
    Say(
      '「最後まで、あいつにだけは負けたくなかった」',
      'To the very end, that was the one I could not stand losing to.',
    ),
  ),
  respect(
    Say('認め合う相手', 'Worthy opponent'),
    Say(
      '「あいつが居なければ、ここまで来られなかった」',
      'I would not have come this far without that rival.',
    ),
  ),
  friend(
    Say('親友', 'Close friend'),
    Say(
      '「次は、ピッチの外で会おう」',
      'Next time, let us meet somewhere without a ball.',
    ),
  );

  const RivalTie(Say label, Say farewell)
    : _label = label,
      _farewell = farewell;

  final Say _label;
  final Say _farewell;

  String get label => _label.t;

  /// どちらかが引退した日の言葉。
  String get farewell => _farewell.t;
}

/// 同期のライバル。
///
/// 同じ年に出てきた選手。別のクラブで別のキャリアを歩み、シーズンごとに
/// 比べられる。追い抜かれると発奮する。比較対象が無いと、自分の成績が
/// 良いのか悪いのか分からない。続きは `Rivalry` が決める。
class Rival {
  const Rival({
    required this.name,
    required String clubName,
    required this.overall,
    this.goals = 0,
    this.caps = 0,
    this.clubId = '',
    this.position = Position.cm,
    this.countryId = '',
    this.born = 0,
    this.peak = 0,
    this.retiredYear,
    this.warmth = 0,
    this.wins = 0,
    this.draws = 0,
    this.losses = 0,
    this.beat,
    this.met = const [],
  }) : _clubName = clubName;

  final String name;
  final String _clubName;
  final int overall;
  final int goals;
  final int caps;

  /// いま居るクラブ。2.0 より前の保存データでは空（季替わりで埋まる）。
  final String clubId;
  final Position position;
  final String countryId;
  final int born;
  final int peak;
  final int? retiredYear;

  /// 近さ。上がれば親友、下がれば宿敵。
  final int warmth;

  /// 直接対決の通算。**自分から見た勝ち負け。**
  final int wins;
  final int draws;
  final int losses;

  /// 答えを待っている節目と、済んだ節目。
  final RivalBeat? beat;
  final List<RivalBeat> met;

  String get clubName => World.clubNameFor(clubId) ?? _clubName;
  bool get retired => retiredYear != null;
  int get games => wins + draws + losses;
  int ageIn(int year) => year - born;

  RivalTie get tie => warmth >= 2
      ? RivalTie.friend
      : warmth <= -2
      ? RivalTie.nemesis
      : RivalTie.respect;

  String get recordLabel =>
      tr('$wins勝$draws分$losses敗', '$wins-$draws-$losses');

  static const String seatPrefix = 'intake|';

  /// 名簿と季替わりに渡すときの形。
  Acquaintance get asKnown => Acquaintance(
    seat: '$seatPrefix$name',
    name: name,
    position: position,
    countryId: countryId,
    born: born,
    overall: overall,
    clubId: clubId,
    bond: Bond.intake,
    metYear: born + 17,
    ceiling: Acquaintances.ceilingOf('$name$born'),
    retiredYear: retiredYear,
  );

  static const List<Say> _names = [
    Say('ラファ・ドミンゴ', 'Rafa Domingo'),
    Say('御堂 陸', 'Riku Mido'),
    Say('エリク・ハンセン', 'Erik Hansen'),
    Say('ジョシュ・ベイリー', 'Josh Bailey'),
    Say('アンドレア・コンティ', 'Andrea Conti'),
    Say('雨宮 蒼', 'Ao Amamiya'),
    Say('パヴェル・ノヴァク', 'Pavel Novak'),
    Say('テオ・ランベール', 'Theo Lambert'),
  ];

  factory Rival.roll(
    Random random, {
    required int overall,
    required String clubName,
  }) => Rival(
    name: _names[random.nextInt(_names.length)].t,
    clubName: clubName,
    overall: (overall + random.nextInt(7) - 2).clamp(40, 92),
  );

  /// 1シーズンぶん進む。伸び方は自分と関係なく決まる。
  ///
  /// **本番の続きは `Rivalry.advance`。** 季替わりはこちらも必ず呼ぶ
  /// （乱数を引く回数を変えると、その後の試合が全部ずれる）。
  Rival advanced(Random random, {required String clubName}) => copyWith(
    overall: (overall + random.nextInt(4) - 1).clamp(40, 94),
    goals: goals + random.nextInt(14),
    caps: caps + random.nextInt(6),
  );

  /// 自分より先を行っているか。
  bool leads(int myOverall) => !retired && overall > myOverall + 2;

  Rival copyWith({
    int? overall,
    int? goals,
    int? caps,
    String? clubId,
    Position? position,
    String? countryId,
    int? born,
    int? peak,
    int? retiredYear,
    int? warmth,
    int? wins,
    int? draws,
    int? losses,
    RivalBeat? beat,
    bool clearBeat = false,
    List<RivalBeat>? met,
  }) => Rival(
    name: name,
    clubName: _clubName,
    overall: overall ?? this.overall,
    goals: goals ?? this.goals,
    caps: caps ?? this.caps,
    clubId: clubId ?? this.clubId,
    position: position ?? this.position,
    countryId: countryId ?? this.countryId,
    born: born ?? this.born,
    peak: peak ?? this.peak,
    retiredYear: retiredYear ?? this.retiredYear,
    warmth: (warmth ?? this.warmth).clamp(-6, 6),
    wins: wins ?? this.wins,
    draws: draws ?? this.draws,
    losses: losses ?? this.losses,
    beat: clearBeat ? null : beat ?? this.beat,
    met: met ?? this.met,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'clubName': clubName,
    'overall': overall,
    'goals': goals,
    'caps': caps,
    'clubId': clubId,
    'position': position.name,
    'countryId': countryId,
    'born': born,
    'peak': peak,
    'retiredYear': retiredYear,
    'warmth': warmth,
    'wins': wins,
    'draws': draws,
    'losses': losses,
    'beat': beat?.name,
    'met': [for (final m in met) m.name],
  };

  static Rival? fromJson(Map<String, dynamic>? json) => json == null
      ? null
      : Rival(
          name: json['name'] as String? ?? tr('ライバル', 'Rival'),
          clubName: json['clubName'] as String? ?? tr('クラブ', 'Club'),
          overall: json['overall'] as int? ?? 60,
          goals: json['goals'] as int? ?? 0,
          caps: json['caps'] as int? ?? 0,
          clubId: json['clubId'] as String? ?? '',
          position:
              Position.values
                  .where((p) => p.name == json['position'])
                  .firstOrNull ??
              Position.cm,
          countryId: json['countryId'] as String? ?? '',
          born: json['born'] as int? ?? 0,
          peak: json['peak'] as int? ?? 0,
          retiredYear: json['retiredYear'] as int?,
          warmth: json['warmth'] as int? ?? 0,
          wins: json['wins'] as int? ?? 0,
          draws: json['draws'] as int? ?? 0,
          losses: json['losses'] as int? ?? 0,
          beat: _beat(json['beat']),
          met: [for (final raw in (json['met'] as List? ?? const [])) ?_beat(raw)],
        );

  static RivalBeat? _beat(Object? name) =>
      RivalBeat.values.where((b) => b.name == name).firstOrNull;
}

/// クラブの環境。練習場と医療。
///
/// 保存はしない。クラブの強さと国の格から決まる。同じ努力でも、
/// 環境の良いクラブに居るほうが伸びるし、怪我からも早く戻る。
class Facilities {
  const Facilities({required this.training, required this.medical});

  /// 1〜5。
  final int training;
  final int medical;

  factory Facilities.of(Club club, {required int prestige}) {
    int scale(int base) => (1 + (base - 45) / 12).round().clamp(1, 5);
    return Facilities(
      training: scale(club.strength + prestige * 2),
      medical: scale(club.strength + prestige),
    );
  }

  /// 練習の効きやすさ。
  double get growthFactor => 0.9 + training * 0.05;

  /// 怪我からの戻りの早さ。離脱試合数に掛ける。
  double get recoveryFactor => 1.2 - medical * 0.06;

  String get label => tr('練習環境 ${'★' * training}  医療 ${'★' * medical}', 'Training ${'★' * training}  Medical ${'★' * medical}');
}

/// 復帰の進め方。
///
/// 早く戻れば試合に出られるが、無理をすれば長く響く。
/// 怪我を「数試合休むだけ」にしないための選択。
/// 怪我からの戻し方。
///
/// 実測（14キャリアずつ）で、**「慎重に」は選ぶ理由が無かった**——
/// 標準より離脱が68試合増えるのに、怪我は 18.6 → 21.4 と減りもせず、
/// 重傷の数（1.71）も同じ。「後を引かない」と書いてあるのに、
/// 後を引かない仕組みがどこにも無かった。
///
/// 重傷の恒久ダメージ（能力とポテンシャルの目減り）を**復帰のときに**、
/// 戻し方で変える形にした。慎重なら半分、強行なら5割増し。
enum RehabPlan {
  cautious(Say('慎重に', 'Take it slowly'), Say('長く休む代わりに、重傷が身体に残りにくい', 'Longer out, but a bad injury is less likely to stay with you')),
  standard(Say('標準', 'Standard'), Say('クラブの言う通りに進める', 'Do what the club says')),
  rush(Say('強行', 'Rush back'), Say('早く戻るが、再発しやすく、重傷が身体に残る', 'Back sooner, but more likely to break down and a bad injury stays with you'));

  const RehabPlan(Say label, Say effect)
    : _label = label,
      _effect = effect;

  final Say _label;
  final Say _effect;

  String get label => _label.t;
  String get effect => _effect.t;

  /// 離脱試合数に掛かる倍率。
  double get lengthFactor => switch (this) {
    // **1.15 では、払うものが出場に現れなかった**（48キャリアずつで
    // 通算出場 554 対 554）。長く休むぶんは試合数で払う。
    RehabPlan.cautious => 1.35,
    RehabPlan.standard => 1.0,
    RehabPlan.rush => 0.6,
  };

  /// 復帰直後の怪我のしやすさ。
  double get relapseFactor => switch (this) {
    RehabPlan.cautious => 0.45,
    RehabPlan.standard => 1.0,
    RehabPlan.rush => 1.8,
  };

  /// 重傷の恒久ダメージに掛かる倍率。**復帰のときに効く。**
  ///
  /// ただし能力値の目減りは19シーズンかけて伸び直されるので、
  /// **ここを厚くしてもピークは動かなかった**（0.5 でも 0.25 でも 75.5）。
  /// 効き目の中心は下の「衰え」のほうに置いてある。
  double get damageFactor => switch (this) {
    RehabPlan.cautious => 0.5,
    RehabPlan.standard => 1.0,
    RehabPlan.rush => 1.5,
  };

  /// **重傷1つが衰え始めを何年早めるか。**
  ///
  /// 伸び直せる能力値と違って、衰え始めは戻らない。
  /// 慎重に戻せば早まらず、強行すれば2年早まる。
  int get declineYears => switch (this) {
    RehabPlan.cautious => 0,
    RehabPlan.standard => 1,
    RehabPlan.rush => 2,
  };

  /// 復帰時のコンディション。
  int get conditionOnReturn => switch (this) {
    RehabPlan.cautious => 65,
    RehabPlan.standard => 45,
    RehabPlan.rush => 30,
  };

  /// 復帰までにかかる試合数を決める。
  int lengthFor(Injury injury) =>
      max(1, (injury.matchesOut * lengthFactor).round());
}
