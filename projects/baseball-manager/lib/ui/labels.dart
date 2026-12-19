import 'package:flutter/material.dart';

import '../game/flavor.dart';

import '../game/career.dart';
import '../game/exp.dart';
import '../game/heritage.dart';
import '../game/talent.dart' show talentStars;
import '../game/snapshot.dart';
import '../game/life.dart';
import '../game/player.dart';
import '../game/traits.dart';

/// 画面に出す日本語。ゲームのロジックは名前を持たないので、ここに集める。
String abilityLabel(Ability a) => switch (a) {
      Ability.contact => 'ミート',
      Ability.power => 'パワー',
      Ability.trajectory => '弾道',
      Ability.speed => '走力',
      Ability.arm => '肩力',
      Ability.fielding => '守備',
      Ability.catching => '捕球',
      Ability.stuff => '球速',
      Ability.control => 'コントロール',
      Ability.stamina => 'スタミナ',
      Ability.breaking => '変化球',
    };

/// 能力が何に効くかの説明(ラベルの長押し・タップで出す)。
String abilityHint(Ability a) => switch (a) {
      Ability.contact => 'ミート: 球に当てる力。ヒットが出やすくなる。',
      Ability.power => 'パワー: 長打・ホームランの出やすさ。',
      Ability.trajectory => '弾道: 打球の角度。高いほど長打・ホームランが出やすい(パワーと合わせて効く)。',
      Ability.speed => '走力: 足の速さ。二塁打・三塁打に効く。',
      Ability.arm => '肩力: 送球の強さ。外野・三塁・遊撃・捕手の適性に効く。',
      Ability.fielding => '守備: 打球をさばく力。失策が減る。',
      Ability.catching => '捕球: 球をつかむ力。失策が減り、捕手・一塁手の適性に効く。',
      Ability.stuff => '球速: 球の速さ・威力。三振が増え、打たれにくくなる。',
      Ability.control => 'コントロール: 狙ったところへ投げる力。四球が減る。',
      Ability.stamina => 'スタミナ: 長く投げられる。疲れにくくもなる。',
      Ability.breaking => '変化球: 曲がり・落ちる球の切れ。球速に合わせて打ち取りやすくなる。',
    };

String roleLabel(Role r) => switch (r) {
      Role.batter => '打者',
      Role.pitcher => '投手',
      Role.twoWay => '二刀流',
    };

String stageLabel(Stage s) => switch (s) {
      Stage.youth => '少年野球',
      Stage.juniorHigh => '中学',
      Stage.highSchool => '高校',
      Stage.pathChoice => '進路(大学・社会人)',
      Stage.pro => 'プロ',
      Stage.retired => '引退',
    };

String actionLabel(Plan a) => switch (a) {
      Plan.train => '練習',
      Plan.special => '特訓',
      Plan.rest => '休養',
      Plan.study => '研究',
      Plan.social => '交流',
      Plan.match => '練習試合',
      Plan.lesson => 'コーチに教わる',
    };

/// 重点の能力に合わせた、練習の名前。「練習」なら素振りやノックなど、具体的な内容になる。
String planTitle(Plan a, Ability focus) => switch (a) {
      Plan.train => trainingMenu(focus),
      Plan.special => '特訓: ${trainingMenu(focus)}',
      _ => actionLabel(a),
    };

/// 重点の能力に合わせた、ひとこと。
String planHint(Plan a, Ability focus) => switch (a) {
      Plan.train => '${abilityLabel(focus)}の経験点が安定して貯まる',
      Plan.special => '${abilityLabel(focus)}がたくさん貯まり、調子が良いと特殊能力のコツ。疲れて怪我しやすい',
      _ => actionHint(a),
    };

String actionHint(Plan a) => switch (a) {
      Plan.train => '重点の経験点が安定して貯まる',
      Plan.special => 'たくさん貯まり、調子が良いと特殊能力のコツ。疲れて怪我しやすい',
      Plan.rest => '疲れを取る',
      Plan.study => '特殊能力のコツ+2(安く取れるようになる)。経験点はわずか',
      Plan.social => 'やる気が上がり、仲間から特殊能力のコツ。家族・恋人との絆',
      Plan.match => '全体に少し貯まり、勝負どころの特殊能力のコツ',
      Plan.lesson => 'コーチのコツが貯まる(4回でコーチの特殊能力のコツが満タン)',
    };

String categoryLabel(Category c) => c.label;

/// 能力値のランク(G〜S)。パワプロのように、数字より先にランクで強さが分かる。
String rankOf(int v) {
  if (v >= 90) return 'S';
  if (v >= 80) return 'A';
  if (v >= 70) return 'B';
  if (v >= 60) return 'C';
  if (v >= 50) return 'D';
  if (v >= 40) return 'E';
  if (v >= 30) return 'F';
  return 'G';
}

/// 生まれ持った才能の知らせ(新しく始めたときの「いまの結果」に出す)。
/// レア特性か、天賦が最大(+2)・最小(-2)の能力があるときだけ。無ければ空。
List<String> birthTalentNotes(Player p) {
  final lines = <String>[];
  for (final t in p.traits.where((t) => t.rare)) {
    lines.add('レア特性「${t.label}」を持って生まれた!');
  }
  final top = [
    // 投手の打撃・守備の天賦は、生まれの知らせには出さない(本業の能力だけ)
    for (final a in mainAbilitiesOf(p.role))
      if (p.gift(a) >= 2) abilityLabel(a)
  ];
  final low = [
    for (final a in mainAbilitiesOf(p.role))
      if (p.gift(a) <= -2) abilityLabel(a)
  ];
  if (top.isNotEmpty) lines.add('天賦の才: ${top.join('・')}(経験点が少なくて済む)');
  if (low.isNotEmpty) lines.add('不得手: ${low.join('・')}(経験点が多く要る)');
  return lines;
}

/// 特性のアイコンの色。レアは赤みの金、良いものは金、代償のあるものは灰青。
Color traitIconColor(Trait t) => t.rare
    ? const Color(0xFFD84315)
    : (t.positive ? const Color(0xFFF9A825) : const Color(0xFF607D8B));

/// 特性チップの背景色(明るい色。文字は暗い色で読める)。
Color traitChipColor(Trait t) => t.rare
    ? const Color(0xFFFFCCBC)
    : (t.positive ? Colors.amber.shade100 : Colors.blueGrey.shade100);

Color rankColor(String rank) => switch (rank) {
      'S' => const Color(0xFFE53935),
      'A' => const Color(0xFFFB8C00),
      'B' => const Color(0xFFFDD835),
      'C' => const Color(0xFF7CB342),
      'D' => const Color(0xFF26A69A),
      'E' => const Color(0xFF42A5F5),
      'F' => const Color(0xFF7986CB),
      _ => const Color(0xFF9E9E9E),
    };

/// 同梱の日本語フォント。`CustomPaint` の文字は Theme を引き継がないので、明示する。
const kFont = 'NotoSansJP';

/// 受け継いだもの(選手情報の欄)。
List<String> heritageLines(Heritage h, String? parentName) {
  final p = parentName ?? '親';
  return [
    if (h.potentialBonus != 0)
      '$pゆずりの素質 ${h.potentialBonus > 0 ? '+' : ''}${h.potentialBonus}',
    for (final t in h.parentTraits) '$pから受け継いだ特性「${t.label}」',
    if (h.giftAbility != null) '$pゆずりの得意「${abilityLabel(h.giftAbility!)}」',
    if (h.carried != null) '継承ポイントで持たせた特性「${h.carried!.label}」',
  ];
}

/// 引退のとき、受け継いだものが効いたところ。
List<String> heritageEffects(Heritage h, PlayerSnapshot s) => [
      if (h.potentialBonus > 0)
        '素質 +${h.potentialBonus} のおかげで、伸びしろが大きかった(才能 ${talentStars(s.potential)})',
      if (h.giftAbility != null)
        '得意の「${abilityLabel(h.giftAbility!)}」は ${s.of(h.giftAbility!)} まで伸びた(上げるのに要る経験点が少ない)',
      for (final t in h.traits)
        s.traits.contains(t)
            ? '特性「${t.label}」を最後まで生かした'
            : '特性「${t.label}」は途中で失った',
    ];
