import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/bout.dart';
import '../game/career.dart';
import '../game/fighter.dart';
import '../game/gym.dart';
import '../game/world.dart';
import '../game/game.dart';
import '../game/spirit.dart';
import '../game/lang.dart';
import '../game/match.dart';
import '../game/rookie.dart';
import '../game/events.dart';
import '../game/goals.dart';
import '../game/living.dart';
import '../game/bonds.dart';
import '../game/happen.dart';
import '../game/twilight.dart';
import '../game/visits.dart';
import '../game/review.dart';
import '../game/naming.dart';
import 'sound.dart';
import '../store/monetization.dart';
import '../store/review_prompt.dart';
import '../store/tickets.dart';
import '../game/legacy.dart';
import '../game/persona.dart';
import '../game/promo.dart';
import '../game/scout.dart';
import '../game/training.dart';

/// 画面とゲームの間に立つ。変えたら保存して画面に知らせる
class GameController extends ChangeNotifier {
  GameController(this._game);
  Game? _game;

  /// 始めていなければ「始め方」の画面を出す
  bool get started => _game != null;
  Game get game => _game!;

  static const _key = 'save_v1';
  static const _langKey = 'lang';

  /// 読めなかった保存（消さずに別のキーへ残す）
  static const _brokenKey = 'save_v1_broken';

  /// 前の保存が読めなかった（始め方の画面で知らせる）
  bool saveBroken = false;

  static Future<GameController> load() async {
    Game? g;
    String? raw;
    var broken = false;
    try {
      final p = await SharedPreferences.getInstance();
      final l = p.getString(_langKey);
      // 初めては端末の言語で決める（日本語以外は英語）
      Lang.ja = l != null ? l == 'ja' : PlatformDispatcher.instance.locale.languageCode == 'ja';
      Sound.on = p.getBool('sound') ?? true;
      final s = p.getString(_key);
      raw = s;
      if (s != null) g = Game.fromJson(jsonDecode(s) as Map<String, dynamic>);
      // 顔の絵が入る前の保存には、絵を割り当てる
      if (g != null) {
        for (final f in [...g.fighters, ...g.prospects.map((p) => p.fighter)]) {
          if (f.face < 0) g.assignFace(f);
        }
        g.fixBodies();
        g.settleNames(); // 苗字が重なっている選手に別の名前を（2026-12-03）
      }
    } catch (_) {
      g = null; // 壊れた保存は読まない。新しく始めて上書きしても消えないよう、別のキーに残して知らせる
      broken = raw != null;
      if (raw != null) {
        try {
          final p = await SharedPreferences.getInstance();
          await p.setString(_brokenKey, raw);
          await p.remove(_key);
        } catch (_) {}
      }
    }
    return GameController(g)..saveBroken = broken;
  }

  Future<void> save() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (_game == null) {
        await p.remove(_key);
      } else {
        await p.setString(_key, jsonEncode(_game!.toJson()));
      }
      await p.setString(_langKey, Lang.ja ? 'ja' : 'en');
      await p.setBool('sound', Sound.on);
    } catch (_) {}
  }

  void _changed() {
    notifyListeners();
    save();
  }

  /// 閉じた週のまとめ（ホームの帯）
  int reportSeen = -1;
  void seeReport(int week) {
    reportSeen = week;
    notifyListeners();
  }

  WeekReport nextWeek() {
    final r = game.nextWeek();
    _changed();
    return r;
  }

  /// 全画面広告と「広告を消す」（main で本物につなぐ。テストでは無し＝広告は出ない）
  Monetization? monetization;

  /// 評価のお願い（main で本物につなぐ。テストでは無し）
  ReviewPrompt? review;

  /// その週に自分の選手の試合があったか（結果を見たすぐ後に広告を挟まない）
  bool get foughtThisWeek => game.history.any((r) => r.week == game.week) || game.fixtures.any((o) => o.week <= game.week);

  /// 「次の週へ」：番なら全画面広告を出して閉じるのを待ってから、週を進める。出せなくても週は進む
  Future<WeekReport> advanceWeek() async {
    final m = monetization;
    if (m != null) {
      try {
        await m.beforeNextWeek(game.week, foughtThisWeek: foughtThisWeek);
      } catch (_) {}
    }
    return nextWeek();
  }

  void acceptProspect(Prospect p) {
    game.acceptProspect(p);
    _changed();
  }

  void declineProspect(Prospect p) {
    game.declineProspect(p);
    _changed();
  }

  void setMenu(Fighter f, int day, Train t) {
    game.setMenu(f, day, t);
    _changed();
  }

  void setCare(Fighter f, InjuryCare c) {
    game.setCare(f, c);
    _changed();
  }

  void setRestChoice(Fighter f, int c) {
    game.setRestChoice(f, c);
    _changed();
  }

  void setRestWay(Fighter f, RestWay w) {
    game.setRestWay(f, w);
    _changed();
  }

  List<String> afterWord(Fighter f, AfterWord w) {
    final r = game.afterWord(f, w);
    _changed();
    return r;
  }

  void setDelegated(Fighter f, bool on) {
    game.setDelegated(f, on);
    _changed();
  }

  void enterRookie(Fighter f) {
    game.enterRookie(f);
    _changed();
  }

  String chooseGoal(Fighter f, Goal g) {
    final r = game.chooseGoal(f, g);
    _changed();
    return r;
  }

  void setSupport(Fighter f, bool on) {
    game.setSupport(f, on);
    _changed();
  }

  void introduceJob(Fighter f) {
    game.introduceJob(f);
    _changed();
  }

  void quitSchool(Fighter f) {
    game.quitSchool(f);
    _changed();
  }

  void setSparPartner(Fighter f, Fighter? p) {
    game.setSparPartner(f, p);
    _changed();
  }

  String answer(Pending p, int i) {
    final r = game.answer(p, i);
    _changed();
    return r;
  }

  void farewell(Fighter f) {
    game.farewell(f);
    _changed();
  }

  void retireTo(Fighter f, Path p) {
    game.retireTo(f, p);
    _changed();
  }

  String adviseRetire(Fighter f) {
    final r = game.adviseRetire(f);
    _changed();
    return r;
  }

  void goVisit(Fighter f, Visit v) {
    game.goVisit(f, v);
    _changed();
  }

  void callPartner(Partner p, Fighter f) {
    game.callPartner(p, f: f);
    _changed();
  }

  void setCornerDelegated(Fighter f, bool on) {
    game.setCornerDelegated(f, on);
    _changed();
  }

  void delegateAll(Fighter f) {
    game.delegateAll(f);
    _changed();
  }

  void enterAClass(Fighter f) {
    game.enterAClass(f);
    _changed();
  }

  void goTrip(Fighter f, Trip t) {
    game.goTrip(f, t);
    _changed();
  }

  void askMatch(Fighter f, MatchOption o, WhenWanted when) {
    game.askMatch(f, o, when);
    _changed();
  }

  void setPace(Fighter f, FightPace p) {
    f.paceIdx = p.index;
    _changed();
  }

  void ease(Fighter f) {
    game.ease(f);
    _changed();
  }

  void setPlan(Fighter f, TrainPlan p) {
    game.setPlan(f, p);
    _changed();
  }

  void setAllMenu(Fighter f, List<Train> menu) {
    for (var i = 0; i < 6; i++) {
      game.setMenu(f, i, menu[i]);
    }
    _changed();
  }

  /// 音を入れる・切る
  void toggleSound() {
    Sound.setOn(!Sound.on, resume: 'bgm_gym');
    _changed();
  }

  void toggleLang() {
    Lang.ja = !Lang.ja;
    _changed();
  }

  void acceptOffer(Offer o) {
    game.acceptOffer(o);
    _changed();
  }

  void declineOffer(Offer o) {
    game.declineOffer(o);
    _changed();
  }

  bool challenge(Fighter f, Npc n, Tier t, bool title) {
    final ok = game.challenge(f, n, t, title);
    _changed();
    return ok;
  }

  FightRec finishBout(Offer o, Bout b) {
    final r = game.applyBout(o, b);
    _changed();
    return r;
  }

  FightRec autoBout(Offer o) {
    final b = game.makeBout(o, coachAbsent: true)..runToEnd();
    return finishBout(o, b);
  }

  bool upgrade(Facility f) {
    final ok = game.upgrade(f);
    _changed();
    return ok;
  }

  bool hire(Trainer t) {
    final ok = game.hire(t);
    _changed();
    return ok;
  }

  void fire(Trainer t) {
    game.fire(t);
    _changed();
  }

  bool assign(Fighter f, Trainer t) {
    final ok = game.assign(f, t);
    _changed();
    return ok;
  }

  List<Candidate> visitPlace(Place p) {
    final r = game.visitPlace(p);
    _changed();
    return r;
  }

  void watchCandidate(Candidate c) {
    game.watch(c);
    _changed();
  }

  /// スカウトチケット（端末に置く。main で本物のストアにつなぎ直す）
  Tickets tickets = Tickets.offline();

  /// チケットを1枚使って名伯楽から1人紹介してもらう。ゲームを先に保存してから1枚減らす
  /// （途中で落ちても、払ったぶんの子が消えることはない）
  Future<Candidate?> useTicket() async {
    if (tickets.count <= 0 || game.mentorBlock() != null) return null;
    final c = game.mentorReferral();
    if (c == null) return null;
    notifyListeners();
    await save();
    await tickets.spend();
    return c;
  }

  bool signMentor(Candidate c) {
    final ok = game.signMentor(c);
    _changed();
    return ok;
  }

  bool persuade(Candidate c, Line l, Terms t) {
    final ok = game.persuade(c, l, t);
    _changed();
    return ok;
  }

  void dropCandidate(Candidate c) {
    game.dropCandidate(c);
    _changed();
  }

  /// ゲームを動かして保存する（④以降の小さな操作はこれで）
  T act<T>(T Function() f) {
    final r = f();
    _changed();
    return r;
  }

  bool negotiate(Offer o, Ask a) {
    final ok = game.negotiate(o, a);
    _changed();
    return ok;
  }

  Show? planShow(int v, bool tv, List<Fighter> card, {int promo = 0}) {
    final s = game.planShow(v, tv, card, promo: promo);
    _changed();
    return s;
  }

  /// 選手の画面を開いた（最初の導き）
  void openedFighter() {
    if (game.legacy.guide != 0) return;
    game.guideCheck(opened: 'fighter');
    _changed();
  }

  void skipGuide() {
    game.skipGuide();
    _changed();
  }

  void seeHint(String key) {
    if (game.hintSeen(key)) return;
    game.seeHint(key);
    _changed();
  }

  void retireBoss() {
    game.retireBoss();
    _changed();
  }

  void seekFight(Fighter f, {int kind = 0}) {
    game.seekFight(f, kind: kind);
    _changed();
  }

  void enterTest(Fighter f) {
    game.enterTest(f);
    _changed();
  }

  bool move() {
    final ok = game.move();
    _changed();
    return ok;
  }

  void repay(int v) {
    game.repay(v);
    _changed();
  }

  void sellFighter(Fighter f) {
    game.sellFighter(f);
    _changed();
  }

  void sellFacility(Facility f) {
    game.sellFacility(f);
    _changed();
  }

  void keep(Leave l, {bool pay = false}) {
    game.keep(l, pay: pay);
    _changed();
  }

  void letGo(Leave l) {
    game.letGo(l);
    _changed();
  }

  void release(Fighter f) {
    game.release(f);
    _changed();
  }

  void retire(Fighter f, bool asTrainer) {
    game.retire(f, asTrainer: asTrainer);
    _changed();
  }

  bool changeClass(Fighter f, int cls) {
    final ok = game.changeClass(f, cls);
    _changed();
    return ok;
  }

  /// 名伯楽の紹介で、まだ迎え入れていない子の数（チケットを使った分）
  int get pendingReferrals => _game?.scoutState.candidates.where((c) => c.place == Place.mentor).length ?? 0;

  /// 最初からやり直す（始め方の画面に戻る）。迎え入れる前の紹介の子がいたら、使ったチケットを戻す（払ったぶんを消さない）
  void restart() {
    final refund = pendingReferrals;
    _game = null;
    _changed();
    if (refund > 0) tickets.refund(refund);
  }

  /// 始め方・経歴・名前を決めて始める
  void start({required StartMode mode, required Background bg, String gymName = '', String boss = ''}) {
    _game = Game.newGame(DateTime.now().millisecondsSinceEpoch & 0x7fffffff, mode: mode, bg: bg, gymName: gymName, boss: boss);
    _changed();
  }

  void setAim(Fighter f, Style? s) {
    game.setAim(f, s);
    _changed();
  }

  bool startLearning(Fighter f, Tech t) {
    final ok = game.startLearning(f, t);
    _changed();
    return ok;
  }

  bool startCamp(Fighter f, Camp c) {
    final ok = game.startCamp(f, c);
    _changed();
    return ok;
  }

  void setCut(Fighter f, CutPlan p) {
    game.setCut(f, p);
    _changed();
  }

  void acceptProposal(Proposal p) {
    game.acceptProposal(p);
    _changed();
  }

  void declineProposal(Proposal p) {
    game.declineProposal(p);
    _changed();
  }

  bool doctorCheck(Fighter f) {
    final ok = game.doctorCheck(f);
    _changed();
    return ok;
  }
}
