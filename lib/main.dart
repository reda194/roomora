import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import 'app.dart';
import 'app_persistence.dart';
import 'core/backend/app_config.dart';
import 'core/backend/live_backend.dart';
import 'core/backend/live_sync.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Compile the glass shaders up front so the first liquid-glass bar
  // renders as glass on its first frame.
  await LiquidGlassShaders.ensureLoaded();
  final persistence = await AppPersistence.load();

  final AppConfig? config;
  try {
    config = AppConfig.fromEnvironment();
  } on StateError catch (e) {
    runApp(_ConfigErrorApp(e.message));
    return;
  }

  if (config == null) {
    if (kReleaseMode) {
      // Never ship demo data as if it were the store.
      runApp(
        const _ConfigErrorApp(
          'This build has no backend configuration. Build with '
          '--dart-define-from-file=config/<env>.json.',
        ),
      );
      return;
    }
    debugPrint(
      'Roomora: no backend configuration — running on demo (Figma) data.',
    );
    runApp(RoomoraApp(persistence: persistence));
    return;
  }

  // Live: restore the session from secure storage, then start.
  final backend = await LiveBackend.initialize(config);
  await persistence.migrateToLive(guestCartKey: LiveSync.guestCartKey);
  runApp(RoomoraApp(persistence: persistence, backend: backend));
}

/// Shown instead of the app when the build is misconfigured.
class _ConfigErrorApp extends StatelessWidget {
  const _ConfigErrorApp(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Roomora can’t start: $message',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );
}
