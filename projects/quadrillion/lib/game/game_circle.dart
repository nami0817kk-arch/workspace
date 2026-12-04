// ignore_for_file: non_constant_identifier_names, constant_identifier_names
part of 'game.dart';

// ===== 社長の人脈と相棒（1.1.0+45） =====
// - 人脈は5種類（銀行・投資家・業界・政界と役所・海外）。どれも0〜100の数で、会うほど育つ。高いほど伸びにくく（100には届かない）、
//   2か月会わずにいると毎月少しずつ薄れる。効き目は前の「人脈 0〜5」（1つで +0.1）と同じくらいの強さを5つに配った。
// - 社長の行動を足した: 現場を回る・取引先を回る・採用の場に出る・宿敵の社長と会う・家族と過ごす（どれも月に1回まで）。
// - 相棒でできること: 飲みに行く・大きな仕事を任せる・人脈を借りる・役職を与える・株を足す・後継ぎにする。
//   意見がぶつかる出来事・結婚や病気・引き抜きの誘い・「創業からの相棒」（10年）もここ。
// - 乱数は別の並び（circle.seed）だけを使う。ゲームの乱数（rnd）・段6の乱数（lr）・特性の乱数はずらさない。
// - CPU の会社は人脈を持たない。試作との一致を見る遊び（extras を切る）では何も動かない（前の「人脈 0〜5」のまま）。

/// 人脈の5種類
const List<String> netKinds = ['bank', 'vc', 'ind', 'gov', 'intl'];

/// 人脈の名前
const LMap NETN = LMap({'bank': '銀行@@net', 'vc': '投資家@@net', 'ind': '業界@@net', 'gov': '政界・役所@@net', 'intl': '海外@@net'});

/// 人脈ごとの効き目の説明
const LMap NETD = LMap({
  'bank': '借りられる額が増え、金利が下がる',
  'vc': '投資家から集める額と、上場で集まる額が増える',
  'ind': '採用の候補の質が上がる',
  'gov': '許可が早く下り、国の事件の傷が浅くなる',
  'intl': '海外に出たあとの慣れが早く、視察が安くなる',
});

/// 会う相手ごとの会食・会合の言い方
const LMap NETMEET = LMap({
  'bank': '銀行の支店長と会食',
  'vc': '投資家の集まりに出る',
  'ind': '業界の会合に出る',
  'gov': '議員や役所の人と会う',
  'intl': '海外の経営者に会いに行く',
});

/// 相棒の役職
const List<String> ptRoles = ['vp', 'cfo', 'intl'];
const LMap PTROLE = LMap({'vp': '副社長', 'cfo': '財務の責任者', 'intl': '海外担当'});
const LMap PTROLED = LMap({
  'vp': '会議と決めごとの時間が15%減る',
  'cfo': '借りられる額が1割増え、金利が0.3%下がる',
  'intl': '海外に出たあとの慣れが早くなる',
});

/// 相棒に任せる大きな仕事（鍵 → 社長の時間の鍵）
const Map<String, List<String>> ptTaskHours = {
  'start': ['start'],
  'enter': ['enter'],
  'buy': ['merge', 'tob'],
};
const LMap PTTASK = LMap({'start': '新しい事業の立ち上げ', 'enter': '海外に出る交渉', 'buy': '買収の交渉'});

/// 相棒の悩み
const LMap PTWORRY = LMap({
  'big': 'もっと大きな仕事がしたい',
  'family': '家族のことが気がかり',
  'health': '体が少しつらい',
  'pay': '報われていないと感じている',
  'none': '今は特に悩みはない',
});

/// 「創業からの相棒」になる、組んだ月数
const int founderMonths = 120;

/// 相棒1人の状態
class PtState {
  /// 役職（vp / cfo / intl）
  String? role;

  /// 任せている大きな仕事（start / enter / buy）と、終わるまでの月
  String? task;
  int left = 0;

  /// 飲みに行って分かった悩み（PTWORRY の鍵）
  String? worry;

  /// 意見がぶつかったときに、相棒が正しかった数・社長が正しかった数
  int right = 0, wrong = 0;

  /// 「創業からの相棒」の知らせを出したか
  bool founder = false;

  PtState();
  Map<String, dynamic> toJson() => {
        if (role != null) 'r': role,
        if (task != null) 't': task,
        if (left != 0) 'l': left,
        if (worry != null) 'w': worry,
        if (right != 0) 'ok': right,
        if (wrong != 0) 'ng': wrong,
        if (founder) 'f': true,
      };
  factory PtState.fromJson(Map<String, dynamic> j) => PtState()
    ..role = j['r'] as String?
    ..task = j['t'] as String?
    ..left = (j['l'] as num?)?.round() ?? 0
    ..worry = j['w'] as String?
    ..right = (j['ok'] as num?)?.round() ?? 0
    ..wrong = (j['ng'] as num?)?.round() ?? 0
    ..founder = j['f'] == true;
}

/// 人脈と相棒の状態（ゲームに1つ）
class CircleState {
  /// 別の乱数の並び（Park-Miller。0 なら予測の種から作る）
  int seed = 0;

  /// 人脈（netKinds の鍵 → 0〜100）
  Map<String, double> nw = {};

  /// 人脈ごとに最後に会った月
  Map<String, int> met = {};

  /// 月に1回までの手を最後に打った月（鍵 → turn）
  Map<String, int> did = {};

  /// 現場を回った事業（事業の番号 → 効き目が切れる月）・取引先を回った事業（同じ）
  Map<int, int> visit = {}, supply = {};

  /// 採用の場に出た月
  int fair = -99;

  /// 宿敵の社長と会った月（会社の番号 → turn）
  Map<int, int> intel = {};

  /// 相棒が片付けてくれた大きな仕事（start / enter / buy → 社長の時間がかからない回数）
  Map<String, int> vouch = {};

  /// 相棒ごとの状態（人の番号 → 状態）
  Map<int, PtState> pt = {};

  /// 今月の社長の決めごと（相棒が意見を言うきっかけ。{k, ind, b}）
  List<Map<String, dynamic>> decided = [];

  /// 意見がぶつかったあと、どちらが正しかったか分かる日（{p, k, due, ind, b, m0, ok(聞いた)}）
  List<Map<String, dynamic>> verdicts = [];

  CircleState();

  Map<String, dynamic> toJson() => {
        'seed': seed,
        'nw': nw,
        if (met.isNotEmpty) 'met': met,
        if (did.isNotEmpty) 'did': did,
        if (visit.isNotEmpty) 'vi': visit.map((k, v) => MapEntry('$k', v)),
        if (supply.isNotEmpty) 'su': supply.map((k, v) => MapEntry('$k', v)),
        'fair': fair,
        if (intel.isNotEmpty) 'in': intel.map((k, v) => MapEntry('$k', v)),
        if (vouch.isNotEmpty) 'vo': vouch,
        if (pt.isNotEmpty) 'pt': pt.map((k, v) => MapEntry('$k', v.toJson())),
        if (decided.isNotEmpty) 'de': decided,
        if (verdicts.isNotEmpty) 've': verdicts,
      };

  static Map<int, int> _mi(Object? o) => {for (final e in ((o as Map?) ?? {}).entries) int.parse('${e.key}'): (e.value as num).round()};
  static Map<String, int> _ms(Object? o) => {for (final e in ((o as Map?) ?? {}).entries) '${e.key}': (e.value as num).round()};

  factory CircleState.fromJson(Map<String, dynamic>? j) {
    final s = CircleState();
    if (j == null) return s;
    s
      ..seed = (j['seed'] as num?)?.round() ?? 0
      ..nw = {for (final e in ((j['nw'] as Map?) ?? {}).entries) '${e.key}': (e.value as num).toDouble()}
      ..met = _ms(j['met'])
      ..did = _ms(j['did'])
      ..visit = _mi(j['vi'])
      ..supply = _mi(j['su'])
      ..fair = (j['fair'] as num?)?.round() ?? -99
      ..intel = _mi(j['in'])
      ..vouch = _ms(j['vo'])
      ..pt = {for (final e in ((j['pt'] as Map?) ?? {}).entries) int.parse('${e.key}'): PtState.fromJson((e.value as Map).cast<String, dynamic>())}
      ..decided = [for (final e in (j['de'] as List? ?? [])) (e as Map).cast<String, dynamic>()]
      ..verdicts = [for (final e in (j['ve'] as List? ?? [])) (e as Map).cast<String, dynamic>()];
    return s;
  }
}

extension GameCircle on Game {
  CircleState get cs => circle;

  /// 人脈と相棒の仕組みが動くか（試作との一致を見る遊びでは動かない）
  bool get circleOn => extras;

  /// 別の並びの乱数（0〜1）
  double cr() {
    var s = cs.seed;
    if (s <= 0) s = (fcSeed % 2147483646) + 7;
    s = s * 16807 % 2147483647;
    if (s <= 0) s += 2147483646;
    cs.seed = s;
    return (s - 1) / 2147483646;
  }

  // ===== 人脈 =====
  /// その人脈の数（0〜100）
  double nwOf(String k) => cs.nw[k] ?? 0;

  /// 5つの人脈の合計
  double netTotal() => netKinds.fold(0.0, (a, k) => a + nwOf(k));

  /// 効き目の強さ（0〜1）
  double nwF(String k) => circleOn ? clampD(nwOf(k) / 100, 0, 1) : 0;

  /// 人脈を育てる（高いほど伸びにくい。100には届かない）。伸びた分を返す
  double netGain(String k, double base) {
    final v = nwOf(k);
    var g = base * math.max(0.0, 1 - v / 100);
    if (hasT('charm')) g *= 1.3;
    if (hasT('noble') && (k == 'bank' || k == 'gov')) g *= 1.2;
    final nv = math.min(99.9, v + g);
    cs.nw[k] = nv;
    cs.met[k] = turn;
    return nv - v;
  }

  /// 会食・会合にかかるお金
  double netCost(String k) => (const {'bank': 3e5, 'vc': 3e5, 'ind': 2e5, 'gov': 5e5, 'intl': 2e6}[k] ?? 3e5) * nom();

  /// 会うのにかかる社長の時間の鍵（海外は出張なので長い）
  String netHourKey(String k) => k == 'intl' ? 'netIntl' : 'net';

  /// 今月その相手にもう会ったか
  bool netMetNow(String k) => cs.did['net:$k'] == turn;

  /// 誰かに会う（会食・会合）。人脈が育つ
  String meetNet(String k) {
    if (!netKinds.contains(k)) return M('会う相手がいません');
    if (netMetNow(k)) return M('今月はもう{0}の人と会いました。来月また会えます', [D(NETN.ja[k]!)]);
    final cost = netCost(k);
    if (cash < cost) return M('お金が足りません');
    final nt = spendT(netHourKey(k));
    if (nt != null) return nt;
    cs.did['net:$k'] = turn;
    cfAdd('misc', -cost);
    final v0 = nwOf(k);
    netGain(k, 14);
    return M('{0}（{1}）。{2}の人脈 {3} → {4}', [D(NETMEET.ja[k]!), Y(cost), D(NETN.ja[k]!), v0.round(), nwOf(k).round()]);
  }

  /// 今は効いていない（2か月会っていない）人脈か
  bool netFading(String k) => nwOf(k) > 0 && turn - (cs.met[k] ?? -99) >= 2;

  /// 古いセーブの「人脈 0〜5」を5種類に移し替える（銀行と業界は前の効き目と同じ強さに、ほかはその半分）
  void netMigrate(int old) {
    if (old <= 0 || cs.nw.isNotEmpty) return;
    final n = clampI(old, 0, 5);
    cs.nw = {'bank': n * 19.0, 'vc': n * 10.0, 'ind': n * 19.0, 'gov': n * 10.0, 'intl': n * 6.0};
    for (final k in netKinds) {
      cs.met[k] = turn;
    }
  }

  // ----- 効き目（ほかの仕組みから呼ぶ） -----
  /// 借りられる上限の倍（前は 1 + 0.1×人脈）
  double bankLimitF() => circleOn ? 1 + .5 * nwF('bank') + (roleHolder('cfo') != null ? .1 : 0) : 1 + .1 * net;

  /// 小さな会社でも借りられる分の倍（前は 1 + 0.2×人脈）
  double bankBaseF() => circleOn ? 1 + nwF('bank') : 1 + .2 * net;

  /// 金利の割り引き
  double bankRateCut() => circleOn ? .004 * nwF('bank') + (roleHolder('cfo') != null ? .003 : 0) : 0;

  /// 採用の候補の質に足す分（前は 0.1×人脈。採用の場に出た月は +0.4）
  double hireQAdd() => .5 * nwF('ind') + (circleOn && cs.fair == turn ? .4 : 0) - uraHireCut();

  /// 採用の場に出た月は、中途の候補が1人増える
  int hireMidAdd() => circleOn && cs.fair == turn ? 1 : 0;

  /// 投資家から集める額の倍
  double vcF() => (1 + .3 * nwF('vc')) * uraRaiseF();

  /// 上場で集まる額の倍（決算を飾っているあいだは 1.5 倍。1.1.0+46）
  double ipoNetF() => (1 + .05 * nwF('vc')) * uraRaiseF();

  /// 許可が下りるまでの月の倍
  double licF() => 1 - .4 * nwF('gov');

  /// 自分の国の事件の傷の倍（悪い知らせと選ぶ事件）
  double govCeF() => 1 - .3 * nwF('gov');

  /// 海外に出たあとの慣れに足す分
  double intlAdaptAdd() => .15 * nwF('intl') + (roleHolder('intl') != null ? .1 : 0);

  /// 視察の費用の倍
  double intlInspectF() => 1 - .3 * nwF('intl');

  /// 会議と決めごとの時間の倍（副社長がいれば減る）
  double meetF() => roleHolder('vp') != null ? .85 : 1;

  // ===== 社長の行動（足したもの。どれも月に1回まで） =====
  bool presDid(String k) => cs.did[k] == turn;

  String _onceMsg(String k) => M('{0}は月に1回までです。来月また打てます', [D(PRESACTN.ja[k] ?? k)]);

  /// 現場を回る（その事業の力が3か月少し上がり、責任者の忠誠が上がり、問題が見つかる）
  String visitSite(Biz b) {
    if (presDid('visit')) return _onceMsg('visit');
    final nt = spendT('visit');
    if (nt != null) return nt;
    cs.did['visit'] = turn;
    cs.visit[b.id] = turn + 3;
    final p = mgrOf(b);
    if (p != null) p.loy = math.min(99, p.loy + 3);
    final found = <String>[
      if (unitsOn && crewNeedPeople(b) > 0) M('現場の人が{0}人足りない', [crewNeedPeople(b)]),
      if (unitsOn && losingSites(b).isNotEmpty) M('赤字の拠点が{0}つある', [losingSites(b).length]),
      if (lifeOn && eqOver(b) > 0) M('設備が古くなってきた'),
      if (lifeOn && techBehind(b) > 0) M('技術の世代が遅れている'),
    ];
    calcAll();
    return Cat([
      M('「{0}」の現場を回りました。3か月のあいだ現場の士気が上がり、売上が少し伸びます', [I(b.ind)]),
      found.isEmpty ? M('目立った問題はありませんでした') : M('見つかった問題：{0}', [J(found)]),
    ], ja: '。', en: '. ');
  }

  /// 現場を回った効き目（事業の力の倍）
  double visitF(Biz b) => circleOn && (cs.visit[b.id] ?? 0) > turn ? 1.04 : 1;

  /// 取引先を回る（1年のあいだ、その事業の仕入れが2%安くなる）
  String visitSuppliers(Biz b) {
    if (presDid('suppliers')) return _onceMsg('suppliers');
    final nt = spendT('suppliers');
    if (nt != null) return nt;
    cs.did['suppliers'] = turn;
    cs.supply[b.id] = turn + 12;
    calcAll();
    return M('「{0}」の取引先を回り、仕入れの条件を見直してもらいました。1年のあいだ原価が2%安くなります', [I(b.ind)]);
  }

  /// 取引先を回った効き目（その月に浮く原価）
  double supplySave(Biz b) => circleOn && (cs.supply[b.id] ?? 0) > turn ? (cogsOf[b.id] ?? 0) * .02 : 0;

  /// 採用の場に出る費用
  double fairCost() => 5e5 * nom();

  /// 採用の場に出る（来月の候補の質が上がり、中途の候補が1人増える）
  String jobFair() {
    if (presDid('fair')) return _onceMsg('fair');
    if (cash < fairCost()) return M('お金が足りません');
    final nt = spendT('fair');
    if (nt != null) return nt;
    cs.did['fair'] = turn;
    cs.fair = turn;
    cfAdd('misc', -fairCost());
    return M('採用の場に出て、会社のことを話しました。来月の採用の候補が増え、質も上がります');
  }

  /// 会える宿敵（生きていて、子会社ではない）
  List<Company> meetableRivals() => cos.where((c) => c.alive && c.rival != null && c.parent != 'player').toList();

  /// 宿敵の社長と会う（関係が良くなり、手の内が少し分かる。関係が良ければ提携の話が出る）
  String meetRival(Company c) {
    if (presDid('rivalMeet')) return _onceMsg('rivalMeet');
    final nt = spendT('rivalMeet');
    if (nt != null) return nt;
    cs.did['rivalMeet'] = turn;
    cs.intel[c.id] = turn;
    c.rel += 8;
    tieRec(c, 'f', M('社長同士で会って話した'));
    final top = (c.biz.toList()..ssort((a, b) => b.power.compareTo(a.power))).firstOrNull;
    final own = sh.riv[c.id] ?? 0;
    final m = <Object?>[
      M('{0}（{1}）と会いました', [Nm(c.presName), Nm(c.name)]),
      if (top != null) M('いちばん力を入れているのは「{0}」です', [I(top.ind)]),
      own > 0 ? M('あなたの会社の株を{0}持っていて、まだ手放す気はなさそうです', [pct(own)]) : M('あなたの会社の株を買い集める気配はありません'),
    ];
    final r = c.rival!;
    if (c.rel >= 25 && !r.allied && !events.any((e) => e.k == 'alliance' && e.who == c)) {
      events.add(evAlliance(c));
      m.add(M('話が弾み、提携の話が出ました'));
    } else if (c.rel < 0) {
      m.add(M('まだ警戒されています'));
    }
    return Cat(m, ja: '。', en: '. ');
  }

  /// 家族と過ごす（体力が戻り、子どもが育つ）
  String familyTime() {
    if (presDid('family')) return _onceMsg('family');
    final nt = spendT('family');
    if (nt != null) return nt;
    cs.did['family'] = turn;
    final s0 = stamina;
    stamina = math.min(100, stamina + 12);
    var grown = 0;
    for (final k in kids) {
      if (k.age < 6 || k.age > 24) continue;
      // いちばん低い腕を1上げる（乱数は使わない）
      final low = abKeys.reduce((a, b) => k.ab[a]! <= k.ab[b]! ? a : b);
      k.ab[low] = math.min(99, k.ab[low]! + 1);
      grown++;
    }
    return grown > 0
        ? M('家族と過ごしました。体力 {0} → {1}。子ども{2}人が少し育ちました', [jsRound(s0), jsRound(stamina), grown])
        : M('家族と過ごしました。体力 {0} → {1}', [jsRound(s0), jsRound(stamina)]);
  }

  // ===== 相棒 =====
  PtState ptOf(Person p) => cs.pt.putIfAbsent(p.id, PtState.new);

  /// その役職に就いている相棒
  Person? roleHolder(String role) {
    if (!circleOn || cs.pt.isEmpty) return null;
    for (final p in staff) {
      if (p.partner && cs.pt[p.id]?.role == role && p.away == 0) return p;
    }
    return null;
  }

  /// 大きな仕事を任せていて、ほかの仕事ができないか
  bool ptBusy(Person p) => circleOn && cs.pt[p.id]?.task != null;

  /// 「創業からの相棒」か（10年組んだ）
  bool ptFounder(Person p) => p.partner && p.tenure >= founderMonths;

  /// 独立の前触れ（野心が強く、忠誠が低い）
  bool ptLeaveRisk(Person p) => p.amb > 65 && p.loy < 50;

  /// 相棒の悩み（決まった見方で。乱数は使わない）
  String ptWorryOf(Person p) {
    if (p.amb > 65) return 'big';
    if (p.real && (p.care || p.kidsAge.any((a) => a < 12))) return 'family';
    if (p.real && p.health < 50) return 'health';
    if (p.loy < 45) return 'pay';
    return 'none';
  }

  /// 飲みに行く費用
  double drinkCost() => 1e5 * nom();

  /// 飲みに行く・腹を割って話す（忠誠が上がり、野心と悩みが分かる）
  String ptDrink(Person p) {
    if (!p.partner) return M('相棒ではありません');
    if (cs.did['drink:${p.id}'] == turn) return M('{0}とは今月もう飲みに行きました', [Nm(p.name)]);
    if (cash < drinkCost()) return M('お金が足りません');
    final nt = spendT('drink');
    if (nt != null) return nt;
    cs.did['drink:${p.id}'] = turn;
    cfAdd('misc', -drinkCost());
    final l0 = p.loy;
    p.loy = math.min(99, p.loy + 6 * math.max(.2, 1 - p.loy / 110));
    p.ambKnown = true;
    final st = ptOf(p);
    st.worry = ptWorryOf(p);
    final m = <Object?>[
      M('{0}と飲みに行き、腹を割って話しました。忠誠 {1} → {2}', [Nm(p.name), l0.round(), p.loy.round()]),
      M('野心は{0}、悩みは「{1}」', [p.amb > 65 ? M('強い') : p.amb > 40 ? M('ほどほど') : M('控えめ'), D(PTWORRY.ja[st.worry]!)]),
      if (ptLeaveRisk(p)) M('自分の会社を持ちたい気持ちがあるようです。このままだと独立を言い出すかもしれません'),
    ];
    return Cat(m, ja: '。', en: '. ');
  }

  /// 大きな仕事の得意な腕
  static String taskAb(String k) => const {'start': 'kai', 'enter': 'ei', 'buy': 'zai'}[k] ?? 'tou';

  /// 大きな仕事にかかる月（得意なほど早い。1〜3か月）
  int ptTaskMonths(Person p, String k) => clampI(3 - ((p.ab[taskAb(k)]! - 50) / 20).floor(), 1, 3);

  /// うまく片付く見込み（得意なほど高い）
  double ptTaskChance(Person p, String k) => clampD(.45 + p.ab[taskAb(k)]! / 150, .5, .95);

  /// 大きな仕事を任せる（片付くと、その手を社長の時間なしで1回打てる）
  String ptAssign(Person p, String k) {
    if (!p.partner) return M('相棒ではありません');
    if (!ptTaskHours.containsKey(k)) return M('任せる仕事がありません');
    final st = ptOf(p);
    if (st.task != null) return M('{0}は「{1}」を進めています（あと{2}か月）', [Nm(p.name), D(PTTASK.ja[st.task]!), st.left]);
    final nt = spendT('assign');
    if (nt != null) return nt;
    st.task = k;
    st.left = ptTaskMonths(p, k);
    return M('{0}に「{1}」を任せました。約{2}か月、ほかの仕事はできません（責任者の事業の力の上乗せも止まります）', [Nm(p.name), D(PTTASK.ja[k]!), st.left]);
  }

  /// 社長の時間の鍵が、相棒の片付けた仕事で浮くか
  String? _vouchFor(String hourKey) {
    if (!circleOn || cs.vouch.isEmpty) return null;
    for (final e in ptTaskHours.entries) {
      if (e.value.contains(hourKey) && (cs.vouch[e.key] ?? 0) > 0) return e.key;
    }
    return null;
  }

  /// その手に社長の時間がかからないか（相棒が片付けてくれた）
  bool vouchFree(String hourKey) => _vouchFor(hourKey) != null;

  /// 浮いた分を1回使う（使えたら true）
  bool vouchUse(String hourKey) {
    final k = _vouchFor(hourKey);
    if (k == null) return false;
    final n = (cs.vouch[k] ?? 0) - 1;
    if (n <= 0) {
      cs.vouch.remove(k);
    } else {
      cs.vouch[k] = n;
    }
    return true;
  }

  /// 相棒の人脈の種類と強さ（出身と細かい能力から）
  ({String k, double v}) ptNet(Person p) {
    final sk = p.sk;
    if (sk == null) return p.ab['zai']! >= p.ab['ei']! ? (k: 'bank', v: p.ab['zai']! * .7) : (k: 'ind', v: p.ab['ei']! * .7);
    final money = p.jobs.any((j) => j.cat == 'money');
    final c = <(String, double)>[
      ('bank', (sk['nBank'] ?? 0).toDouble()),
      ('vc', money ? (sk['nBank'] ?? 0) * .85 : 0),
      ('ind', (sk['nInd'] ?? 0).toDouble()),
      ('gov', (sk['nPol'] ?? 0).toDouble()),
      ('intl', p.lg != null ? (sk['lang'] ?? 0) * .8 : 0),
    ];
    var best = c.first;
    for (final x in c) {
      if (x.$2 > best.$2) best = x;
    }
    return (k: best.$1, v: best.$2);
  }

  /// 人脈を借りられるまでの残りの月（半年に1回）
  int ptIntroWait(Person p) => math.max(0, (cs.did['intro:${p.id}'] ?? -99) + 6 - turn);

  /// 相棒の人脈を借りる（紹介してもらうと、社長の人脈が育つ）
  String ptIntro(Person p) {
    if (!p.partner) return M('相棒ではありません');
    final w = ptIntroWait(p);
    if (w > 0) return M('{0}の紹介は半年に1回までです（あと{1}か月）', [Nm(p.name), w]);
    final nt = spendT('intro');
    if (nt != null) return nt;
    cs.did['intro:${p.id}'] = turn;
    final n = ptNet(p);
    final v0 = nwOf(n.k);
    netGain(n.k, 4 + n.v / 8);
    return M('{0}の顔で、{1}の知り合いを紹介してもらいました。{1}の人脈 {2} → {3}', [Nm(p.name), D(NETN.ja[n.k]!), v0.round(), nwOf(n.k).round()]);
  }

  /// 役職を与える（null で外す）。役職は1人1つ、1つの役職は1人まで
  String ptSetRole(Person p, String? role) {
    if (!p.partner) return M('相棒ではありません');
    final st = ptOf(p);
    if (role == null) {
      if (st.role == null) return M('役職はありません');
      final was = st.role!;
      st.role = null;
      calcAll();
      return M('{0}の「{1}」を外しました', [Nm(p.name), D(PTROLE.ja[was]!)]);
    }
    if (!ptRoles.contains(role)) return M('その役職はありません');
    if (st.role == role) return M('もうその役職です');
    final other = roleHolder(role);
    if (other != null && other != p) cs.pt[other.id]?.role = null;
    final first = st.role == null;
    st.role = role;
    if (first) p.loy = math.min(99, p.loy + 4);
    calcAll();
    return M('{0}を「{1}」にしました。{2}', [Nm(p.name), D(PTROLE.ja[role]!), D(PTROLED.ja[role]!)]);
  }

  /// 株を足せるまでの残りの月（1年に1回）
  int ptStakeWait(Person p) => math.max(0, (cs.did['stake:${p.id}'] ?? -99) + 12 - turn);

  /// 株を2%足して引き止める（あなたの持ち株から渡す）
  String ptAddStake(Person p) {
    if (!p.partner) return M('相棒ではありません');
    final w = ptStakeWait(p);
    if (w > 0) return M('株を足すのは1年に1回までです（あと{0}か月）', [w]);
    if (sh.own - 2 < 40) return M('持ち株がこれ以上減ると、経営権が危うくなります');
    cs.did['stake:${p.id}'] = turn;
    sh.own -= 2;
    p.stake += 2;
    sh.pt = sh.pt + 2;
    p.loy = math.min(99, p.loy + 10);
    calcAll();
    return M('{0}に株を2%渡しました。持ち株は{1}、忠誠も上がりました', [Nm(p.name), pct(p.stake)]);
  }

  /// 相棒を後継ぎにする
  String ptHeir(Person p) {
    if (!p.partner) return M('相棒ではありません');
    succ = p.id;
    return M('{0}を後継ぎに決めました。社長が退くとき、相棒が会社を継ぎます', [Nm(p.name)]);
  }

  /// 取締役会で社長の味方をする「創業からの相棒」の重み（解任の見込みを下げる）
  double founderVoice() {
    if (!circleOn) return 0;
    var v = 0.0;
    for (final p in staff) {
      if (ptFounder(p) && p.loy >= 50) v += 5;
    }
    return v;
  }

  /// 相棒が社長を継いだ（ほかの相棒は喜ぶ）
  void ptTookOver(Person p) {
    if (!circleOn) return;
    cs.pt.remove(p.id);
    for (final o in staff) {
      if (o.partner && o != p) o.loy = math.min(99, o.loy + 5);
    }
    chron('partner', M('相棒の{0}が社長を継いだ', [Nm(p.name)]));
  }

  /// 社長の決めごとを控える（相棒が意見を言うきっかけ）
  void circleNote(String k, {String? ind, int? b}) {
    if (!circleOn || !staff.any((p) => p.partner)) return;
    if (cs.decided.length >= 4) return;
    cs.decided.add({'k': k, 'ind': ?ind, 'b': ?b});
  }

  // ===== 相棒の出来事 =====
  /// 意見がぶつかる（社長の決めごとに相棒が反対する）。聞けば関係が良くなり、押し切れば忠誠が下がる。どちらが正しかったかは後で分かる
  GameEvent evPtClash(Person p, String k, {String? ind, Biz? b, double m0 = 0}) =>
      tagEv(_evPtClash(p, k, ind: ind, b: b, m0: m0), 'pclash', {'p': p.id, 'k': k, 'ind': ?ind, 'b': ?b?.id, 'm0': m0})..pl = p.id;

  GameEvent _evPtClash(Person p, String k, {String? ind, Biz? b, double m0 = 0}) {
    final sell = k == 'sell';
    final say = sell
        ? M('「{0}」から手を引くのは早すぎます。この市場はまだ伸びると思います', [I(ind ?? '')])
        : M('「{0}」の値下げはやめましょう。値段を戻したほうが利益は残ります', [I(b?.ind ?? '')]);
    void verdict(bool listened) {
      cs.verdicts.add({'p': p.id, 'k': k, 'due': turn + (sell ? 12 : 6), 'ind': ?ind, 'b': ?b?.id, 'm0': m0, 'ok': listened});
    }

    return GameEvent(
      title: M('相棒と意見がぶつかった'),
      text: Cat([M('{0}が反対しています。', [Nm(p.name)]), say]),
      person: p,
      lead: M('{0}が反対しています。', [Nm(p.name)]),
      voices: [voiceOf(p, say)],
      choices: [
        Choice(M('押し切る'), M('{0}の忠誠が8下がる。どちらが正しかったかは後で分かる', [Nm(p.name)]), () {
          p.loy = math.max(0, p.loy - 8);
          verdict(false);
          return M('{0}の反対を押し切りました', [Nm(p.name)]);
        }),
        Choice(sell ? M('話を聞く@@pt') : M('話を聞いて値段を戻す'), sell ? M('{0}の忠誠が5上がる', [Nm(p.name)]) : M('値段をふつうに戻す。{0}の忠誠が5上がる', [Nm(p.name)]), () {
          p.loy = math.min(99, p.loy + 5);
          if (!sell && b != null && biz.contains(b)) setPrice(b, 'normal');
          verdict(true);
          return M('{0}の話を聞きました', [Nm(p.name)]);
        }),
      ],
    );
  }

  /// 引き抜きの誘い（相棒に他社から声がかかった）
  GameEvent evPtPoach(Person p) => tagEv(_evPtPoach(p), 'ppoach', {'p': p.id})..pl = p.id;

  GameEvent _evPtPoach(Person p) {
    final say = M('ほかの会社から、社長として来ないかと誘われています。正直、迷っています');
    return GameEvent(
      title: M('相棒に引き抜きの誘い'),
      text: Cat([M('{0}に、他社から引き抜きの誘いが来ました。', [Nm(p.name)]), say]),
      person: p,
      lead: M('{0}に、他社から引き抜きの誘いが来ました。', [Nm(p.name)]),
      voices: [voiceOf(p, say)],
      choices: [
        Choice(M('株を2%足して引き留める'), M('あなたの持ち株が2%減る（今 {0}）', [pct(sh.own)]), () {
          if (sh.own - 2 < 40) return Cat([M('持ち株が足りず、引き留められませんでした'), partnerOut(p)], ja: '。', en: '. ');
          sh.own -= 2;
          p.stake += 2;
          sh.pt = sh.pt + 2;
          p.loy = math.min(99, p.loy + 15);
          cs.did['stake:${p.id}'] = turn;
          return M('{0}は残ってくれました。持ち株は{1}になりました', [Nm(p.name), pct(p.stake)]);
        }),
        Choice(M('腹を割って話す'), M('忠誠が45以上なら残ってくれる。低いと去っていく'), () {
          if (p.loy >= 45) {
            p.loy = math.min(99, p.loy + 3);
            return M('{0}は「やっぱりここでやりたい」と残ってくれました', [Nm(p.name)]);
          }
          return partnerOut(p);
        }),
      ],
    );
  }

  /// 毎月の終わり（nextQuarter から）：人脈の薄れ・任せた仕事・意見の答え合わせ・相棒の節目
  void circleMonthly(void Function(String, [String]) N) {
    if (!circleOn) return;
    // 業界団体の役職に就いているあいだは、業界の人と毎月会っている
    if (lifeOn && turn < life.assocUntil) cs.met['ind'] = turn;
    // 人脈は、2か月会わずにいると毎月少しずつ薄れる
    for (final k in netKinds) {
      final v = nwOf(k);
      if (v <= 0 || turn - (cs.met[k] ?? -99) < 2) continue;
      cs.nw[k] = math.max(0.0, v - math.max(.2, v * .025));
    }
    // 切れた効き目は片付ける
    cs.visit.removeWhere((_, v) => v <= turn);
    cs.supply.removeWhere((_, v) => v <= turn);
    cs.did.removeWhere((k, v) => turn - v > 13);
    final ps = staff.where((p) => p.partner).toList();
    cs.pt.removeWhere((id, _) => !ps.any((p) => p.id == id));
    // 任せた大きな仕事
    for (final p in ps) {
      final st = cs.pt[p.id];
      if (st?.task == null) continue;
      st!.left--;
      if (st.left > 0) continue;
      final k = st.task!;
      st.task = null;
      st.left = 0;
      if (cr() < ptTaskChance(p, k)) {
        cs.vouch[k] = (cs.vouch[k] ?? 0) + 1;
        p.loy = math.min(99, p.loy + 3);
        N(M('{0}が「{1}」の下ごしらえを済ませました。次の1回は社長の時間がかかりません', [Nm(p.name), D(PTTASK.ja[k]!)]), 'good');
      } else {
        N(M('{0}に任せた「{1}」は、うまくまとまりませんでした', [Nm(p.name), D(PTTASK.ja[k]!)]), 'bad');
      }
    }
    // 意見がぶつかったあとの答え合わせ
    for (final v in cs.verdicts.toList()) {
      if (((v['due'] as num?) ?? 0) > turn) continue;
      cs.verdicts.remove(v);
      final p = staffById((v['p'] as num?)?.round());
      if (p == null || !p.partner) continue;
      final listened = v['ok'] == true;
      final m0 = (v['m0'] as num?)?.toDouble() ?? 0;
      bool partnerRight;
      String about;
      if (v['k'] == 'sell') {
        final ind = v['ind'] as String? ?? '';
        partnerRight = m0 > 0 && (indM[ind] ?? 0) > m0 * 1.05;
        about = M('「{0}」の市場は{1}', [I(ind), partnerRight ? M('その後も伸びました') : M('伸びませんでした')]);
      } else {
        final b = biz.where((x) => x.id == (v['b'] as num?)?.round()).firstOrNull;
        if (b == null) continue;
        final better = b.profit > m0;
        // 聞いて値段を戻したなら、利益が良くなれば相棒が正しい。押し切ったなら、良くなれば社長が正しい
        partnerRight = listened ? better : !better;
        about = M('「{0}」の利益は{1}', [I(b.ind), better ? M('良くなりました') : M('良くなりませんでした')]);
      }
      final st = ptOf(p);
      if (partnerRight) {
        st.right++;
        if (!listened) p.loy = math.max(0, p.loy - 3);
        N(Cat([about, M('{0}の言うとおりでした', [Nm(p.name)])], ja: '。', en: '. '), listened ? 'good' : 'bad');
      } else {
        st.wrong++;
        if (!listened) p.loy = math.min(99, p.loy + 3);
        N(Cat([about, M('あなたの見立てが正しかったようです', [])], ja: '。', en: '. '), 'good');
      }
    }
    // 社長の決めごとに、相棒が反対する
    if (ps.isNotEmpty && !events.any((e) => e.k == 'pclash')) {
      for (final d in cs.decided) {
        if (cr() >= .4) continue;
        final p = (ps.toList()..ssort((a, b) => b.amb - a.amb)).first;
        if (p.away > 0) continue;
        if (d['k'] == 'sell') {
          final ind = d['ind'] as String?;
          if (ind == null) continue;
          events.add(evPtClash(p, 'sell', ind: ind, m0: indM[ind] ?? 0));
        } else {
          final b = biz.where((x) => x.id == (d['b'] as num?)?.round()).firstOrNull;
          if (b == null || b.price != 'cut') continue;
          events.add(evPtClash(p, 'cut', b: b, m0: b.profit));
        }
        break;
      }
    }
    cs.decided.clear();
    // 相棒の節目（結婚・病気・引き抜きの誘い・創業からの相棒）
    for (final p in ps) {
      final st = ptOf(p);
      if (!st.founder && ptFounder(p)) {
        st.founder = true;
        N(M('{0}と組んで10年。「創業からの相棒」として、取締役会でも社長の味方をしてくれます', [Nm(p.name)]), 'good');
        chron('partner', M('{0}が「創業からの相棒」になった', [Nm(p.name)]));
      }
      final r = cr();
      if (p.real && !p.married && p.age < 45 && r < .004) {
        p.married = true;
        p.loy = math.min(99, p.loy + 3);
        N(M('{0}が結婚しました', [Nm(p.name)]), 'good');
      } else if (p.away == 0 && r >= .004 && r < .007) {
        p.away = 2;
        p.awayWhy = 'sick';
        N(M('相棒の{0}が体を壊し、2か月休みます', [Nm(p.name)]), 'bad');
      } else if (p.loy < 75 && r >= .007 && r < .012 && !events.any((e) => e.pl == p.id)) {
        events.add(evPtPoach(p));
      }
    }
  }
}

/// 社長の行動の名前（月に1回までの知らせに使う）
const LMap PRESACTN = LMap({
  'visit': '現場を回る',
  'suppliers': '取引先を回る',
  'fair': '採用の場に出る',
  'rivalMeet': '宿敵の社長と会う',
  'family': '家族と過ごす',
});
