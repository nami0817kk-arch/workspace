// 公開サイト（site/）と法務ページ（legal/）を、公開する前に確かめる（goso-boat の site_files_test.dart を写して足したもの。1.1.0+43）。
//
// 2026-10-02 に /robots.txt が無く、Cloudflare Pages がトップページの HTML を返していたため、
// AdMob の「アプリを確認」が通らなかった（docs/app-pitfalls.md 8番）。置き忘れを公開前に止める。
// 公開後の実際の返り方は scripts/check-app-site.sh が外から確かめる（quadrillion-site.yml・quadrillion-ios-release.yml）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quadrillion/monetization/links.dart';

void main() {
  String read(String path) {
    final f = File(path);
    expect(f.existsSync(), isTrue, reason: '$path が無い');
    return f.readAsStringSync();
  }

  test('robots.txt が全部許可で、AdMob のクローラ（Google-adstxt）の行がある', () {
    final s = read('site/robots.txt');
    expect(s.toLowerCase(), isNot(contains('<html')));
    expect(s, contains('User-agent: *'));
    expect(s, contains('User-agent: Google-adstxt'));
    expect(RegExp(r'^Disallow:\s*/\s*$', multiLine: true).hasMatch(s), isFalse, reason: 'サイト全体を禁止していない');
  });

  test('app-ads.txt に AdMob の発行元の行がある（ほかのアプリと同じ）', () {
    expect(read('site/app-ads.txt').trim(), 'google.com, pub-6409014819339195, DIRECT, f08c47fec0942fa0');
  });

  test('404.html と入口がある（無いパスにトップページを返さない）', () {
    expect(read('site/404.html'), contains('<html'));
    expect(read('site/index.html'), allOf(contains('privacy.html'), contains('support.html'), contains('terms.html')));
  });

  test('法務ページは日英で、名義は「つるはし社」。本名・nami・0817 を出さない', () {
    for (final p in ['privacy', 'support', 'terms']) {
      final s = read('legal/$p.html');
      expect(s, contains('つるはし社'), reason: p);
      expect(s, contains('Tsuruhashi-sha'), reason: p);
      expect(s, contains('lang="en"'), reason: '$p に英語が無い');
      expect(s, contains('クアドリリオンゲーム'), reason: 'リリースの確かめはアプリ名で中身を見る');
      expect(s.toLowerCase(), isNot(contains('nami')), reason: p);
      expect(s, isNot(contains('0817')), reason: p);
      expect(s, isNot(contains('mailto:')), reason: '$p: 宛先はそのまま書かない（[at]）');
    }
  });

  test('プライバシーポリシー: AdMob が集める情報・ATT を使わない・13歳未満向けではない・課金2つ・広告の出方', () {
    final s = read('legal/privacy.html');
    for (final w in ['AdMob', 'IPアドレス', '端末の識別子', 'App Tracking Transparency', 'IDFA', '13歳未満', '広告を消す', 'セーブを増やす', '最初の6か月', '3か月ごと', 'App Store']) {
      expect(s, contains(w), reason: w);
    }
    for (final w in ['not directed at children under 13', 'Remove Ads', 'More Save Slots', 'first six in-game months', 'once every three months']) {
      expect(s, contains(w), reason: w);
    }
  });

  test('サポート: 不適切な広告の報告（Apple 2.5.18）・購入を復元・セーブの鍵', () {
    final s = read('legal/support.html');
    for (final w in ['不適切な広告', '購入を復元', 'セーブの枠2・枠3', 'inappropriate ad', 'Restore Purchases', 'Save slots 2 and 3']) {
      expect(s, contains(w), reason: w);
    }
  });

  test('アプリが開くページの置き場所と、ワークフローが確かめる置き場所が同じ', () {
    expect(Links.base, 'https://quadrillion.pages.dev');
    final release = read('../../.github/workflows/quadrillion-ios-release.yml');
    expect(release, contains('LEGAL_BASE_URL: ${Links.base}'));
    final site = read('../../.github/workflows/quadrillion-site.yml');
    expect(site, contains('--project-name=quadrillion'));
  });
}
