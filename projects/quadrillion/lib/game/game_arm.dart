// ignore_for_file: constant_identifier_names
part of 'game.dart';

/// 右腕（課金「右腕の紹介状」で迎える人。1.4.0・2026-12-27 ユーザー決定）
///
/// - 決められるのは、得意分野1つ・特性3つまで・名前・顔。能力の値は運で変わらない（得意 90・ほか 50）。
/// - 定年まで辞めない（転職・引き抜き・独立・燃え尽きなし。休みはある）。よその会社の社長にも出さない。
/// - 給料は相場の半分。低いことでやる気は下がらない。費用も社長の時間も使わずに迎える。
/// - 同時に4人まで。倒産して出直しても、会社を売っても、ついてくる。
/// - 紹介状を減らすのは画面の側（ui/controller.dart の welcomeArm）。ここは人を作って入れるだけ。
class ArmSpec {
  /// 得意分野（tou 経営・ei 営業・kai 技術・zai 財務）
  String sp;
  String name;
  String face;
  List<String> traits;
  ArmSpec({required this.sp, required this.name, required this.face, List<String>? traits}) : traits = traits ?? [];

  factory ArmSpec.of(Person p) => ArmSpec(sp: p.armSp ?? 'tou', name: p.name, face: p.face ?? armFaces('m').first.id, traits: p.traits.where((t) => t != plainTrait).toList());

  Map<String, dynamic> toJson() => {'sp': sp, 'name': name, 'face': face, 'traits': traits};
  factory ArmSpec.fromJson(Map<String, dynamic> j) =>
      ArmSpec(sp: j['sp'] as String, name: j['name'] as String, face: j['face'] as String, traits: (j['traits'] as List).cast<String>().toList());

  /// 特性をもう1つ足せない理由（足せるなら null）
  String? traitErr(String id) {
    if (traits.contains(id)) return null;
    if (traits.length >= armTraitMax) return M('特性は{0}つまでです', [armTraitMax]);
    final old = traits.where((t) => stm[t]!.cat == 'old').firstOrNull;
    // 「今までの特性」の効き目は、いちばん上の1つにだけ付く（[Person.trait]）
    if (stm[id]!.cat == 'old' && old != null) return M('「今までの特性」から選べるのは1つです（いまは「{0}」）', [D(stm[old]!.nJa)]);
    final ng = traits.where((t) => straitNg(t, id)).firstOrNull;
    if (ng != null) return M('「{0}」と「{1}」は一緒に持てません', [D(stm[id]!.nJa), D(stm[ng]!.nJa)]);
    return null;
  }
}

const armTraitMax = 3, armMax = 4, armAge = 35, armHigh = 90, armLow = 50;

/// 右腕では選べない特性。「技術バカ」は雇うときの能力を変えるだけで、能力の決まっている右腕には効かない
const armNoTraits = ['tech'];

/// 得意分野（鍵・名前）
const List<(String, String)> ARM_FIELDS = [('tou', '経営@@arm'), ('ei', '営業'), ('kai', '技術'), ('zai', '財務')];

/// 得意分野で高くなる細かい能力
const Map<String, List<String>> ARM_SK = {
  'tou': ['lead', 'judge', 'hr', 'ops'],
  'ei': ['sales', 'mkt', 'nego'],
  'kai': ['tech', 'prod'],
  'zai': ['fin', 'acct', 'law', 'nBank'],
};

/// 選べる顔（年の近いもの）
List<FacePic> armFaces(String sex) => FACES.where((f) => f.sex == sex && (f.age - armAge).abs() <= 10).toList();

extension GameArm on Game {
  List<Person> arms() => staff.where((p) => p.ally).toList();

  /// 今は迎えられない理由（迎えられるなら null）
  String? armBlock() {
    if (over != null) return M('この会社は終わっているので、右腕を迎えられません');
    if (!peopleOn) return M('今は使えません');
    if (arms().length >= armMax) return M('右腕は同時に{0}人までです', [armMax]);
    return null;
  }

  /// 右腕の給料（月）。相場の半分
  double armPay(Person p) => jsRound(mktPay(p) * .5).toDouble();

  /// 右腕を作る（会社にはまだ入れない）。ゲームの乱数の並びは使わない
  Person makeArm(ArmSpec a, String token) {
    final r0 = rng;
    rng = _TrRandom(this);
    final Person p;
    try {
      p = mkPerson();
    } finally {
      rng = r0;
    }
    p
      ..arm = token
      ..armSp = a.sp
      ..name = a.name.trim()
      ..age = armAge
      ..face = a.face
      ..fb = armAge
      ..amb = 60
      ..loy = 90
      ..w = 0
      ..traitKnown = true
      ..ambKnown = true
      ..edu = 2
      ..major = const {'tou': 'biz', 'ei': 'econ', 'kai': 'eng', 'zai': 'econ'}[a.sp]
      ..lic = []
      ..tf = a.sp == 'kai' ? (biz.isNotEmpty ? CAT_TF[indm[biz.first.ind]!.cat] : null) ?? 'soft' : null
      ..lg = null
      ..jobs = [Job(cat: biz.isNotEmpty ? indm[biz.first.ind]!.cat : 'live', size: 2, role: 1, years: 13)]
      ..str = 70
      ..coop = 70
      ..hon = 70
      ..pot = 1
      ..married = false
      ..care = false
      ..kidsAge = []
      ..health = 100
      ..fame = 40
      ..known = ['amb', 'hon', 'fam', 'str', 'coop', 'health'];
    final old = a.traits.where((t) => stm[t]!.cat == 'old').firstOrNull;
    p.traits = [old ?? plainTrait, ...a.traits.where((t) => t != old)];
    p.tseen = [...p.traits];
    final hi = ARM_SK[a.sp]!;
    p.setSk({for (final k in skKeys) k: hi.contains(k) ? armHigh : armLow});
    p.salary = armPay(p);
    return p;
  }

  /// 右腕を会社に入れる
  void joinArm(Person p) {
    staff.add(p);
    trSeeArm(p);
    ensureFaces();
    calcAll();
  }

  void trSeeArm(Person p) {
    for (final t in trVisible(p)) {
      trFound.add(t);
    }
  }

  /// 自動で社長を継ぐ部下（いちばん腕の立つ65歳未満の人）。右腕は、自分で後継ぎに決めたときだけ継ぐ
  Person? heirStaff() => (staff.where((p) => p.age < 65 && !p.ally).toList()..ssort((a, b) => Game.totOf(b) - Game.totOf(a))).firstOrNull;

  Person? heirKid() => kids.where((k) => k.age >= heirAge).firstOrNull;

  /// 後継ぎが決まっていないときに継ぐ人。ほかに誰もいなければ右腕（会社が終わるよりよい）
  Person? autoHeir() =>
      heirStaff() ?? heirKid() ?? staff.where((p) => !p.ally).firstOrNull ?? staff.firstOrNull;
}
