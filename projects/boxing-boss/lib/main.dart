import 'package:flutter/material.dart';

import 'store/tickets.dart';
import 'ui/app.dart';
import 'ui/controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ctl = await GameController.load();
  // スカウトチケット：ストアにつなぐのは待たずに始める（届いたら枚数が増えて画面が変わる）
  ctl.tickets = Tickets();
  ctl.tickets.initialize();
  runApp(BoxingApp(ctl: ctl));
}
