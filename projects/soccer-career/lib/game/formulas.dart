import '../models/attributes.dart';
import '../models/injury.dart';

/// ゲームの数値定義を1か所に集めたもの。
///
/// バランス調整はここだけを触る。各所に散らすと、1つ変えたときに
/// 何が連動して壊れるのかが追えなくなる。
class Formulas {
  const Formulas._();

  /// 1シーズンの試合数（20クラブの2回戦総当たり）。
  static const int matchesPerSeason = 38;

  /// リーグのクラブ数。
  static const int clubsPerLeague = 20;

  /// 1試合で提示する局面の数。
  ///
  /// **38試合すべてを同じ濃さでプレイする前提をやめた**（2026-09-11）。
  /// 全部を等しく3局面にすると、1試合が「3回タップして終わり」の薄さに
  /// 固定される。実測（`matters_sim`）で、**2手で終わる試合では
  /// 「積んで使う」手筋が成立しない**ことが分かっていた——
  /// 刻んでから決める型を書いて回したら最下位になった。
  ///
  /// 重い試合だけを厚くして、ふつうの試合は薄くする。
  /// **総量はほぼ変えない**（重い試合は1シーズンに8前後）。
  static const int scenariosPerStart = 2;

  /// 途中出場のふつうの試合。
  ///
  /// **1 にしてはいけない。** 1局面だと、その1つの成否がそのまま
  /// 試合の評価点になる——**コイン投げ1回**で決まる。実測（`early_sim`）で
  /// 駆け出しの「評価 6.0未満」が 先発 19% 対 途中出場 **44%**（ST）と
  /// 倍以上開いていた。最初の15節は 3〜6割が途中出場なので、
  /// 新規の人はそこで「何をしても下手」に見える。
  ///
  /// **倍率（`ratingScale`）では直らない。** 基準点が 6.0 なので、
  /// 掛け算では 6.0 をまたぐ割合が1も動かない（測って外した）。
  /// 直せるのは標本の数——2 にして 44% → 22% になり、先発と揃った。
  static const int scenariosPerSub = 2;

  /// **一芸**。総合力から、これだけ突き抜けていれば「一芸」と呼ぶ。
  ///
  /// 総合力はポジションの重みで出すので、**尖らせるほど下がる**——
  /// 実測（16キャリア）で、中盤の選手を守備一本で育てるとピーク総合力が
  /// 75.1 → 69.7 に落ちた。つまり**尖った選手を育てること自体が損**で、
  /// 「尖った選手を育てたい」という遊び方が構造的に成立していなかった。
  ///
  /// 突き抜けた1つは、総合力とは別に値札に乗せる。
  static const int standoutGap = 12;

  /// 一芸と呼べる最低ライン（カテゴリの値）。
  /// 70の選手の「一番高いカテゴリが82」は一芸ではない。
  static const int standoutFloor = 88;

  /// 突き抜けた1ごとに、市場価値が何倍になるか。
  static const double standoutValue = 0.02;

  /// **育てた結果、別のポジションのほうが高くなる差**。
  ///
  /// 総合力はポジションの重みで出すので、そのポジションが求めないものを
  /// 伸ばすほど下がる（実測で、中盤の選手を守備一本で育てるとピークが
  /// 75.4 → 69.4）。**それは間違った育て方ではなく、別の選手になったということ。**
  /// 適性のあるポジションでこれだけ高くなるなら、その道を勧める。
  static const int convertGain = 3;

  /// 一芸があると、代表の総合力の線がどれだけ下がるか。
  ///
  /// 「総合力73だが視野99の司令塔」が代表から締め出されるのはおかしい。
  /// 尖らせるほど総合力は下がるので、ここを開けないと
  /// **尖った育成を選んだ時点で代表が消える**（実測で 代表12 → 0キャップ）。
  static const int standoutCallUpRelief = 6;

  /// 一芸が出場機会に履かせる下駄の上限。
  static const double standoutAppearance = 0.12;

  /// これ以上の力の差がある相手との対戦は、じっくりやる試合にする。
  ///
  /// `MatchInProgress.bigMatch`（重圧が掛かる線）は 8 だが、
  /// そこを使うと下位クラブの半分近くが重い試合になってしまう。
  /// **重い試合は1シーズンに8前後**に収める。
  static const int bigFixtureGap = 14;

  /// 終盤、目標や約束に手が届く試合を重くする残り節数。
  static const int bigFixtureRunIn = 4;

  /// 評価点の物差しにする局面数。
  ///
  /// 局面の数が試合の重さで変わるので、**1試合ぶんの重みに割り戻す**。
  /// 割り戻さないと、重い試合に出ただけで評価点が跳ね、薄い試合では下がる。
  /// ここは「重さが入る前の先発の局面数」で、動かすとバランスが全部動く。
  static const int ratingScenarios = 3;

  /// 重い試合（`Fixture.big`）の局面数。ここが密度。
  ///
  /// 6局面あれば「刻んでノリを作り、勝負どころで決める」に5手使える。
  /// 3局面では2手しかなく、積むコストが必ず見返りを上回っていた。
  ///
  /// **総量を増やさない**ように決めてある。重い試合が全体の25%として
  /// 0.25×6 + 0.75×2 = 3.0 ＝ 変更前の1試合3局面と同じ。
  /// 8局面にしたら ST の通算ゴールが 359 → 702 に膨らんだ（実測）。
  static const int scenariosPerBigStart = 6;
  static const int scenariosPerBigSub = 4;

  /// 評価点の基準値と上下限。サッカー専門誌の採点に合わせて 4.0〜10.0。
  static const double baseRating = 6.0;
  static const double minRating = 4.0;
  static const double maxRating = 10.0;

  /// 決定機を作ったあと、実際に決まる確率。
  ///
  /// 「良い判断ができた」ことと「点が入った」ことを分けている。
  /// 分けないと、3つの局面すべてで強気に行くだけで1試合1.5点になり、
  /// 通算600ゴールのような数字が出る。枠に飛んでも止められるのが
  /// サッカーで、そこが分かれているほうが1点の重みも出る。
  /// ノリが乗ると決定率が最大2倍になるぶん、素の値を下げて釣り合わせる
  /// （2026-09-11）。0.5 のままだと ST の通算ゴールが 291 → 422 に膨らんだ。
  static const double goalConversion = 0.42;

  /// アシストは「この後に味方が決める予定」があるときだけ決まる（スコアに
  /// 乗せるため）。予定が無いときは決まらないので、そのぶん高めにしてある。
  /// 予定が無くても点を足す形にすると、自分のクラブだけ点が増えて
  /// リーグ優勝が3倍に膨らんだ（3743シーズンで 244回 → 842回）。
  static const double assistConversion = 1.0;

  /// 終盤とみなす時間。ここからの1点は重い。
  static const int lateGameMinute = 75;

  /// 展開に合わせた局面に差し替える時間。
  ///
  /// これより後の局面は、勝っていれば守り切る局面、負けていれば
  /// 追いかける局面に入れ替える。全部を状況で決めると試合が
  /// 型どおりになるので、差し替わるのは終盤の1つだけになるよう
  /// 遅めに置いてある。
  static const int situationalMinute = 70;

  /// 2点差以上を追う展開は、もう少し早くから勝負に出る。
  static const int bigDeficitMinute = 58;

  /// 追いついた・突き放した得点の評価点の倍率。
  ///
  /// **追う展開と、同点の終盤では、決めにいく手の見返り全体に掛ける**
  /// （2026-11-15）。得点だけでなく、決定機を作ったぶん・アシスト・
  /// 布石からの仕留めも同じ倍率で重くなる。以前は得点の評価だけに効き、
  /// しかも自動進行の物差し（`expectedDelta`）には入っていなかった——
  /// 試合の状況が手の値打ちを変えず、**同じ局面はいつも同じ答え**だった。
  static const double decisiveGoalFactor = 1.4;

  /// **追う展開で、つなぐだけの手が通ったときの重み。**
  /// 負けている終盤に横パスを通しても、試合は何も変わらない。
  static const double stakesChasePlay = 0.5;

  /// 同点の終盤で、つなぐだけの手が通ったときの重み。
  /// 負けてはいないので、追う展開ほどは軽くしない。
  static const double stakesLevelPlay = 0.75;

  /// **守り切る展開で、つなぐ・止める手が通ったときの重み。**
  /// リードしている終盤は、時間を進めること自体に値打ちがある。
  static const double stakesHoldPlay = 1.25;

  /// **守り切る展開で、手を外したときの減点の重み。**
  /// 奪われればそのまま相手の好機になる。外しやすい手ほど損が大きい。
  static const double stakesHoldFailure = 1.5;

  /// 味方が決める得点の量。自分の得点を上乗せするので、その分を差し引く。
  ///
  /// 差し引く量はポジションで変える。一律にすると、点を取らない選手の
  /// チームだけが弱くなり、GK や CB のクラブが勝てなくなる。
  /// **自分がクラブを持ち上げる幅。** 力の差（総合力 − クラブの強さ）1につき、
  /// 出た試合のクラブの強さがこれだけ上がる（下も同じ傾き、下限は `starLiftFloor`）。
  ///
  /// 無かった頃は、総合力73の選手が強さ35のクラブに19年居ても
  /// **順位が序列より 0.5 しか上がらず、毎年15位・41%で降格**していた
  /// （`test/world_sim.dart`）。自分の得点は味方の得点を置き換える形なので、
  /// 局面で何を選んでもクラブの勝ち負けはほぼ動かない——「引っ張り上げた実感」が
  /// どこにも無かった。出ていない試合には効かない（居ないぶん弱い）。
  static const double starLift = 0.5;

  /// 知名度が1シーズンで薄れる割合。露出が止まると、有名なほど早く忘れられる。
  static const double fameFade = 0.22;

  /// 最上位の国のクラブが声をかける線（代表キャップ）。どちらか一方でよい。
  static const int eliteCaps = 30;

  /// **出場給。** 年俸のうち、出場した試合数で増減する割合。
  ///
  /// 基準（[appearanceBaseline] 試合）でちょうど 0 になるので、
  /// **普通に出ていれば収入は変わらない**。出ずっぱりなら増え、
  /// 怪我やベンチで欠けたぶんは減る。契約を「座っていても同じ額」から
  /// 「出た試合で決まる額」に変えるための仕組みで、
  /// 世界の金額そのものは動かさない。
  static const double appearanceBonusRate = 0.20;

  /// 出場給の基準になる試合数（1シーズンの目安）。
  static const int appearanceBaseline = 28;

  /// 増減の上限（基準の ±100%ぶん）。
  static const double appearanceBonusCap = 1.0;

  /// 出場給（万円）。基準ちょうどなら 0。
  static int appearanceBonus({required int salary, required int appearances}) {
    final ratio = ((appearances - appearanceBaseline) / appearanceBaseline)
        .clamp(-appearanceBonusCap, appearanceBonusCap);
    return (salary * appearanceBonusRate * ratio).round();
  }

  /// **今節の的を達成したときの報酬（万円）。**
  ///
  /// 参考にした野球のキャリアゲームの「週替わり目標達成！報酬：20万円」。
  /// **若いうちは効き、年俸が億を超えれば誤差になる**——若手がスタッフを
  /// 雇う足がかりになる形。
  ///
  /// 30万円で測ったら引退時の貯蓄が 60,695 → **70,931（+17%）**になり、
  /// 前に作った金の希少さ（スタッフの人件費）を薄めてしまった。
  /// 参考アプリと同じ20万円に下げてある。
  static const int matchTargetReward = 20;

  /// **的を何回続けて達成すると、節目になるか。**
  ///
  /// `test/target_sim.dart` の実測で、出た試合の達成率は 35〜75%、
  /// 3連続は達成のうち25〜29%、5連続は7〜11%、8連続は1〜2%だった。
  /// 3 なら「狙えば届くが、休めば切れる」幅に入る。
  static const int targetStreakStep = 3;

  /// 節目で入る経験点。その的が問うている能力に入る。
  ///
  /// お金だけの報酬は年俸で薄まる（序盤17% → 9季目以降2%）。経験点の
  /// 値段（`experienceCost`）は増えないので、**最後まで同じ重さで効く**。
  ///
  /// 伸び1回ぶん（`pointsPerGrowth` = 4）を払ったら、ピーク総合力が
  /// **77.1 → 78.0** まで上がった。狙いは終盤まで意味を残すことで、
  /// 上限を上げることではない。半分の2点に置く。
  static const int targetStreakPoints = pointsPerGrowth ~/ 2;

  /// **殿堂ポイント。** 引退した選手が次のキャリアに残すもの。
  ///
  /// 参考にした野球のキャリアゲームは「20ptにつき次の選手の才能+1、
  /// 最大+80」。こちらはポテンシャルの幅が 71〜90 と狭いので、
  /// **上限を +6** に抑える。1人ぶんの引退でだいたい 20〜60pt 貯まる。
  ///
  /// **積み上げた点は減らない。** 使うのではなく、貯まった総量が
  /// そのまま次の選手の伸びしろになる。
  static const int legacyPerPotential = 60;

  /// 持ち越しの上限（ポテンシャル）。
  static const int legacyPotentialCap = 6;

  /// 貯まった点から、次の選手のポテンシャルへの上乗せ。
  static int legacyPotentialBonus(int points) =>
      (points ~/ legacyPerPotential).clamp(0, legacyPotentialCap);

  /// 上限に届くまでに要る点。画面に出す。
  static int legacyPointsForCap = legacyPerPotential * legacyPotentialCap;

  /// **出来高払い契約で減らす年俸の割合。**
  ///
  /// 監督の目標を的にした賭け。実測（753季）で、目標の達成は
  /// 0/3 が14% / 1/3 が21% / **2/3 が36% / 3/3 が29%**。
  /// 2つ達成で減額分が戻り、3つすべてなら [incentiveFull] 倍が乗る。
  /// 期待値は +1.3% で**ほぼ五分**——下振れ −15%、上振れ +22.5% の幅がある。
  /// 選ぶ理由は、平均ではなく**自分の今季の見込み**のほうにある。
  static const double incentiveCut = 0.15;

  /// 2つ達成したときに戻る倍率（減額分に対して）。
  static const double incentiveMet = 1.0;

  /// 3つすべて達成したときの倍率。
  static const double incentiveFull = 2.5;

  /// 出来高払いで減らす額（万円）。
  static int incentiveCutOf(int salary) => (salary * incentiveCut).round();

  /// 出来高払いの支給額（万円）。[count] は目標3つのうち達成した数。
  static int incentivePay(int cut, int count) => switch (count) {
    3 => (cut * incentiveFull).round(),
    2 => (cut * incentiveMet).round(),
    _ => 0,
  };

  /// **代理人を変えるのにかかる違約金**（今の年俸に対する割合）。
  ///
  /// ただで変えられると、そのときいちばん強い代理人に毎年乗り換えるだけになる。
  /// 年俸に比例させるので、**名前が付いてからの乗り換えほど重い**。
  static const double agentSwitchFeeRate = 0.5;

  /// 代理人の違約金（万円）。
  static int agentSwitchFee(int salary) =>
      (salary * agentSwitchFeeRate).round();

  /// **引退後に実業家の道へ進むのに要る貯蓄（万円）。**
  ///
  /// 貯めた金の行き先はここしかない。**スタッフを雇えば届かなくなる**ので、
  /// 「強くなる」と「残す」が同じ財布を取り合う形になる。
  /// 画面にも同じ数字を出す（`_SupportCard`）。
  static const int entrepreneurSavings = 30000;

  /// 引退後、スポーツディレクターに就くのに要る通算出場。
  static const int directorAppearances = 520;

  /// 引退後、監督になるのに要るプロ意識（腕章も要る）。
  static const int managerProfessionalism = 12;

  /// 引退後、育成コーチになるのに要るプロ意識。
  static const int coachProfessionalism = 15;

  /// 引退後、実業家になるのに要る野心。
  static const int entrepreneurAmbition = 14;

  /// 引退後、解説者に呼ばれる知名度の線。
  static const int punditFame = 66;

  /// 最上位の国のクラブが声をかける線（知名度）。
  static const int eliteFame = 68;

  /// 持ち上げる上限。差 34 で頭打ち（強さ35のクラブに 69 の選手で +12）。
  static const double starLiftCap = 16;

  /// **1つのクラブに居続けると、クラブがその選手に合わせて作られていく。**
  ///
  /// 持ち上げの上限が 16 で固定だった頃、移籍を全部断る遊び方は
  /// **20人中19人が無冠**で終わっていた（`balance_sim`）。実測すると、
  /// 総合力74の選手が強さ 38.6 のクラブに居て、その国の首位は 72.9
  /// ——力の差 35 に対して持ち上げは 16 で頭打ちなので、
  /// **どれだけ長く尽くしても、順位は構造的に届かない**（優勝 0.4%）。
  ///
  /// 「1つのクラブを引き上げる」はキャリアものの筋のひとつなので、
  /// 在籍が長いほど上限を上げる。移籍すれば 0 に戻る。
  /// **上限ではなく傾きを動かす。** 上限だけ上げても何も起きなかった
  /// （3位以内 10.6% / 優勝 1.3%）——力の差 34.8 に傾き 0.5 を掛けた 17.4 は
  /// **もともと 16 の上限をほとんど越えていない**ので、頭打ちは効いていなかった。
  /// 背負っている差が大きいほど、在籍年数がよく効く形にする。
  static const int loyaltyLiftFrom = 3;
  static const double loyaltyLiftPerSeason = 0.05;
  static const double loyaltyLiftMax = 0.3;

  /// 在籍が長いほど、持ち上げの傾きが立つ（0.5 → 最大 0.8）。
  static double starLiftFor(int seasonsAtClub) =>
      starLift +
      ((seasonsAtClub - loyaltyLiftFrom + 1) * loyaltyLiftPerSeason).clamp(
        0.0,
        loyaltyLiftMax,
      );

  /// 傾きが立つぶん、頭打ちも上げる。上げないと傾きが届かない。
  static const double loyaltyCapMax = 12;

  static double starLiftCapFor(int seasonsAtClub) =>
      starLiftCap +
      (starLiftFor(seasonsAtClub) - starLift) / loyaltyLiftMax * loyaltyCapMax;

  /// 弱いほうへの下限。クラブより下の選手が先発しても、落とすのはここまで。
  static const double starLiftFloor = 0;

  /// 途中出場なら半分。
  static const double subLiftShare = 0.5;

  /// **味方の得点の見込みを、自分の得点のぶんだけ差し引く割合。**
  ///
  /// 自分の得点は味方の得点に上乗せするので、点を取る選手のクラブだけ
  /// 強くならないよう、試合開始時の味方の得点を割り引いておく。
  /// **割り引くのは、そのポジションが実際に取る点のぶんだけ**
  /// （2026-09-23 に `test/position_sim.dart` で測り直した）。
  /// 以前はファミリーで 前線0.65 / 中盤0.85 / 守備1.0 と置いていて、
  /// 中盤の選手は1試合 0.04点しか取らないのに味方の得点を 15% 削られていた
  /// ——**毎試合 0.18点ぶんクラブが弱かった**。同じ強さのクラブに居ても
  /// リーグ優勝が CM 1.4 / DM 1.2 / WG 1.1 回、CB・GK は 4.0 回だった。
  static double teammateGoalShareFor(Position position) => switch (position) {
    Position.st => 0.62,
    // AM・WG は 2026-12-04 に自分の局面を持ち、取る点が変わった（AM 29→約140）。
    Position.wg => 0.87,
    Position.am => 0.86,
    Position.cm || Position.dm => 0.97,
    Position.sb || Position.cb || Position.gk => 1.0,
  };

  /// **守る選手が出る試合の、試合開始時の失点の割り増し**（2026-11-15）。
  ///
  /// 自陣の局面では、外せば失点が増え（`Exposure`）、前に出て奪う手が
  /// 通れば失点が1つ消える（`preventsGoal`）。測ると消えるほうが多く、
  /// 守る選手のクラブだけ出た試合の失点が 1.01 → 0.84 に減り、
  /// リーグ優勝が 1.0 → 2.4〜3.2回に膨らんだ（`test/concede_sim.dart`）。
  /// 味方の得点を差し引く（[teammateGoalShareFor]）のと同じ形で、
  /// **選択で動くぶんを先に置いておく**。上手く守れば平均より減り、
  /// まずい手を選べば増える。途中出場は局面が少ないので半分。
  static double concedeShareFor(Position position) => switch (position) {
    // 受け身の手（`lingering`）を入れて失点が増えたぶん、2026-11-15 に
    // 1.17 から下げた。GK は自陣の局面しか引かないので、もう一段下げる。
    Position.gk => 1.08,
    Position.cb || Position.sb => 1.08,
    _ => 1.0,
  };

  /// **試合を動かす展開**（局面ではないが、残りの試合の条件を変えるもの）。
  ///
  /// 試合の中でプレイヤーに関わるのは 2〜6 の局面だけで、**そのあいだに
  /// 試合が動いていなかった**。スコアは開始時に決まっていて時間で動くが、
  /// 「11人対10人になった」「相手が引いた」といった、**次の手の条件そのものが
  /// 変わる出来事**が無かった。
  ///
  /// 退場は試合開始時に引いて固定する（`weakFootMoments` と同じ理屈——
  /// 表示のたびに引き直すと、画面に出した成功率と判定がずれる）。
  static const double redCardThemChance = 0.06;
  static const double redCardUsChance = 0.05;
  static const double numbersUpBonus = 0.08;
  static const double numbersDownPenalty = 0.08;

  /// 数的優位・不利が、決まる確率に掛かる倍率。
  static const double numbersUpConversion = 1.2;
  static const double numbersDownConversion = 0.85;

  /// リードされた相手は前に出る。リードした相手は引く。
  /// 得点に繋がる手にだけ効く（無難な手は変わらない）。
  static const double opponentOpenBonus = 0.07;
  static const double opponentShutPenalty = 0.07;

  /// **流れの中の1本。**
  ///
  /// 局面でしか点が入らないので、**1試合に取れる最大得点が局面の数**で
  /// 頭打ちになっていた（ふつうの試合は2局面）。実測で、中盤の選手は
  /// 20年で 1試合2点を**一度も**取らず、守備の選手は**通算0ゴール**だった。
  /// ハットトリックは前線の選手だけのものになっていた。
  ///
  /// ノリが乗っているとき、**この後に入る予定だった味方の得点を、
  /// 自分が決めることがある**。`_claimTeammateGoal` と同じで、
  /// **足すのではなく置き換える**——足すと自分のクラブだけ点が増える。
  /// 0.10 に置いたら ST の通算ゴールが 216 → 314（+45%）に膨らんだ。
  /// **置き換えなので味方の得点は減るが、選手の記録は増える。**
  static const double flowGoalChance = 0.07;

  /// ポジションごとの、流れの中で点に絡む度合い。
  ///
  /// 守備の選手が 0 でないのは**セットプレーの的**になるから。
  /// 実際、20年で1点も取らないセンターバックは football ではない。
  static double flowGoalShareFor(ScenarioFamily family) => switch (family) {
    ScenarioFamily.forward => 1.0,
    ScenarioFamily.midfield => 0.9,
    ScenarioFamily.defence => 0.45,
    ScenarioFamily.goalkeeper => 0.0,
  };

  /// 局面の成否が評価点に与える増減。
  ///
  /// 成功のほうを小さく、失敗のほうを大きくしてある。ここが逆だと、
  /// 手が通るようになった選手の評価点が青天井に上がり、
  /// キャリア平均7.5のような数字になる（実際になっていた）。
  static const double ratingPerSuccess = 0.32;

  static const double ratingPerFailure = -0.4;

  /// **難しい手を通したぶんは重く、難しい手を外したぶんは軽く。**
  ///
  /// 成否を成功率と無関係に一律で採点していたため、**局面プールの
  /// 難しいポジションが構造的に損をしていた**。実測（6キャリアずつ）で、
  /// 選んだ手の成功率は ST 0.649 / WG 0.728 / CM 0.779。ST と WG は
  /// **同じ前線のプールを共有している**のに、ST は自分の一番の能力
  /// （シュート）が効く手＝一番難しい手へ寄り、WG は通る手へ寄る。
  /// 結果として平均評価が ST 7.14 / WG 7.53 と、帯（7.0〜7.4）の
  /// 上下に割れていた。局面データを触ると両方が動くので、
  /// **採点のほうを難易度に合わせる。**
  ///
  /// 基準は [ratingDifficultyPivot]。これより難しい手は成功が重く失敗が軽い。
  /// 振れ幅を [ratingDifficultyLimit] で止めるのは、**外しても損をしない手**を
  /// 作らないため（作れば「常に難しい手を選ぶ」が正解になる）。
  static const double ratingDifficultyPivot = 0.7;
  static const double ratingDifficultySlope = 1.4;
  static const double ratingDifficultyLimit = 0.4;

  static double ratingSuccessWeight(double chance) =>
      (1 + ratingDifficultySlope * (ratingDifficultyPivot - chance)).clamp(
        1 - ratingDifficultyLimit,
        1 + ratingDifficultyLimit,
      );

  static double ratingFailureWeight(double chance) =>
      (1 - ratingDifficultySlope * (ratingDifficultyPivot - chance)).clamp(
        1 - ratingDifficultyLimit,
        1 + ratingDifficultyLimit,
      );
  static const double ratingPerGoal = 0.95;

  /// **アシスト1本の評価。**
  ///
  /// 長く 1.1 だった。だが1本の手の値打ちで見ると、アシストは
  /// 1.1 × 決まる見込み 約0.6 ＝ **0.66**、得点は 0.95 × 0.42 ＝ **0.40** で、
  /// **アシストの手が得点の手より 1.6倍おいしい**。2026-11-15 にここを
  /// 見つけたときは「世界全体を動かすので触っていない」と残した。
  ///
  /// 残した結果が **WG の平均評価 7.44**（64キャリア、2026-11-21）で、
  /// 帯（7.0〜7.4）を上に外れたまま。WG は ST と同じ前線のプールを引くのに、
  /// ST が自分の一番の能力（シュート）で一番難しい手へ寄るのに対し、
  /// WG は通るアシストの手へ寄る。**採点の重み（`ratingSuccessWeight`）では
  /// 届かない**——WG と ST の成功率の差 0.08 では重みが 0.02 しか違わず、
  /// 1試合あたり 0.01 も動かない。効いているのはこの定数のほう。
  ///
  /// **⚠ 2026-11-21 に 1.0 へ下げて測り、戻した。** WG は 7.44 → 7.40 で
  /// 帯に入り、8ポジションが 7.08〜7.40 に収まる。だが全体（200キャリア）が
  /// 動いた——**リーグ優勝 404 → 468回（+15.8%）**、国内カップ 351 → 372回、
  /// 通算ゴール 140.5 → 148.8（+5.9%）、無出場 0.18 → 0.25、限界突破 5 → 9%。
  /// 自動進行がアシストの手から得点の手へ寄るぶん、世界ごと強くなる。
  /// **評価 0.04 のために優勝を 16% 増やすのは釣り合わない。**
  /// 次に触るなら、前線のプールを WG と ST で分ける話になる（局面データの
  /// 量が倍に増えるので、4ファミリーという前提そのものを動かすことになる）。
  static const double ratingPerAssist = 1.1;

  /// 決定機を作ったぶん。ゴール・アシストの手が通れば、決まらなくても付く。
  ///
  /// これが無いと、枠内シュートを GK に止められた手と、無難な横パスが
  /// 同じ +0.32 になり、攻撃の選手だけ評価点が 6.8〜6.9 に沈んでいた
  /// （守備の選手には無失点の項があるのに、攻撃の選手には得点しか無かった）。
  static const double ratingPerChance = 0.08;

  /// 守る側の評価。失点の少なさがそのまま点数になる。
  ///
  /// 得点とアシストしか評価点に乗らなかった頃は、GK のキャリア平均が
  /// 6.39、ストライカーが7.33 だった。評価点は移籍・代表・出場機会の
  /// すべての入口なので、この差はそのまま「GK は上に行けない」になる。
  /// 無失点は守備者にとってのゴールとして扱う。
  static const double cleanSheetBase = 2.4;
  static const double cleanSheetSlope = 0.42;
  static const double cleanSheetMin = -0.6;
  static const double cleanSheetMax = 1.0;

  /// **無失点の功を、どれだけその選手の評価に乗せるか。**
  ///
  /// GK・CB・SB は長く同じ 1.0 だった。だが同じ設定で32キャリアずつ回すと
  /// （`position_sim`）、**GK は通算1ゴールしか取らないのに、CB は 36・
  /// SB は 27 取る**。得点とアシストで稼ぐ道が無いぶんだけ GK の評価は
  /// 低く出て、2026-11-21 の実測で **6.90**——帯（7.0〜7.4）を下に
  /// 外れていた。評価は移籍・代表・出場機会すべての入口なので、
  /// GK の代表が 26.8 で最下位だったのもここから来ている。
  ///
  /// **無失点が守備者にとってのゴールなら、その功はゴールを取れない
  /// 選手にこそ大きく返す。** 守る選手の代表の入口を無失点で測ったのと、
  /// GK の一芸だけ詳細能力で測るのと同じ直し方。
  ///
  /// **DM の 0.2 は二重取りを直した跡**（2026-09-24）。中盤の局面を引くので
  /// 得点も積み（実測で 38G と CM の 34G より多い）、その上で守る選手の
  /// 無失点まで半分受け取っていた。平均評価が 7.61 で帯を上に外れていた。
  static double cleanSheetShareFor(Position position) => switch (position) {
    Position.gk => 1.3,
    Position.cb || Position.sb => 1.0,
    Position.dm => 0.2,
    _ => 0.0,
  };

  /// 能力値の下限・上限。
  static const int minAttribute = 1;
  static const int maxAttribute = 99;

  /// 「超越」の特性が、1つの詳細能力の上限をどれだけ持ち上げるか。
  ///
  /// 上限を超えた値は保存にも乗るので、読むときの丸めは [absoluteMax] で行う。
  static const int ceilingBreak = 10;
  static const int absoluteMax = maxAttribute + ceilingBreak;

  /// ポテンシャルに達したあとも超越の能力が伸び続けるには、ここまで
  /// 来ている必要がある。誰でも無条件に伸び続けると、ポテンシャルの
  /// 意味が4人に1人で消える（実測で代表経験が 57%→64% に膨らんだ）。
  static const int transcendRunway = maxAttribute - ceilingBreak;

  /// GK 以外の選手の GK 能力。保存データに無いときの既定値でもある。
  static const int defaultGoalkeeping = 25;

  /// ポテンシャル（総合力の上限）の範囲。
  static const int potentialMin = 62;

  /// 天才チケットで選べる才能の下限。始まりの総合力より必ず上に置く
  /// （下だと、始めた日から伸びない選手になる）。上限は [maxAttribute]。
  static const int ticketTalentMin = 75;

  /// 天才チケットで選べる特性の数。
  static const int ticketTraits = 3;
  static const int potentialMax = 94;

  /// 成長判定のしきい値。この評価点を超えた試合だけ伸びる可能性がある。
  static const double growthRatingThreshold = 6.5;

  /// 成長のピーク年齢。これを過ぎると伸びにくくなり、衰え始める。
  /// リーグの上に置く強豪の上乗せ。上から3クラブ。
  ///
  /// **等間隔の梯子だと、リーグの上に「手の届かない相手」が居ない。**
  /// 現実のリーグは上の2〜3が抜けていて、残りは団子になっている。
  /// ここを平らにしていたため、中位のクラブに居ても優勝できていた。
  static const List<int> leagueGiants = [9, 6, 3];

  static const int peakAge = 27;
  static const int declineAge = 31;

  /// **衰え始めた年の、1試合あたりの衰えの確率**（2026-11-15）。
  static const double declineChanceBase = 0.45;

  /// 衰え始めてから1年ごとに上がる確率。歳とともに落ちる速さが上がる。
  /// 以前は一定の 0.25 で、31歳から35歳でも総合力が 0.6 しか下がらず、
  /// 「何を守るか」を練習で選んでも守るものが無かった。
  static const double declinePerYear = 0.11;

  /// 衰えの確率の上限。
  static const double declineChanceMax = 1.0;

  /// その年の衰えの確率。
  static double declineChanceFor(int yearsPast) =>
      (declineChanceBase + declinePerYear * yearsPast.clamp(0, 20)).clamp(
        0.0,
        declineChanceMax,
      );

  /// **衰えはどこから来るか。** 走力と身体を、ほかの3倍の重みで引く。
  /// 現実の選手も脚から落ちる。技術と頭は残る。
  static int declineWeightFor(AttributeKey key, {required bool goalkeeper}) =>
      switch (key) {
        AttributeKey.pace || AttributeKey.physical => 3,
        // フィールドの選手は GK の能力が落ちても何も変わらない。
        // そこに当てると衰えが空振りになる（以前は 3/22 が空振りだった）。
        AttributeKey.goalkeeping => goalkeeper ? 3 : 0,
        _ => 1,
      };

  /// 身体の消耗 0〜100。**最近どう踏み込んできたか**を映す。
  ///
  /// 実測（40キャリア×3条件）で、「流す」に上振れが一つも無かった——
  /// ピーク 73.0/74.7/75.1、平均評価 6.91/6.99/6.99、コツ 3%/88%/98%。
  /// 見返りは怪我が年 0.22回減ることだけで、**リスクを避けたことに
  /// 固有の勝ち筋が無かった**。760回ある週の選択が「追い込む」を
  /// 押し続ける作業になっていた。
  ///
  /// 消耗は累積ではなく、その踏み込み方の落ち着き先へ**寄っていく**。
  /// 累積にすると若い頃の1年で残りが決まってしまい、30歳で流し始めても
  /// 何も起きない。寄せる形にすると「若いうちは追い込み、歳を取ったら流す」
  /// がキャリアの形として成立する。
  /// 「普通」で来た選手が実際に落ち着く値。ここが真ん中で、
  /// 衰え始めも重傷の割合も、ここで増減 0 になる。
  ///
  /// 落ち着き先（50）より低いのは、疲れた週に自動休養が踏み込み方を
  /// 「流す」に落とすため。**書いてある落ち着き先ではなく、実際に着く値**で
  /// 真ん中を取らないと、普通に遊んだ選手に代償が付く。
  static const double strainNeutral = 38;

  /// 週ごとに落ち着き先へ寄る速さ。1シーズン（38週）でほぼ着く。
  static const double strainDrift = 0.045;

  /// **ノリ**。その試合で成功を重ねるほど、決まるようになる。
  ///
  /// 実測（24キャリア）で、中身の違う3つの遊び方が同じ結果になっていた——
  /// 最善 74.9/7.07、安全 74.8/7.06、勝負 74.8/7.06。
  /// **失敗の罰はあるのに、上手くやった見返りが無い。**
  /// しかも期待値に従うと中盤の選手が20年で9ゴールしか取らない
  /// （何も読まずに押した選手のほうが36ゴール取る）。
  ///
  /// 効かせるのは**成功率ではなく決まる確率**。成功率に乗せると
  /// 「安全な手をひたすら積む」がさらに強くなるだけで、また一本道になる。
  /// 決定率に乗せると「刻んでノリを作り、勝負どころで決めにいく」という
  /// 試合の中の段取りが生まれる。
  /// **1試合3局面しかないので、段数は2まで。**
  /// 3段にすると、積むのに2局面使って残り1局面でしか使えない
  /// （実測で「刻んでから決める」型が最下位になった: 評価 6.92 / 代表4キャップ）。
  /// 1局面の成功で乗るようにして、初めて段取りが成立する。
  static const int momentumMax = 2;

  /// ノリ1段ごとに、ゴール・アシストが決まる確率が何倍になるか。
  static const double momentumPerStep = 0.5;

  /// 決定機の手（ゴール・アシスト）で成功したときに上がる段数。
  /// 無難な手は1段。難しい手を通したほうが乗る。
  static const int momentumFromChance = 2;

  /// 相手の戦い方と噛み合わない手の重り。慣れ（`adaptationFor`）で消える。
  static const double styleMismatch = 0.08;

  /// 相手の戦い方が空ける場所の上乗せ。慣れでは動かない（弱点は弱点のまま）。
  static const double styleOpening = 0.06;

  /// 大一番の重圧。経験（`composure`）と自信で薄まる。
  static const double bigMatchPressure = 0.10;

  /// **切り札**。構えた個人技が、その手に乗る大きさ。
  ///
  /// 個人技は身に付くと**常に少しだけ**効く飾りだった（実測: 1人あたり2.83個、
  /// 局面の70%に乗って平均 +3.1%）。**誰でも3つ揃い、選ぶ余地も、
  /// 使いどころの判断も無い**。積み上げた技が試合を動かした瞬間が無い。
  ///
  /// 1試合に1回だけ「ここで出す」と構えられるようにして、
  /// 受け身の +3% を**使いどころの判断**にする。
  /// **覚えた技が、その手に噛み合ったときの上乗せ。**
  ///
  /// 0.05 / 0.02 では、実測で個人技の持ち分が増減の 6.0% しか無かった。
  /// **技そのものの手だけを深くする**——同じカテゴリのほうまで上げると、
  /// 「常に少し効く飾り」に戻る（特性で先に踏んだのと同じ）。
  static const double signatureOnDetail = 0.10;

  /// **1段磨くごとに、噛み合った手がどれだけ深くなるか。**
  ///
  /// 25歳を過ぎると伸びる週は 10% を切る（実測: 28〜37歳で 4〜7%）。
  /// 能力では returns が出ない後半に、**技のほうを深くする**ことで
  /// 週の選択に目的を戻す。上限まで磨くと 0.10 → 0.16。
  static const double signaturePerMastery = 0.02;

  /// 伸びなかった週に技が深くなる確率（手応え1回ぶん・伸びしろの余り1.0ぶん）。
  ///
  /// 実際の確率は `polishChance × 手応えの回数 × (1 - その週の伸びる確率)`。
  /// 若いうちは伸びる確率が 1 を超えているので余りが無く、**磨けない**。
  /// 歳を取って伸びなくなるほど、磨けるようになる。
  static const double polishChance = 0.30;

  /// **上のクラブが、強さの差1につき上乗せする年俸の割合。**
  ///
  /// 25歳以降に来る「上のクラブからの話」は、強さの差が平均 +5.5。
  /// 0.02 なら +11%。出来の倍率（`CareerEngine.performanceFactor`）と
  /// 合わせて、残留の更改に負けない水準に置く。
  static const double stepUpPayPerPoint = 0.02;

  /// 上乗せの上限。大きく格上のクラブが青天井に払うと、
  /// 移籍が年俸を吊り上げる装置になる。
  static const double stepUpPayCap = 0.30;

  /// 上乗せが止まる格。自分の総合力 +3 まで（`_roleFor` の「主力」の線）。
  /// それより強いクラブは、主力の値段以上は払わない。
  static const int stepUpStarterMargin = 3;

  /// 自分より強さがこれ以上うえのクラブは、控えとして呼んでいる
  /// （`_roleFor` の「控え」の線、総合力 −10 より下）。
  static const int benchOfferGap = 10;

  /// 控えとして呼ぶクラブの年俸の割り引き。
  static const double benchOfferFactor = 0.75;

  /// **布石が通った後、仕留めの手がどれだけ通りやすくなるか。**
  ///
  /// 実測（`matters_sim`）で、中身の違う3つの遊び方（最善・安全・勝負）が
  /// ほぼ同じ結果になっていた。**ゲーム自身が期待値を計算して画面に
  /// 出しているので、人がエンジンに勝つ余地が構造的に無い。**
  ///
  /// 布石は**その場の見返りがほぼゼロ**なので、1手ぶんしか見ない
  /// 自動進行は選ばない。**2手先に投資できるのは人だけ**——
  /// ここが、情報を隠さずに人が上回れる唯一の隙間。
  static const double comboBonus = 0.20;

  /// 布石の後の仕留めが、どれだけ決まりやすくなるか。
  ///
  /// 成功率だけを上げても「通ったが決まらない」が増えるだけ。
  /// ノリと同じで、**決まる確率のほう**に効かせる。
  static const double comboConversion = 2.0;

  /// 布石から繋がった仕留めが通ったときの、評価点の上乗せ。
  ///
  /// **布石そのものには評価点を付けない。** 付けると無難な手が一律に
  /// 高くなり、自動進行まで布石を積むようになって隙間が消える。
  /// 代わりに**繋がったときにまとめて返す**——実測で、布石を挟むと
  /// 平均評価が 7.22 → 7.10 に薄まり、代表が 35 → 30キャップ落ちていた。
  static const double ratingPerCombo = 0.20;

  /// **布石が通ったときの評価点。**
  ///
  /// 決定機を作ったのと同じ 0.06。布石も「作った」仕事なので、
  /// ここが 0 だと**刻むコストが必ず見返りを上回る**
  /// （`matters_sim` で、繋がったときの返しを倍にしても平均評価は
  /// 7.07 のまま動かなかった。効かないのは返しの薄さではなく、
  /// 布石そのものが無償だったから）。
  ///
  /// **これは `expectedDelta` に入れない。** 入れると自動進行も布石を
  /// 積み始め、人が2手先を読んで上回る隙間がまた消える——それが
  /// 元の問題（中身の違う遊び方が同じ結果になる）だった。
  /// **自動進行は、布石を打たないぶんだけ弱い。それが狙い。**
  static const double ratingPerSetup = 0.06;
  static const double signatureOnKey = 0.02;

  static const double signatureArmedBonus = 0.15;

  /// 構えて外したときの、その試合の残りへの重り。力んだぶん。
  ///
  /// 代償が無いと「乗る局面が来たら必ず構える」が正解になり、
  /// 判断がまた消える。
  static const double signatureMissPenalty = 0.05;

  /// **決定的な仕事**（ゴール・アシスト・守る選手の無失点）が、
  /// 出場機会の判断に足す下駄。
  ///
  /// 平均評価だけがすべての入口だったので、**変動を嫌う＝安全な手が常に正しい**
  /// 形になっていた。点を取る選手が干されない道を、評価点とは別に1本通す。
  static const double decisivePerAct = 0.06;
  static const double decisiveBonusMax = 0.30;

  /// 得点関与だけでも代表に届く線（1試合あたり）。
  ///
  /// 評価点が `callUpRating` に届かなくても、これを超えていれば呼ばれる。
  /// 「6.8だが25ゴール」のシーズンが代表から締め出されるのはおかしい。
  static const double callUpProduction = 0.55;

  /// 代表の「決めているなら呼ばれる」線は、そのポジションの通貨で見る。
  ///
  /// **前線は得点＋アシストを積めるが、GK の通貨は無失点しか無い**。
  /// 実測で無失点は 1試合あたり 0.35 なので、0.55 を一律に要求すると
  /// **GK だけがこの道を永久に使えない**——評価点の1本だけで戦うことになり、
  /// 代表 21.9キャップ（WG は 42.9）だった。そしてキャップが足りないと
  /// 最上位の国の扉（`eliteCaps`）も開かないので、弱いクラブに留まる。
  static double callUpProductionFor(Position position) =>
      position.family == ScenarioFamily.goalkeeper ||
          position.family == ScenarioFamily.defence
      ? 0.35
      : callUpProduction;

  /// 引退させた選手が、次のキャリアの監督・メンターとして現れる確率。
  ///
  /// 1.0 にすると毎回同じ顔が出て、世界が自分の過去だけで埋まる。
  /// 0.1 だと20年遊んで一度も会わない。
  static const double legendCastChance = 0.4;

  /// 性格が、その季に落ち着き先へ1歩寄る確率。
  /// 毎季きっちり動くと、同じ立場の選手が同じ速さで同じ値に着く。
  static const double personalitySettleChance = 0.7;

  /// 消耗が衰え始めを動かす境目。
  ///
  /// **落ち着き先（22/50/86）ではなく、実際に着く値で切る。**
  /// 疲れた週は自動休養が踏み込み方を「流す」に落とすので、
  /// 追い込み続けても消耗は 86 には行かない（実測 56）。
  /// 落ち着き先で境目を引くと、追い込んだ選手に何の代償も付かなかった。
  /// 実測: 流す 22 / 普通 37 / 追い込む 56。
  static const double strainFresh = 26;
  static const double strainEased = 32;
  static const double strainWorn = 46;
  static const double strainBurnt = 54;

  /// 消耗が重傷の割合を動かす傾き。実測の幅（22〜56）で 0.82〜1.20 になる。
  static const double strainSevereSlope = 0.011;

  /// 今週ぶんだけ、落ち着き先へ寄せる。
  static double driftStrain(double now, double target) =>
      (now + (target - now) * strainDrift).clamp(0.0, 100.0);

  /// 消耗が衰え始めの年齢をどれだけ前後させるか。
  ///
  /// 現役年数は 33〜37 で固定なので、**長く走れること**ではなく
  /// **落ちるのが遅いこと**が見返りになる。通算記録とタイトルの機会が増え、
  /// それは殿堂に残る。
  static int declineOffsetForStrain(double strain) {
    if (strain <= strainFresh) return 2;
    if (strain <= strainEased) return 1;
    if (strain >= strainBurnt) return -2;
    if (strain >= strainWorn) return -1;
    return 0;
  }

  /// 消耗が重傷の引きやすさを何倍にするか。
  static double severeFactorForStrain(double strain) =>
      (1 + (strain - strainNeutral) * strainSevereSlope).clamp(0.6, 1.5);

  /// 年齢ごとの伸びやすさ。
  ///
  /// 一律だと、10代でも30代でも同じ速さで伸びる。100シーズン回すと
  /// 25歳で総合力63、引退時でもポテンシャルに届かない選手ばかりになり、
  /// 「若いうちに伸ばす」という判断そのものが無くなっていた。
  static double growthByAge(int age) {
    if (age <= 18) return 2.6;
    if (age <= 21) return 2.2;
    if (age <= 24) return 1.6;
    if (age <= peakAge) return 1.0;
    if (age <= 30) return 0.5;
    return 0.25;
  }

  /// **ポテンシャルまでの余地が、伸びの速さに乗る。**
  ///
  /// 実測（`test/spread_sim.dart`、120キャリア）で、**ピーク総合力の幅
  /// （下位1割〜上位1割）はたった 6**（72〜78）しかなかった。
  /// 開始が幅4、ポテンシャルが幅12あるのに、着く場所は同じになる。
  ///
  /// 原因はポテンシャルの狭さではなく、**そこへ届かないこと**だった:
  ///
  /// | ポテンシャル | ピーク | 残し |
  /// |---|---|---|
  /// | 〜77 | 72.0 | **1.3** |
  /// | 78〜83 | 75.6 | 5.6 |
  /// | 84〜89 | 76.5 | **9.0** |
  /// | 90〜 | 81.0 | **11.0** |
  ///
  /// **上限が高い選手ほど、届いていない。** 伸びの速さが誰でも同じで、
  /// 積める量（年齢で決まる）が先に尽きるため。ポテンシャルを広げても
  /// 上は動かず、**上限は下の選手にしか効いていなかった**。
  ///
  /// 伸びしろのある選手は速く伸びる、という形にする。余地が縮むほど
  /// 遅くなるので、**近づくほど止まる**（誰も上限を突き抜けない）。
  /// 中心は余地15で 1.0。
  static double potentialDrive(int overall, int potential) =>
      (0.55 + (potential - overall) * 0.03).clamp(0.6, 1.5);

  /// **1回の成長で、能力が何段上がるか。**
  ///
  /// 伸びる「確率」のほうは、若いうちに 1.0 を超えて張り付いている
  /// （0.3 × 年齢2.6 × プロ意識1.3 で、掛ける前から 1 を超える）。
  /// **そこに倍率を掛けても何も起きない**——練習の効き 1.25倍が
  /// ピークを +0.4 しか動かさなかったのも、伸びしろの倍率を入れても
  /// 幅が 6 → 5 にしかならなかったのも、これが理由だった。
  /// **速さではなく、量のほうで差を付ける。**
  ///
  /// **才能のある選手は、22歳を過ぎても伸び続ける。**
  /// 実測で、成功率は22歳で着いたあと15年でほとんど動かなかった——
  /// 能力値自体がそこで伸び止まるから。伸びしろを残している選手だけ、
  /// その先も2段ずつ上がる。上限に近づけば余地が縮んで1段に戻るので、
  /// **突き抜けはしない**。
  ///
  /// 若いうちを3段にも上げてみたが、**通算ゴールが +16% に膨らむ割に
  /// 幅は 10 → 11 しか広がらなかった**ので戻した。
  /// 22歳を過ぎても2段ずつ伸びる、ポテンシャルまでの残り。
  static const int growthStepGap = 10;

  static int growthStep(int age, int overall, int potential) {
    if (age <= rapidGrowthAge) return 2;
    return potential - overall >= growthStepGap ? 2 : 1;
  }

  /// 成長を割り戻すときの基準の重み。
  ///
  /// だいたいのポジションで、1カテゴリが総合力に占める割合。
  /// これより集中しているポジション（GK）は伸びを抑え、
  /// 分散しているポジション（CM）は少し上げて、体感を揃える。
  static const double growthShareBaseline = 0.26;

  /// 割り戻しの上下限。ここを外すと、極端なポジションで成長が壊れる。
  static const double growthShareMin = 0.45;
  static const double growthShareMax = 1.3;

  /// ポジションの重みから、成長の倍率を出す。
  static double growthShareFactor(double share) => share <= 0
      ? 1.0
      : (growthShareBaseline / share).clamp(growthShareMin, growthShareMax);

  /// この年齢までは、1回の成長で2つぶん伸びる。
  ///
  /// 確率を上げるだけでは足りず、かといって確率を1に張り付かせると
  /// 練習の選択が意味を失う。若いうちだけ「伸び方が違う」形にする。
  static const int rapidGrowthAge = 21;

  /// 出場評価。直近の平均評価点がこれ未満だと先発から外れる。
  static const double benchThreshold = 6.2;

  /// これ未満だと招集外（ベンチにも入れない）。
  static const double squadThreshold = 5.6;

  /// 直近何試合の評価点で出場可否を判断するか。
  static const int formWindow = 5;

  /// 何試合外れ続けたら、まず途中出場で戻すか。
  ///
  /// 外れた試合には評価点が付かないので、これが無いと窓の中身が
  /// 一生変わらず、一度ベンチに落ちた選手が永久に出られなくなる。
  static const int benchPatience = 3;

  /// 外れている1試合ごとに、評価が甘く見られる量。
  /// 監督の記憶が薄れ、練習での様子が効いてくるぶん。
  static const double benchRecoveryPerMatch = 0.12;

  /// その上限。ここを外すと、干され続けるほど有利になる。
  static const double benchRecoveryMax = 0.7;

  /// 好調でも休まされることがある確率の下限。
  ///
  /// 毎試合フル出場では連戦の重みが出ず、「途中出場」という状態が
  /// ほとんど現れない。疲れているほど休まされやすくする。
  /// 100シーズン回して決めた値。0.04 + 傾き大では、先発が7割を切って
  /// 「たまに先発する選手」になっていた。主力の実感は8割の先発から。
  static const double rotationBase = 0.03;
  static const double rotationPerCondition = 0.003;
  static const double rotationPerFatigue = 0.001;
  static const double rotationMax = 0.22;

  /// 勝点。
  static const int pointsWin = 3;
  static const int pointsDraw = 1;

  /// 移籍オファーが届く最低シーズン平均評価点。
  static const double transferOfferRating = 6.7;

  /// 移籍の話が来るのに要る出場数。`offersFor` と画面が同じ値を読む。
  static const int transferOfferAppearances = 10;

  /// **クラブの器を超えている選手は、評価点が届かなくても声がかかる。**
  ///
  /// 話が来る門（出場10試合・平均評価 `transferOfferRating`）は、
  /// **自動進行の評価（7.2前後）を前提に置いてあった**。手で遊んで
  /// 攻めた手ばかり選ぶと平均 5.84 になり、**門を越えるのは8%のシーズンだけ**
  /// ——「移籍できない」まま20年が終わる（2026-09-23 に測った）。
  /// 現実でも、小さいクラブで所属リーグより明らかに格上の選手には、
  /// 出来が平凡でも話が来る。総合力がクラブの強さをこれだけ超えていて、
  /// 出場も足りていれば、評価点の門を通す。
  static const int transferOutgrownGap = 6;

  /// **契約が残っていても、上のクラブは移籍金を払って獲りに来る。**
  ///
  /// アプリと同じ手順（自動で進める → シーズン終了）をなぞって測ると、
  /// 移籍の話が出るのは 33% のシーズンで、**話が来なかった季の約9割を
  /// 止めていたのは契約年数**だった（戦い方を変えても比率は動かない）。
  /// 長い契約を1度結ぶと、そこから10季動けないことがある。
  ///
  /// そこで契約は「動けない壁」ではなく「移籍先の幅」にする。
  /// 契約が残っている間に動かせるのは、**今より[transferUnderContractStep]
  /// 強いクラブが、[transferUnderContractRating] を超える出来に対して**
  /// 移籍金を積んだときだけ。横移動も格下への移籍もできない。
  /// 短い契約は行き先を選べるが、放り出される危険も同じだけ近い。
  static const double transferUnderContractRating = 7.0;

  /// 契約中に動かせる相手の強さの差。
  static const int transferUnderContractStep = 3;

  /// **能力値1点が、局面の成功率をどれだけ動かすか。**
  ///
  /// `Ranking.chanceGainPercent` が画面に出す「能力+1 = 成功率 +◯%」も
  /// ここから出す。**表示用に別の式を書かない。**
  ///
  /// 実測（`test/chance_sim.dart`）では 0.009 でも 19歳→28歳で
  /// 地力が +22% 動いていて、式の傾きが足りないわけではなかった。
  /// それでも上げたのは、**1週間に伸びる1点が +0.9% で、画面の丸めに
  /// 埋もれる**から。育てたことが試合の数字に出る瞬間を作るための幅。
  static const double attributeChanceSlope = 0.012;

  /// 相手の強さが成功率に与える傾き。
  ///
  /// これが無いと、3部でも1部でも同じ手が同じ確率で通り、
  /// 上のリーグへ移る意味が「年俸が上がる」だけになる。
  ///
  /// **浅すぎた。** `test/chance_sim.dart` で 24キャリアぶんの局面を
  /// 年齢で束ねて測ると、**22歳で成功率 78% に着き、そこから15年で +6%**
  /// しか動かなかった（18歳 40% → 22歳 78% → 28歳 84%）。
  /// 能力の効き（0.9%/点）が弱いのではなく、**効き切ってしまう**のが問題で、
  /// キャリアの8割が「何を伸ばしても数字が変わらない」時間になっていた。
  ///
  /// 原因は世界の側が育たないこと。局面の難易度は 30〜80 で止まっているのに
  /// 選ぶ手の能力は 95 まで行き、相手の格は平均 −3.0% しか引いていなかった。
  /// 傾きを深くして、**上のリーグへ行くほど同じ手が通らなくなる**ようにする。
  /// 基準は測った値（18歳の頃に当たる相手＝52）に合わせて下げる——
  /// 60 のままで傾きだけ立てると、**駆け出しの頃が今より楽になる**
  /// （傾きを立てると、格下と当たる若手ほど得をするため。56 で実測 45.0%、
  /// 変更前は 40.3% だった）。52 なら 18歳の成功率は元のままで、
  /// 上へ行ったぶんだけが引かれる。
  static const int opponentBaseline = 52;
  static const double opponentChanceSlope = 0.008;

  /// 選手の総合力と評価点から、移籍先クラブの強さの上限を決める係数。
  static const double transferReachFactor = 1.08;

  /// **名前は値段になる。**
  ///
  /// 知名度（`Person.fameFor`）には 代表・大陸カップ・世界大会・ゴール・
  /// リーグの格・特性（華がある ×1.4／生まれながらの主役 ×2.0）が
  /// 全部集まってくるのに、**効いていたのは愛称と引退後の道だけ**だった。
  /// 移籍にも年俸にも一切返らないので、知名度を上げる特性も出来事も飾りになる。
  ///
  /// 同じ実力でも、名の知れた選手のほうが高く売れ、上のクラブから声がかかる。
  /// 知名度は0〜100なので、値札は最大 ×1.3、届く強さは最大 +1.5。
  ///
  /// **届く先のほうは効きすぎる。** 最初 0.03 に置いたら、200キャリアで
  /// リーグ優勝が 252 → 335回（+33%）、無出場シーズンが 0.29 → 0.60 に
  /// なった——名前で身の丈より上のクラブへ行き、そこで登録から外れる。
  /// 値札と違って、ここは**世界の側**を動かしてしまう。
  static const double fameValue = 0.003;
  static const double fameReach = 0.015;

  /// **スポンサー料が急に大きくなる知名度。**
  ///
  /// ここを超えたぶんだけ、`endorsementPerFame` を重ねて払う。
  /// 線形のままだと知名度の差が年俸に埋もれて、「名前を売る」が
  /// 金でも負ける選択肢になっていた。
  static const int fameEndorsement = 60;

  /// 線を超えた知名度1あたりの上乗せ（万円/季）。
  ///
  /// 60 だと「名前を売る」の貯蓄が 82665 で、まだ絞る（83940）に負けていた。
  /// 75 で追い越す。**金だけは一番入る**が、伸びも出場もタイトルも落ちる
  /// ——という形にして初めて、選ぶ理由のある選択肢になる。
  static const int endorsementPerFame = 75;

  /// 2部でこの順位以内なら昇格。
  static const int promotionPlaces = 2;

  /// 1部でこの順位以下なら降格（20クラブ中）。
  static const int relegationFrom = 18;

  /// 昇格・降格したクラブの強さの補正。同じクラブでも上のリーグでは相対的に弱い。
  static const int promotionStrengthBonus = 6;

  /// 他のクラブの浮き沈み（2.0）。1季に何もしなくても動く幅と、
  /// 順位が見込みから外れたぶんの返り（リーグの端から端まで外れたとき）。
  static const double clubDrift = 2;
  static const double clubFormDrift = 5;

  /// クラブとの近さ（2.0）。季・試合・得点や無失点・優勝・残った回数を足す。
  /// 能力にも判定にも効かない。**場面が起きる早さだけを決める。**
  static const double bondPerSeason = 4;
  static const double bondPerGame = 0.1;
  static const double bondPerContribution = 0.1;
  static const double bondPerTitle = 3;
  static const double bondPerStay = 4;

  /// 小さいクラブほど早い（強さ60で等倍）。
  static double bondSizeFactor(int strength) =>
      (1.6 - strength / 100).clamp(0.75, 1.25);

  /// 横断幕・応援歌・街の壁画・永久欠番・銅像の線。
  static const double bannerBond = 30;
  static const double chantBond = 57;
  static const double stayBond = 80;
  static const double numberBond = 120;
  static const double statueBond = 245;

  /// 記念試合。
  static const int testimonialGames = 300;

  /// 「大きなクラブ」の線。今のクラブとの差か、それ自体の強さ。
  static const int bigOfferGap = 4;
  static const int bigClubStrength = 78;

  /// この年齢から、古巣が「最後の1年」に呼ぶことがある。
  static const int lastDanceAge = 31;

  /// この年齢からシーズン終了時に引退を選べる。
  static const int retirementOptionalAge = 33;

  /// この年齢でシーズンを終えたら引退する。
  static const int retirementForcedAge = 37;

  /// 成長判定で、その試合に成功した手の能力が選ばれる確率。
  /// 残りは無作為。プレースタイルが選手を形作るが、偏りすぎない。
  static const double growthFocusChance = 0.7;

  /// コンディション（0〜100）。
  static const int conditionMax = 100;

  /// 1試合で消耗するコンディション。
  static const int matchConditionCost = 12;

  /// 休養（完全オフ）で抜ける累積疲労。リカバリーでは抜けない。
  ///
  /// 無いと、休養はリカバリー（戻りが大きく怪我も減る）の下位互換だった。
  /// コンディションを戻すならリカバリー、溜まった疲労を抜くなら休養、と分ける。
  static const int restFatigueRelief = 3;

  // 練習の消耗と休養の回復は `TrainingMenu` が種類ごとに持っている
  // （`conditionCost` / `recovery`）。ここに一律の数を置いていたが、
  // メニューを足した時点で読まれなくなっていた。

  /// コンディションが成功率に効く傾き。基準値からの差 × 傾き。
  /// 100 なら +6%、20 なら −6%。疲れたまま練習し続けると試合で払う。
  static const int conditionBaseline = 60;
  static const double conditionChanceSlope = 0.0015;

  /// 終盤の消耗。ここから足が止まりはじめる（分）。
  ///
  /// 局面の時間は表示・特性・展開の差し替えには効いていたのに、
  /// **成功率そのものには入っていなかった**。累積疲労もローテーションと
  /// 怪我にしか効いておらず、試合の中では何も起きなかった。
  static const int lateFatigueFrom = 70;

  /// 90分時点の落ち込み（スタミナが基準どおりのとき）。
  static const double lateFatigueBase = 0.05;

  /// スタミナ1あたり、落ち込みがどれだけ小さくなるか。
  ///
  /// スタミナはこれまで「フィジカルの平均に混ざる数字」でしかなかった。
  /// ここで初めて、鍛える理由が試合の中に出る。
  static const double lateFatiguePerStamina = 0.0015;

  /// 累積疲労1あたり、落ち込みがどれだけ大きくなるか。
  ///
  /// 休養・リカバリー・ローテーションが、試合の終盤で初めて手触りになる。
  static const double lateFatiguePerFatigue = 0.0006;

  /// 落ち込みの上限。ここを超えると終盤が理不尽になる。
  static const double lateFatigueMax = 0.20;

  /// 伸びるはずだった1回ぶんが、何点の経験点になるか。
  ///
  /// 値段（`experienceCost`）の平均とここが釣り合っていないと、
  /// 自分で振るだけで成長速度が変わってしまう。実測で揃えてある。
  static const int pointsPerGrowth = 4;

  /// 詳細能力を1上げるのに要る経験点。
  ///
  /// 上に行くほど高い。**平らにすると、一番得意なところに全部注ぐのが
  /// 常に正解になる**。高いところを押し上げるか、安いうちに穴を埋めるか、
  /// が毎回の判断になる幅に置く。
  static int experienceCost(int value) =>
      2 + (value < 45 ? 0 : value - 45) ~/ 9;

  /// 練習で能力が1伸びる確率（ポテンシャルに達していなければ）。
  static const double trainingGrowthChance = 0.3;

  /// 週の手応えが、コンディションでどれだけ動くか。
  ///
  /// 元気なら深く入れるし、疲れていれば空回りする。
  /// これが無いと「追い込む」を毎週押すのが最適解になる。
  static const double trainingGreatPerCondition = 0.0018;
  static const double trainingFlatPerCondition = 0.0045;

  /// プロ意識が、手応えにどれだけ効くか。
  static const double trainingGreatPerPro = 0.006;

  /// 手応えの出方の上下限。運の要素を残すため、0や1には振り切らせない。
  static const double trainingGreatMax = 0.72;
  static const double trainingFlatMax = 0.70;

  /// PK戦で勝つ確率。
  ///
  /// **能力ではほとんど決まらない**のが現実に近い。ここを実力差で決めると、
  /// 一発勝負の意味が消える（格上が必ず勝つなら、それはリーグ戦と同じ）。
  static const double shootoutBase = 0.5;

  /// カップ戦の早いラウンドで、起用に乗る下駄。
  ///
  /// 現実の早いラウンドは控えと若手が出る場。普段出られない選手にも回る。
  static const double cupRotationBonus = 0.45;

  /// 主力がカップの早いラウンドで休まされる確率。
  ///
  /// 0 にするとカップが「主力の試合数が増えるだけ」の装置になり、
  /// 若手が出る場という現実の構図が消える。
  static const double cupRestChance = 0.35;

  /// 休まされる線。これより上の見込みなら主力とみなす。
  static const double cupRestFrom = 0.4;

  /// 監督の信頼がこれを下回ると「構想外」。ベンチにも入れなくなる。
  ///
  /// **取り返しのつかないところが、このゲームには怪我しか無かった。**
  /// 信頼は下がっても、出れば評価点で戻せる。出られなくなって初めて、
  /// 積み上げてきた選択に値段が付く。
  /// 戻る道はある（監督が代わる・移籍する・出来事で歩み寄る）が、
  /// 「評価点で戻す」道だけは閉じている。出られないのだから。
  ///
  /// **12 では、落ちる穴が埋まっていた**（2026-09-24 に測り直し）。
  /// 入れた当初は15%のキャリアが一度は落ちていたが、実測では
  /// 3〜8% まで下がっていた（`test/recover_sim.dart`、120キャリア）。
  /// 一方で警告の線（`trustWarning` 28）は 20〜48% のキャリアで割っている
  /// ——**警告ばかり出て、落ちない**。警告が空砲になると、警告そのものが
  /// 読まれなくなる。18 なら警告と落下のあいだが 10 に縮まる。
  static const int frozenOutTrust = 18;

  // ---- 落ちてから戻るまで（2026-12-04、1.3.0 の B） ----

  /// 市場が悪い季を覚える季数（今季を含む）。
  static const int stainSeasons = 2;

  /// 30歳からは長く覚える。歳を取るほど、悪い季は取り返しにくい。
  static const int stainSeasonsLong = 3;
  static const int stainLongAge = 30;

  /// 悪い季1つで、声がかかる先がいくつ下がるか（総合力の物差し）。
  static const int stainReach = 3;
  static const int stainReachMax = 8;

  /// 悪い季1つで、年俸がどれだけ低く出るか。
  static const double stainSalary = 0.08;

  /// 「低い評価」の季の線（出場が [transferOfferAppearances] 以上のときだけ）。
  static const double stainRating = 6.5;

  /// **逃げるように来た選手**（構想外・登録外のまま移った）を迎える
  /// 新しい監督の信頼。ふつうは 50 から始まる。
  static const int fledTrust = 40;

  /// 格下へ移る道を選んだときの、新しい監督の信頼。向こうが欲しがった選手。
  static const int comebackDropTrust = 58;

  /// 格下へ移る道の年俸の倍率。
  static const double comebackDropSalary = 0.85;

  /// 残って課題をこなす道で、毎節戻る監督の信頼と、削れる気持ち。
  static const int comebackStayTrust = 2;
  static const int comebackStayMorale = -2;

  // ---- 役割の打診（2026-12-04、1.3.0 の A-3） ----

  /// 切り札の打診が来る歳。
  static const int superSubAge = 29;

  /// 打診を見るのは、リーグ戦をこの数こなしてから（直近の窓の長さ）。
  static const int superSubWindow = 8;

  /// 直近の窓で、出られる状態だった試合のうち先発がこの数以下なら
  /// 「出場が減った」。怪我と出場停止の試合は数えない（測ったら、
  /// 怪我明けの季に打診が来て、1キャリアに4.5回も来ていた）。
  static const int superSubStarts = 2;

  /// 窓の中で、出られる状態だった試合がこの数に届かなければ見ない。
  static const int superSubAvailable = 6;

  /// 切り札は1試合で局面を1つ多く引く（途中出場の1つ → 2つ）。
  /// 「入って試合を変える」役なので、出番の中身を厚くする。
  static const int superSubExtraScenarios = 1;

  /// 切り札の身体は、出る時間が短いぶん衰えが遅い（衰え始めが1年遅れる）。
  static const int superSubDeclineYears = 1;

  /// 受けたとき・断ったときの監督の信頼。
  static const int superSubAcceptTrust = 8;
  static const int superSubDeclineTrust = -8;

  /// これを下回ったら、構想外が近いことを画面で知らせる。
  ///
  /// 予告なしに落とすと、理不尽になる。落ちる前に必ず見えていること。
  static const int trustWarning = 28;

  /// ここを超えたら、疲労を警告として出す。`Fatigue.label` の段と揃える。
  static const int fatigueWarning = 70;

  /// 1週あたりの怪我の確率が、これを超えたら赤く出す。
  /// 「今の状態」の目盛りに引く線も同じ数字から出す。
  static const double injuryWarnChance = 0.05;

  /// 溜まった疲労が、重傷の割合に与える傾き。
  ///
  /// 数だけ増えて軽傷ばかりなら、無理を通すのはまだ得な賭けになる。
  /// 限界で走り続けた選手が壊れるのは、重いほうの怪我。
  static const double severePerFatigue = 0.0008;

  /// 疲労で増えた重傷の割合の上限。
  static const double severeShareMax = 0.13;

  /// ピッチの外で能力が伸びる出来事に、必ず乗る疲労。
  ///
  /// これが無いと、出来事の頻度がそのまま「強さ」になる。
  static const int eventTrainFatigue = 2;

  /// ここを下回ると「身体が落ちている」出来事が出る。
  static const int lowConditionForEvents = 62;

  /// メンターに付いた週に、プロ意識が1上がる確率。
  ///
  /// 毎週上がると、性格が「積むだけの数字」になる。ゆっくりしか動かさない。
  static const double mentorProfessionalismChance = 0.12;

  /// 一緒に組んだ相手との関係が、その週にどれだけ動くか。
  static const int companionSynergyGain = 2;
  static const int companionTeammatesGain = 1;

  /// 居残り練習で余分に減るコンディション。
  static const int drillConditionCost = 6;

  /// 居残り練習でセットプレーの精度が1上がる確率（上に行くほど鈍る）。
  static const double drillGrowthChance = 0.55;

  /// キッカーを任されている選手に、1試合でセットプレーの好機が回る確率。
  static const double deadBallChanceStart = 0.22;
  static const double deadBallChanceSub = 0.09;

  /// 1試合のうち、逆足で対応することになる局面の割合。
  ///
  /// 中央の役割はこの値。サイドに立つ選手は、利き足と同じ側なら
  /// 外を向いたまま蹴れるので減り、逆サイドなら増える。
  static const double weakFootMomentChance = 0.25;
  static const double weakFootMomentOnSide = 0.16;
  static const double weakFootMomentInverted = 0.38;

  /// 逆サイドに立つ選手が、内へ切り込んで利き足で打てるぶんの上乗せ。
  ///
  /// 逆足の局面が増えるだけだと、逆サイドはただの罰になる。
  /// 実際のサッカーで逆足のウイングが置かれる理由をそのまま効かせる。
  static const double invertedShootingBonus = 0.04;

  /// 逆足練習で精度が1段上がる確率。反復するしかない。
  static const double weakFootGrowthChance = 0.12;

  /// 個人技を覚える確率（条件を満たした週）。
  static const double signatureChance = 0.06;

  /// **狙っている技を掴む確率。**
  ///
  /// 狙わなければこれまでどおり（`signatureChance`）。狙えば速いが、
  /// **能力が届いていなければ何も起きない**——狙いは「どれになるか」と
  /// 「その速さ」を変えるだけで、積み上げの代わりにはならない。
  static const double signatureAimChance = 0.20;

  /// 停滞期のあいだ、成長の確率に掛かる倍率。
  static const double plateauGrowthFactor = 0.25;

  /// 限界突破が起きる確率と、上がるポテンシャル。
  /// 限界を超えるのに要る「大成功した週」の数。
  ///
  /// 追い込み続けた選手だけが上限を破る。ここを通さないと、週の選択は
  /// ピークに着く速さを変えるだけで、届く高さは変わらない。
  static const int breakthroughGreatWeeks = 24;

  static const double breakthroughChance = 0.25;

  /// 限界突破が起きうるのは、ピーク年齢から何年後までか。
  ///
  /// **上限に届く歳と連動する数字**。ポテンシャルの幅を広げたとき、
  /// ここを 2 のままにしていたので**限界突破が黙って死んだ**。
  static const int breakthroughAgeGrace = 5;

  /// 限界突破に要るプロ意識。
  ///
  /// **性格の幅と連動する数字**。生まれ持った値は 5〜15で、
  /// 実測の平均は 10.8——固定で 14 を要求していた頃は
  /// 上位の尾だけが通る門になっていた。
  static const int breakthroughProfessionalism = 12;
  static const int breakthroughGain = 3;

  /// 上乗せ要求が通る確率 = 基本 + 交渉力 × 係数 + 成績の補正。
  static const double negotiationBase = 0.25;
  static const double negotiationPerSkill = 0.09;

  /// 上乗せの倍率。
  static const double negotiationRaise = 1.2;

  /// 上乗せに失敗したとき、オファーが撤回される確率。
  static const double withdrawChanceOnFail = 0.5;

  /// 警告が溜まって出場停止になる枚数。
  ///
  /// 実際のリーグと同じで、シーズンをまたぐと消える。
  static const int yellowCardsForBan = 5;

  /// 累積警告での出場停止の試合数。
  static const int banForYellows = 1;

  /// 退場での出場停止の試合数。
  static const int banForRedCard = 2;

  /// 荒い手が失敗したときに、カードが出る確率の基準。
  ///
  /// 選択肢ごとの `foul` に掛かる。気性が荒いほど上がる。
  static const double cardChanceBase = 1.0;

  /// 気性（10が普通）がカードの出やすさに効く傾き。
  static const double cardPerTemper = 0.05;

  /// 失点を1つ止めたときの評価点。守備の選手ほど、無失点が効く。
  ///
  /// 自動で進めるときに、止めるための反則を「安いだけの手」とも
  /// 「損なだけの手」とも見ないようにするための重み。
  static const double ratingPerGoalPrevented = 0.6;

  /// **前に出て奪い、この後の失点を1つ消したときの評価点**（2026-11-15）。
  ///
  /// 止めるための反則（[ratingPerGoalPrevented]）と同じ 0.6 を払ったら、
  /// 守る選手の平均評価が +0.15、リーグ優勝が 1.0 → 2.5回に膨らんだ。
  /// 反則は必ず警告を払うが、奪う手は通れば何も払わない。そのぶん軽くする。
  static const double ratingPerStop = 0.3;

  /// **手を外して、そのまま失点したときの評価点**（2026-11-15）。
  /// 止めたとき（[ratingPerGoalPrevented]）と同じ大きさで裏返す。
  /// 片方だけだと、自動進行がどちらかの手に倒れる。
  static const double ratingPerGoalCaused = -0.6;

  /// **受け身の手が通っても、続いた攻撃で失点する確率**（2026-11-15）。
  /// 外したときのシュート（[concedeOnShot]）より低く置く——通ったのに
  /// 外したより危ないなら、受け身の手を選ぶ理由が無くなる。
  static const double concedeOnLinger = 0.08;

  /// **受け身の手が通ったときの評価の重み**（2026-11-15）。
  /// 遅らせた・構えた・蹴り返したは、止めたのとは違う。通りやすさだけで
  /// 決まる並びを、ここで初めて崩す（失点の確率を足しただけでは、
  /// 見積もりが 0.02 しか動かず、どの局面の答えも変わらなかった）。
  static const double lingerSuccessFactor = 0.7;

  /// 受け身の手が通ったあと、続いた攻撃で失点したときの評価点。
  /// 手そのものは通っているので、外して失点したときの半分。
  static const double ratingPerLingerGoal = -0.3;

  /// 外してシュートを打たれたとき、それが決まる確率。
  static const double concedeOnShot = 0.12;

  /// 外して決定機を与えたとき、それが決まる確率。
  static const double concedeOnChance = 0.3;

  /// PK を与えた・止められなかったとき、それが決まる確率。
  static const double concedeOnPenalty = 0.75;

  /// 警告を受けた試合の評価点への響き。退場はその倍。
  static const double ratingPerYellow = -0.35;
  static const double ratingPerRedCard = -1.2;

  /// 1試合あたりの負傷確率の基準。コンディションと年齢で増減する。
  ///
  /// 100シーズン回して決めた値。0.045 だと1シーズンに2.7回離脱し、
  /// 38節のうち14節を棒に振っていた。実際の選手は年1〜2回で、
  /// 休むのは5〜8試合ぶん。
  static const double injuryBaseChance = 0.011;

  /// 練習1回あたりの負傷確率。試合より低いが、疲れていると効いてくる。
  static const double injuryTrainingChance = 0.008;

  /// 重傷になる確率。能力とポテンシャルを恒久的に削るので、稀に保つ。
  static const double severeInjuryShare = 0.05;

  /// コンディションが基準を下回るほど怪我しやすくなる傾き。
  static const double injuryConditionSlope = 0.0009;

  /// この年齢を超えると、1歳ごとに怪我しやすくなる。
  static const int injuryAgeFrom = 29;
  static const double injuryPerAgeYear = 0.004;

  /// 重傷で落ちる能力値とポテンシャル。
  static const int severeInjuryAttributeLoss = 3;
  static const int severeInjuryPotentialLoss = 2;

  // 復帰直後のコンディションは `RehabPlan.conditionOnReturn` が持っている
  // （戻し方を選べるようにした時点で、一律の数は読まれなくなった）。

  /// キャプテンの試合ごとの評価点への上乗せ。
  static const double captainRatingBonus = 0.1;

  /// 復帰してから、再発の危険が高い試合数。
  ///
  /// **重い怪我ほど、戻ってからが長く危ない。**
  ///
  /// 一律3試合だった頃、`RehabPlan.relapseFactor` は 38節のうち
  /// 3試合、**8%の判定にしか掛からなかった**。実測（48キャリアずつ）で
  /// 慎重（0.45）の怪我は 1.08、標準（1.0）は 1.06 と**逆に多い**——
  /// 「再発しにくい」と書いてある側に、再発しにくい仕組みが届いていなかった。
  ///
  /// 残り試合数ではなく重さで決める。`Injury.matchesOut` は毎節減るので、
  /// 復帰した時点では必ず 1 になっていて、元の長さはどこにも残っていない。
  static const int rehabWatchMatches = 3;

  /// **窓が狭すぎると、戻し方は選択にならない。** 一律3試合だった頃、
  /// 復帰直後は1キャリアの週の **10.0%** しかなく、そこへ 0.45 を掛けても
  /// 怪我の総数は 2〜3% しか動かなかった（48キャリアずつで 1.13 / 1.14 / 1.12）。
  /// 重傷なら半季ぶん危ない、という長さにして初めて選択になる。
  static int rehabWatchFor(InjurySeverity severity) => switch (severity) {
    InjurySeverity.light => 4,
    InjurySeverity.moderate => 10,
    InjurySeverity.severe => 19,
  };

  /// 代表に招集される最低総合力。
  ///
  /// 72 だと、普通に育てた選手のほぼ全員（94%）が代表に入っていた。
  /// 代表は「選ばれること自体が到達点」なので、ここは上位だけに保つ。
  static const int callUpOverall = 77;

  /// **代表の線は、その国の格で動く。**
  ///
  /// 以前は国に関係なく 77 で一定だった。すると複数の国籍を持つ選手にとって
  /// **格の高い国を選ぶのが常に正解**になる——ワールドカップの勝ち上がりだけが
  /// 国で変わり、選ばれやすさは同じだったから。
  ///
  /// 小さい国を選べば呼ばれやすく、その代わり世界大会では勝ち上がれない。
  /// 強い国を選べば呼ばれにくく、入れれば世界を獲る目がある。
  /// 3 にすると最上位の国の線が 83 になり、**代表経験が 86% → 73% まで落ちた**
  /// （平均のピーク総合力が 77 なので、上位1割しか呼ばれない）。
  /// 2 にすると 81〜73 の幅に収まる。
  static const int callUpPrestigeStep = 2;

  /// その国の代表に呼ばれる最低総合力。[position] を渡すと、
  /// そのポジションの緩め（`callUpPositionRelief`）も引く。
  static int callUpLineFor(int prestige, [Position? position]) =>
      callUpOverall +
      (prestige - 3) * callUpPrestigeStep -
      (position == null ? 0 : callUpPositionRelief(position));

  /// **WG だけ、代表の総合力の線を下げる**（1.4.0、2026-12-19）。
  ///
  /// 1.3.0 で WG に自分の局面を持たせたあと、代表が 8ポジションで最下位
  /// （`position_sim` 25.3、他は 30.6〜35.1）になった。関門ごとに数えると
  /// （23歳以上の週）、**総合力が線に届く週が WG 58%・AM 72%・ST 66%**で、
  /// 平均の総合力は AM と同じ（73.9 対 74.1）なのに線を越える週が少ない。
  /// 評価点と得点関与の関門は、線を越えた週の中ではほぼ同じ割合で通る。
  /// 走力に重みが寄った WG は、他の能力で一芸の緩めにも届きにくい（83% 対 90%）。
  /// 世界（他の選手・クラブ）は動かさず、WG の入口だけを開ける。
  static int callUpPositionRelief(Position position) =>
      position == Position.wg ? wgCallUpRelief : 0;

  static const int wgCallUpRelief = 2;

  /// 代表に招集される最低の直近平均評価点。
  static const double callUpRating = 6.9;

  /// 代表戦の前に必要な出場試合数（実績が無いと選ばれない）。
  static const int callUpMinAppearances = 5;

  /// この年齢以下で始めると、育成年代（一番下の部）から始まる。
  static const int youthAge = 17;

  /// ローンに出せる上限の年齢。伸びしろへの投資なので、若手だけ。
  static const int loanMaxAge = 23;

  /// この先発回数に届かない若手には、ローンの話が来る。
  ///
  /// 「出場が少ない」で見ていた頃は、途中出場でも数だけは並ぶので、
  /// ベンチ要員がローンの対象から外れていた。見るべきは先発の数。
  static const int loanStartsThreshold = 12;

  /// 契約年数の範囲。
  static const int contractYearsMin = 2;
  static const int contractYearsMax = 4;

  /// 監督の求める形に沿った手・逆らった手が、1試合で信頼を動かす量。
  ///
  /// 監督は `fitFor` で**能力値だけ**を見ていた。つまり「あなたの数字」を
  /// 採点する装置で、あなたが何を選んだかは見ていなかった。
  /// 1試合3局面なので、全部沿えば +1、全部逆らえば -1 くらいに収める。
  /// 大きくすると、型（identity）を通す遊び方が単に損になる。
  static const double trustPerTacticFit = 0.34;

  /// 要求の厳しい監督ほど、選択の善し悪しが強く響く。
  static const double trustPerDemand = 0.12;

  /// 自動で進めるとき、監督の求める形をどれだけ重く見るか。
  ///
  /// 入れないと、自動進行は監督を無視し続けて信頼を失う（実測で
  /// 代表経験が 58%→51% に落ちた）。人が押す「区切りまで」も同じ道を通るので、
  /// これが無いと自動進行そのものが罠になる。
  /// 明らかに良い手を覆すほどではない重さにする。
  static const double tacticPickBonus = 0.06;

  /// 大陸カップに出た年の年俸倍率。
  static const double continentalSalaryBonus = 1.1;

  /// 目標を達成したときの年俸倍率。達成できなかったときの倍率。
  static const double objectiveMetSalaryFactor = 1.15;
  static const double objectiveMissedSalaryFactor = 0.9;

  // ---------------------------------------------------------------
  // 関わった人の続き（`Acquaintances` / 2026-11-22）
  // ---------------------------------------------------------------

  /// 覚えておく人数。超えたら引退した人から、古い順に忘れる。
  /// 1季に最大3人覚えるので、19季で57人——全員は持たない。
  static const int acquaintanceKeep = 30;

  /// 1季に記事にする続きの数。**全部書くとどれも記事に見えなくなる**
  /// （見出しの `sameKindGap` と同じ理屈）。
  static const int acquaintanceNewsPerSeason = 3;

  /// 引退を考え始める歳と、必ず引退する歳（自分と同じ線）。
  static const int acquaintanceRetireFrom = 33;
  static const int acquaintanceRetireAt = 37;

  /// クラブの強さをこれだけ上回ると、上のクラブへ動き出す。
  static const int acquaintanceMoveUpGap = 5;

  /// これだけ下回ると、下のクラブへ出される。
  static const int acquaintanceMoveDownGap = 12;

  /// 得点王レースの相手を覚えるのは、自分がこれだけ点を取った季だけ。
  static const int acquaintanceScorerGoals = 5;

  // ---- 始まりの物語（2.0）。効くのは主に最初の1年。

  /// 町クラブの星は出番をもらいやすく、強豪の控えはもらいにくい。
  static const double originAppearance = 0.08;

  /// 強豪の控えが、途中からしか出られない最初の節数。
  static const int originBenchMatches = 5;

  /// 有名選手の子がたたかれる評価点と、削れる気持ち。
  static const double originHarshRating = 6.0;
  static const int originHarshMorale = -2;

  static const int originFameLow = 2;
  static const int originFameMid = 20;
  static const int originFameHigh = 30;
  static const int originLowTrust = 40;
  static const int originStranger = 30;
  static const int originFragileMatches = 12;
  static const int originSynergy = 30;

  /// 最初の目標の線。
  static const int originNoticeGames = 15;
  static const double originNoticeRating = 7.0;
  static const double originRevengeRating = 7.5;
  static const int originFriends = 50;
  static const int originHealthyGames = 20;

  /// 最初の目標を果たしたときの、気持ちと知名度。
  static const int originGoalMorale = 6;
  static const int originGoalFame = 3;

  // ---- 同期の20年（2.0）

  static const int rivalCapsFrom = 74;
  static const double rivalOvertakeChance = 0.8;
  static const double rivalInjuryChance = 0.2;

  /// 同期の居るクラブから話が来る歳と、届くクラブの強さの差。
  static const int rivalOfferFrom = 30;
  static const int rivalOfferUntil = 32;
  static const int rivalOfferGap = 5;

  /// 決勝の延長（2.0 の J）。足の重さと、終わってからのけがの確率。
  static const int overtimeScenarios = 2;
  static const double overtimeFatigue = 0.04;
  static const double overtimeInjuryChance = 0.06;

  /// ハーフタイムに選んだことが、後半の成功率をどれだけ動かすか。
  /// どれを選んでも、上がる手と下がる手がある（位置の相談は通るかどうか）。
  static const double halfTimeUp = 0.04;
  static const double halfTimeDown = 0.03;
  static const double halfTimeMove = 0.02;

  /// PK戦の1本。味方と相手は [penaltyTeam]、自分は読まれるかどうかで変わる。
  /// 番と方向をどう選んでも、勝つ確率は五分のまま（`shootout_test`）。
  static const double penaltyTeam = 0.75;
  static const double penaltyUnread = 0.95;
  static const double penaltyRead = 0.42;
  static const double penaltyReadCentre = 0.20;
  static const double penaltyReadKeeper = 0.35;
  static const double penaltySkillSlope = 0.002;
  static const double penaltyPressureMiddle = 0.03;
  static const double penaltyPressureLast = 0.08;

  /// 世界大会（2.0 の F）。
  ///
  /// 発表の日に名前を待つ線（代表の線からの差）。ここより下で経験も
  /// 無い選手には、発表の場面そのものが来ない。
  static const int worldCupHopeGap = 4;

  /// 世界大会での、国どうしの力の差の効き。
  ///
  /// 48か国の強さは 62〜85 に固まっていて、リーグと同じ効き（差8で0.2点）
  /// だと、最上位の国でも優勝が 4.5% しか無かった（結果だけ振っていた頃は
  /// 11〜25%）。`test/world_cup_sim.dart` で測って決めた。
  static const double worldCupGap = 3;

  /// 先発で始まる線（代表の線からの差）と、途中出場から奪う評価点。
  static const int worldCupStarterGap = 2;
  static const double worldCupPromoteRating = 7.0;

  /// 選ばれても、けがが残りこの試合数までなら合宿に間に合う。
  static const int worldCupInjuryLimit = 4;
}
