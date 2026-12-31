import 'dart:math';

import '../l10n.dart';
import 'data.dart';
import 'season.dart';

/// 引退したあとの道。次の人生の始まり方が変わる。名前は保存に使うので変えない。
enum After {
  coach(
      Say('コーチになる', 'Become a coach'),
      Say('コーチになった', 'Became a coach'),
      Say('次の主人公を、隣で支えられる', 'You can stand beside the next player'),
      Say('いつでも選べる', 'Open to everyone'), [
    Say('最初の教え子は、町のコートの8歳だった。ラケットの握り方を教えるのに、2時間かかった。自分が最初に教わった日のことを、何度も思い出した。',
        'Your first student was an eight-year-old on the town court. Teaching the grip took two hours. Again and again you thought of the day someone taught you.'),
    Say('教えた子が、初めて試合に負けて泣いた。言葉が見つからず、隣に座って、同じ方向を見ていた。それでよかったのだと、あとで聞いた。',
        'One of your kids lost a first match and cried. You had no words, so you sat down and looked the same way. Later you heard that it had been enough.'),
  ]),
  booth(
      Say('解説者になる', 'Go on the air'),
      Say('解説者になった', 'Went on the air'),
      Say('次の主人公に、初めて当たる相手の癖を1つ伝えられる', 'The next player learns one habit of every new opponent'),
      Say('世界100位に入った人だけ', 'Only for those who reached the top 100'), [
    Say('放送席は、コートより寒かった。「今のは、足が先に決めていました」。そう言うと、隣の人が黙ってうなずいた。',
        'The booth was colder than the court. "Their feet had decided first," you said. The person beside you nodded and said nothing.'),
    Say('調べた選手のことは、全部ノートに書いた。棚はすぐにいっぱいになった。いつか、誰かの役に立つ気がした。',
        'You wrote down everything about every player. The shelf filled up fast. You had a feeling it would help someone, one day.'),
  ]),
  academy(
      Say('アカデミーを開く', 'Open an academy'),
      Say('アカデミーを開いた', 'Opened an academy'),
      Say('次の主人公は、奨学金 \$10,000 を持ってプロになる', 'The next player turns pro with a \$10,000 scholarship'),
      Say('世界30位に入ったか、\$25,000 を残した人だけ', 'For those who reached the top 30 or kept \$25,000'), [
    Say('開いた日に来たのは、4人だけだった。コートは8つある。まず、4人と一緒に草を抜いた。',
        'Only four kids came on opening day. There were eight courts. So first, the five of you pulled weeds.'),
    Say('10年たつと、廊下に写真を掛ける場所がなくなった。どの子の名前も、まだ言える。',
        'Ten years later there was no room left for photos in the hallway. You can still name every child.'),
  ]),
  away(
      Say('テニスから離れる', 'Walk away from tennis'),
      Say('テニスから離れた', 'Walked away from tennis'),
      Say('残すのは決め技だけ。次の主人公は、組み立てを1つ多く覚えている', 'You pass on only a shot. The next player knows one more game plan'),
      Say('いつでも選べる', 'Open to everyone'), [
    Say('朝の6時に目が覚めて、練習がないことに気づいた。もう一度寝て、昼に起きた。生まれて初めてのことだった。',
        'You woke at six and realized there was no practice. You went back to sleep and got up at noon. It had never happened before.'),
    Say('小さな店を始めた。常連の1人は、最後まで気づかなかった。あなたが、あの決勝でテレビに映っていた人だと。',
        'You opened a small shop. One regular never found out that you were the one on TV, in that final.'),
  ]);

  const After(this.label, this.past, this.note, this.need, this.scenes);
  final Say label, past, note, need;
  final List<Say> scenes;

  /// 次の主人公から見た効き目。
  Say get help => switch (this) {
        coach => const Say('コーチとして、隣で支えてもらえる', 'They can be your coach'),
        booth => const Say('初めて当たる相手の癖を、1つ教えてもらえる', 'They tell you one habit of every new opponent'),
        academy => const Say('奨学金 \$10,000 を持って、プロになる', 'You turn pro with a \$10,000 scholarship'),
        away => const Say('組み立てを、1つ多く覚えている', 'You know one more game plan'),
      };

  bool openTo(Season s) => switch (this) { coach || away => true, booth => s.bestRank <= 100, academy => s.bestRank <= 30 || s.money >= Story.own.cost };
}

/// 次の主人公との間柄。
enum Kin {
  child(Say('自分の子', 'Your child'), Say('名字と国を受け継ぐ', 'Inherits your last name and country')),
  pupil(Say('教え子', 'Your student'), Say('名前も国も、新しく決める', 'A new name, any country'));

  const Kin(this.label, this.note);
  final Say label, note;

  /// 次の主人公から見た呼び名。
  Say get elder => this == child ? const Say('親', 'Parent') : const Say('師匠', 'Mentor');
}

/// 殿堂に残る1人。[kin] が null なら、誰にも受け継がなかった。
class Legend {
  const Legend({required this.me, required this.age, required this.best, required this.titles, required this.slams, required this.style, required this.gift, required this.shot, required this.after, this.kin, this.generation = 1, this.love, this.partner, this.kid, this.museum, this.cups = const [], this.book});

  Legend.of(Season s, {required this.after, required this.shot, this.kin})
      : me = s.me,
        age = s.age,
        best = s.bestRank,
        titles = s.allTitles,
        slams = s.slams,
        style = s.style,
        gift = _strongest(s),
        generation = s.generation,
        love = s.love?.name,
        partner = s.love == null ? null : s.nameOf(s.love!),
        kid = s.kid,
        museum = s.museum,
        book = Book.of(s),
        cups = s.trophies.length > 18 ? s.trophies.sublist(s.trophies.length - 18) : [...s.trophies];

  Legend.fromJson(Map<String, dynamic> j)
      : me = Me.fromJson(j['me'] as Map<String, dynamic>),
        age = j['age'] as int,
        best = j['best'] as int,
        titles = j['titles'] as int,
        slams = j['slams'] as int,
        style = Style.values.byName(j['style'] as String),
        gift = Ability.values.byName(j['gift'] as String),
        shot = Shot.values.byName(j['shot'] as String),
        after = After.values.byName(j['after'] as String),
        kin = j['kin'] == null ? null : Kin.values.byName(j['kin'] as String),
        generation = j['generation'] as int,
        love = j['love'] as String?,
        partner = j['partner'] == null ? null : Say((j['partner'] as List)[0] as String, j['partner'][1] as String),
        kid = j['kid'] == null ? null : Child.fromJson(j['kid'] as List),
        museum = j['museum'] == null ? null : Museum.values.byName(j['museum'] as String),
        book = j['book'] == null ? null : Book.fromJson(j['book'] as Map<String, dynamic>),
        cups = [for (final c in j['cups'] as List? ?? const []) Say((c as List)[0] as String, c[1] as String)];

  /// 才能のある所で、いちばん高い能力。
  static Ability _strongest(Season s) => Ability.values.reduce((a, b) {
        int worth(Ability x) => s.talents[x.index].bonus * 20 + s.abilities[x.index];
        return worth(b) > worth(a) ? b : a;
      });

  final Me me;
  final int age, best, titles, slams, generation;
  final Style style;

  /// 受け継ぐ伸びやすさと、決め技。
  final Ability gift;
  final Shot shot;
  final After after;
  final Kin? kin;

  /// 大切な人（[Who] の名前）とその名前、迎えた子。いない人生もある。
  final String? love;
  final Say? partner;
  final Child? kid;

  /// 建てた記念館と、そこに並ぶ優勝（新しいほうから18まで）。
  final Museum? museum;
  final List<Say> cups;

  /// 記者が書いた一冊。本ができる前の殿堂の人には無い。
  final Book? book;

  Say get name => me.given.ja.isEmpty ? me.family : me.given;

  Map<String, dynamic> toJson() => {
        'me': me.toJson(),
        'age': age,
        'best': best,
        'titles': titles,
        'slams': slams,
        'style': style.name,
        'gift': gift.name,
        'shot': shot.name,
        'after': after.name,
        'kin': kin?.name,
        'generation': generation,
        'love': love,
        'partner': partner == null ? null : [partner!.ja, partner!.en],
        'kid': kid?.toJson(),
        'museum': museum?.name,
        'book': book?.toJson(),
        'cups': [for (final c in cups) [c.ja, c.en]],
      };
}

/// 次の主人公に渡せる決め技。新しく覚えたものから4つまで。
List<Shot> heirlooms(Season s) => s.signatures.reversed.take(4).toList();

/// 受け継ぐのは1段だけ。もともと才能のある所なら、そのまま。
void passGift(List<Talent> talents, Ability a) => talents[a.index] = Talent.values[min(Talent.gift.index, talents[a.index].index + 1)];
