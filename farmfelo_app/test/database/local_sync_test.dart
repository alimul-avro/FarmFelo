import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/core/database/farmfelo_sync.dart';
import 'package:farmfelo/core/database/schema_ddl.dart';
import 'package:farmfelo/core/database/secure_key_vault.dart';
import 'package:farmfelo/core/local_sync/db_sync.dart';
import 'package:farmfelo/core/local_sync/local_sync.dart';
import 'package:farmfelo/core/local_sync/local_sync_widgets.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:flutter/material.dart' hide Row;
import 'package:flutter_test/flutter_test.dart';

class _Device {
  _Device(this.phone, this.port);
  final bool phone;
  final int port;
  final Directory dir = Directory.systemTemp.createTempSync('farmfelo_sync');
  late final FarmFeloAppController app;
  late final LocalSync sync;
  int applied = 0;

  Future<void> open() async {
    app = await FarmFeloAppController.bootstrap(
      overrideAppDataDir: dir.path,
      overrideVault: InMemoryKeyVault(initialDbKey: (phone ? 'a' : 'b') * 64),
    );
    sync = farmFeloSync(app.db, dir.path, onApplied: () => applied++, testNetwork: true, isPhone: phone, port: port);
  }

  Object? one(String sql, [List<Object?> args = const <Object?>[]]) {
    final rows = app.db.select(sql, args);
    return rows.isEmpty ? null : rows.first.values.first;
  }

  int count(String table) => one('SELECT COUNT(*) FROM $table')! as int;

  Future<void> close() async {
    sync.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    app.dispose();
    await _delete(dir);
  }
}

Future<void> _until(bool Function() ok) async {
  final end = DateTime.now().add(const Duration(seconds: 12));
  while (!ok()) {
    if (DateTime.now().isAfter(end)) fail('timed out');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// Windows can keep a file that sync just wrote busy for a moment.
Future<void> _delete(Directory dir) async {
  final end = DateTime.now().add(const Duration(seconds: 10));
  while (true) {
    try {
      return dir.deleteSync(recursive: true);
    } on FileSystemException {
      if (DateTime.now().isAfter(end)) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}

/// Free for TCP and UDP. Windows keeps whole ranges of ports for itself, for each of the two apart.
Future<int> _freePort() async {
  for (var wanted = 0;; wanted = 20000 + Random().nextInt(20000)) {
    var port = wanted;
    try {
      final tcp = await ServerSocket.bind('127.0.0.1', wanted);
      port = tcp.port;
      await tcp.close();
      (await RawDatagramSocket.bind('127.0.0.1', port, reuseAddress: false)).close();
      return port;
    } on SocketException catch (e) {
      debugPrint('Port $port is not free: ${e.osError}');
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Device pc, phone;
  setUp(() async {
    final port = await _freePort();
    pc = _Device(false, port);
    phone = _Device(true, port);
    await pc.open();
    await phone.open();
  });
  tearDown(() async {
    await phone.close();
    await pc.close();
  });

  Future<void> connect() async {
    await pc.sync.setOn(true);
    await phone.sync.setOn(true);
    pc.sync.onAsk = (ask) => ask.allow();
    await pc.sync.setOpen(true);
    await phone.sync.look();
    await phone.sync.connect(phone.sync.nearby.single, (_) async => true);
  }

  void consistent() {
    for (final d in <_Device>[pc, phone]) {
      expect(d.app.db.runIntegrityCheck().isHealthy, isTrue);
      expect(d.count('sync_pending'), 0);
    }
  }

  Future<void> sample(_Device d, String name) =>
      d.app.completeOnboarding(displayNameBn: name, role: FarmRole.farmOwner, locale: 'en', loadSampleData: true);

  test('every table either travels or stays on purpose', () {
    final travels = farmFeloSyncTables.map((t) => t.name).toSet();
    expect(travels.intersection(farmFeloLocalTables), isEmpty);
    expect(travels.union(farmFeloLocalTables), kAuthoritativeConcreteTables.toSet());
  });

  test('the corrections change nothing in data that no sync touched', () async {
    await sample(pc, 'Owner');
    final a = pc.app, tables = farmFeloSyncTables.map((t) => t.name).toSet();
    a.animalRepo.logPoultryDailyRecord(actor: a.actor, batchId: 'sample_pb_sonali_02', recordDate: '2030-01-01', mortalityCount: 3, addedCount: 1);
    a.financeRepo.recordStockMovement(actor: a.actor, farmId: a.activeFarm!.id, itemId: 'sample_inv_feed1', movementType: 'usage_out', qtyDeltaBase: -500);
    a.financeRepo.recordLoanRepayment(
      actor: a.actor,
      loanId: 'sample_loan_01',
      accountId: 'sample_acc_cash',
      principalPaidPoisha: 1000,
      interestPaidPoisha: 50,
    );
    a.animalRepo.moveAnimalToShed(actor: a.actor, animalId: 'sample_cow_01', toShedId: 'sample_shed_quarantine', movementKind: 'quarantine_in');
    final before = a.db.select('SELECT total_changes() AS n').first['n'];
    await correctFarmFeloRows(FarmFeloSyncDb(a.db), tables);
    expect(a.db.select('SELECT total_changes() AS n').first['n'], before);
  });

  test('no other work runs inside a transaction of sync', () async {
    await sample(pc, 'Owner');
    final data = DbSync(
      db: () async => _Watched(FarmFeloSyncDb(pc.app.db)),
      tables: farmFeloSyncTables,
      deviceName: 'PC',
      isPhone: false,
      filesDir: pc.dir,
    );
    await data.prepare();
    await data.joined();
    final session = data.session((_) async {});
    await session.start();
    data.close();
    expect(_Watched.seen, greaterThan(2));
  });

  test('two devices with farms of their own share both, and who uses each one stays', () async {
    await pc.app.completeOnboarding(displayNameBn: 'Owner', role: FarmRole.farmOwner, locale: 'en', pin: '1234', initialFarmNameBn: 'PC farm');
    await phone.app.completeOnboarding(displayNameBn: 'Vet', role: FarmRole.veterinarian, locale: 'bn', initialFarmNameBn: 'Phone farm');
    final file = File('${pc.dir.path}/guide.txt')..writeAsStringSync('zebrafever needs rest');
    await pc.app.knowledgeRepo.importLocalReferenceFile(
      actor: pc.app.actor,
      sourceFile: file,
      titleBn: 'Guide',
      speciesCode: 'cattle',
      topicCode: 'disease',
    );
    await connect();
    await _until(() => phone.count('farms') == 2 && pc.count('farms') == 2 && phone.count('knowledge_files') == 1);
    for (final d in <_Device>[pc, phone]) {
      expect(d.app.identityRepo.listActiveUsers(), hasLength(2));
      d.app.reloadAll();
    }
    expect(pc.app.currentUser!.displayNameBn, 'Owner');
    expect([phone.app.currentUser!.displayNameBn, phone.app.currentUser!.role], <Object>['Vet', FarmRole.veterinarian]);
    expect([pc.app.localeCode, phone.app.localeCode], <String>['en', 'bn']);
    expect(phone.app.identityRepo.lastUserId(), phone.app.currentUser!.id);
    final found = phone.app.knowledgeRepo.searchDocuments(query: 'zebrafever').single;
    final copy = phone.app.knowledgeRepo.resolveLocalDocumentFile(found.localPdfRelativePath)!;
    await _until(copy.existsSync);
    expect(copy.readAsStringSync(), 'zebrafever needs rest');
    expect(await phone.app.identityRepo.verifyUserPin(userId: pc.app.currentUser!.id, pin: '1234'), isTrue);
    expect(await phone.app.identityRepo.verifyUserPin(userId: pc.app.currentUser!.id, pin: '4321'), isFalse);
    consistent();
  });

  test('work on both devices while apart adds up', () async {
    await sample(pc, 'Owner');
    final a = pc.app, farm = a.activeFarm!.id;
    final sale = a.financeRepo.createSaleWithInvoice(
      actor: a.actor,
      farmId: farm,
      partyNameBn: 'Buyer',
      itemKind: 'milk',
      descriptionBn: 'Milk',
      quantity: 10,
      unitLabel: 'l',
      unitPricePoisha: 1000,
    );
    await phone.app.completeOnboarding(displayNameBn: 'Manager', role: FarmRole.farmOwner, locale: 'en');
    await connect();
    await _until(() => phone.count('invoices') == 1 && phone.count('loans') == 1);
    phone.app.reloadAll();
    final cash = pc.one("SELECT current_balance_poisha FROM financial_accounts WHERE id = 'sample_acc_cash'")! as int;

    await phone.sync.setOn(false);
    for (final (i, d) in <_Device>[pc, phone].indexed) {
      final c = d.app, f = c.financeRepo;
      f.recordInvoicePayment(actor: c.actor, invoiceId: sale.invoiceId, accountId: 'sample_acc_cash', amountPoisha: 3000 + i, paymentMethod: 'cash');
      f.recordStockMovement(actor: c.actor, farmId: farm, itemId: 'sample_inv_feed1', movementType: 'usage_out', qtyDeltaBase: -1000);
      f.recordLoanRepayment(actor: c.actor, loanId: 'sample_loan_01', accountId: 'sample_acc_cash', principalPaidPoisha: 500);
      c.animalRepo.logPoultryDailyRecord(actor: c.actor, batchId: 'sample_pb_sonali_02', recordDate: '2030-01-0${i + 1}', mortalityCount: 2);
      c.farmRepo.createShed(actor: c.actor, farmId: farm, code: 'NEW', nameBn: 'Shed $i', shedKind: 'mixed', capacity: 5);
    }
    pc.app.animalRepo.moveAnimalToShed(actor: a.actor, animalId: 'sample_cow_01', toShedId: 'sample_shed_quarantine', movementKind: 'quarantine_in');
    phone.app.animalRepo.recordAnimalWeight(actor: phone.app.actor, animalId: 'sample_cow_01', weightGrams: 430000);
    await phone.sync.setOn(true);
    for (final d in <_Device>[pc, phone]) {
      await _until(() => d.count('payments') == 2 && d.one("SELECT current_count FROM poultry_batches WHERE id = 'sample_pb_sonali_02'") == 781);
      expect(d.one('SELECT paid_poisha FROM invoices'), 6001);
      expect(d.one('SELECT status FROM invoices'), 'partial');
      expect(d.one("SELECT current_balance_poisha FROM financial_accounts WHERE id = 'sample_acc_cash'"), cash + 6001 - 1000);
      expect(d.one("SELECT current_qty_base FROM inventory_items WHERE id = 'sample_inv_feed1'"), 448000);
      expect(d.one('SELECT outstanding_poisha FROM loans'), 18499000);
      final cow = d.app.db.select("SELECT * FROM animal_registry WHERE id = 'sample_cow_01'").first;
      expect([cow['status'], cow['current_shed_id'], cow['current_weight_grams']], <Object>['quarantine', 'sample_shed_quarantine', 430000]);
      expect(d.app.db.select("SELECT code FROM farm_sheds WHERE code LIKE 'NEW%' ORDER BY 1").map((r) => r['code']), <String>['NEW', 'NEW-2']);
    }
    consistent();
  });

  test('a phone stays connected in the background and tells what arrived', () async {
    await sample(pc, 'Owner');
    await connect();
    await Future<void>.delayed(const Duration(seconds: 2));
    phone.sync.news.value = null;
    phone.sync.didChangeAppLifecycleState(AppLifecycleState.paused);
    final c = pc.app;
    c.farmRepo.createShed(actor: c.actor, farmId: c.activeFarm!.id, code: 'NEW', nameBn: 'Shed', shedKind: 'mixed', capacity: 5);
    await _until(() => phone.sync.news.value != null);
    expect(phone.sync.news.value!.from, pc.sync.deviceName);
    expect(phone.one("SELECT COUNT(*) FROM farm_sheds WHERE code = 'NEW'"), 1);
  });

  testWidgets('the section fits a narrow phone', (WidgetTester t) async {
    t.view.physicalSize = const Size(340, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: SingleChildScrollView(child: LocalSyncSettings(phone.sync, bengali: true)))),
    );
    expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(t.takeException(), isNull);
  });
}

/// Fails when a timer, which stands for a tap or any other event, runs inside a transaction.
class _Watched implements SyncDb {
  _Watched(this._db);
  final SyncDb _db;
  static int seen = 0;

  @override
  Future<List<Row>> select(String sql, [List<Object?> args = const <Object?>[]]) => _db.select(sql, args);
  @override
  Future<void> execute(String sql, [List<Object?> args = const <Object?>[]]) => _db.execute(sql, args);
  @override
  Future<T> transaction<T>(Future<T> Function(SyncDb tx) work) => _db.transaction((tx) async {
        seen++;
        var other = false;
        final timer = Timer(Duration.zero, () => other = true);
        final result = await work(tx);
        timer.cancel();
        expect(other, isFalse);
        return result;
      });
}
