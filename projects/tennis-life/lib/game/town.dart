import '../l10n.dart';
import 'data.dart';
import 'season.dart';

// 育った町・サーブ前のしぐさ・服とラケット。どれも年月と成し遂げたことから計算し、強さ・お金・勝率には効かない。

/// サーブの前のしぐさ。18歳で1つ選び、一生変わらない。[move] は 3D（`pose.js`）の名前。名前は保存に使うので変えない。
enum Ritual {
  bounce('pBounce', Say('球を3回つく', 'Bounce the ball three times'), Say('数えているあいだは、何も考えない。', 'While you count, you think of nothing.'), Say('3回でしょ。数えたもん。\nぼくも、3回。', 'Three times, right? I counted.\nI do three, too.')),
  strings('pStrings', Say('ラケットの面を見る', 'Look at the strings'), Say('糸の1本ずつが、まっすぐかを見る。', 'You check that every string is straight.'), Say('何が見えるのか、まだわかんない。\nでも、見るんだ。', 'I do not know what you see in there.\nBut I look anyway.')),
  sky('pSky', Say('息を吐いて、空を見る', 'Breathe out and look up'), Say('息を全部吐いてから、打つ。', 'You let all the air go. Then you serve.'), Say('空、見るでしょ。\n鳥がいたら、やり直し。', 'You look up, right?\nIf there is a bird, I start over.'));

  const Ritual(this.move, this.label, this.note, this.copied);
  final String move;
  final Say label, note;

  /// まねしているハルのひとこと。
  final Say copied;
}

/// 服。成し遂げたことで増える。名前は保存に使うので変えない。
enum Shirt {
  white(Say('はじめの白', 'First white'), Say('初めから', 'From the start'), 0xffffff, 0x2f6fd6, 0x26324a, 0xffffff),
  navy(Say('夜の紺', 'Night navy'), Say('初めての優勝', 'Your first title'), 0x24406e, 0xffffff, 0x18294a, 0xffffff),
  clay(Say('赤土', 'Red clay'), Say('土で優勝', 'A title on clay'), 0xc8593a, 0xfff0e0, 0x3a2a30, 0xfff0e0),
  grass(Say('芝の緑', 'Grass green'), Say('芝で優勝', 'A title on grass'), 0xf4f7ee, 0x2f7d4b, 0x2f7d4b, 0x2f7d4b);

  const Shirt(this.label, this.how, this.color, this.trim, this.shorts, this.band);
  final Say label, how;
  final int color, trim, shorts, band;

  bool openTo(Season s) => switch (this) {
        white => true,
        navy => s.titles > 0,
        clay => s.wonOn(Surface.clay),
        grass => s.wonOn(Surface.grass),
      };
}

/// ラケットの色。名前は保存に使うので変えない。
enum Frame {
  red(Say('赤', 'Red'), Say('初めから', 'From the start'), 0xd8372f),
  blue(Say('青', 'Blue'), Say('100位以内', 'Top 100'), 0x2f6fd6),
  black(Say('黒', 'Black'), Say('50位以内', 'Top 50'), 0x23262e),
  white(Say('白', 'White'), Say('4大大会で優勝', 'A grand slam title'), 0xf4f7fb);

  const Frame(this.label, this.how, this.color);
  final Say label, how;
  final int color;

  bool openTo(Season s) => switch (this) { red => true, blue => s.bestRank <= 100, black => s.bestRank <= 50, white => s.slams > 0 };
}

/// 服とラケットの色。3D に毎回渡す（渡さないと、前の色が残る）。
Map<String, Object> kitOf(Shirt t, Frame f) => {'shirt': t.color, 'trim': t.trim, 'shorts': t.shorts, 'band': t.band, 'frame': f.color};

/// 育った町の、いまの姿。[title] は横断幕、[street] は通りの名の字。無ければ空。
class Town {
  const Town(this.stage, this.title, this.street, this.who, this.say, this.changes, {this.mother = false, this.kid});
  final int stage;
  final Say title, street;

  /// 話しかけてくる人と、ひとこと。
  final Say who, say;

  /// 変わったこと。
  final List<Say> changes;

  /// 3D に立つ人。[kid] はハルの背。
  final bool mother;
  final double? kid;

  /// 前に見たときから変わったかを見る印。
  String get mark => '$stage/${title.en}/${street.en}';
}

const _none = Say('', '');

/// 18・24・30・36歳で変わる。優勝の無い人生でも、年月の変化は必ず見える。
int townStage(int age) => age < 18 ? 0 : age < 24 ? 1 : age < 30 ? 2 : age < 36 ? 3 : 4;

Town townOf(Season s) {
  final at = townStage(s.age), cups = s.junior ? 0 : s.titles, slams = s.junior ? 0 : s.slams, f = s.me.family, haru = s.age - 16;
  final title = slams > 1
      ? Say('4大大会 $slams度の優勝', '$slams grand slam titles')
      : slams == 1
          ? const Say('4大大会 優勝', 'Grand slam champion')
          : cups > 0
              ? const Say('初優勝 おめでとう', 'Our champion!')
              : _none;
  final street = slams > 0 ? Say('${f.ja}通り', '${f.en} Street') : _none;
  final kid = Say('ハル（$haru歳）', 'Haru, $haru'), mom = s.nameOf(Who.mother);
  const baker = Say('パン屋の主人', 'The baker');
  final (who, say) = switch (at) {
    0 => (mom, const Say('この木、あなたの背と同じくらいね。\nどっちが先に、屋根をこすかしら。', 'This tree is about your height.\nWhich of you will pass the roof first?')),
    1 when cups > 0 => (baker, const Say('あの横断幕の字は、うちで書いた。\n……小麦粉で、手がすべってな。', 'We did the lettering on that banner here.\n...There was flour on my hands.')),
    1 => (baker, const Say('遠くまで行くんだってな。\n……帰ってくる日の分も、焼いておくよ。', 'Going far away, I hear.\n...I will bake for the days you come back, too.')),
    2 when cups > 0 => (kid, const Say('この旗、ぼくも縫ったんだよ。\nほら、ここ。曲がってるとこ。', 'I helped sew this banner.\nSee, right here. The crooked part.')),
    2 => (kid, const Say('テレビに出てたって、ほんと？\n今度は、ぼくが起きてるときに出て。', 'Were you really on TV?\nNext time, be on when I am still up.')),
    3 when slams > 0 => (kid, Say('${f.ja}通りの、${f.ja}さんですか。\n……あはは、一度言ってみたかったんだ。', 'Are you the ${f.en} of ${f.en} Street?\n...Ha! I always wanted to say that.')),
    3 => (kid, const Say('パン屋、娘さんに替わったんだ。\n味は同じ。看板だけ、青くなった。', 'The baker\'s daughter runs the shop now.\nSame taste. Only the sign turned blue.')),
    _ => (mom, const Say('苗木のころは、あなたと同じ背だったのに。\n……木のほうが、勝ったわね。', 'It was your height when it was a sapling.\n...The tree won, did it not?')),
  };
  return Town(at, title, street, who, say, [
    if (slams > 0) const Say('通りに、あなたの名前がついた（4大大会の優勝）', 'A street now carries your name (grand slam title)'),
    if (slams > 1)
      const Say('横断幕の数字が、増えていく（4大大会の優勝の数）', 'The number on the banner keeps growing (grand slam titles)')
    else if (cups > 0)
      const Say('横断幕がかかった（優勝）', 'A banner hangs over the street (your title)'),
    ...switch (at) {
      0 => const [
          Say('広場に、苗木が植えられた', 'A sapling was planted in the square'),
          Say('となりの店は、ずっと閉まったまま', 'The shop next door has been shut for years'),
          Say('奥のコートの金網は、さびている', 'The fence round the court is rusty'),
        ],
      1 => const [
          Say('街灯に、あかりがついた', 'The street lamps are working again'),
          Say('閉まった店に、借り手募集の紙', 'A "for rent" notice on the empty shop'),
          Say('木が、あなたの背をこした', 'The tree is taller than you now'),
        ],
      2 => const [
          Say('閉まっていた店が、テニスの店になった', 'The empty shop has become a tennis shop'),
          Say('コートの金網が塗り直され、子どもが増えた', 'The court fence was painted, and more children come'),
          Say('パン屋の窓に、花の箱', 'Flower boxes in the bakery windows'),
        ],
      3 => const [
          Say('パン屋が代替わりして、看板が青になった', 'The bakery passed to the daughter, and the sign turned blue'),
          Say('木が、2階の窓にとどいた', 'The tree has reached the upstairs windows'),
          Say('コートの子は、もう5人', 'There are five children on the court now'),
        ],
      _ => [
          const Say('木が、屋根をこした', 'The tree is higher than the roof'),
          const Say('テニスの店の前に、休む席ができた', 'There are tables outside the tennis shop'),
          Say('ハルは$haru歳。帰ってくると、子どもたちに教えている', 'Haru is $haru, and coaches the children on visits home'),
        ],
    },
  ], mother: at == 0 || at == 4, kid: const [null, null, .66, .88, 1.0][at]);
}
