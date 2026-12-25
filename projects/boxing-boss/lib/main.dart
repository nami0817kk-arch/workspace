import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store/ad_service.dart';
import 'store/monetization.dart';
import 'store/review_prompt.dart';
import 'store/tickets.dart';
import 'ui/app.dart';
import 'ui/controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ctl = await GameController.load();
  // スカウトチケットと広告を消す：ストアにつなぐのは待たずに始める（届いたら枚数・広告の有無が変わる）。
  // ストアの通知を聞くのはチケットの窓口1か所で、広告を消すはそこから Monetization へ回る
  ctl.tickets = Tickets();
  try {
    final prefs = await SharedPreferences.getInstance();
    ctl.review = ReviewPrompt(prefs);
    final m = ctl.monetization = Monetization(prefs, tickets: ctl.tickets, ads: createAdService());
    unawaited(m.start());
  } catch (_) {
    unawaited(ctl.tickets.initialize()); // 端末の保存が読めなくても、チケットは使えるように
  }
  runApp(BoxingApp(ctl: ctl));
}
