/// 英語対応(2026-12-19、1.1.0)。訳し漏れ・全角の記号・単複・名前・遊びの結果が言語で変わらないこと。
/// 選手キャリア(`projects/soccer-career/test/lang_test.dart`)の見張りをもとにした。
library;

import 'dart:io';

import 'package:basketball_career/gm/bot.dart';
import 'package:basketball_career/gm/league.dart';
import 'package:basketball_career/gm/names.dart';
import 'package:basketball_career/gm/player.dart';
import 'package:basketball_career/gm/rng.dart';
import 'package:basketball_career/l10n/lang.dart';
import 'package:flutter_test/flutter_test.dart';

/// 日本語を1文字でも含むか。
final _ja = RegExp(r'[぀-ヿ一-鿿]');

/// 日本語の文字列を置いてよいファイル(言語そのもの・名前の表)。
const _exempt = {'lib/l10n/lang.dart', 'lib/gm/names.dart'};

/// 日本語の文字列を置いてよい場所(この直後の引数は日本語側)。
const _jaArgs = ['tr(', 'Say(', 'TeamDef('];

/// 文字列の終わり（の次）を返す。`${...}` の中の引用符とコメントを飛ばす。
int _endOfString(String s, int i) {
  final q = s[i];
  final triple = s.startsWith(q * 3, i);
  final end = triple ? q * 3 : q;
  i += end.length;
  while (i < s.length) {
    final c = s[i];
    if (c == r'\') {
      i += 2;
      continue;
    }
    if (s.startsWith(end, i)) return i + end.length;
    if (!triple && (c == '\n' || c == '\r')) return i;
    if (c == r'$' && i + 1 < s.length && s[i + 1] == '{') {
      i = _endOfBraces(s, i + 1);
      continue;
    }
    i++;
  }
  return s.length;
}

int _endOfBraces(String s, int i) {
  var depth = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == '{') {
      depth++;
    } else if (c == '}') {
      depth--;
      if (depth == 0) return i + 1;
    } else if (c == "'" || c == '"') {
      i = _endOfString(s, i);
      continue;
    }
    i++;
  }
  return s.length;
}

/// コメントの外にある文字列の開始位置を集める。
List<int> _stringStarts(String s) {
  final out = <int>[];
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == '/' && i + 1 < s.length && s[i + 1] == '/') {
      while (i < s.length && s[i] != '\n') {
        i++;
      }
      continue;
    }
    if (c == '/' && i + 1 < s.length && s[i + 1] == '*') {
      final j = s.indexOf('*/', i + 2);
      i = j < 0 ? s.length : j + 2;
      continue;
    }
    if (c == "'" || c == '"') {
      out.add(i);
      i = _endOfString(s, i);
      continue;
    }
    i++;
  }
  return out;
}

/// 隣り合う文字列をひと続きにまとめて、(開始, 終端) で返す。
List<(int, int)> _runs(String s) {
  final out = <(int, int)>[];
  int? start;
  int? end;
  for (final at in _stringStarts(s)) {
    final stop = _endOfString(s, at);
    if (start == null) {
      start = at;
      end = stop;
      continue;
    }
    // 間が空白とコメントだけなら、つながっている。
    final gap = s.substring(end!, at);
    final onlyGap = gap
        .replaceAll(RegExp(r'//[^\n]*'), '')
        .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
        .trim()
        .isEmpty;
    if (onlyGap) {
      end = stop;
    } else {
      out.add((start, end));
      start = at;
      end = stop;
    }
  }
  if (start != null) out.add((start, end!));
  return out;
}

List<String> _libFiles() => [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart')) f.path.replaceAll(r'\', '/'),
    ]..removeWhere(_exempt.contains);

void main() {
  tearDown(() => setLangForTest(Lang.ja));

  test('既定は日本語、英語にすると英語', () {
    expect(tr('日本語', 'English'), '日本語');
    setLangForTest(Lang.en);
    expect(tr('日本語', 'English'), 'English');
    expect(const Say('金', 'Gold').t, 'Gold');
  });

  test('端末の言語: 日本語なら日本語、ほかは英語', () {
    setLangFromDevice('ja');
    expect(currentLang, Lang.ja);
    setLangFromDevice('fr');
    expect(currentLang, Lang.en);
  });

  test('英語の数え方と序数', () {
    expect(plural(1, 'season'), '1 season');
    expect(plural(2, 'season'), '2 seasons');
    expect(plural(-1, 'win'), '-1 win');
    expect([1, 2, 3, 4, 11, 12, 13, 21, 22, 101, 111].map(ordinal).join(' '), '1st 2nd 3rd 4th 11th 12th 13th 21st 22nd 101st 111th');
  });

  test(r'お金: 英語は $◯M(数字は日本語と同じ額)', () {
    expect(money(490), '4900万ドル');
    expect(money(1650), '1.65億ドル');
    setLangForTest(Lang.en);
    expect(money(490), r'$49M');
    expect(money(14), r'$1.4M');
    expect(money(1650), r'$165M');
    expect(money(2004), r'$200.4M');
    expect(money(-35), r'-$3.5M');
  });

  test('名前: 表がそろっていて、英語は名→姓、読み戻せる', () {
    expect(nameTablesAligned, isTrue);
    expect(localName('ダリル・ハーグレイブ'), 'ダリル・ハーグレイブ');
    setLangForTest(Lang.en);
    expect(localName('ダリル・ハーグレイブ'), 'Darryl Hargrave');
    expect(localName('佐伯 蓮'), 'Ren Saeki');
    expect(localName('佐伯 蓮(元選手)'), 'Ren Saeki (ex-player)');
    final rng = Rng(3);
    for (var i = 0; i < 500; i++) {
      final n = randomName(rng);
      final shown = localName(n);
      expect(_ja.hasMatch(shown), isFalse, reason: n);
      expect(rawNameOf(shown), n);
    }
  });

  test('チーム名: 英語に日本語が残らない', () {
    setLangForTest(Lang.en);
    for (final d in teamDefs) {
      expect(_ja.hasMatch('${d.city} ${d.nick} ${d.short}'), isFalse, reason: d.cityJa);
    }
    expect(teamDefs.where((d) => d.short == 'LA Schooners'), hasLength(1));
  });

  test('自動で遊ぶGMの結果は、言語で変わらない', () {
    String run() => [
          for (final seed in [11, 12])
            for (final trades in [false, true])
              () {
                final c = botPlayCareer(seed, team: seed % 30, trades: trades);
                return '${c.titles} ${c.fired} ${c.history.map((h) => '${h.wins}-${h.result}-${h.trustAfter}').join(',')} '
                    '${[for (final t in c.teams) for (final p in t.roster) '${p.id}:${p.ovr}:${p.salary}'].join(',')}';
              }(),
        ].join('\n');
    final ja = run();
    setLangForTest(Lang.en);
    expect(run(), ja);
  });

  test('tr() に包まれていない日本語の文字列が無い', () {
    final leaks = <String>[];
    for (final path in _libFiles()) {
      final s = File(path).readAsStringSync();
      for (final run in _runs(s)) {
        final lit = s.substring(run.$1, run.$2);
        if (!_ja.hasMatch(lit)) continue;
        final before = s.substring(0, run.$1).trimRight();
        if (_jaArgs.any(before.endsWith)) continue;
        // チームの表は1行に日本語2つと英語2つ(TeamDef('都市', '愛称', …, 'City', 'Nick'))
        if (s.substring(s.lastIndexOf('\n', run.$1) + 1, run.$1).trimLeft().startsWith('TeamDef(')) continue;
        final line = s.substring(0, run.$1).split('\n').length;
        leaks.add('$path:$line  ${lit.replaceAll('\n', ' ')}');
      }
    }
    expect(leaks, isEmpty,
        reason: '訳していない日本語が残っている(${leaks.length}件):\n${leaks.take(80).join('\n')}\n'
            "tr('日本語', 'English') に包む。const の中なら Say('日本語', 'English') か getter にする。");
  });

  test('英語側に全角の記号が無い', () {
    final zenkaku = RegExp(r'[（）／、。「」〜：；！？％・]');
    final leaks = <String>[];
    for (final path in _libFiles()) {
      final s = File(path).readAsStringSync();
      for (final run in _runs(s)) {
        final lit = s.substring(run.$1, run.$2);
        if (!zenkaku.hasMatch(lit) || _ja.hasMatch(lit)) continue;
        final before = s.substring(0, run.$1).trimRight();
        if (_jaArgs.any(before.endsWith)) continue;
        final line = s.substring(0, run.$1).split('\n').length;
        leaks.add('$path:$line  ${lit.replaceAll('\n', ' ')}');
      }
    }
    expect(leaks, isEmpty, reason: "英語の画面に全角の記号が出る:\n${leaks.join('\n')}\nつなぎの記号も tr('・', ', ') のように訳す。");
  });

  test('数を埋めた英語の複数形は plural() を通す', () {
    const words = [
      'seasons', 'games', 'wins', 'losses', 'years', 'players', 'times', 'points', 'picks', 'teams', 'days',
      'weeks', 'titles', 'rounds', 'trades', 'offers', 'minutes', 'assists', 'rebounds', 'steals', 'blocks', 'yrs',
      'scouts', 'messages', 'selections', 'contracts', 'levels', 'spots',
    ];
    // 1 にならない数(定数)だけ素で書いてよい
    const skip = {'gamesPerSeason', 'careerSeasons', 'faDays', 'deepProspects', 'pickYears', 'rosterLimit', 'fatigueLine', 'names('};
    // names( は「X steals / blocks / rebounds」(動詞)の実況
    final pattern = RegExp(r'\$(?:\{([^{}]{1,70})\}|([A-Za-z_][A-Za-z0-9_]*)) (' + words.join('|') + r')\b');
    final leaks = <String>[];
    for (final path in _libFiles()) {
      final body = File(path).readAsStringSync();
      for (final m in pattern.allMatches(body)) {
        final expr = m.group(1) ?? m.group(2)!;
        if (skip.any(expr.contains)) continue;
        leaks.add('$path:${body.substring(0, m.start).split('\n').length}  ${m.group(0)}');
      }
    }
    expect(leaks, isEmpty, reason: "1のときに複数形になる:\n${leaks.join('\n')}\nplural(数, '単数形') を通す。");
  });
}
