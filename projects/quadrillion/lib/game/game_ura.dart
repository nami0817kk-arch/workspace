// ignore_for_file: non_constant_identifier_names, constant_identifier_names
part of 'game.dart';

// ===== 裏の手（1.1.0+46） =====
// - 違法すれすれの手で一発逆転を狙う。打った手は記録に残り、すぐには見つからない。毎月、残っている記録それぞれに発覚の判定がある。
//   手ごとの時効（5〜7年）が過ぎたら記録は消える。
// - 「疑いの目」（0〜100）は手を打つと上がり、月日とともに下がる。高いほど見つかりやすい。政界・役所の人脈が高いほど見つかりにくい。
//   忠誠の低い相棒がいると内部告発で見つかりやすく、忠誠の高い相棒は罪をかぶってくれることがある。
// - 発覚の重さは段階：罰金 → 評判・株価の下落 → 銀行の引き揚げ → 社長の逮捕（後継ぎに代わる）。
// - 賭けに見せない：見つかる見込みは数字で見せない。見せるのは疑いの目の言葉と、打った手の記録だけ。
// - 乱数は別の並び（ura.seed）だけを使う。ゲームの乱数（rnd）・人脈の並び（circle.seed）はずらさない。
// - CPU の会社も裏の手を使い、見つかると「強制捜査」のニュースになる（宿敵は目立つニュース）。
// - 試作との一致を見る遊び（extras を切る）では何も動かない。

/// 裏の手の9つ（並びは画面の順）
const List<String> uraKinds = ['books', 'bribe', 'steal', 'early', 'squeeze', 'unpaid', 'tax', 'pump', 'land'];

/// 手の名前
const LMap URAN = LMap({
  'books': '決算をよく見せる',
  'bribe': '政治家に献金して口を利いてもらう',
  'steal': '他社の技術者を中身ごと引き抜く',
  'early': '許可より先に始める',
  'squeeze': '下請けを叩く',
  'unpaid': '残業代を払わずに回す',
  'tax': '税金の逃げ道を使う',
  'pump': '株価をあおる噂を流す',
  'land': '地上げ',
});

/// 効き目
const LMap URAD = LMap({
  'books': '1年のあいだ、上場・増資・投資家から集まる額が1.5倍になり、株価も上がる',
  'bribe': '待っている許可がすぐ下り、大きな公共の仕事が入る（月の売上の約3か月分）',
  'steal': 'いちばん遅れている事業の技術が今の世代に追いつき、事業の力が2割上がる',
  'early': '許可を待っている事業が、来月から営業を始める',
  'squeeze': '1年のあいだ、全部の事業の原価が8%下がる',
  'unpaid': '1年のあいだ、人件費が12%下がる',
  'tax': '1年のあいだ、法人税が半分になる',
  'pump': '株価が短いあいだ大きく跳ね上がる（数か月で戻る）',
  'land': '手元の現金の2割で、その6割増しの値打ちの土地が手に入る',
});

/// 見つかると何が起きるか
const LMap URAR = LMap({
  'books': '決算の訂正と株価の暴落。重いと上場廃止や社長の逮捕まで',
  'bribe': '贈賄の罪。罰金と評判の悪化から、重いと社長の逮捕まで',
  'steal': '営業秘密の裁判で賠償。重いと銀行も離れる',
  'early': 'その事業の営業停止（3〜6か月）と罰金',
  'squeeze': '罰金と評判の悪化。重いと銀行も離れる',
  'unpaid': '労基の調査。未払いの分の支払いと、2年のあいだ採用の質が落ちる',
  'tax': '追徴と重い加算税',
  'pump': '相場操縦の罪。株価の暴落、重いと社長の逮捕まで',
  'land': '評判の悪化と裁判',
});

/// 見つかったときの罪の名前（ニュース・出来事）
const LMap URACRIME = LMap({
  'books': '粉飾決算@@ura',
  'bribe': '贈賄',
  'steal': '営業秘密の持ち出し',
  'early': '無許可の営業',
  'squeeze': '下請けいじめ',
  'unpaid': '残業代の未払い',
  'tax': '脱税',
  'pump': '相場操縦',
  'land': '強引な地上げ',
});

/// 疑いの目の言葉（目盛りの段）
const LMap URASUSP = LMap({'calm': '静か', 'rumor': '噂がある', 'watched': '目を付けられている', 'near': '捜査の手が近い'});

/// 発覚の段階の言葉
const LMap URASTAGE = LMap({
  'fine': '罰金',
  'rep': '評判と株価の下落',
  'bank': '銀行の引き揚げ（借りる枠が縮み、一部の返済を求められる）',
  'arrest': '社長の逮捕と辞任（後継ぎに代わる）',
});

/// 時効（月）
const Map<String, int> uraLaw = {'books': 84, 'bribe': 84, 'steal': 84, 'early': 60, 'squeeze': 60, 'unpaid': 60, 'tax': 84, 'pump': 60, 'land': 60};

/// 社長の時間（hoursOf の鍵は ura_ に手の名前をつないだもの）
const Map<String, double> uraHours = {'books': 16, 'bribe': 12, 'steal': 16, 'early': 8, 'squeeze': 8, 'unpaid': 4, 'tax': 8, 'pump': 6, 'land': 16};

/// かかるお金（時代の物価を乗せる前。地上げは手元の現金の2割）
const Map<String, double> uraPrice = {'books': 2e7, 'bribe': 5e7, 'steal': 3e7, 'early': 1e7, 'squeeze': 0, 'unpaid': 0, 'tax': 1e7, 'pump': 2e7, 'land': 0};

/// 手の大きさ（発覚の段階の土台）・いちばん重い段階
const Map<String, int> uraSize = {'books': 2, 'bribe': 2, 'steal': 1, 'early': 1, 'squeeze': 1, 'unpaid': 1, 'tax': 1, 'pump': 2, 'land': 1};
const Map<String, int> uraMaxStage = {'books': 4, 'bribe': 4, 'steal': 3, 'early': 3, 'squeeze': 3, 'unpaid': 3, 'tax': 3, 'pump': 4, 'land': 3};

/// 打つと上がる疑いの目
const Map<String, double> uraSuspAdd = {'books': 28, 'bribe': 28, 'steal': 20, 'early': 12, 'squeeze': 12, 'unpaid': 12, 'tax': 20, 'pump': 28, 'land': 20};

/// 毎月の発覚の土台（疑いの目・人脈・告発で倍になる。画面には出さない）
const Map<String, double> uraBase = {'books': .012, 'bribe': .012, 'steal': .01, 'early': .02, 'squeeze': .012, 'unpaid': .015, 'tax': .01, 'pump': .015, 'land': .01};

/// 罰金の土台（時代の物価を乗せる前）と、手で得た分に掛ける倍
const Map<String, double> uraFine = {'books': 1e8, 'bribe': 5e7, 'steal': 5e7, 'early': 2e7, 'squeeze': 3e7, 'unpaid': 2e7, 'tax': 3e7, 'pump': 1e8, 'land': 3e7};
const Map<String, double> uraFineK = {'books': .3, 'bribe': 1, 'steal': 1.5, 'early': .5, 'squeeze': 1, 'unpaid': 1.5, 'tax': 1.4, 'pump': 1, 'land': .8};

/// 効き目が1年続く手（続いているあいだは打てない）
const Set<String> uraLasting = {'books', 'squeeze', 'unpaid', 'tax'};

/// 打った手の記録1つ
class UraRec {
  /// 手の種類・打った月（turn）・打った年と月
  String k;
  int t, y, q;

  /// 手で得た分（罰金の大きさに使う）
  double g;

  /// 手を打った事業の番号（技術者・許可）
  int? b;
  UraRec({required this.k, required this.t, required this.y, required this.q, this.g = 0, this.b});
  Map<String, dynamic> toJson() => {'k': k, 't': t, 'y': y, 'q': q, 'g': g, if (b != null) 'b': b};
  factory UraRec.fromJson(Map<String, dynamic> j) => UraRec(
      k: j['k'] as String,
      t: (j['t'] as num?)?.round() ?? 0,
      y: (j['y'] as num?)?.round() ?? 0,
      q: (j['q'] as num?)?.round() ?? 1,
      g: (j['g'] as num?)?.toDouble() ?? 0,
      b: (j['b'] as num?)?.round());
}

/// 裏の手の状態（ゲームに1つ）
class UraState {
  /// 別の乱数の並び（Park-Miller。0 なら予測の種から作る）
  int seed = 0;

  /// 疑いの目（0〜100）
  double susp = 0;

  /// 時効前の記録
  List<UraRec> recs = [];

  /// 手ごとに最後に打った月
  Map<String, int> did = {};

  /// 1年続く手の効き目が切れる月
  Map<String, int> until = {};

  /// 株価をあおった月
  int pumpAt = -99;

  /// 銀行が引き揚げているあいだ（この月まで）・採用の質が落ちているあいだ
  int bankCut = 0, hireCut = 0;

  /// 営業停止の事業（事業の番号 → この月まで）
  Map<int, int> stop = {};

  /// 見つかった数
  int caught = 0;

  /// 社長が一度でも裏の手を打ったか。打つまでは、CPU の会社の裏の手はニュースだけで、会社の力は動かさない
  /// （裏の手を使わない遊びの流れ・乱数の並びを、前の版と同じに保つ）
  bool on = false;

  /// CPU の会社が打った手（{c: 会社の番号, k: 手, t: 月}）
  List<Map<String, dynamic>> cpu = [];

  UraState();

  Map<String, dynamic> toJson() => {
        'seed': seed,
        if (susp != 0) 'su': susp,
        if (recs.isNotEmpty) 'r': [for (final r in recs) r.toJson()],
        if (did.isNotEmpty) 'did': did,
        if (until.isNotEmpty) 'un': until,
        if (pumpAt != -99) 'pa': pumpAt,
        if (bankCut != 0) 'bc': bankCut,
        if (hireCut != 0) 'hc': hireCut,
        if (stop.isNotEmpty) 'st': stop.map((k, v) => MapEntry('$k', v)),
        if (caught != 0) 'n': caught,
        if (on) 'on': true,
        if (cpu.isNotEmpty) 'cpu': cpu,
      };

  static Map<String, int> _ms(Object? o) => {for (final e in ((o as Map?) ?? {}).entries) '${e.key}': (e.value as num).round()};

  factory UraState.fromJson(Map<String, dynamic>? j) {
    final s = UraState();
    if (j == null) return s;
    s
      ..seed = (j['seed'] as num?)?.round() ?? 0
      ..susp = (j['su'] as num?)?.toDouble() ?? 0
      ..recs = [for (final e in (j['r'] as List? ?? [])) UraRec.fromJson((e as Map).cast<String, dynamic>())]
      ..did = _ms(j['did'])
      ..until = _ms(j['un'])
      ..pumpAt = (j['pa'] as num?)?.round() ?? -99
      ..bankCut = (j['bc'] as num?)?.round() ?? 0
      ..hireCut = (j['hc'] as num?)?.round() ?? 0
      ..stop = {for (final e in ((j['st'] as Map?) ?? {}).entries) int.parse('${e.key}'): (e.value as num).round()}
      ..caught = (j['n'] as num?)?.round() ?? 0
      ..on = j['on'] == true
      ..cpu = [for (final e in (j['cpu'] as List? ?? [])) (e as Map).cast<String, dynamic>()];
    return s;
  }
}

extension GameUra on Game {
  /// 裏の手の仕組みが動くか（試作との一致を見る遊びでは動かない）
  bool get uraOn => extras;

  /// 別の並びの乱数（0〜1）。人脈の並び（circle.seed）とも違う種から始める
  double ur() {
    var s = ura.seed;
    if (s <= 0) s = ((fcSeed ~/ 3) + 104729) % 2147483646 + 1;
    s = s * 16807 % 2147483647;
    if (s <= 0) s += 2147483646;
    ura.seed = s;
    return (s - 1) / 2147483646;
  }

  /// 手の社長の時間の鍵
  String uraHourKey(String k) => 'ura_$k';

  /// 手にかかるお金
  double uraCost(String k) => k == 'land' ? math.max(0.0, cash * .2) : (uraPrice[k] ?? 0) * nom();

  /// 効き目が続いているか（1年続く手）
  bool uraActive(String k) => uraOn && (ura.until[k] ?? 0) > turn;

  // ===== 疑いの目 =====
  /// 疑いの目の段（calm / rumor / watched / near）
  String uraSuspKey() {
    final v = ura.susp;
    return v < 20
        ? 'calm'
        : v < 45
            ? 'rumor'
            : v < 70
                ? 'watched'
                : 'near';
  }

  /// 時効まであと何か月か
  int uraLeft(UraRec r) => math.max(0, r.t + (uraLaw[r.k] ?? 60) - turn);

  // ===== 前提 =====
  /// 許可を待っている事業（いちばん長く待つもの）
  Biz? uraWaitBiz() {
    final w = biz.where((b) => b.lic > 0).toList()..ssort((a, b) => b.lic.compareTo(a.lic));
    return w.firstOrNull;
  }

  /// 技術者を引き抜く先の事業（技術がいちばん遅れている事業。同じなら売上の大きい事業）
  Biz? uraStealBiz() {
    if (biz.isEmpty) return null;
    final l = biz.toList()
      ..ssort((a, b) {
        final c = techBehind(b).compareTo(techBehind(a));
        return c != 0 ? c : b.rev.compareTo(a.rev);
      });
    return l.first;
  }

  /// 今の人件費（部下の給料と現場の人）
  double uraLabor() => salaries() + biz.fold(0.0, (a, b) => a + b.upkeep + (unitsOn ? b.sv * svPayOne(b) : 0));

  /// 打てない理由（打てるなら null）
  String? uraWhyNot(String k) {
    if (!uraOn) return M('この遊び方では使えません');
    if (!uraKinds.contains(k)) return M('その手はありません');
    if (k == 'bribe') {
      final w = (ura.did[k] ?? -99) + 12 - turn;
      if (w > 0) return M('献金は1年に1回までです（あと{0}か月）', [w]);
    } else if (ura.did[k] == turn) {
      return M('{0}は月に1回までです。来月また打てます', [D(URAN.ja[k]!)]);
    }
    if (uraLasting.contains(k) && uraActive(k)) return M('まだ効き目が続いています（あと{0}か月）', [ura.until[k]! - turn]);
    switch (k) {
      case 'books':
        if (!listed && corp.ipo == null) return M('上場しているか、上場の準備を始めてからです');
      case 'pump':
        if (!listed) return M('上場してからです');
      case 'bribe':
      case 'squeeze':
        if (biz.isEmpty) return M('まだ事業がありません');
      case 'steal':
        if (biz.isEmpty) return M('まだ事業がありません');
      case 'early':
        if (uraWaitBiz() == null) return M('許可を待っている事業がありません');
      case 'unpaid':
        if (uraLabor() <= 0) return M('まだ人を雇っていません');
      case 'tax':
        if (annualProfit() <= 0) return M('利益が出ていないので、逃がす税金がありません');
      case 'land':
        if (cash < 2e7 * nom()) return M('手元の現金が足りません');
    }
    if (k != 'land' && cash < uraCost(k)) return M('お金が足りません');
    return null;
  }

  // ===== 打つ =====
  /// 裏の手を打つ。結果の文を返す
  String uraDo(String k) {
    final why = uraWhyNot(k);
    if (why != null) return why;
    final nt = spendT(uraHourKey(k));
    if (nt != null) return nt;
    final cost = uraCost(k);
    if (k != 'land' && cost > 0) cfAdd('misc', -cost);
    ura.did[k] = turn;
    ura.on = true;
    ura.susp = math.min(100, ura.susp + (uraSuspAdd[k] ?? 15));
    final r = UraRec(k: k, t: turn, y: year, q: q);
    String m;
    switch (k) {
      case 'books':
        ura.until[k] = turn + 12;
        r.g = math.max(0.0, cap) * .05;
        m = M('決算の数字を飾りました。1年のあいだ、上場・増資・投資家から集まる額が1.5倍になります');
      case 'bribe':
        var n = 0;
        for (final b in biz) {
          if (b.lic > 1) {
            b.lic = 1;
            n++;
          }
        }
        final job = math.max(1.5e8 * nom(), rev * 3);
        cfAdd('sp', job);
        r.g = job;
        m = Cat([
          M('政治家に献金し、口を利いてもらいました。大きな公共の仕事が入り、{0}の利益になりました', [Y(job)]),
          if (n > 0) M('待っていた許可も来月には下ります'),
        ], ja: '。', en: '. ');
      case 'steal':
        final b = uraStealBiz()!;
        r.b = b.id;
        final behind = techBehind(b);
        if (lifeOn) lf.techGen[b.id] = techCur(indm[b.ind]!);
        b.power *= 1.2;
        r.g = math.max(0.0, b.rev) * 12 * .2 + behind * 2e7 * nom();
        m = behind > 0
            ? M('他社の技術者を、図面ごと引き抜きました。「{0}」の技術が今の世代に追いつき、力が2割上がりました', [I(b.ind)])
            : M('他社の技術者を、図面ごと引き抜きました。「{0}」の力が2割上がりました', [I(b.ind)]);
      case 'early':
        final b = uraWaitBiz()!;
        r.b = b.id;
        r.g = (b.lic - 1) * 2e6 * nom();
        b.lic = 1;
        m = M('許可を待たずに「{0}」を始めることにしました。来月から営業します', [I(b.ind)]);
      case 'squeeze':
        ura.until[k] = turn + 12;
        r.g = biz.fold(0.0, (a, b) => a + (cogsOf[b.id] ?? 0)) * .08 * 12;
        m = M('下請けに値下げを飲ませました。1年のあいだ、原価が8%下がります');
      case 'unpaid':
        ura.until[k] = turn + 12;
        r.g = uraLabor() * .12 * 12;
        m = M('残業代を払わずに回すことにしました。1年のあいだ、人件費が12%下がります');
      case 'tax':
        ura.until[k] = turn + 12;
        m = M('税金の逃げ道を使いました。1年のあいだ、法人税が半分になります');
      case 'pump':
        ura.pumpAt = turn;
        r.g = math.max(0.0, cap) * .1;
        m = M('株価をあおる噂を流しました。しばらくのあいだ株価が跳ね上がります');
      case 'land':
        final x = cost;
        cfAdd('land', -x);
        land = land + x * 1.6;
        r.g = x * .6;
        m = M('強引な地上げで、{0}の土地を{1}で手に入れました', [Y(x * 1.6), Y(x)]);
      default:
        m = '';
    }
    ura.recs.add(r);
    calcAll();
    return m;
  }

  // ===== 効き目（ほかの仕組みから呼ぶ） =====
  /// 上場・増資・投資家から集まる額の倍
  double uraRaiseF() => uraActive('books') ? 1.5 : 1;

  /// 時価総額の倍（決算を飾っているあいだと、株価をあおった直後）
  double uraCapF() {
    if (!uraOn) return 1;
    var f = uraActive('books') ? 1.15 : 1.0;
    final m = turn - ura.pumpAt;
    if (m >= 0 && m < 4) f *= 1 + .35 * (1 - m / 4);
    return f;
  }

  /// 人件費の倍
  double uraLaborF() => uraActive('unpaid') ? .88 : 1;

  /// 法人税の倍
  double uraTaxF() => uraActive('tax') ? .5 : 1;

  /// 借りられる上限の倍（銀行が引き揚げているあいだは縮む）
  double uraBankF() => uraOn && ura.bankCut > turn ? .6 : 1;

  /// 採用の候補の質から引く分
  double uraHireCut() => uraOn && ura.hireCut > turn ? .4 : 0;

  /// 営業停止中の事業か
  bool uraStopped(Biz b) => uraOn && (ura.stop[b.id] ?? 0) > turn;

  /// 事業ごとの計算（calcAll から。下請けを叩いた原価・営業停止）
  void uraBiz(Biz b) {
    if (!uraOn) return;
    if (uraActive('squeeze')) {
      final s = (cogsOf[b.id] ?? 0) * .08;
      if (s > 0) {
        b.profit += s;
        cogsOf[b.id] = (cogsOf[b.id] ?? 0) - s;
      }
    }
    if (uraStopped(b)) {
      // 営業停止のあいだは、売上が1割に落ちる（家賃などの決まった費用はかかり続ける）
      const k = .1;
      final lost = b.rev * (1 - k);
      final cs = (cogsOf[b.id] ?? 0) * (1 - k);
      b.rev *= k;
      cogsOf[b.id] = (cogsOf[b.id] ?? 0) * k;
      b.profit -= lost - cs;
    }
  }

  /// 税金の逃げ道で浮いた分を、記録に足す（monthTax から）
  double uraTaxCut(double t) {
    if (t <= 0 || !uraActive('tax')) return t;
    final cut = t * (1 - uraTaxF());
    final r = ura.recs.lastWhere((x) => x.k == 'tax', orElse: () => UraRec(k: 'tax', t: turn, y: year, q: q));
    r.g += cut;
    return t - cut;
  }

  // ===== 毎月 =====
  /// 告発しそうな相棒（忠誠が低い）がいるか
  bool uraWhistle() => staff.any((p) => p.partner && p.loy < 40);

  /// 毎月の終わり（nextQuarter から）：疑いの目が下がる・時効・発覚の判定・CPU の会社の裏の手
  void uraMonthly(void Function(String, [String]) N) {
    if (!uraOn) return;
    ura.susp = math.max(0.0, ura.susp - 1.5);
    ura.stop.removeWhere((_, v) => v <= turn);
    ura.until.removeWhere((_, v) => v <= turn);
    ura.did.removeWhere((_, v) => turn - v > 13);
    // 時効
    for (final r in ura.recs.toList()) {
      if (uraLeft(r) > 0) continue;
      ura.recs.remove(r);
      N(M('「{0}」（{1}年{2}月）の記録が時効を迎えました', [D(URAN.ja[r.k]!), r.y, r.q]), 'good');
    }
    // 発覚（まだ決めていない発覚があれば、今月は見ない）
    if (ura.recs.isNotEmpty && !events.any((e) => e.k == 'ura')) {
      final whistle = uraWhistle();
      final mult = (.4 + ura.susp / 60) * (1 - .5 * nwF('gov')) * (whistle ? 1.6 : 1);
      for (final r in ura.recs.toList()) {
        if (ur() >= (uraBase[r.k] ?? .01) * mult) continue;
        uraCaught(r, whistle: whistle);
        break;
      }
    }
    cpuUraMonthly(N);
  }

  /// 記録が明るみに出た（記録を消し、出来事を出す）
  void uraCaught(UraRec r, {bool whistle = false}) {
    ura.recs.remove(r);
    ura.caught++;
    final st = clampI((uraSize[r.k] ?? 1) + (ura.susp >= 70 ? 2 : (ura.susp >= 45 ? 1 : 0)) + (ur() < .25 ? 1 : 0), 1, uraMaxStage[r.k] ?? 3);
    ura.susp = math.min(100, ura.susp + 25);
    // 忠誠の高い相棒が、罪をかぶると言ってくれることがある
    Person? cover;
    final ps = staff.where((p) => p.partner && p.loy >= 70 && p.away == 0).toList()..ssort((a, b) => b.loy.compareTo(a.loy));
    if (ps.isNotEmpty && ur() < (ps.first.loy - 55) / 45) cover = ps.first;
    events.add(evUra(r, st, cover: cover, whistle: whistle));
  }

  /// その段階で起きること（言葉）
  String uraStageText(String k, int st) {
    final parts = <Object?>[
      D(URASTAGE.ja['fine']!),
      if (st >= 2) D(URASTAGE.ja['rep']!),
      if (st >= 3) D(URASTAGE.ja['bank']!),
      if (st >= 4) D(URASTAGE.ja['arrest']!),
      if (k == 'books' && st >= 3 && listed) M('上場廃止'),
      if (k == 'early') M('事業の営業停止'),
      if (k == 'steal' || k == 'land') M('裁判'),
      if (k == 'unpaid') M('採用の質の低下'),
      if (k == 'tax') M('追徴と加算税'),
    ];
    return Cat(parts, ja: '・', en: ', ');
  }

  /// 発覚の出来事
  GameEvent evUra(UraRec r, int st, {Person? cover, bool whistle = false}) =>
      tagEv(_evUra(r, st, cover: cover, whistle: whistle), 'ura', {'r': r.toJson(), 'st': st, 'p': ?cover?.id, if (whistle) 'w': true})..pl = cover?.id;

  GameEvent _evUra(UraRec r, int st, {Person? cover, bool whistle = false}) {
    final lead = Cat([
      M('{0}年{1}月の「{2}」が明るみに出ました。{3}の疑いです', [r.y, r.q, D(URAN.ja[r.k]!), D(URACRIME.ja[r.k]!)]),
      if (whistle) M('社内からの告発がきっかけでした'),
    ], ja: '。', en: '. ');
    final say = M('私がやったことにします。社長は会社を守ってください');
    final full = Choice(cover != null ? M('自分で受け止める') : M('受け止める'), uraStageText(r.k, st), () => uraPunish(r, st));
    return GameEvent(
      title: M('裏の手が明るみに出た'),
      text: cover != null ? Cat([lead, say], ja: '。', en: '. ') : lead,
      lead: cover != null ? lead : null,
      voices: [if (cover != null) voiceOf(cover, say)],
      person: cover,
      choices: [
        if (cover != null)
          Choice(M('{0}に罪をかぶってもらう', [Nm(cover.name)]), M('{0}は会社を去る。処分は罰金だけで済む', [Nm(cover.name)]), () {
            final m0 = partnerOut(cover);
            final m1 = uraPunish(r, 1, light: true);
            return Cat([M('{0}が罪をかぶりました', [Nm(cover.name)]), m0, m1], ja: '。', en: '. ');
          }),
        full,
      ],
    );
  }

  /// 発覚の処分を受ける（乱数は使わない）。[light] は相棒が罪をかぶったとき
  String uraPunish(UraRec r, int st, {bool light = false}) {
    final k = r.k;
    final m = <Object?>[];
    // 罰金（手で得た分に応じて重くなる。追徴・賠償・未払いの分もここに入る）
    final fine = ((uraFine[k] ?? 3e7) * nom() + r.g * (uraFineK[k] ?? 1)) * (light ? .6 : 1 + .25 * (st - 1));
    cfAdd('sp', -fine);
    m.add(switch (k) {
      'steal' => M('営業秘密の裁判で、賠償{0}を払いました', [Y(fine)]),
      'unpaid' => M('未払いの残業代と罰金、合わせて{0}を払いました', [Y(fine)]),
      'tax' => M('追徴と加算税、合わせて{0}を払いました', [Y(fine)]),
      'land' => M('裁判で、和解金{0}を払いました', [Y(fine)]),
      _ => M('罰金{0}を払いました', [Y(fine)]),
    });
    // 手ごとに必ず起きること
    if (k == 'early') {
      final b = biz.where((x) => x.id == r.b).firstOrNull;
      if (b != null) {
        final n = light ? 2 : (st >= 2 ? 6 : 3);
        ura.stop[b.id] = turn + n;
        m.add(M('「{0}」は{1}か月の営業停止になりました', [I(b.ind), n]));
      }
    }
    if (k == 'unpaid' && !light) {
      ura.hireCut = turn + 24;
      m.add(M('評判が広まり、2年のあいだ採用の候補の質が落ちます'));
    }
    if (k == 'steal' && !light) {
      final b = biz.where((x) => x.id == r.b).firstOrNull;
      if (b != null) b.power *= .9;
    }
    if (k == 'books' && !light) {
      ura.until.remove('books');
      if (listed) corp.shock *= .6;
      m.add(M('決算を訂正し、株価が暴落しました'));
    }
    if (k == 'pump' && !light && listed) {
      corp.shock *= .7;
      m.add(M('株価が暴落しました'));
    }
    // 評判と株価
    if (!light && (st >= 2 || k == 'squeeze' || k == 'land')) {
      scandal = math.max(scandal, st >= 2 ? 18 : 8);
      if (lifeOn) lf.fame = math.max(0.0, lf.fame - 6.0 * st);
      if (listed && st >= 2) corp.shock *= .85;
      m.add(M('不祥事として報じられ、評判と株価が落ちました'));
    }
    // 銀行の引き揚げ
    if (!light && st >= 3) {
      ura.bankCut = turn + 24;
      final a = debt * .15;
      if (a > 0) {
        var left = a;
        for (final l in loans) {
          if (left <= 0) break;
          final p = math.min(l.amt, left);
          l.amt -= p;
          left -= p;
        }
        loans.removeWhere((l) => l.amt <= 1);
        cfAdd('repay', -a);
      }
      m.add(a > 0 ? M('銀行が貸したお金を引き揚げ、{0}の返済を求めてきました。2年のあいだ借りられる額も縮みます', [Y(a)]) : M('銀行が距離を置き、2年のあいだ借りられる額が縮みます'));
      if (k == 'books' && listed) {
        listed = false;
        sh.vc += sh.float;
        sh.float = 0;
        m.add(M('上場廃止となりました'));
      }
    }
    // 社長の逮捕
    if (!light && st >= 4) m.add(uraArrest());
    chron('ura', M('「{0}」が明るみに出た（{1}）', [D(URAN.ja[k]!), D(URACRIME.ja[k]!)]));
    calcAll();
    return Cat(m, ja: '。', en: '. ');
  }

  /// 社長が逮捕され、辞める（後継ぎに代わる。いなければ急死のときと同じく、いちばん腕の立つ部下が継ぐ）
  String uraArrest() {
    final old = pres.name;
    Person? s;
    if (succ != null) s = staffById(succ) ?? kids.where((k) => k.id == succ && k.age >= heirAge).firstOrNull;
    if (s != null) {
      takeOver(s);
      return M('社長の{0}が逮捕され、辞任しました。後継ぎの{1}が社長を継ぎました', [Nm(old), Nm(s.name)]);
    }
    final cand = staff.where((p) => p.age < 65).toList()..ssort((a, b) => Game.totOf(b) - Game.totOf(a));
    final best = cand.firstOrNull ?? kids.where((k) => k.age >= heirAge).firstOrNull ?? staff.firstOrNull;
    if (best != null) {
      takeOver(best);
      return M('社長の{0}が逮捕され、辞任しました。後継ぎが決まっておらず、{1}が急きょ社長になりました', [Nm(old), Nm(best.name)]);
    }
    over = M('社長の{0}が逮捕され、会社を継ぐ人がいませんでした', [Nm(old)]);
    return over!;
  }

  // ===== CPU の会社 =====
  /// CPU の会社の裏の手（宿敵はときどき打ち、見つかると強制捜査のニュースになる。ほかの会社にも、まれに強制捜査が入る）。
  /// 会社の力が動くのは、社長が一度でも裏の手を打ってから（[UraState.on]）。それまではニュースだけ
  void cpuUraMonthly(void Function(String, [String]) N) {
    // 打った手が明るみに出る
    for (final x in ura.cpu.toList()) {
      final c = coById((x['c'] as num?)?.round());
      final t = (x['t'] as num?)?.round() ?? 0;
      final k = x['k'] as String? ?? 'books';
      if (c == null || !c.alive || c.parent == 'player' || turn - t > (uraLaw[k] ?? 60)) {
        ura.cpu.remove(x);
        continue;
      }
      if (ur() >= .02) continue;
      ura.cpu.remove(x);
      if (ura.on) {
        for (final b in c.biz) {
          b.power *= .88;
        }
        if (c.cash > 0) c.cash *= .9;
      }
      if (c.rival != null) {
        N(M('【不祥事】宿敵の{0}に強制捜査が入りました。{1}の疑いで、{2}社長の進退が問われています', [Nm(c.name), D(URACRIME.ja[k]!), Nm(c.presName)]), 'big');
      } else {
        N(M('{0}に強制捜査が入りました（{1}の疑い）', [Nm(c.name), D(URACRIME.ja[k]!)]));
      }
    }
    // 宿敵が裏の手を打つ（少しだけ強くなる）
    for (final c in cos) {
      if (!c.alive || c.rival == null || c.parent == 'player' || c.biz.isEmpty) continue;
      if (ur() >= .008) continue;
      final k = uraKinds[(ur() * uraKinds.length).floor().clamp(0, uraKinds.length - 1)];
      final b = c.biz[(ur() * c.biz.length).floor().clamp(0, c.biz.length - 1)];
      if (ura.on) b.power *= 1.06;
      ura.cpu.add({'c': c.id, 'k': k, 't': turn});
    }
    // ほかの会社にも、まれに強制捜査が入る（ニュースだけ。少しだけ弱くなる）
    if (ur() < .015) {
      final l = cos.where((c) => c.alive && c.rival == null && c.parent != 'player' && c.biz.isNotEmpty && c.loc == null).toList();
      if (l.isNotEmpty) {
        final c = l[(ur() * l.length).floor().clamp(0, l.length - 1)];
        final k = uraKinds[(ur() * uraKinds.length).floor().clamp(0, uraKinds.length - 1)];
        if (ura.on) {
          for (final b in c.biz) {
            b.power *= .92;
          }
        }
        N(M('{0}に強制捜査が入りました（{1}の疑い）', [Nm(c.name), D(URACRIME.ja[k]!)]));
      }
    }
  }
}
