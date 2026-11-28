import 'rng.dart';

/// 名前の候補（漢字とローマ字）。実在の選手と同じ組み合わせになりにくいよう、姓と名を別々に選ぶ
const familyNames = <List<String>>[
  ['田中', 'Tanaka'], ['山本', 'Yamamoto'], ['佐藤', 'Sato'], ['鈴木', 'Suzuki'], ['高橋', 'Takahashi'],
  ['渡辺', 'Watanabe'], ['伊藤', 'Ito'], ['中村', 'Nakamura'], ['小林', 'Kobayashi'], ['加藤', 'Kato'],
  ['吉田', 'Yoshida'], ['山田', 'Yamada'], ['佐々木', 'Sasaki'], ['松本', 'Matsumoto'], ['井上', 'Inoue'],
  ['木村', 'Kimura'], ['林', 'Hayashi'], ['清水', 'Shimizu'], ['山崎', 'Yamazaki'], ['森', 'Mori'],
  ['池田', 'Ikeda'], ['橋本', 'Hashimoto'], ['阿部', 'Abe'], ['石川', 'Ishikawa'], ['前田', 'Maeda'],
  ['藤田', 'Fujita'], ['小川', 'Ogawa'], ['岡田', 'Okada'], ['後藤', 'Goto'], ['長谷川', 'Hasegawa'],
  ['石井', 'Ishii'], ['村上', 'Murakami'], ['近藤', 'Kondo'], ['坂本', 'Sakamoto'], ['遠藤', 'Endo'],
  ['青木', 'Aoki'], ['藤井', 'Fujii'], ['西村', 'Nishimura'], ['福田', 'Fukuda'], ['太田', 'Ota'],
  ['三浦', 'Miura'], ['岡本', 'Okamoto'], ['松田', 'Matsuda'], ['中川', 'Nakagawa'], ['原田', 'Harada'],
  ['小野', 'Ono'], ['竹内', 'Takeuchi'], ['金子', 'Kaneko'], ['和田', 'Wada'], ['中野', 'Nakano'],
  ['大野', 'Ono'], ['菅原', 'Sugawara'], ['荒木', 'Araki'], ['桜井', 'Sakurai'], ['宮崎', 'Miyazaki'],
  ['堀', 'Hori'], ['矢野', 'Yano'], ['久保', 'Kubo'], ['大谷', 'Otani'], ['黒田', 'Kuroda'],
];

const givenNames = <List<String>>[
  ['健太', 'Kenta'], ['剛', 'Tsuyoshi'], ['翔', 'Sho'], ['大輝', 'Daiki'], ['拓海', 'Takumi'],
  ['蓮', 'Ren'], ['悠斗', 'Yuto'], ['颯', 'Hayate'], ['陸', 'Riku'], ['海斗', 'Kaito'],
  ['大和', 'Yamato'], ['蒼', 'Aoi'], ['樹', 'Itsuki'], ['湊', 'Minato'], ['隼人', 'Hayato'],
  ['亮', 'Ryo'], ['誠', 'Makoto'], ['勇気', 'Yuki'], ['龍二', 'Ryuji'], ['慎吾', 'Shingo'],
  ['哲也', 'Tetsuya'], ['浩二', 'Koji'], ['直樹', 'Naoki'], ['達也', 'Tatsuya'], ['翼', 'Tsubasa'],
  ['光', 'Hikaru'], ['大地', 'Daichi'], ['優作', 'Yusaku'], ['一真', 'Kazuma'], ['虎太郎', 'Kotaro'],
  ['鉄平', 'Teppei'], ['竜也', 'Tatsuya'], ['雄大', 'Yudai'], ['駿', 'Shun'], ['蒼真', 'Soma'],
  ['晴', 'Haru'], ['武', 'Takeshi'], ['剛史', 'Takeshi'], ['純平', 'Junpei'], ['昇', 'Noboru'],
  ['仁', 'Jin'], ['豪', 'Go'], ['大吾', 'Daigo'], ['晃', 'Akira'], ['将太', 'Shota'],
  ['航', 'Wataru'], ['聖也', 'Seiya'], ['烈', 'Retsu'], ['新', 'Arata'], ['迅', 'Jin'],
];

class PersonName {
  const PersonName(this.familyJa, this.givenJa, this.familyEn, this.givenEn);
  final String familyJa, givenJa, familyEn, givenEn;

  Map<String, dynamic> toJson() => {'fj': familyJa, 'gj': givenJa, 'fe': familyEn, 'ge': givenEn};
  factory PersonName.fromJson(Map<String, dynamic> j) =>
      PersonName(j['fj'] ?? '', j['gj'] ?? '', j['fe'] ?? '', j['ge'] ?? '');

  static PersonName random(Rng r) {
    final f = r.pick(familyNames), g = r.pick(givenNames);
    return PersonName(f[0], g[0], f[1], g[1]);
  }
}
