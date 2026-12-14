import 'dart:io';

import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/core/database/secure_key_vault.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Renders Concept 06 Onboarding -> Dashboard -> Modules across Desktop 1366x768 & Android 390x844/360x640 with Bangla/English & Light/Dark toggles', (tester) async {
    late Directory tempDir;
    late FarmFeloAppController controller;

    // Run real encrypted SQLite I/O outside Flutter's FakeAsync zone
    await tester.runAsync(() async {
      tempDir = await Directory.systemTemp.createTemp('farmfelo_widget_ui_');
      controller = await FarmFeloAppController.bootstrap(
        overrideAppDataDir: tempDir.path,
        overrideVault: InMemoryKeyVault(initialDbKey: '1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef'),
      );
    });

    addTearDown(() async {
      controller.dispose();
      await tester.runAsync(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
    });

    // 1. Desktop 1366x768 Onboarding renders cleanly
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(FarmFeloRootApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.textContaining('ফার্মফেলোতে স্বাগতম'), findsOneWidget);

    // Complete onboarding with sample Bangladesh farm data
    await tester.runAsync(() async {
      await controller.completeOnboarding(
        displayNameBn: 'মো. আব্দুর রহমান',
        role: FarmRole.farmOwner,
        locale: 'bn',
        loadSampleData: true,
      );
    });
    await tester.pump(const Duration(milliseconds: 300));

    // Dashboard displays real live SQLite farm & withdrawal banner in Bangla!
    expect(find.textContaining('রহমান ডেইরি ও মিশ্র খামার'), findsWidgets);
    expect(find.textContaining('প্রত্যাহার সতর্কতা'), findsOneWidget);

    // Live switch to English + Dark Mode!
    controller.setLocale('en');
    controller.setThemeMode(ThemeMode.dark);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Active Livestock'), findsOneWidget);
    expect(find.text('Net Operating Profit'), findsOneWidget);

    // Navigate through all core modules cleanly on Desktop
    for (final mod in const <FarmFeloModule>[
      FarmFeloModule.farms,
      FarmFeloModule.livestock,
      FarmFeloModule.poultry,
      FarmFeloModule.pets,
      FarmFeloModule.operations,
      FarmFeloModule.vetDesk,
      FarmFeloModule.inventory,
      FarmFeloModule.salesPurchases,
      FarmFeloModule.finance,
      FarmFeloModule.employees,
      FarmFeloModule.knowledge,
      FarmFeloModule.reports,
      FarmFeloModule.backupRestore,
      FarmFeloModule.settings,
    ]) {
      controller.selectModule(mod);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: 'Module $mod threw UI exception on Desktop 1366x768');
    }

    // 2. Android Phone 390x844 (Bangla Light Mode)
    controller.setLocale('bn');
    controller.setThemeMode(ThemeMode.light);
    controller.selectModule(FarmFeloModule.dashboard);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'Dashboard overflowed on 390x844 Android');

    // 3. Compact Android Phone 360x640
    tester.view.physicalSize = const Size(360, 640);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull, reason: 'Dashboard overflowed on compact 360x640 Android');
  });
}
