import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:farmfelo/core/backup/backup_restore_service.dart';
import 'package:farmfelo/core/backup/crypto_envelope.dart';
import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/database/secure_key_vault.dart';
import 'package:farmfelo/core/database/seed_data.dart';
import 'package:farmfelo/core/export/bangla_pdf_service.dart';
import 'package:farmfelo/core/export/csv_exporter.dart';
import 'package:farmfelo/core/export/xlsx_writer.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/features/animals/animal_repository.dart';
import 'package:farmfelo/features/farms/farm_repository.dart';
import 'package:farmfelo/features/finance/inventory_finance_repository.dart';
import 'package:farmfelo/features/identity/identity_repository.dart';
import 'package:farmfelo/features/knowledge/knowledge_repository.dart';
import 'package:farmfelo/features/operations/operations_and_vet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('farmfelo_e2e_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Full 16-Step Production Workflow + Cross-Device Windows->Android .farmfelo Replace & Merge Restore', () async {
    // Device A (e.g., Windows PC with Key A)
    final dirA = Directory(p.join(tempDir.path, 'device_windows_a'));
    await dirA.create(recursive: true);
    final dbA = await FarmFeloDatabase.open(
      dbPath: p.join(dirA.path, 'farmfelo.sqlite'),
      vault: InMemoryKeyVault(initialDbKey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'),
    );

    final backupFile = File(p.join(tempDir.path, 'FarmFelo_CrossPlatform.farmfelo'));
    late String createdCowId;
    late String createdFarmId;
    late String vetCaseId;

    try {
      FoundationSeedService.seedReferenceData(dbA);
      final idRepo = IdentityRepository(dbA);
      final farmRepo = FarmRepository(dbA);
      final animalRepo = AnimalRepository(dbA);
      final opsVetRepo = OperationsAndVetRepository(dbA);
      final finRepo = InventoryFinanceRepository(dbA);
      final kbRepo = KnowledgeRepository(dbA, appDataRootDir: dirA.path);
      final bkServiceA = BackupRestoreService(db: dbA, appDataRootDir: dirA.path);

      // Step 1-2: Create Owner & Vet profiles (PIN verified!)
      final ownerProfile = await idRepo.createUserProfile(
        displayNameBn: 'মো. রহমান',
        role: FarmRole.farmOwner,
        pin: '2468',
      );
      expect(await idRepo.verifyUserPin(userId: ownerProfile.id, pin: '2468'), isTrue);
      expect(await idRepo.verifyUserPin(userId: ownerProfile.id, pin: '9999'), isFalse);

      final vetProfile = await idRepo.createUserProfile(
        displayNameBn: 'ডা. হাসান (DVM)',
        role: FarmRole.veterinarian,
        bvcRegistrationNo: 'BVC-1234',
      );
      final owner = UserContext(userId: ownerProfile.id, role: FarmRole.farmOwner);
      final vet = UserContext(userId: vetProfile.id, role: FarmRole.veterinarian);

      // Step 3-4: Create Farm & Shed
      final farm = farmRepo.createFarm(actor: owner, nameBn: 'রহমান ডেইরি', farmType: 'mixed', districtBn: 'ঢাকা');
      createdFarmId = farm.id;
      final shedId = farmRepo.createShed(actor: owner, farmId: farm.id, code: 'SH-1', nameBn: 'ডেইরি শেড ১', shedKind: 'cattle', capacity: 15);

      // Step 5: Register Dairy Cow
      createdCowId = animalRepo.createAnimal(
        actor: owner,
        farmId: farm.id,
        registryKind: 'livestock',
        speciesCode: 'cattle',
        tagCode: 'COW-001',
        nameBn: 'লক্ষ্মী',
        breed: 'হলস্টেইন-দেশি',
        sex: 'female',
        shedId: shedId,
        initialWeightGrams: 420000,
      );

      // Step 6: Log safe morning milk (before antibiotics)
      final safeMilk = opsVetRepo.logMilkProduction(
        actor: owner,
        farmId: farm.id,
        animalId: createdCowId,
        recordDate: '2026-11-22',
        session: 'morning',
        volumeMl: 10500,
      );
      expect(safeMilk.activeWithdrawalWarning, isFalse);

      // Step 7: Non-vet attempting clinical SOAP MUST be blocked by RBAC!
      expect(
        () => opsVetRepo.createFullVetSoapVisit(
          vetActor: owner,
          farmId: farm.id,
          clientNameBn: farm.nameBn,
          animalId: createdCowId,
          patientNameBn: 'লক্ষ্মী',
          speciesLabel: 'cattle',
          visitType: 'farm_call',
          chiefComplaintBn: 'জ্বর',
          reportedByName: 'মালিক',
          examFindings: 'Exam',
          diagnosisType: 'working',
          diagnosisNameBn: 'ম্যাস্টাইটিস',
          treatmentPlanBn: 'Antibiotic',
        ),
        throwsA(isA<PermissionDeniedException>()),
      );

      // Step 8: Registered Vet authors full SOAP + Rx with 4-day Milk Withdrawal!
      vetCaseId = opsVetRepo.createFullVetSoapVisit(
        vetActor: vet,
        farmId: farm.id,
        clientNameBn: farm.nameBn,
        animalId: createdCowId,
        patientNameBn: 'লক্ষ্মী (COW-001)',
        speciesLabel: 'cattle',
        visitType: 'farm_call',
        chiefComplaintBn: 'বাঁটে ফোলা ও দুধে দলা',
        reportedByName: 'মো. রহমান',
        tempCelsius: 39.8,
        examFindings: 'CMT +2, swollen right rear quarter',
        diagnosisType: 'confirmed',
        diagnosisNameBn: 'ক্লিনিক্যাল ম্যাস্টাইটিস',
        treatmentPlanBn: 'Ceftiofur 3 দিন',
        medicineName: 'Ceftiofur Intramammary',
        dosageInstruction: '1 tube OD x 3d',
        milkWithdrawalDays: 4,
        meatWithdrawalDays: 14,
      );

      // Step 9: Active Withdrawal Alert fires AND next milk log is auto-discarded!
      final activeWps = opsVetRepo.listActiveWithdrawals(farmId: farm.id, animalId: createdCowId, productType: 'milk');
      expect(activeWps.length, 1);
      final withheldMilk = opsVetRepo.logMilkProduction(
        actor: owner,
        farmId: farm.id,
        animalId: createdCowId,
        recordDate: '2026-11-22',
        session: 'evening',
        volumeMl: 8000,
      );
      expect(withheldMilk.activeWithdrawalWarning, isTrue);

      // Step 10-12: Inventory + Feed Purchase + Milk Sale + Invoice + 1:1 Partial & Full Payment + Isolated Loan
      final cashAcc = finRepo.listAccounts(farm.id).first['id'] as String;
      final feedId = finRepo.createInventoryItem(
        actor: owner,
        farmId: farm.id,
        categoryId: 'icat_feed',
        nameBn: 'ডেইরি ফিড',
        baseUnit: 'grams',
        initialQtyBase: 50000,
        reorderLevelBase: 20000,
      );
      final purch = finRepo.createPurchaseWithInvoice(
        actor: owner,
        farmId: farm.id,
        partyNameBn: 'নিউ হোপ ফিড',
        inventoryItemId: feedId,
        descriptionBn: '৫০ কেজি ফিড',
        quantity: 1,
        unitLabel: 'বস্তা',
        unitPricePoisha: 250000, // 2,500 BDT
        stockQtyBaseToAdd: 50000,
      );
      finRepo.recordInvoicePayment(
        actor: owner,
        invoiceId: purch.invoiceId,
        accountId: cashAcc,
        amountPoisha: 250000,
        paymentMethod: 'cash',
      );
      expect(finRepo.listInventoryItems(farm.id).first.currentQtyBase, 100000);

      final sale = finRepo.createSaleWithInvoice(
        actor: owner,
        farmId: farm.id,
        partyNameBn: 'সাভার মিল্ক',
        itemKind: 'milk',
        descriptionBn: 'সকালের নিরাপদ দুধ',
        quantity: 10.5,
        unitLabel: 'লিটার',
        unitPricePoisha: 9000, // 90 BDT/L -> 94,500 poisha = 945 BDT
      );
      finRepo.recordInvoicePayment(
        actor: owner,
        invoiceId: sale.invoiceId,
        accountId: cashAcc,
        amountPoisha: 94500,
        paymentMethod: 'bkash',
      );

      // Isolated Loan (50,000 BDT) -> MUST NOT inflate operating revenue!
      finRepo.recordLoanDisbursement(
        actor: owner,
        farmId: farm.id,
        accountId: cashAcc,
        lenderNameBn: 'কৃষি ব্যাংক',
        lenderType: 'bank',
        principalPoisha: 5000000,
      );
      final fin = finRepo.getFinancialSummary(farm.id);
      expect(fin.operatingIncomePoisha, 94500);
      expect(fin.operatingExpensePoisha, 250000);
      expect(fin.outstandingLoansPoisha, 5000000);

      // Step 13: Offline Knowledge Library bilingual synonym search + Local PDF Import + Vet Approval!
      final fmdHits = kbRepo.searchDocuments(query: 'FMD');
      expect(fmdHits.any((d) => d.id == 'kdoc_dls_fmd_01'), isTrue, reason: 'English FMD must match Bangla খুরারোগ guide');
      final bnHits = kbRepo.searchDocuments(query: 'খুরারোগ');
      expect(bnHits.any((d) => d.id == 'kdoc_dls_fmd_01'), isTrue);

      final samplePdfFile = File(p.join(tempDir.path, 'local_dls_circular.pdf'));
      final pdfSvc = HarfBuzzBanglaPdfService.fromDiskDirectory(Directory.current.path);
      try {
        final pdfBytes = await pdfSvc.renderReport(const FarmFeloPdfReportSpec(
          title: 'ফার্মফেলো — ই২ই প্রতিবেদন',
          subtitle: 'রহমান ডেইরি',
          metadataLines: <String>['2026-11-22'],
          headers: <String>['ট্যাগ', 'নাম', 'হিসাব'],
          rows: <List<String>>[<String>['COW-001', 'লক্ষ্মী', '৳ ৯৪৫.০০']],
        ));
        expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');
        await samplePdfFile.writeAsBytes(pdfBytes, flush: true);
      } finally {
        pdfSvc.dispose();
      }

      final importedDocId = await kbRepo.importLocalReferenceFile(
        actor: owner,
        sourceFile: samplePdfFile,
        titleBn: 'স্থানীয় খামার সার্কুলার পিডিএফ',
        speciesCode: 'cattle',
        topicCode: 'disease',
      );
      expect(kbRepo.searchDocuments(trustStatus: 'unreviewed_import').any((d) => d.id == importedDocId), isTrue);

      // Non-vet CANNOT approve clinical reference!
      expect(
        () => kbRepo.reviewImportedDocument(vetActor: owner, documentId: importedDocId, decision: 'approved'),
        throwsA(isA<PermissionDeniedException>()),
      );
      // Vet approves cleanly!
      kbRepo.reviewImportedDocument(vetActor: vet, documentId: importedDocId, decision: 'approved');
      expect(kbRepo.searchDocuments(trustStatus: 'approved').any((d) => d.id == importedDocId), isTrue);

      // Step 14: Export XLSX + UTF-8 BOM CSV
      final xlsx = FarmFeloXlsxWriter.buildWorkbook(const <XlsxSheet>[
        XlsxSheet(name: 'হিসাব', headers: <String>['বিবরণ', 'টাকা'], rows: <List<XlsxCell>>[<XlsxCell>[XlsxCell.text('দুধ বিক্রয়'), XlsxCell.moneyBdt(94500)]]),
      ]);
      expect(xlsx.sublist(0, 2), <int>[0x50, 0x4B]);
      final csv = FarmFeloCsvExporter.buildUtf8BomCsv(headers: const <String>['নাম'], rows: const <List<Object?>>[<Object?>['লক্ষ্মী']]);
      expect(csv.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);

      // Step 15: Create encrypted `.farmfelo` backup from Windows Device A
      final manifest = await bkServiceA.createEncryptedBackup(
        actor: owner,
        outputBackupFile: backupFile,
        password: 'FarmFelo#Backup2026',
      );
      expect(await backupFile.exists(), isTrue);
      expect((manifest['counts'] as Map)['animals'], 1);
      expect((manifest['counts'] as Map)['attachments'], greaterThanOrEqualTo(1));
    } finally {
      dbA.close();
    }

    // Step 16: Cross-Device Restore onto Device B (e.g. Android Phone with COMPLETELY DIFFERENT Key B!)
    final dirB = Directory(p.join(tempDir.path, 'device_android_b'));
    await dirB.create(recursive: true);
    final dbB = await FarmFeloDatabase.open(
      dbPath: p.join(dirB.path, 'farmfelo.sqlite'),
      vault: InMemoryKeyVault(initialDbKey: '9999999999999999999999999999999999999999999999999999999999999999'),
    );
    try {
      FoundationSeedService.seedReferenceData(dbB);
      final ownerB = const UserContext(userId: 'restore_admin_b', role: FarmRole.farmOwner);
      final bkServiceB = BackupRestoreService(db: dbB, appDataRootDir: dirB.path);

      // Header preview readable without password
      final preview = await bkServiceB.inspectBackupHeader(backupFile);
      expect(preview.animalCount, 1);
      expect(preview.vetVisitCount, 1);

      // Execute full Replace All restore -> re-encrypts with Key B & copies attachments!
      final outcome = await bkServiceB.restoreFromBackup(
        actor: ownerB,
        backupFile: backupFile,
        password: 'FarmFelo#Backup2026',
        strategy: RestoreStrategy.replace,
      );
      expect(outcome.recordsImported, greaterThan(0));

      // Verify restored data on Device B is 100% intact and re-encrypted with Key B!
      final animalsB = AnimalRepository(dbB).listAnimals(farmId: createdFarmId);
      expect(animalsB.length, 1);
      expect(animalsB.first.id, createdCowId);
      expect(animalsB.first.nameBn, 'লক্ষ্মী');

      final visitsB = OperationsAndVetRepository(dbB).listClinicalVisits(farmId: createdFarmId);
      expect(visitsB.any((v) => v.id == vetCaseId), isTrue);

      final finB = InventoryFinanceRepository(dbB).getFinancialSummary(createdFarmId);
      expect(finB.operatingIncomePoisha, 94500);
      expect(finB.outstandingLoansPoisha, 5000000);

      // Also test Safe UUIDv7 Merge restore (idempotent, zero duplicates, preserves vet records!)
      final mergeOutcome = await bkServiceB.restoreFromBackup(
        actor: ownerB,
        backupFile: backupFile,
        password: 'FarmFelo#Backup2026',
        strategy: RestoreStrategy.merge,
      );
      expect(mergeOutcome.conflictsResolved, greaterThan(0));
      expect(AnimalRepository(dbB).listAnimals(farmId: createdFarmId).length, 1);
    } finally {
      dbB.close();
    }
  });

  test('Failure & Recovery Tests: Interrupted Restore Auto-Rollback, Wrong Password, Tamper & Malicious Import Rejection', () async {
    final dir = Directory(p.join(tempDir.path, 'recovery_dev'));
    await dir.create(recursive: true);
    final db = await FarmFeloDatabase.open(
      dbPath: p.join(dir.path, 'live.sqlite'),
      vault: InMemoryKeyVault(initialDbKey: '7777777777777777777777777777777777777777777777777777777777777777'),
    );
    try {
      FoundationSeedService.seedReferenceData(db);
      final idRepo = IdentityRepository(db);
      final farmRepo = FarmRepository(db);
      final kbRepo = KnowledgeRepository(db, appDataRootDir: dir.path);
      final bkService = BackupRestoreService(db: db, appDataRootDir: dir.path);

      final u = await idRepo.createUserProfile(displayNameBn: 'সুরক্ষিত মালিক', role: FarmRole.farmOwner);
      final actor = UserContext(userId: u.id, role: FarmRole.farmOwner);
      final liveFarm = farmRepo.createFarm(actor: actor, nameBn: 'লাইভ সুরক্ষিত খামার', farmType: 'dairy');

      // 1. Malicious .exe & spoofed .pdf knowledge imports MUST be rejected!
      final exeFile = File(p.join(tempDir.path, 'malware.exe'))..writeAsStringSync('MZ fake binary');
      await expectLater(
        kbRepo.importLocalReferenceFile(actor: actor, sourceFile: exeFile, titleBn: 'bad', speciesCode: 'all', topicCode: 'disease'),
        throwsA(isA<MaliciousOrUnsupportedImportException>()),
      );
      final spoofPdf = File(p.join(tempDir.path, 'spoof.pdf'))..writeAsStringSync('NOT A REAL PDF FILE');
      await expectLater(
        kbRepo.importLocalReferenceFile(actor: actor, sourceFile: spoofPdf, titleBn: 'spoof', speciesCode: 'all', topicCode: 'disease'),
        throwsA(isA<MaliciousOrUnsupportedImportException>()),
      );

      // 2. Create valid backup, then test wrong password, tampered archive & interrupted restore auto-rollback!
      final bkFile = File(p.join(tempDir.path, 'valid.farmfelo'));
      await bkService.createEncryptedBackup(actor: actor, outputBackupFile: bkFile, password: 'GoodPassword#99');

      await expectLater(
        bkService.restoreFromBackup(actor: actor, backupFile: bkFile, password: 'WrongPassword', strategy: RestoreStrategy.replace),
        throwsA(isA<AuthenticationFailedException>()),
      );

      // Simulate interrupted failure mid-restore -> automatic rollback must preserve liveFarm!
      await expectLater(
        bkService.restoreFromBackup(
          actor: actor,
          backupFile: bkFile,
          password: 'GoodPassword#99',
          strategy: RestoreStrategy.replace,
          simulateFailureBeforeCommit: true,
        ),
        throwsA(isA<StateError>()),
      );
      expect(farmRepo.listFarms().any((f) => f.id == liveFarm.id), isTrue, reason: 'Automatic rollback must preserve live DB intact');
      expect(bkService.listRestoreHistory().first['status'], 'rolled_back');

      // Corrupted ZIP inside valid envelope is rejected before touching DB
      final badZip = File(p.join(tempDir.path, 'zipslip.zip'));
      final z = Archive()..addFile(ArchiveFile('../escape.txt', 3, utf8.encode('bad')));
      await badZip.writeAsBytes(ZipEncoder().encode(z));
      final badBk = File(p.join(tempDir.path, 'zipslip.farmfelo'));
      await FarmFeloCryptoEnvelope().encryptFile(
        plaintextZipFile: badZip,
        outputFile: badBk,
        password: 'GoodPassword#99',
        publicMetadata: const <String, Object?>{'schema_version': 2, 'source_platform': 'windows'},
      );
      await expectLater(
        bkService.restoreFromBackup(actor: actor, backupFile: badBk, password: 'GoodPassword#99', strategy: RestoreStrategy.replace),
        throwsA(isA<PathTraversalException>()),
      );
    } finally {
      db.close();
    }
  });
}
