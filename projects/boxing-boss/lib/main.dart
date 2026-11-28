import 'package:flutter/material.dart';

import 'ui/app.dart';
import 'ui/controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ctl = await GameController.load();
  runApp(BoxingApp(ctl: ctl));
}
