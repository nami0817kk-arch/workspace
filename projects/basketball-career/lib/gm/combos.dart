import '../l10n/lang.dart';
import 'player.dart';

/// 選手の型と、コートの5人の組み合わせ(2026-11-21 の作り込み B-1、ユーザー「やり込みや発見がなく飽きがきそう」)。
///
/// 能力の合計が高い5人より、型のかみ合う5人のほうが勝てるようにする。組み合わせは隠れていて、
/// 自分のチームでその組み合わせが一緒に出た時間がたまると分かる(図鑑は B-3)。

/// 組み合わせを見る選手の型(7つ)。細かい型([archetypeOf])をまとめたもの。
enum Role {
  playmaker(Say('司令塔', 'Playmaker'), Say('パスで味方を生かす', 'Elevates teammates with passing')),
  scorer(Say('点取り屋', 'Scorer'), Say('外でも中でも点が取れる', 'Scores inside and out')),
  slasher(Say('切り込み役', 'Slasher'), Say('速さでゴールへ切り込む', 'Attacks the rim with speed')),
  shooter(Say('外の名手', 'Sniper'), Say('外のシュートが突き抜けている', 'Elite outside shooter')),
  stopper(Say('守りの職人', 'Stopper'), Say('外で相手のエースを守る', 'Guards the other team\'s ace')),
  stretch(Say('外も打てる大型', 'Stretch Big'), Say('リバウンドが取れて、外も打てる', 'Rebounds and shoots from deep')),
  anchor(Say('ゴール下の番人', 'Anchor'), Say('ゴール下を守り、リバウンドを取る', 'Protects the rim and rebounds'));

  const Role(this._label, this._text);
  final Say _label, _text;
  String get label => _label.t;
  String get text => _text.t;
}

Role roleOf(Player p) => switch (archetypeSay(p).en) {
      'Playmaker' || 'Playmaking Big' => Role.playmaker,
      'Slasher' => Role.slasher,
      'Shooter' => Role.shooter,
      '3&D' || 'Defender' => Role.stopper,
      'Stretch Big' => Role.stretch,
      'Rim Protector' => Role.anchor,
      _ => Role.scorer, // スコアラー・ツーウェイ・ポストスコアラー
    };

/// 組み合わせ(良いものと悪いもの)。[off] は攻めのとき、[def] は守りのときの強さの足し引き(チームの強さの単位)。
enum Combo {
  pnr(Say('司令塔＋切り込み役', 'Playmaker + Slasher'), Say('速攻と切り込みが決まりやすい', 'Fast breaks and drives work'), 2.0, 0),
  spacing(Say('外の名手2人＋切り込み役', '2 Snipers + Slasher'), Say('中が空いて、切り込みが決まる', 'Lane opens up for drives'), 2.5, 0),
  wall(Say('ゴール下の番人＋守りの職人2人', 'Anchor + 2 Stoppers'), Say('外も中も守れて、失点が減る', 'Locks down inside and out'), 0, 2.5),
  pop(Say('外も打てる大型＋司令塔', 'Stretch Big + Playmaker'), Say('中が広くなり、パスが通る', 'More room inside, passes connect'), 2.0, 0),
  fiveOut(Say('外の名手＋外も打てる大型', 'Sniper + Stretch Big'), Say('5人とも外にいて、守りが広がる', 'Five-out spacing stretches the defense'), 1.5, 0),
  ballHog(Say('点取り屋3人', '3 Scorers'), Say('ボールの取り合いになり、効率が落ちる', 'Fighting for the ball hurts efficiency'), -2.5, 0),
  crowded(Say('外を打てない大型2人(外の打ち手なし)', '2 Bigs, no shooters'), Say('ゴール下が詰まって、攻めが窮屈になる', 'Crowded paint cramps the offense'), -2.0, 0.5);

  const Combo(this._label, this._text, this.off, this.def);
  final Say _label, _text;
  String get label => _label.t;
  String get text => _text.t;
  final double off, def;
  bool get good => off + def > 0;
}

/// [roles](コートの5人の型)で成り立つ組み合わせ。
List<Combo> combosOf(List<Role> roles, List<bool> bigs) {
  int n(Role r) => roles.where((x) => x == r).length;
  final out = <Combo>[];
  if (n(Role.playmaker) >= 1 && n(Role.slasher) >= 1) out.add(Combo.pnr);
  if (n(Role.shooter) >= 2 && n(Role.slasher) >= 1) out.add(Combo.spacing);
  if (n(Role.anchor) >= 1 && n(Role.stopper) >= 2) out.add(Combo.wall);
  if (n(Role.stretch) >= 1 && n(Role.playmaker) >= 1) out.add(Combo.pop);
  if (n(Role.shooter) >= 1 && n(Role.stretch) >= 1) out.add(Combo.fiveOut);
  if (n(Role.scorer) >= 3) out.add(Combo.ballHog);
  // 外を打てない大型(PF・C)が2人以上いて、外の名手も外も打てる大型もいない(外から打つ人がいない)
  var bigNoShot = 0;
  for (var i = 0; i < roles.length; i++) {
    if (bigs[i] && roles[i] != Role.stretch) bigNoShot++;
  }
  if (bigNoShot >= 2 && n(Role.stretch) == 0 && n(Role.shooter) == 0) out.add(Combo.crowded);
  return out;
}

/// コートの [five] の組み合わせ。
List<Combo> combosOfPlayers(List<Player> five) => combosOf([for (final p in five) roleOf(p)], [for (final p in five) p.pos.big]);

/// 組み合わせが分かるまでに、自分のチームで一緒に出る時間(秒)。
const comboDiscoverSecs = 20 * 60;
