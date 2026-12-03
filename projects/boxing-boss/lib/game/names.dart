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
  // 2026-12-02 足した（60だとジムの中で苗字がよく重なった）
  ['斎藤', 'Saito'], ['山口', 'Yamaguchi'], ['松井', 'Matsui'], ['千葉', 'Chiba'], ['岩崎', 'Iwasaki'],
  ['野口', 'Noguchi'], ['北村', 'Kitamura'], ['杉山', 'Sugiyama'], ['今井', 'Imai'], ['高木', 'Takagi'],
  ['丸山', 'Maruyama'], ['増田', 'Masuda'], ['大塚', 'Otsuka'], ['小山', 'Koyama'], ['平野', 'Hirano'],
  ['藤原', 'Fujiwara'], ['上田', 'Ueda'], ['武田', 'Takeda'], ['村田', 'Murata'], ['新井', 'Arai'],
  ['横山', 'Yokoyama'], ['宮本', 'Miyamoto'], ['内田', 'Uchida'], ['高田', 'Takada'], ['安藤', 'Ando'],
  ['谷口', 'Taniguchi'], ['大西', 'Onishi'], ['工藤', 'Kudo'], ['関', 'Seki'], ['中島', 'Nakajima'],
  ['野村', 'Nomura'], ['菊地', 'Kikuchi'], ['酒井', 'Sakai'], ['水野', 'Mizuno'], ['星野', 'Hoshino'],
  ['田村', 'Tamura'], ['熊谷', 'Kumagai'], ['本田', 'Honda'], ['飯田', 'Iida'], ['佐野', 'Sano'],
  ['松尾', 'Matsuo'], ['服部', 'Hattori'], ['千田', 'Chida'], ['杉本', 'Sugimoto'], ['市川', 'Ichikawa'],
  ['小松', 'Komatsu'], ['河野', 'Kono'], ['大島', 'Oshima'], ['土屋', 'Tsuchiya'], ['桑原', 'Kuwabara'],
  ['松岡', 'Matsuoka'], ['永井', 'Nagai'], ['吉川', 'Yoshikawa'], ['浅野', 'Asano'], ['岩田', 'Iwata'],
  ['東', 'Higashi'], ['尾崎', 'Ozaki'], ['秋山', 'Akiyama'], ['田口', 'Taguchi'], ['中山', 'Nakayama'],
  ['川口', 'Kawaguchi'], ['辻', 'Tsuji'], ['大久保', 'Okubo'], ['野田', 'Noda'], ['五十嵐', 'Igarashi'],
  ['安田', 'Yasuda'], ['片山', 'Katayama'], ['西田', 'Nishida'], ['桜田', 'Sakurada'], ['川村', 'Kawamura'],
  ['北川', 'Kitagawa'], ['富田', 'Tomita'], ['南', 'Minami'], ['松下', 'Matsushita'], ['須藤', 'Sudo'],
  ['岡崎', 'Okazaki'], ['八木', 'Yagi'], ['吉村', 'Yoshimura'], ['神田', 'Kanda'], ['堤', 'Tsutsumi'],
  ['島田', 'Shimada'], ['柴田', 'Shibata'], ['原', 'Hara'], ['小島', 'Kojima'], ['菅野', 'Sugano'],
  ['鎌田', 'Kamata'], ['上野', 'Ueno'], ['成田', 'Narita'], ['樋口', 'Higuchi'], ['宮下', 'Miyashita'],
  ['大川', 'Okawa'], ['小池', 'Koike'], ['西川', 'Nishikawa'], ['平田', 'Hirata'], ['高野', 'Takano'],
  ['広瀬', 'Hirose'], ['藤本', 'Fujimoto'], ['戸田', 'Toda'], ['松村', 'Matsumura'], ['岩本', 'Iwamoto'],
  ['中田', 'Nakata'], ['川崎', 'Kawasaki'], ['奥村', 'Okumura'], ['沢田', 'Sawada'], ['望月', 'Mochizuki'],
  ['新田', 'Nitta'], ['久保田', 'Kubota'], ['堀内', 'Horiuchi'], ['米田', 'Yoneda'], ['坂口', 'Sakaguchi'],
  ['大森', 'Omori'], ['福島', 'Fukushima'], ['竹中', 'Takenaka'], ['栗原', 'Kurihara'], ['佐久間', 'Sakuma'],
  ['関口', 'Sekiguchi'], ['早川', 'Hayakawa'], ['宇野', 'Uno'], ['乾', 'Inui'], ['剣持', 'Kenmochi'],
  ['鬼塚', 'Onizuka'], ['藤堂', 'Todo'], ['氷室', 'Himuro'], ['真田', 'Sanada'], ['神崎', 'Kanzaki'],
  ['柳田', 'Yanagita'], ['相沢', 'Aizawa'], ['朝倉', 'Asakura'], ['榊原', 'Sakakibara'], ['大河内', 'Okochi'],
  ['風間', 'Kazama'], ['速水', 'Hayami'], ['石田', 'Ishida'], ['高山', 'Takayama'], ['森田', 'Morita'],
  ['小田', 'Oda'], ['大石', 'Oishi'], ['田辺', 'Tanabe'], ['白石', 'Shiraishi'], ['新垣', 'Aragaki'],
  ['比嘉', 'Higa'], ['金城', 'Kaneshiro'], ['大城', 'Oshiro'], ['宮城', 'Miyagi'], ['佐伯', 'Saeki'],
  ['岸', 'Kishi'], ['今村', 'Imamura'], ['井口', 'Iguchi'], ['堀田', 'Hotta'], ['古川', 'Furukawa'],
  ['小西', 'Konishi'], ['細川', 'Hosokawa'], ['吉野', 'Yoshino'], ['尾上', 'Onoe'], ['三宅', 'Miyake'],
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
  ['悠真', 'Yuma'], ['陽翔', 'Haruto'], ['大翔', 'Hiroto'], ['奏太', 'Sota'], ['健', 'Ken'],
  ['陽太', 'Yota'], ['瑛太', 'Eita'], ['康介', 'Kosuke'], ['祐介', 'Yusuke'], ['大介', 'Daisuke'],
  ['秀人', 'Hideto'], ['和也', 'Kazuya'], ['拓也', 'Takuya'], ['健吾', 'Kengo'], ['修', 'Osamu'],
  ['博', 'Hiroshi'], ['勝', 'Masaru'], ['龍之介', 'Ryunosuke'], ['輝', 'Teru'], ['恭平', 'Kyohei'],
  ['俊介', 'Shunsuke'], ['雄一', 'Yuichi'], ['孝太', 'Kota'], ['竜馬', 'Ryoma'], ['健人', 'Kento'],
  ['歩', 'Ayumu'], ['一輝', 'Kazuki'], ['陽介', 'Yosuke'], ['正人', 'Masato'], ['秀明', 'Hideaki'],
  ['智也', 'Tomoya'], ['圭', 'Kei'], ['敦', 'Atsushi'], ['大樹', 'Taiki'], ['悟', 'Satoru'],
  ['隆', 'Takashi'], ['清', 'Kiyoshi'], ['洋平', 'Yohei'], ['義人', 'Yoshito'], ['千尋', 'Chihiro'],
];

class PersonName {
  const PersonName(this.familyJa, this.givenJa, this.familyEn, this.givenEn);
  final String familyJa, givenJa, familyEn, givenEn;

  Map<String, dynamic> toJson() => {'fj': familyJa, 'gj': givenJa, 'fe': familyEn, 'ge': givenEn};
  factory PersonName.fromJson(Map<String, dynamic> j) =>
      PersonName(j['fj'] ?? '', j['gj'] ?? '', j['fe'] ?? '', j['ge'] ?? '');

  /// [avoid] にある苗字（漢字かローマ字）は引き直す。ジムの中で苗字が重ならないように
  static PersonName random(Rng r, {Set<String> avoid = const {}}) {
    var f = r.pick(familyNames);
    for (var i = 0; i < 40 && (avoid.contains(f[0]) || avoid.contains(f[1])); i++) {
      f = r.pick(familyNames);
    }
    final g = r.pick(givenNames);
    return PersonName(f[0], g[0], f[1], g[1]);
  }
}
