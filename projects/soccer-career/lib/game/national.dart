import '../l10n/lang.dart';
import '../models/club.dart';
import 'world.dart';

/// 代表チーム。**国名は実在のもの**（国名は地名で、商標ではない）。
/// 選手名と大会名は架空のまま（`CLAUDE.md` の「前提」）。
///
/// 代表は「選ばれること自体が到達点」なので、対戦相手を細かく作り込むより、
/// 招集されるかどうかと、そこで何を残したかを見せることを優先する。
class National {
  const National._();

  static const String _prefix = 'nat-';

  /// 代表チームの ID。`nat-yamato` の後ろは [World.countries] と同じ ID。
  static String idFor(String countryId) => '$_prefix$countryId';

  /// 選んだ国の代表。知らない国なら、並みの強さとして扱う。
  static Club homeFor(String countryId) => teams.firstWhere(
    (t) => t.id == idFor(countryId),
    orElse: () => _team(countryId, 74),
  );

  static Club byId(String id) =>
      teams.firstWhere((t) => t.id == id, orElse: () => _team(id, 74));

  /// 世界大会の出場48か国。強さは「そこで主力を張る選手の総合力」。
  static final List<Club> teams = [
    for (final e in _strengths.entries) _team(e.key, e.value),
  ];

  static Club _team(String key, int strength) => Club(
    id: key.startsWith(_prefix) ? key : idFor(key),
    name: nameFor(idFor(key)) ?? tr('代表', 'National team'),
    strength: strength,
    tier: 0,
  );

  /// 代表の名前。知らない ID には null。
  static String? nameFor(String id) {
    if (!id.startsWith(_prefix)) return null;
    final key = id.substring(_prefix.length);
    final other = _names[key];
    if (other != null) return other.t;
    for (final c in World.countries) {
      if (c.id == key) return c.name;
    }
    return null;
  }

  static const Map<String, int> _strengths = {
    'iberica': 85,
    'gallia': 85,
    'pampa': 85,
    'albion': 83,
    'serena': 83,
    'portugal': 82,
    'germania': 81,
    'batavia': 81,
    'latium': 79,
    'belgium': 79,
    'croatia': 79,
    'morocco': 79,
    'uruguay': 78,
    'colombia': 78,
    'switzerland': 77,
    'denmark': 76,
    'austria': 76,
    'norway': 76,
    'senegal': 76,
    'yamato': 75,
    'usa': 75,
    'mexico': 75,
    'turkey': 75,
    'ecuador': 75,
    'norden': 74,
    'ivorycoast': 74,
    'nigeria': 74,
    'korea': 73,
    'egypt': 73,
    'algeria': 73,
    'scotland': 73,
    'poland': 73,
    'canada': 72,
    'iran': 72,
    'paraguay': 72,
    'australia': 71,
    'chile': 71,
    'peru': 71,
    'ghana': 71,
    'cameroon': 71,
    'tunisia': 70,
    'southafrica': 68,
    'uzbekistan': 67,
    'shams': 66,
    'panama': 66,
    'qatar': 65,
    'jordan': 65,
    'newzealand': 62,
  };

  /// リーグを持たない国の名前。持つ国は [World.countries] の名前を使う。
  ///
  /// `home` と数字は 2.0 より前の保存データに残る架空の相手。
  static const Map<String, Say> _names = {
    'home': Say('代表', 'National team'),
    '1': Say('アルヴェニア代表', 'Alvenia'),
    '2': Say('ベルガ代表', 'Berga'),
    '3': Say('カルディナ代表', 'Cardina'),
    '4': Say('ドルネア代表', 'Dornea'),
    '5': Say('エストラーダ代表', 'Estrada'),
    '6': Say('フィオルナ代表', 'Fiorna'),
    'portugal': Say('ポルトガル', 'Portugal'),
    'belgium': Say('ベルギー', 'Belgium'),
    'croatia': Say('クロアチア', 'Croatia'),
    'morocco': Say('モロッコ', 'Morocco'),
    'uruguay': Say('ウルグアイ', 'Uruguay'),
    'colombia': Say('コロンビア', 'Colombia'),
    'switzerland': Say('スイス', 'Switzerland'),
    'denmark': Say('デンマーク', 'Denmark'),
    'austria': Say('オーストリア', 'Austria'),
    'norway': Say('ノルウェー', 'Norway'),
    'senegal': Say('セネガル', 'Senegal'),
    'usa': Say('アメリカ', 'United States'),
    'mexico': Say('メキシコ', 'Mexico'),
    'turkey': Say('トルコ', 'Turkey'),
    'ecuador': Say('エクアドル', 'Ecuador'),
    'ivorycoast': Say('コートジボワール', 'Ivory Coast'),
    'nigeria': Say('ナイジェリア', 'Nigeria'),
    'korea': Say('韓国', 'South Korea'),
    'egypt': Say('エジプト', 'Egypt'),
    'algeria': Say('アルジェリア', 'Algeria'),
    'scotland': Say('スコットランド', 'Scotland'),
    'poland': Say('ポーランド', 'Poland'),
    'canada': Say('カナダ', 'Canada'),
    'iran': Say('イラン', 'Iran'),
    'paraguay': Say('パラグアイ', 'Paraguay'),
    'australia': Say('オーストラリア', 'Australia'),
    'chile': Say('チリ', 'Chile'),
    'peru': Say('ペルー', 'Peru'),
    'ghana': Say('ガーナ', 'Ghana'),
    'cameroon': Say('カメルーン', 'Cameroon'),
    'tunisia': Say('チュニジア', 'Tunisia'),
    'southafrica': Say('南アフリカ', 'South Africa'),
    'uzbekistan': Say('ウズベキスタン', 'Uzbekistan'),
    'panama': Say('パナマ', 'Panama'),
    'qatar': Say('カタール', 'Qatar'),
    'jordan': Say('ヨルダン', 'Jordan'),
    'newzealand': Say('ニュージーランド', 'New Zealand'),
  };

  /// 代表ウィークが入る節。この節を戦い終えたあとに代表戦が挟まる。
  static const List<int> breakAfterMatchday = [8, 18, 28];
}
