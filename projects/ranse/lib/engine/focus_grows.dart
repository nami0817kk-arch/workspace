import 'game.dart';

/// 今年の重点の「伸びる能力」の札（2026-12-19、1.2.0）。
///
/// ストアのレビュー「どの行動でどの能力が上がるのか分かりにくい」に応えて、
/// 「この年の心がけ」の手に、その重点で伸びやすいものを札で見せる（数字は出さない）。
/// 選んだあとの結果の一行には、その年に実際に伸びたものを言葉で出す（[grownLine]）。
///
/// 札は [FocusDef.grows]。ふつうは tag からこの表を引く。同じ tag で中身の違う重点
/// （子どもと大人の「働く」・泰平の世の稽古・道場を開くか通うか）だけ、作る場所で渡す。
/// 表は `perYear` が上げる値に合わせてある（`test/focus_grows_test.dart` が確かめる）。
const kFocusGrows = <String, List<String>>{
  // 子ども（`childhood.dart`・`childhood_focus.dart`）
  'learn': ['知'],
  'martial': ['武'],
  'play': ['体', '心'],
  'friend': ['縁'],
  'tera': ['知', '政'],
  'dojo': ['武'],
  'abacus': ['政', '銭', '知'],
  'manners': ['魅', '政', '縁'],
  'yumiba': ['武'],
  'yakuso': ['知'],
  'uta': ['魅', '知'],
  'komori': ['魅', '縁'],
  'kawa': ['体', '武', '銭'],
  'tsukai': ['縁', '銭', '政'],
  'kyo': ['知'],
  // 大人のいつもの重点（`adult.dart`）
  'work': ['銭', '政'],
  'train': ['武'],
  'study': ['知'],
  'social': ['縁', '魅'],
  'rest': ['体', '心'],
  'marry': ['縁'],
  'family': ['体', '心'],
  'write': ['知', '名'],
  'visit': ['縁'],
  'trade': ['銭', '政'],
  'journey': ['縁'],
  'prey': ['銭'],
  'hide': ['体'],
  'drift': ['縁'],
  'practice': ['知', '名'],
  'preach': ['縁', '名'],
  'develop': ['国', '銭'],
  'arm': ['国'],
  'conquer': ['国'],
  'serve': ['功', '覚え', '銭'],
  'war': ['兵', '武'],
  'seek': ['縁'],
  // 能力で身を立てる道（`ability_ways.dart`）・望み（`aims.dart`）・献策（`scholar.dart`）・病（`illness.dart`）
  'ms_shioki': ['政', '功', '銭'],
  'mj_gather': ['兵', '縁'],
  'mj_choryaku': ['功'],
  'mu_kake': ['功'],
  'vz': ['縁'],
  'kg_seek': ['縁'],
  'sc_kensaku': ['功', '覚え'],
  'yojo': ['体'],
  // 晩年（`old_age.dart`）
  'oa_garden': ['心', '体'],
  'oa_tales': ['縁'],
  'oa_kuyo': ['心', '運'],
  'oa_pilgrim': ['縁', '心'],
  'oa_record': ['知'],
  'oa_tenarai': ['心'],
  // 嗜み（`pastimes.dart`）
  'ps_shrine': ['心', '運'],
  'ps_tea': ['縁', '魅'],
  'ps_renga': ['知', '縁'],
  'ps_hawk': ['縁', '武'],
  'ps_onsen': ['体', '心'],
  'ps_arms': ['武', '功'],
  'ps_land': ['銭'],
  'ps_kid': ['心', '知'],
  'ps_koto': ['魅', '覚え'],
  'ps_book': ['知'],
  // 泰平の世（`peace_life.dart`）
  'pl_tsume': ['縁', '功', '覚え'],
  'pl_yaku': ['功', '政', '覚え'],
  'pl_dojo': ['武'],
  'pl_terako': ['銭', '縁'],
  'pl_shinden': ['銭'],
  'pl_kaisen': ['銭'],
  'pl_haikai': ['縁'],
  'pl_ko': ['縁', '心'],
  'pl_kakun': ['知', '名'],
  'pl_engumi': ['縁'],
  // 仏門（`temple.dart`）
  'tm_estate': ['銭', '政'],
  'tm_sutra': ['知'],
  'tm_rites': ['縁', '銭', '名'],
  'tm_teach': ['縁', '名'],
  'tm_retreat': ['知', '武'],
  // 女性（`women_life.dart`）
  'wl_letters': ['覚え', '功', '知'],
  'wl_maids': ['縁', '功', '名'],
  'wl_house': ['銭', '政', '縁'],
  'wl_shop': ['銭', '政'],
  'wl_loom': ['銭'],
  'wl_song': ['心', '縁'],
  'wl_refuge': ['縁', '名'],
  'wl_naginata': ['武', '縁'],
};

/// 札を付けない重点。謀反の支度は、その年に上がるものがない（支度が進むだけ）。
const kFocusNoGrows = {'gk_prep'};

/// 札に書ける語と、結果の一行での言い方（つなぐ形・結ぶ形）。
/// 武・知・政・魅・運は「伸び」でまとめる（「武と知が伸び」）。
const kGrowWords = <String, (String, String)>{
  '武': ('伸び', '伸びた'),
  '知': ('伸び', '伸びた'),
  '政': ('伸び', '伸びた'),
  '魅': ('伸び', '伸びた'),
  '運': ('伸び', '伸びた'),
  '体': ('休まり', '休まった'),
  '心': ('和み', '和んだ'),
  '銭': ('増え', '増えた'),
  '縁': ('広がり', '広がった'),
  '名': ('上がり', '上がった'),
  '功': ('積もり', '積もった'),
  '覚え': ('めでたくなり', 'めでたくなった'),
  '兵': ('増え', '増えた'),
  '国': ('富み', '富んだ'),
};

/// 測る値（札の語ごと）。国は自分が当主のときの家の勢い。
Map<String, double> growStats(Game g) {
  final l = g.l;
  final lord = l.lord == null ? null : g.fa[l.lord];
  return {
    '武': l.bu.toDouble(),
    '知': l.chi.toDouble(),
    '政': l.sei.toDouble(),
    '魅': l.mi.toDouble(),
    '運': l.un.toDouble(),
    '体': l.hp.toDouble(),
    '心': l.joy.toDouble(),
    '銭': l.gold.toDouble(),
    '縁': l.net.toDouble(),
    '名': l.fame.toDouble(),
    '功': l.merit.toDouble(),
    '覚え': l.fav.toDouble(),
    '兵': l.troops.toDouble(),
    '国': l.rank == 8 && lord != null ? lord.power : 0,
  };
}

/// [before] から [after] で伸びた語（[kGrowWords] の並び）。国は半分より小さな動きを数えない。
List<String> grownTags(Map<String, double> before, Map<String, double> after) =>
    [
      for (final t in kGrowWords.keys)
        if (after[t]! - before[t]! > (t == '国' ? .49 : 0)) t,
    ];

/// 結果の一行の後ろ（「知が伸び、銭が増えた。」）。体と心は、その重点の札にあるときだけ言う
/// （ほとんどの年に少しずつ動くので、言うと長くなる）。何も伸びなければ空。
String grownLine(List<String> grown, List<String> tags) {
  final ts = [
    for (final t in grown)
      if ((t != '体' && t != '心') || tags.contains(t)) t,
  ];
  if (ts.isEmpty) return '';
  final ab = [
    for (final t in ts)
      if (viaIsAbility(t)) t,
  ];
  final parts = <(String, String)>[
    if (ab.isNotEmpty) ('${ab.join('と')}が伸び', '${ab.join('と')}が伸びた'),
    for (final t in ts)
      if (!viaIsAbility(t))
        ('$tが${kGrowWords[t]!.$1}', '$tが${kGrowWords[t]!.$2}'),
  ];
  return '${[for (final p in parts.take(parts.length - 1)) p.$1, parts.last.$2].join('、')}。';
}
