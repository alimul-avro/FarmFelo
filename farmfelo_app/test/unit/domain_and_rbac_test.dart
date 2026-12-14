import 'dart:io';

import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/database/secure_key_vault.dart';
import 'package:farmfelo/core/database/seed_data.dart';
import 'package:farmfelo/core/errors/crash_safe_logger.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:farmfelo/features/animals/animal_repository.dart';
import 'package:farmfelo/features/farms/farm_repository.dart';
import 'package:farmfelo/features/finance/inventory_finance_repository.dart';
import 'package:farmfelo/features/identity/identity_repository.dart';
import 'package:farmfelo/features/operations/operations_and_vet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  group('Money, South Asian BDT Formatting & Redaction Unit Tests', () {
    test('formats exact integer poisha in South Asian grouping with Bangla & English digits', () {
      expect(FarmFeloFormatters.formatBdt(14850050, banglaDigits: false), '৳ 1,48,500.50');
      expect(FarmFeloFormatters.formatBdt(14850050, banglaDigits: true), '৳ ১,৪৮,৫০০.৫০');
      expect(FarmFeloFormatters.formatBdt(-250000, banglaDigits: false), '-৳ 2,500.00');
      expect(FarmFeloFormatters.formatBdt(0, banglaDigits: true), '৳ ০.০০');
      expect(MoneyPoisha.fromTaka(123.45).poisha, 12345);
    });

    test('CrashSafeLogger redacts PRAGMA keys, passwords, PINs and Bangladesh phone numbers', () {
      const sensitive = "PRAGMA key = 'super-secret-hex-999'; pin=4321 password:MySecret#1 phone 01715550120";
      final redacted = CrashSafeLogger.redact(sensitive);
      expect(redacted.contains('super-secret-hex-999'), isFalse);
      expect(redacted.contains('4321'), isFalse);
      expect(redacted.contains('MySecret#1'), isFalse);
      expect(redacted.contains('01715550120'), isFalse);
      expect(redacted.contains('[REDACTED]'), isTrue);
    });
  });

  group('Agricultural & Clinical Domain Calculators', () {
    test('calculates FCR, mortality %, ADG, and withdrawal clearance accurately', () {
      expect(AnimalRepository.computeFcr(totalFeedGrams: 1680000, totalLiveWeightGrams: 1000000), closeTo(1.68, 0.0001));
      expect(AnimalRepository.computeFcr(totalFeedGrams: 0, totalLiveWeightGrams: 1000), isNull);
      expect(AnimalRepository.computeMortalityPct(initialCount: 1200, totalMortality: 24), closeTo(2.0, 0.0001));

      final adg = AnimalRepository.computeAdgGramsPerDay(
        earlierWeightGrams: 300000,
        earlierDate: DateTime.utc(2026, 1, 1),
        laterWeightGrams: 330000,
        laterDate: DateTime.utc(2026, 1, 31),
      );
      expect(adg, closeTo(1000.0, 0.01)); // 1 kg/day

      final start = DateTime.utc(2026, 11, 22, 6, 0);
      final clear = OperationsAndVetRepository.calculateWithdrawalClearance(administeredAtUtc: start, withdrawalDays: 4);
      expect(clear, DateTime.utc(2026, 11, 26, 6, 0));
    });
  });

  group('RBAC & Clinical Authorship Separation Enforcement', () {
    test('blocks non-veterinarian from writing vet_authored clinical findings, diagnoses or prescriptions', () {
      const owner = UserContext(userId: 'u_owner', role: FarmRole.farmOwner);
      const worker = UserContext(userId: 'u_worker', role: FarmRole.farmWorker);
      const viewer = UserContext(userId: 'u_view', role: FarmRole.readOnlyViewer);
      const vet = UserContext(userId: 'u_vet', role: FarmRole.veterinarian);

      expect(() => RbacPolicyService.requireClinicalWrite(owner, ProvenanceKind.vetAuthored), throwsA(isA<PermissionDeniedException>()));
      expect(() => RbacPolicyService.requireClinicalWrite(worker, ProvenanceKind.vetAuthored), throwsA(isA<PermissionDeniedException>()));
      expect(() => RbacPolicyService.requireClinicalWrite(viewer, ProvenanceKind.ownerReported), throwsA(isA<PermissionDeniedException>()));

      // Owner can write owner_reported observations; Vet can write both
      expect(() => RbacPolicyService.requireClinicalWrite(owner, ProvenanceKind.ownerReported), returnsNormally);
      expect(() => RbacPolicyService.requireClinicalWrite(vet, ProvenanceKind.vetAuthored), returnsNormally);
    });
  });

  group('Accounting Invariants — Loans Isolated from Revenue & 1:1 Payments (No Double Counting)', () {
    late Directory tempDir;
    late FarmFeloDatabase db;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('farmfelo_fin_unit_');
      db = await FarmFeloDatabase.open(
        dbPath: p.join(tempDir.path, 'fin.sqlite'),
        vault: InMemoryKeyVault(initialDbKey: '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef'),
      );
      FoundationSeedService.seedReferenceData(db);
    });

    tearDown(() async {
      db.close();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    test('loan disbursement NEVER inflates operating income; partial + final invoice payments post exact 1:1 cash', () async {
      final idRepo = IdentityRepository(db);
      final farmRepo = FarmRepository(db);
      final finRepo = InventoryFinanceRepository(db);

      final ownerProfile = await idRepo.createUserProfile(displayNameBn: 'রহমান', role: FarmRole.farmOwner);
      final owner = UserContext(userId: ownerProfile.id, role: FarmRole.farmOwner);
      final farm = farmRepo.createFarm(actor: owner, nameBn: 'টেস্ট খামার', farmType: 'mixed');
      final cashAccountId = finRepo.listAccounts(farm.id).first['id'] as String;

      // 1. Disburse ৳ 2,00,000.00 (20,000,000 poisha) bank loan
      final loanId = finRepo.recordLoanDisbursement(
        actor: owner,
        farmId: farm.id,
        accountId: cashAccountId,
        lenderNameBn: 'বাংলাদেশ কৃষি ব্যাংক',
        lenderType: 'bank',
        principalPoisha: 20000000,
      );

      var summary = finRepo.getFinancialSummary(farm.id);
      expect(summary.totalCashBalancePoisha, 20000000, reason: 'Loan adds cash liquidity');
      expect(summary.outstandingLoansPoisha, 20000000, reason: 'Loan is tracked as isolated liability');
      expect(summary.operatingIncomePoisha, 0, reason: 'Loan MUST NEVER count as operating revenue!');
      expect(summary.netOperatingProfitPoisha, 0, reason: 'Loan MUST NEVER inflate operating profit!');

      // 2. Create ৳ 10,000.00 receivable sale + invoice (unpaid -> 0 cash revenue yet!)
      final sale = finRepo.createSaleWithInvoice(
        actor: owner,
        farmId: farm.id,
        partyNameBn: 'সাভার মিল্ক',
        itemKind: 'milk',
        descriptionBn: 'দুধ ১০০ লিটার',
        quantity: 100,
        unitLabel: 'লিটার',
        unitPricePoisha: 10000, // 100 BDT/L -> 1,000,000 poisha
      );
      summary = finRepo.getFinancialSummary(farm.id);
      expect(summary.operatingIncomePoisha, 0);
      expect(summary.receivablesDuePoisha, 1000000);

      // 3. Partial payment ৳ 4,000.00 + final payment ৳ 6,000.00 -> exact ৳ 10,000.00 (no double count!)
      final p1 = finRepo.recordInvoicePayment(
        actor: owner,
        invoiceId: sale.invoiceId,
        accountId: cashAccountId,
        amountPoisha: 400000,
        paymentMethod: 'bkash',
      );
      expect(p1.newInvoiceStatus, 'partial');

      // Overpayment must be blocked!
      expect(
        () => finRepo.recordInvoicePayment(
          actor: owner,
          invoiceId: sale.invoiceId,
          accountId: cashAccountId,
          amountPoisha: 700000,
          paymentMethod: 'cash',
        ),
        throwsA(isA<ArgumentError>()),
      );

      final p2 = finRepo.recordInvoicePayment(
        actor: owner,
        invoiceId: sale.invoiceId,
        accountId: cashAccountId,
        amountPoisha: 600000,
        paymentMethod: 'cash',
      );
      expect(p2.newInvoiceStatus, 'paid');

      // 4. Repay ৳ 10,000 principal + ৳ 1,500 interest on the loan
      finRepo.recordLoanRepayment(
        actor: owner,
        loanId: loanId,
        accountId: cashAccountId,
        principalPaidPoisha: 1000000,
        interestPaidPoisha: 150000,
      );

      summary = finRepo.getFinancialSummary(farm.id);
      expect(summary.operatingIncomePoisha, 1000000, reason: 'Exactly 10,000 BDT operating milk revenue');
      expect(summary.operatingExpensePoisha, 150000, reason: 'Only loan interest (1,500 BDT) is operating expense, NOT principal');
      expect(summary.netOperatingProfitPoisha, 850000, reason: 'Net operating profit = 10,000 - 1,500 = 8,500 BDT');
      expect(summary.outstandingLoansPoisha, 19000000, reason: 'Loan principal reduced cleanly from 200k to 190k');
      expect(summary.receivablesDuePoisha, 0);
    });
  });
}
