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
  // 2026-12-03 さらに足した（ランキングの選手とも重ならないように）
  ['青山', 'Aoyama'], ['秋元', 'Akimoto'], ['浅井', 'Asai'], ['足立', 'Adachi'], ['天野', 'Amano'],
  ['荒川', 'Arakawa'], ['有村', 'Arimura'], ['飯塚', 'Iizuka'], ['生田', 'Ikuta'], ['池上', 'Ikegami'],
  ['石原', 'Ishihara'], ['泉', 'Izumi'], ['市村', 'Ichimura'], ['井出', 'Ide'], ['稲葉', 'Inaba'],
  ['今野', 'Konno'], ['岩井', 'Iwai'], ['上原', 'Uehara'], ['臼井', 'Usui'], ['内山', 'Uchiyama'],
  ['梅田', 'Umeda'], ['江口', 'Eguchi'], ['江藤', 'Eto'], ['大木', 'Oki'], ['大内', 'Ouchi'],
  ['大倉', 'Okura'], ['大沢', 'Osawa'], ['大竹', 'Otake'], ['大橋', 'Ohashi'], ['大平', 'Ohira'],
  ['岡', 'Oka'], ['岡野', 'Okano'], ['小倉', 'Ogura'], ['奥田', 'Okuda'], ['小沢', 'Ozawa'],
  ['落合', 'Ochiai'], ['小野寺', 'Onodera'], ['笠原', 'Kasahara'], ['片岡', 'Kataoka'], ['加納', 'Kano'],
  ['金井', 'Kanai'], ['金田', 'Kaneda'], ['上村', 'Kamimura'], ['亀井', 'Kamei'], ['川上', 'Kawakami'],
  ['川島', 'Kawashima'], ['川田', 'Kawada'], ['河合', 'Kawai'], ['岸本', 'Kishimoto'], ['北島', 'Kitajima'],
  ['北野', 'Kitano'], ['木下', 'Kinoshita'], ['久野', 'Kuno'], ['熊田', 'Kumada'], ['栗田', 'Kurita'],
  ['黒川', 'Kurokawa'], ['黒木', 'Kuroki'], ['小泉', 'Koizumi'], ['河本', 'Kawamoto'], ['小森', 'Komori'],
  ['小谷', 'Kotani'], ['西郷', 'Saigo'], ['坂田', 'Sakata'], ['佐竹', 'Satake'], ['沢井', 'Sawai'],
  ['塩田', 'Shioda'], ['重田', 'Shigeta'], ['篠原', 'Shinohara'], ['柴崎', 'Shibasaki'], ['島村', 'Shimamura'],
  ['下田', 'Shimoda'], ['白井', 'Shirai'], ['新藤', 'Shindo'], ['杉浦', 'Sugiura'], ['杉田', 'Sugita'],
  ['須田', 'Suda'], ['瀬戸', 'Seto'], ['関根', 'Sekine'], ['園田', 'Sonoda'], ['高井', 'Takai'],
  ['高崎', 'Takasaki'], ['高瀬', 'Takase'], ['高松', 'Takamatsu'], ['滝沢', 'Takizawa'], ['竹下', 'Takeshita'],
  ['田島', 'Tajima'], ['立花', 'Tachibana'], ['田代', 'Tashiro'], ['谷', 'Tani'], ['谷川', 'Tanikawa'],
  ['玉井', 'Tamai'], ['津田', 'Tsuda'], ['土井', 'Doi'], ['寺田', 'Terada'], ['徳永', 'Tokunaga'],
  ['豊田', 'Toyoda'], ['内藤', 'Naito'], ['長尾', 'Nagao'], ['中沢', 'Nakazawa'], ['中西', 'Nakanishi'],
  ['中原', 'Nakahara'], ['永田', 'Nagata'], ['長野', 'Nagano'], ['成瀬', 'Naruse'], ['西山', 'Nishiyama'],
  ['西尾', 'Nishio'], ['根本', 'Nemoto'], ['野中', 'Nonaka'], ['萩原', 'Hagiwara'], ['橋口', 'Hashiguchi'],
  ['長谷部', 'Hasebe'], ['畑中', 'Hatanaka'], ['浜田', 'Hamada'], ['早坂', 'Hayasaka'], ['原口', 'Haraguchi'],
  ['半田', 'Handa'], ['東山', 'Higashiyama'], ['日高', 'Hidaka'], ['平井', 'Hirai'], ['平松', 'Hiramatsu'],
  ['福井', 'Fukui'], ['福本', 'Fukumoto'], ['藤岡', 'Fujioka'], ['藤沢', 'Fujisawa'], ['藤川', 'Fujikawa'],
  ['船橋', 'Funabashi'], ['古田', 'Furuta'], ['保坂', 'Hosaka'], ['細田', 'Hosoda'], ['本間', 'Honma'],
  ['前川', 'Maekawa'], ['牧野', 'Makino'], ['真鍋', 'Manabe'], ['丸岡', 'Maruoka'], ['三上', 'Mikami'],
  ['水谷', 'Mizutani'], ['溝口', 'Mizoguchi'], ['光岡', 'Mitsuoka'], ['宮内', 'Miyauchi'], ['宮原', 'Miyahara'],
  ['向井', 'Mukai'], ['村井', 'Murai'], ['本村', 'Motomura'], ['森下', 'Morishita'], ['森本', 'Morimoto'],
  ['八代', 'Yashiro'], ['安井', 'Yasui'], ['柳', 'Yanagi'], ['山内', 'Yamauchi'], ['山岸', 'Yamagishi'],
  ['山下', 'Yamashita'], ['山中', 'Yamanaka'], ['湯川', 'Yukawa'], ['横田', 'Yokota'], ['吉岡', 'Yoshioka'],
  ['吉原', 'Yoshihara'], ['若林', 'Wakabayashi'], ['若松', 'Wakamatsu'], ['渡部', 'Watabe'], ['大和田', 'Owada'],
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
  /// [prefer] はできれば避ける苗字（[avoid] より先にあきらめる）
  static PersonName random(Rng r, {Set<String> avoid = const {}, Set<String> prefer = const {}}) {
    bool hit(List<String> f, Set<String> s) => s.contains(f[0]) || s.contains(f[1]);
    var f = r.pick(familyNames);
    for (var i = 0; i < 40 && (hit(f, avoid) || hit(f, prefer)); i++) {
      f = r.pick(familyNames);
    }
    for (var i = 0; i < 40 && hit(f, avoid); i++) {
      f = r.pick(familyNames);
    }
    final g = r.pick(givenNames);
    return PersonName(f[0], g[0], f[1], g[1]);
  }
}
