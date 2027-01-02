import 'dart:async';

import 'package:farmfelo/app/adaptive_shell.dart';
import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/core/local_sync/local_sync_widgets.dart';
import 'package:farmfelo/core/local_sync/sync_background.dart';
import 'package:farmfelo/core/services/app_updater.dart';
import 'package:farmfelo/core/services/update_widgets.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:farmfelo/features/onboarding/onboarding_and_lock_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Android starts it with `--background` after a restart of the phone, when only local sync
/// is needed. Then the screens wait for a window.
Future<void> main(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Listens from the start, because the window can come while the database opens.
  final window = arguments.contains('--background') ? firstWindow() : null;
  final controller = await FarmFeloAppController.bootstrap();
  // It goes on by itself where the person left it on.
  unawaited(controller.localSync.start());
  if (window != null) await window;
  _whenWindowCloses(controller);
  runApp(FarmFeloRootApp(controller: controller));
}

/// Local sync can go on after the window was closed. The PIN is then asked again when the
/// window comes back, and on Windows an update installs by itself meanwhile.
void _whenWindowCloses(FarmFeloAppController controller) {
  final updater = AppUpdater.instance, background = SyncBackground.instance;
  Future<void> update() async {
    if (updater.step == UpdateStep.ready && await background.isHidden()) {
      await updater.installHidden();
    }
  }

  AppLifecycleListener(onDetach: controller.lockApp);
  updater.addListener(update);
  background.onHidden = () {
    controller.lockApp();
    update();
  };
}

class FarmFeloRootApp extends StatelessWidget {
  const FarmFeloRootApp({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final isBangla = controller.isBangla;
        return MaterialApp(
          title: 'FarmFelo — ফার্মফেলো',
          debugShowCheckedModeBanner: false,
          locale: isBangla ? const Locale('bn', 'BD') : const Locale('en', 'US'),
          supportedLocales: const <Locale>[
            Locale('bn', 'BD'),
            Locale('en', 'US'),
          ],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: controller.themeMode,
          theme: FarmFeloTheme.build(brightness: Brightness.light, isBangla: isBangla),
          darkTheme: FarmFeloTheme.build(brightness: Brightness.dark, isBangla: isBangla),
          home: controller.needsOnboarding
              ? OnboardingScreen(controller: controller)
              : controller.isLocked
                  ? PinLockScreen(controller: controller)
                  : FarmFeloAdaptiveShell(controller: controller),
          builder: (context, child) => UpdateGate(
            bengali: isBangla,
            child: SyncNotice(
              controller.localSync,
              bengali: isBangla,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}
