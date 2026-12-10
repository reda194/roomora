import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import 'app.dart';
import 'app_persistence.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Compile the glass shaders up front so the first liquid-glass bar
  // renders as glass on its first frame.
  await LiquidGlassShaders.ensureLoaded();
  // Restore the cart, orders, favorites, session… saved on this device.
  final persistence = await AppPersistence.load();
  runApp(RoomoraApp(persistence: persistence));
}
