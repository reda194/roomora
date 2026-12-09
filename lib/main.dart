import 'package:flutter/material.dart';

import 'app.dart';
import 'app_persistence.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Restore the cart, orders, favorites, session… saved on this device.
  final persistence = await AppPersistence.load();
  runApp(RoomoraApp(persistence: persistence));
}
