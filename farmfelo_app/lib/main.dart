import 'package:farmfelo/app/adaptive_shell.dart';
import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/core/app_version.dart';
import 'package:farmfelo/core/services/github_update_service.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:farmfelo/features/onboarding/onboarding_and_lock_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = await FarmFeloAppController.bootstrap();
  runApp(FarmFeloRootApp(controller: controller));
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
          builder: (context, child) => AutoUpdateGate(
            repoName: 'FarmFelo',
            currentVersion: kAppVersion,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}
