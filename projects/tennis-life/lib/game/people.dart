import '../l10n.dart';
import 'data.dart';

/// 伸びやすさ。始めは「？」。
enum Talent {
  slow(Say('伸びにくい', 'Slow'), -1),
  normal(Say('ふつう', 'Average'), 0),
  quick(Say('伸びやすい', 'Quick'), 1),
  gift(Say('才能あり', 'Gifted'), 2);

  const Talent(this.label, this.bonus);
  final Say label;
  final int bonus;
}

/// コーチ。年の始めに1人選ぶ。[salary] は1回ごと。
enum Coach {
  alone(Say('一人で回る', 'Go it alone'), Say('給料はかからない。自分の目だけが頼り', 'No salary. You trust your own eyes'), 0, []),
  mira(Say('ミラ・オルソン', 'Mira Olsonne'), Say('相手の癖を見抜くのが早い。返球とメンタルに強い', 'Reads rivals fast. Strong on returns and nerves'), 350,
      [Ability.returning, Ability.mental]),
  dante(Say('ダンテ・リーヴォ', 'Dante Rievo'), Say('課題を早く直す。足腰を鍛える', 'Fixes flaws quickly. Builds legs and lungs'), 300,
      [Ability.footwork, Ability.stamina]),
  yuna(Say('ユナ・セリグ', 'Yuna Selig'), Say('才能を見抜くのが早い。サーブとフォアを伸ばす', 'Spots talent early. Sharpens serve and forehand'), 400,
      [Ability.serve, Ability.forehand]);

  const Coach(this.label, this.note, this.salary, this.focus);
  final Say label, note;
  final int salary;

  /// 教えるのが得意な能力。1つ多く伸びる。
  final List<Ability> focus;
}

/// 年の始めに自分で決める目標。難しいほど強化費が多い。
enum Goal {
  top300(Say('世界300位に入る', 'Break into the top 300'), 2500),
  title(Say('大会で優勝する', 'Win a title'), 4500),
  rival(Say('ライバルに勝ち越して終える', 'Finish ahead of your rival head-to-head'), 5000),
  slam(Say('4大大会の予選に出られる順位になる', 'Reach a grand slam qualifying ranking'), 7000);

  const Goal(this.label, this.reward);
  final Say label;
  final int reward;
}

/// 練習の強さ。
enum Effort {
  light(Say('軽く', 'Light'), -1, .5),
  normal(Say('普通', 'Normal'), 0, 1),
  hard(Say('追い込む', 'All out'), 1, 1.8);

  const Effort(this.label, this.gain, this.tiring);
  final Say label;
  final int gain;
  final double tiring;
}

/// 痛みの出る所。かばって出ると [weakened] が落ちる。
enum Body {
  shoulder(Say('肩', 'shoulder'), [Ability.serve, Ability.net]),
  elbow(Say('ひじ', 'elbow'), [Ability.forehand, Ability.backhand]),
  knee(Say('ひざ', 'knee'), [Ability.footwork, Ability.net]),
  back(Say('腰', 'back'), [Ability.serve, Ability.stamina]);

  const Body(this.label, this.weakened);
  final Say label;
  final List<Ability> weakened;
}

/// 違和感が出たときの決め方。
enum Care {
  play(Say('そのまま出る', 'Play through it'), Say('力は落ちないが、悪化しやすい', 'Full strength, but it may get worse')),
  guard(Say('かばって出る', 'Protect it and play'), Say('痛い所を使う能力が下がる。悪化はしにくい', 'Weaker in some shots, lower risk')),
  rest(Say('休む', 'Rest'), Say('この回は大会に出ない。ほぼ治る', 'Skip this stop. It should heal'));

  const Care(this.label, this.note);
  final Say label, note;
}

/// 出来事。起きたときだけ出て、2つから選ぶ。
enum Story {
  sponsor(
      Say('用具メーカーからの話', 'An offer from a racket maker'),
      Say('「あなたの勝ち上がり方が気に入りました」。毎回 \$500 の支援と、目標を越えたときの契約金。ただし、撮影や催しで少し疲れます。',
          '"We like the way you fight." \$500 every stop, plus a bonus if you hit their target. But photo shoots and events will tire you a little.'),
      Say('契約する', 'Sign the deal'),
      Say('今は断る', 'Not now')),
  familyMoney(
      Say('家からの電話', 'A call from home'),
      Say('残高が心細い。母は何も聞かずに言った。「少しなら、送れるよ」', 'Money is running out. Your mother does not ask. "We can send you a little," she says.'),
      Say('\$2,000 を受け取る', 'Accept \$2,000'),
      Say('自分で何とかする（メンタル +2）', 'I will manage (Mental +2)')),
  familyLosing(
      Say('負けが続いた夜', 'A night after another loss'),
      Say('「一度、帰っておいで。ごはん作っておくから」。父の声は、いつもより明るかった。', '"Come home for a few days. Dinner will be ready." Your father sounds brighter than usual.'),
      Say('家で休む（疲労 -20・調子が戻る）', 'Go home (Fatigue -20, form recovers)'),
      Say('残って練習する（メンタル +2）', 'Stay and train (Mental +2)'));

  const Story(this.title, this.text, this.yes, this.no);
  final Say title, text, yes, no;
}

/// 課題。能力ごとに1つ。
Say flawOf(Ability a) => switch (a) {
      Ability.serve => const Say('大事な場面でサーブが入らない', 'The serve breaks down on big points'),
      Ability.returning => const Say('速いサーブを返しきれない', 'Fast serves go unreturned'),
      Ability.forehand => const Say('攻めのフォアが決まらない', 'The attacking forehand misses'),
      Ability.backhand => const Say('バックを狙われると崩れる', 'The backhand cracks under fire'),
      Ability.net => const Say('前に出たあとが決まらない', 'Points at the net slip away'),
      Ability.footwork => const Say('左右に振られると追いつけない', 'Side to side, you arrive late'),
      Ability.stamina => const Say('長い打ち合いで先に崩れる', 'Long rallies break you first'),
      Ability.mental => const Say('大事な点で固くなる', 'You tighten up on big points'),
    };

/// 初めてのこと。専用の場面と新聞の見出しが1度だけ出る。{e} は大会、{f} は相手。
enum First {
  win(
      Say('プロ初勝利', 'First win as a pro'),
      Say('握手のあと、しばらく動けなかった。{e}の小さなコートで、{f}に勝った。', 'After the handshake you could not move for a while. On a small court at the {e}, you beat {f}.'),
      Say('18歳の新人、プロ初白星', '18-year-old rookie earns first pro win')),
  champion(
      Say('初優勝', 'First title'),
      Say('会場の客は40人ほど。それでも、{e}の優勝の皿には自分の名前が彫られる。', 'About forty people were watching. Still, your name goes on the plate at the {e}.'),
      Say('{e}、18歳が頂点に', 'Teenager takes the {e}')),
  rival(
      Say('ライバルに初めて勝つ', 'First win over your rival'),
      Say('ジュニアのころから、一度も勝てなかった。{f}は短く「次は負けない」と言って、先にコートを出た。', 'You had never beaten them, not once as a junior. "Not next time," {f} said, and left the court first.'),
      Say('同い年対決、ついに初白星', 'At last: a first win in the battle of the 18-year-olds')),
  tour(
      Say('初めてのツアー大会', 'First tour event'),
      Say('{e}。ロッカーの隣は、テレビで見ていた選手だった。', 'The {e}. The next locker belongs to someone you used to watch on TV.'),
      Say('下部大会からの挑戦者、{e}へ', 'From the lower tour to the {e}')),
  slam(
      Say('初めての4大大会', 'First grand slam'),
      Say('{e}。練習コートに立っただけで、足が少し震えた。', 'The {e}. Just standing on the practice court, your legs shook a little.'),
      Say('18歳、{e}の舞台に立つ', 'Eighteen, and on court at the {e}')),
  slamWin(
      Say('4大大会での初勝利', 'First grand slam win'),
      Say('{e}で{f}に勝った。電話の向こうで、家族が泣いていた。', 'You beat {f} at the {e}. On the phone, your family was crying.'),
      Say('{e}で大金星', 'A giant-killing at the {e}')),
  comeback(
      Say('大けがからの復帰', 'Back from injury'),
      Say('何か月も、ボールの音だけを思い出していた。{e}で、もう一度コートに立つ。', 'For months you could only remember the sound of the ball. At the {e}, you step on court again.'),
      Say('長い離脱から、{e}で復帰', 'After a long absence, a return at the {e}'));

  const First(this.title, this.text, this.headline);
  final Say title, text, headline;
}

/// {e} と {f} を埋める。
Say fill(Say s, Say event, [Say foe = const Say('', '')]) => Say(
      s.ja.replaceAll('{e}', event.ja).replaceAll('{f}', foe.ja),
      s.en.replaceAll('{e}', event.en).replaceAll('{f}', foe.en),
    );
