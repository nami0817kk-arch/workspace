// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => '護送ボート';

  @override
  String get tagline => '囚人を舟で向こう岸へ。1人も逃がすな。';

  @override
  String get start => 'はじめる';

  @override
  String continueAt(String id) {
    return 'つづきから（$id）';
  }

  @override
  String get chooseStage => 'ステージを選ぶ';

  @override
  String get stages => 'ステージ';

  @override
  String levelLocked(String id) {
    return '$id、まだ遊べない';
  }

  @override
  String levelStars(String id, int stars) {
    return '$id、星$stars';
  }

  @override
  String get placeLeft => '手前の岸';

  @override
  String get placeRight => '向こう岸';

  @override
  String get placeIsland => '中州';

  @override
  String goTo(String place) {
    return '$placeへ';
  }

  @override
  String boatIsAt(String place) {
    return '舟は$placeにある';
  }

  @override
  String boatSeats(int n) {
    return '舟は$n席まで';
  }

  @override
  String boatSeatsCuffed(int n) {
    return '舟は$n席まで（手錠の2人は2席）';
  }

  @override
  String get needSomeone => '先に誰かを舟に乗せる';

  @override
  String get noRower => '舟を漕げるのは警官と看守長だけ';

  @override
  String get notAdjacent => 'そこへは直接行けない';

  @override
  String get unsolvable => 'ここからは渡しきれない。一手戻して';

  @override
  String hintSay(String load, String place) {
    return '$loadで$placeへ';
  }

  @override
  String get hintJoin => '＋';

  @override
  String get undo => '一手戻す';

  @override
  String get restart => '最初から';

  @override
  String get hint => 'ヒント';

  @override
  String failBoat(int guard, int weight) {
    return '舟の上で 見張り$guard人分に 囚人$weight人分。\n見張りが足りず、川へ飛び込んだ。';
  }

  @override
  String failAlone(String place) {
    return '$placeに囚人だけが残った。';
  }

  @override
  String failBank(String place, int guard, int weight) {
    return '$placeで 見張り$guard人分に 囚人$weight人分。\n見張りが足りなかった。';
  }

  @override
  String personLabel(String name, String where) {
    return '$name、$where';
  }

  @override
  String get onBoat => '舟の上';

  @override
  String get coachTap => '警官や囚人をタップすると舟に乗る';

  @override
  String coachGo(String button) {
    return '乗せたら、下の「$button」を押す';
  }

  @override
  String tallyGuard(int n) {
    return '見張り$n';
  }

  @override
  String tallyPrisoner(int n) {
    return '囚人$n';
  }

  @override
  String get backToStages => 'ステージ選択へ';

  @override
  String tripsCount(int n) {
    return '$n回';
  }

  @override
  String par(int n) {
    return '最短 $n回';
  }

  @override
  String get escaped => '脱走された';

  @override
  String get cleared => '全員護送';

  @override
  String get noteHint => 'ヒントを使ったので星2つまで';

  @override
  String get noteBest => '最短で渡りきった';

  @override
  String noteParFor3(int n) {
    return '$n回で渡れば星3つ';
  }

  @override
  String crossedIn(int n) {
    return '$n回で渡りきった';
  }

  @override
  String get nextLevel => '次の面へ';

  @override
  String allCleared(int n) {
    return '全$n面 クリア';
  }

  @override
  String get again => 'もう一度';

  @override
  String get stageSelect => 'ステージ選択';

  @override
  String get gotIt => 'わかった';

  @override
  String get rulesTitle => '決まり';

  @override
  String rulesBody(int cap) {
    return '・岸でも舟の上でも、見張りが囚人より少ないと逃げる\n・見張りのいない所に囚人を残しても逃げる\n・舟は$cap席。漕げる人がいないと出せない';
  }

  @override
  String get rulesIsland => '・舟は「手前の岸と中州」「中州と向こう岸」の間を行き来する。岸から岸へ直接は行けない';

  @override
  String get rolePolice => '警官';

  @override
  String get roleChief => '看守長';

  @override
  String get roleDog => '警察犬';

  @override
  String get rolePrisoner => '囚人';

  @override
  String get roleBoss => 'ボス';

  @override
  String get roleCuffed => '手錠の2人';

  @override
  String get descPolice => '見張り1人分。舟を漕げる';

  @override
  String get descChief => '見張り2人分。舟を漕げる';

  @override
  String get descDog => '見張り1人分。舟は漕げない';

  @override
  String get descPrisoner => '見張りが1人分要る';

  @override
  String get descBoss => '1人で見張りが2人分要る';

  @override
  String get descCuffed => '2人で見張り2人分。舟の席を2つ使う';

  @override
  String get roleRookie => '新人警官';

  @override
  String get descRookie => '見張り1人分。舟を漕げる。ただし、ほかの見張りと一緒のときだけ見張れる';

  @override
  String get world1 => '川べり';

  @override
  String get world2 => '看守長';

  @override
  String get world3 => '手錠';

  @override
  String get world4 => 'ボス';

  @override
  String get world5 => '警察犬';

  @override
  String get world6 => '中州';

  @override
  String get intro1Title => '囚人を向こう岸へ';

  @override
  String get intro1Body =>
      '警官や囚人をタップして舟に乗せ、「向こう岸へ」で渡す。\n岸でも舟の上でも、囚人より警官が少ないと逃げる。\n警官のいない岸に囚人を残しても逃げる。';

  @override
  String get intro2Title => '看守長が来た';

  @override
  String get intro2Body => '看守長は1人で囚人2人分を見張れる。舟も漕げる。';

  @override
  String get intro3Title => '手錠の2人';

  @override
  String get intro3Body => '2人はつながっていて離れられない。見張りは2人分、舟の席も2つ使う。';

  @override
  String get intro4Title => 'ボスが来た';

  @override
  String get intro4Body => 'ボスは1人でも見張りが2人分いる。舟の上でも同じ。';

  @override
  String get intro5Title => '警察犬が来た';

  @override
  String get intro5Body => '警察犬は囚人1人を見張れる。でも舟は漕げない。';

  @override
  String get intro6Title => '川に中州がある';

  @override
  String get intro6Body =>
      '舟は「手前の岸と中州」「中州と向こう岸」の間を行き来する。岸から岸へ直接は行けない。\n中州に人を残すこともできる。中州でも見張りが要る。';

  @override
  String get world7 => '総力戦';

  @override
  String get world8 => '鬼門';

  @override
  String get intro7Title => '総力戦';

  @override
  String get intro7Body => '中州に、看守長も警察犬もボスも手錠の2人も。\nこれまでの決まりを全部使って渡しきる。';

  @override
  String get intro8Title => '鬼門';

  @override
  String get intro8Body => '全部の組み合わせを解いて選び抜いた、最難関だけの舞台。\n最短で渡れたら本物。';

  @override
  String get world9 => '新人警官';

  @override
  String get intro9Title => '新人警官が来た';

  @override
  String get intro9Body =>
      '新人警官は舟を漕げて、見張り1人分。\nでも、ほかの見張り（警官・看守長・警察犬）と一緒のときだけ見張れる。\n新人警官と囚人だけになると、岸でも舟の上でも逃げる。';

  @override
  String get hintWithAd => '動画で\nヒント';

  @override
  String get hintDeclined => '動画を最後まで見るとヒントが出る';

  @override
  String removeAds(String price) {
    return '広告を消す（$price）';
  }

  @override
  String get restorePurchases => '購入を復元';

  @override
  String get adFreeOn => '広告なし';

  @override
  String get purchaseThanks => '広告を消しました。ご購入ありがとうございます！';

  @override
  String get purchaseRestored => '購入を復元しました';

  @override
  String get purchaseNothing =>
      '復元できる購入が見つかりませんでした。電波のある所で、購入したときの Apple ID でサインインしているか確かめてください';

  @override
  String get purchaseFailed => '購入できませんでした。支払いが済んでいれば、少しして自動で広告が消えます';

  @override
  String get kicker => '脱獄させるな！';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingSound => '効果音';

  @override
  String get settingHaptics => '振動';

  @override
  String get licenses => 'ライセンス';

  @override
  String get resetProgress => '進み具合を消す';

  @override
  String get resetConfirmTitle => '進み具合を消しますか？';

  @override
  String get resetConfirmBody => '星・記録・実績がすべて消えます。「広告を消す」の購入はそのまま残ります。';

  @override
  String get cancel => 'やめる';

  @override
  String get doReset => '消す';

  @override
  String get resetDone => '進み具合を消しました';

  @override
  String personalBest(int n) {
    return '自己ベスト $n回';
  }

  @override
  String get newRecord => '新記録！';

  @override
  String get placeBoat => '舟';

  @override
  String get lockedHint => '前の面を解くと開く';

  @override
  String get world9Lock => '舞台7を解くと開く';

  @override
  String get world9Open => '舞台9「新人警官」が開いた！';

  @override
  String get failRookieBoat => '舟の上で 新人警官だけでは見張れない。\n囚人が川へ飛び込んだ。';

  @override
  String failRookie(String place) {
    return '$placeで 新人警官だけでは見張れなかった。';
  }

  @override
  String get hintNoAd => '動画の準備ができていません。少し待ってもう一度';

  @override
  String daily(String id) {
    return '今日の1問（$id）';
  }

  @override
  String get dailyDoneLabel => '今日の1問 達成済み';

  @override
  String dailyStreak(int n) {
    return '連続$n日';
  }

  @override
  String dailyCleared(int n) {
    return '今日の1問 達成！ 連続$n日';
  }

  @override
  String get dailyAbout => '星3で解くと達成';

  @override
  String get records => '記録';

  @override
  String get statClears => '解いた面';

  @override
  String get statStars => '星';

  @override
  String get statThree => '星3の面';

  @override
  String get statEscapes => '脱走された回数';

  @override
  String get statTrips => '舟を出した回数';

  @override
  String get statStreak => '今日の1問の最長連続';

  @override
  String get achievementsTitle => '実績';

  @override
  String achUnlocked(String name) {
    return '実績: $name';
  }

  @override
  String nightmareLock(int need, int now) {
    return '舞台1〜7で★$needを集めると開く（いま★$now）';
  }

  @override
  String get ach_firstClear => '初めての護送';

  @override
  String get achDesc_firstClear => '最初の面を解く';

  @override
  String get ach_clears10 => '見習い看守';

  @override
  String get achDesc_clears10 => '10面を解く';

  @override
  String get ach_clears60 => '一人前の看守';

  @override
  String get achDesc_clears60 => '60面を解く';

  @override
  String get ach_allClear => '伝説の看守';

  @override
  String get achDesc_allClear => '全120面を解く';

  @override
  String get ach_threeStar30 => '最短の達人';

  @override
  String get achDesc_threeStar30 => '30面を星3で解く';

  @override
  String get ach_threeStarAll => '完全護送';

  @override
  String get achDesc_threeStarAll => '全面を星3で解く';

  @override
  String get ach_escape10 => '逃げられ上手';

  @override
  String get achDesc_escape10 => '10回脱走される';

  @override
  String get ach_escape100 => '脱獄の名所';

  @override
  String get achDesc_escape100 => '100回脱走される';

  @override
  String get ach_nightmareThree => '鬼門を越えて';

  @override
  String get achDesc_nightmareThree => '鬼門の面を星3で解く';

  @override
  String get ach_dailyWeek => '毎日の見回り';

  @override
  String get achDesc_dailyWeek => '今日の1問を7日続けて達成';

  @override
  String startGoal(int n) {
    return '最短$n回で★3';
  }

  @override
  String get resumed => '続きから';

  @override
  String triesClear(int n) {
    return '$n回目の挑戦でクリア！';
  }

  @override
  String worldClear(int no, String name, int got, int max) {
    return '舞台$no「$name」クリア！ ★$got/$max';
  }

  @override
  String nightmareNeed(int n) {
    return '鬼門まで あと★$n';
  }

  @override
  String get taunt1 => 'あばよ！';

  @override
  String get taunt2 => 'お先に〜';

  @override
  String get taunt3 => 'へへっ';

  @override
  String get taunt4 => '自由だー！';

  @override
  String timeLine(String t) {
    return 'タイム $t';
  }

  @override
  String bestTimeLine(String t) {
    return '最速 $t';
  }

  @override
  String get fastest => '最速！';

  @override
  String get noUndoClear => '一手も戻さずにクリア';

  @override
  String rankUp(String name) {
    return '階級が上がった: $name';
  }

  @override
  String rankNext(int n) {
    return '次の階級まで ★$n';
  }

  @override
  String get reminder => '今日の1問のお知らせ';

  @override
  String get reminderBody => '今日の1問が届いています。星3で達成！';

  @override
  String get reminderDenied => 'お知らせが許可されていません。iPhone の設定から許可してください';

  @override
  String get rank0 => '見習い';

  @override
  String get rank1 => '巡査';

  @override
  String get rank2 => '巡査長';

  @override
  String get rank3 => '巡査部長';

  @override
  String get rank4 => '警部補';

  @override
  String get rank5 => '警部';

  @override
  String get rank6 => '警視';

  @override
  String get rank7 => '警視正';

  @override
  String get rank8 => '警視長';

  @override
  String get rank9 => '警視総監';

  @override
  String get ach_perfect1 => '川べりの達人';

  @override
  String get achDesc_perfect1 => '舞台1「川べり」の全面を星3で解く';

  @override
  String get ach_perfect2 => '看守長の達人';

  @override
  String get achDesc_perfect2 => '舞台2「看守長」の全面を星3で解く';

  @override
  String get ach_perfect3 => '手錠の達人';

  @override
  String get achDesc_perfect3 => '舞台3「手錠」の全面を星3で解く';

  @override
  String get ach_perfect4 => 'ボスの達人';

  @override
  String get achDesc_perfect4 => '舞台4「ボス」の全面を星3で解く';

  @override
  String get ach_perfect5 => '警察犬の達人';

  @override
  String get achDesc_perfect5 => '舞台5「警察犬」の全面を星3で解く';

  @override
  String get ach_perfect6 => '中州の達人';

  @override
  String get achDesc_perfect6 => '舞台6「中州」の全面を星3で解く';

  @override
  String get ach_perfect7 => '総力戦の達人';

  @override
  String get achDesc_perfect7 => '舞台7「総力戦」の全面を星3で解く';

  @override
  String get ach_perfect8 => '鬼門の達人';

  @override
  String get achDesc_perfect8 => '舞台8「鬼門」の全面を星3で解く';

  @override
  String get ach_perfect9 => '新人教育係';

  @override
  String get achDesc_perfect9 => '舞台9「新人警官」の全面を星3で解く';

  @override
  String get ach_firstTryThree => '一発護送';

  @override
  String get achDesc_firstTryThree => '1回目の挑戦で星3を取る';

  @override
  String get ach_nightmareNoUndo => '戻らない勇気';

  @override
  String get achDesc_nightmareNoUndo => '一手も戻さずに鬼門の面を解く';

  @override
  String get sep => '・';

  @override
  String get colon => '：';

  @override
  String get purchasePending => '購入の手続きが保留中です。完了すると広告が消えます';

  @override
  String get privacyPolicy => 'プライバシーポリシー';

  @override
  String get supportAndAdReport => 'お問い合わせ・広告の報告';

  @override
  String linkFailed(String url) {
    return '開けなかった: $url';
  }

  @override
  String get restoreFailed => '購入を復元できませんでした。時間をおいてもう一度お試しください';

  @override
  String get hintLoading => '動画を読み込んでいます…';

  @override
  String get hintShowFailed => '動画を表示できませんでした。全画面表示にしてもう一度';

  @override
  String get dailyNeedsNoHint => '今日の1問は、ヒントなしの星3で達成になります';
}
