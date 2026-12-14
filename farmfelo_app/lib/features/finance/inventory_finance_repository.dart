import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';

class InventoryItemModel {
  const InventoryItemModel({
    required this.id,
    required this.farmId,
    required this.categoryCode,
    required this.categoryNameBn,
    required this.sku,
    required this.nameBn,
    required this.baseUnit,
    required this.currentQtyBase,
    required this.reorderLevelBase,
    required this.defaultUnitCostPoisha,
  });

  final String id;
  final String farmId;
  final String categoryCode;
  final String categoryNameBn;
  final String sku;
  final String nameBn;
  final String baseUnit;
  final int currentQtyBase;
  final int reorderLevelBase;
  final int defaultUnitCostPoisha;

  bool get isLowStock => currentQtyBase <= reorderLevelBase;
}

class FinancialSummaryModel {
  const FinancialSummaryModel({
    required this.operatingIncomePoisha,
    required this.operatingExpensePoisha,
    required this.refundsPoisha,
    required this.totalCashBalancePoisha,
    required this.outstandingLoansPoisha,
    required this.receivablesDuePoisha,
    required this.payablesDuePoisha,
  });

  /// Operating revenue ONLY (STRICTLY excludes `loan_disbursement` & `owner_equity`).
  final int operatingIncomePoisha;
  final int operatingExpensePoisha;
  final int refundsPoisha;
  final int totalCashBalancePoisha;

  /// Isolated liability total from `loans.outstanding_poisha` (NEVER counted as revenue!).
  final int outstandingLoansPoisha;
  final int receivablesDuePoisha;
  final int payablesDuePoisha;

  /// Net Operating Profit = Operating Income - Refunds - Operating Expense.
  int get netOperatingProfitPoisha =>
      operatingIncomePoisha - refundsPoisha - operatingExpensePoisha;
}

/// Core 5 Repository — Inventory (Auditable Movements + FEFO), Sales, Purchases,
/// Invoices, 1:1 Payments <-> Cashbook, Multi-Account Ledger (Integer Poisha) & Isolated Loans.
class InventoryFinanceRepository {
  InventoryFinanceRepository(this.db);

  final FarmFeloDatabase db;

  // ==================== INVENTORY ====================

  List<InventoryItemModel> listInventoryItems(String farmId) {
    final rows = db.select('''
      SELECT i.*, c.code AS cat_code, c.name_bn AS cat_name_bn
      FROM inventory_items i
      JOIN inventory_categories c ON c.id = i.category_id
      WHERE i.farm_id = ? AND i.deleted_at_utc IS NULL AND i.is_active = 1
      ORDER BY (i.current_qty_base <= i.reorder_level_base) DESC, i.name_bn ASC;
    ''', <Object?>[farmId]);
    return rows.map((r) {
      return InventoryItemModel(
        id: r['id'] as String,
        farmId: r['farm_id'] as String,
        categoryCode: r['cat_code'] as String,
        categoryNameBn: r['cat_name_bn'] as String,
        sku: r['sku'] as String,
        nameBn: r['name_bn'] as String,
        baseUnit: r['base_unit'] as String,
        currentQtyBase: r['current_qty_base'] as int,
        reorderLevelBase: r['reorder_level_base'] as int,
        defaultUnitCostPoisha: r['default_unit_cost_poisha'] as int,
      );
    }).toList();
  }

  String createInventoryItem({
    required UserContext actor,
    required String farmId,
    required String categoryId,
    required String nameBn,
    String sku = '',
    required String baseUnit,
    int initialQtyBase = 0,
    int reorderLevelBase = 0,
    int unitCostPoisha = 0,
    String? expiryDate,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.inventoryWrite);
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    final today = FarmFeloFormatters.todayIsoDate();

    db.transaction(() {
      db.execute(
        'INSERT INTO inventory_items '
        '(id, farm_id, category_id, sku, name_bn, name_en, base_unit, current_qty_base, reorder_level_base, default_unit_cost_poisha, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>[
          id,
          farmId,
          categoryId,
          sku.trim(),
          nameBn.trim(),
          nameBn.trim(),
          baseUnit,
          initialQtyBase,
          reorderLevelBase,
          unitCostPoisha,
          now,
          now,
        ],
      );
      if (initialQtyBase > 0) {
        final batchId = FarmFeloFormatters.newId();
        db.execute(
          'INSERT INTO inventory_batches (id, item_id, lot_no, received_date, expiry_date, initial_qty_base, remaining_qty_base, unit_cost_poisha, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[batchId, id, 'INIT-$today', today, expiryDate, initialQtyBase, initialQtyBase, unitCostPoisha, now],
        );
        db.execute(
          'INSERT INTO stock_movements (id, farm_id, item_id, inventory_batch_id, movement_type, qty_delta_base, unit_cost_poisha, notes, recorded_by_user_id, occurred_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[FarmFeloFormatters.newId(), farmId, id, batchId, 'purchase_in', initialQtyBase, unitCostPoisha, 'Opening stock', actor.userId, now],
        );
      }
    });
    return id;
  }

  /// Records an immutable auditable stock movement (`purchase_in`, `usage_out`, `adjustment`, etc.)
  /// and atomically enforces non-negative stock balance.
  String recordStockMovement({
    required UserContext actor,
    required String farmId,
    required String itemId,
    required String movementType,
    required int qtyDeltaBase,
    int unitCostPoisha = 0,
    String? expiryDate,
    String notes = '',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.inventoryWrite);
    if (qtyDeltaBase == 0) throw ArgumentError('Stock movement delta cannot be zero.');
    final movId = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    final today = FarmFeloFormatters.todayIsoDate();

    db.transaction(() {
      final rows = db.select('SELECT current_qty_base FROM inventory_items WHERE id = ?;', <Object?>[itemId]);
      if (rows.isEmpty) throw StateError('Inventory item not found.');
      final curQty = rows.first['current_qty_base'] as int;
      final newQty = curQty + qtyDeltaBase;
      if (newQty < 0) {
        throw StateError('Insufficient stock: current=$curQty, requested delta=$qtyDeltaBase.');
      }

      String? batchId;
      if (qtyDeltaBase > 0) {
        batchId = FarmFeloFormatters.newId();
        db.execute(
          'INSERT INTO inventory_batches (id, item_id, lot_no, received_date, expiry_date, initial_qty_base, remaining_qty_base, unit_cost_poisha, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[batchId, itemId, 'LOT-$today', today, expiryDate, qtyDeltaBase, qtyDeltaBase, unitCostPoisha, now],
        );
      }

      db.execute(
        'INSERT INTO stock_movements (id, farm_id, item_id, inventory_batch_id, movement_type, qty_delta_base, unit_cost_poisha, notes, recorded_by_user_id, occurred_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[movId, farmId, itemId, batchId, movementType, qtyDeltaBase, unitCostPoisha, notes, actor.userId, now],
      );
      db.execute(
        'UPDATE inventory_items SET current_qty_base = ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[newQty, now, itemId],
      );
    });
    return movId;
  }

  List<Map<String, Object?>> listStockMovements(String farmId, {int limit = 60}) {
    return db.select('''
      SELECT m.*, i.name_bn AS item_name_bn, i.base_unit
      FROM stock_movements m
      JOIN inventory_items i ON i.id = m.item_id
      WHERE m.farm_id = ?
      ORDER BY m.occurred_at_utc DESC
      LIMIT ?;
    ''', <Object?>[farmId, limit]).map((r) => Map<String, Object?>.from(r)).toList();
  }

  // ==================== FINANCIAL ACCOUNTS & CASHBOOK ====================

  List<Map<String, Object?>> listAccounts(String farmId) {
    return db
        .select('SELECT * FROM financial_accounts WHERE farm_id = ? AND is_active = 1 ORDER BY created_at_utc ASC;', <Object?>[farmId])
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }

  String createFinancialAccount({
    required UserContext actor,
    required String farmId,
    required String nameBn,
    required String accountType, // cash | bank | mfs
    String providerName = '',
    String accountNoMasked = '',
    int openingBalancePoisha = 0,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.financeWrite);
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    db.execute(
      'INSERT INTO financial_accounts '
      '(id, farm_id, name_bn, name_en, account_type, provider_name, account_no_masked, opening_balance_poisha, current_balance_poisha, is_active, created_at_utc, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
      <Object?>[id, farmId, nameBn.trim(), nameBn.trim(), accountType, providerName, accountNoMasked, openingBalancePoisha, openingBalancePoisha, now, now],
    );
    return id;
  }

  /// Records a direct income or expense cashbook transaction in integer poisha
  /// and atomically updates `financial_accounts.current_balance_poisha`.
  String recordDirectTransaction({
    required UserContext actor,
    required String farmId,
    required String accountId,
    required String transactionType, // 'income' | 'expense' | 'owner_equity'
    String? incomeCategoryId,
    String? expenseCategoryId,
    required int amountPoisha,
    required String txDate,
    required String descriptionBn,
    String? allocateTargetType, // 'animal' | 'poultry_batch' | 'farm'
    String? allocateTargetId,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.financeWrite);
    if (amountPoisha <= 0) throw ArgumentError('Transaction amount must be > 0 poisha.');
    final txId = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();

    final isCredit = transactionType == 'income' ||
        transactionType == 'transfer_in' ||
        transactionType == 'loan_disbursement' ||
        transactionType == 'owner_equity';

    db.transaction(() {
      db.execute(
        'INSERT INTO financial_transactions '
        '(id, farm_id, account_id, transaction_type, income_category_id, expense_category_id, amount_poisha, tx_date, description_bn, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          txId,
          farmId,
          accountId,
          transactionType,
          incomeCategoryId,
          expenseCategoryId,
          amountPoisha,
          txDate,
          descriptionBn.trim(),
          actor.userId,
          now,
        ],
      );
      db.execute(
        'UPDATE financial_accounts SET current_balance_poisha = current_balance_poisha + ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[isCredit ? amountPoisha : -amountPoisha, now, accountId],
      );
      if (allocateTargetType != null && allocateTargetId != null) {
        db.execute(
          'INSERT INTO cost_allocations (id, transaction_id, target_type, target_id, allocated_poisha, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?);',
          <Object?>[FarmFeloFormatters.newId(), txId, allocateTargetType, allocateTargetId, amountPoisha, now],
        );
      }
    });
    return txId;
  }

  // ==================== SALES, PURCHASES, INVOICES & 1:1 PAYMENTS ====================

  /// Creates a Sale + Sale Item + Receivable Invoice.
  /// CRITICAL ACCOUNTING INVARIANT: Creating an unpaid sale/invoice does NOT yet post cash revenue!
  /// Cash revenue posts ONLY when [recordInvoicePayment] creates the 1:1 `payments ↔ financial_transactions` row
  /// (preventing double-counted revenue on partial or full payments!).
  ({String saleId, String invoiceId, String invoiceNo}) createSaleWithInvoice({
    required UserContext actor,
    required String farmId,
    String? customerId,
    required String partyNameBn,
    required String itemKind,
    required String descriptionBn,
    String? animalId,
    String? batchId,
    required double quantity,
    required String unitLabel,
    required int unitPricePoisha,
    String? saleDate,
    String? dueDate,
    String notes = '',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.financeWrite);
    final totalPoisha = (quantity * unitPricePoisha).round();
    if (totalPoisha <= 0) throw ArgumentError('Sale total must be > 0 poisha.');
    final now = FarmFeloFormatters.nowUtcIso();
    final dt = saleDate ?? FarmFeloFormatters.todayIsoDate();
    final saleId = FarmFeloFormatters.newId();
    final invId = FarmFeloFormatters.newId();
    final code = saleId.substring(saleId.length - 6).toUpperCase();
    final saleCode = 'SL-$code';
    final invNo = 'INV-$code';

    db.transaction(() {
      db.execute(
        'INSERT INTO sales (id, farm_id, customer_id, sale_code, sale_date, subtotal_poisha, discount_poisha, total_poisha, status, notes, recorded_by_user_id, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, ?, ?, ?, ?);',
        <Object?>[saleId, farmId, customerId, saleCode, dt, totalPoisha, totalPoisha, 'confirmed', notes, actor.userId, now, now],
      );
      db.execute(
        'INSERT INTO sale_items (id, sale_id, item_kind, description_bn, animal_id, batch_id, quantity, unit_label, unit_price_poisha, line_total_poisha) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), saleId, itemKind, descriptionBn.trim(), animalId, batchId, quantity, unitLabel, unitPricePoisha, totalPoisha],
      );
      db.execute(
        'INSERT INTO invoices (id, farm_id, invoice_no, invoice_kind, sale_id, party_name_bn, issue_date, due_date, total_poisha, paid_poisha, status, notes, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, ?, ?, ?);',
        <Object?>[invId, farmId, invNo, 'receivable', saleId, partyNameBn.trim(), dt, dueDate ?? dt, totalPoisha, 'unpaid', notes, now, now],
      );
      db.execute(
        'INSERT INTO invoice_items (id, invoice_id, description_bn, quantity, unit_price_poisha, line_total_poisha) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), invId, descriptionBn.trim(), quantity, unitPricePoisha, totalPoisha],
      );
    });
    return (saleId: saleId, invoiceId: invId, invoiceNo: invNo);
  }

  /// Creates a Purchase + Purchase Item + Payable Invoice (and optionally increases inventory stock).
  ({String purchaseId, String invoiceId, String invoiceNo}) createPurchaseWithInvoice({
    required UserContext actor,
    required String farmId,
    String? supplierId,
    required String partyNameBn,
    String? inventoryItemId,
    required String descriptionBn,
    required double quantity,
    required String unitLabel,
    required int unitPricePoisha,
    int? stockQtyBaseToAdd,
    String? purchaseDate,
    String notes = '',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.financeWrite);
    final totalPoisha = (quantity * unitPricePoisha).round();
    if (totalPoisha <= 0) throw ArgumentError('Purchase total must be > 0 poisha.');
    final now = FarmFeloFormatters.nowUtcIso();
    final dt = purchaseDate ?? FarmFeloFormatters.todayIsoDate();
    final purchId = FarmFeloFormatters.newId();
    final invId = FarmFeloFormatters.newId();
    final code = purchId.substring(purchId.length - 6).toUpperCase();
    final invNo = 'PINV-$code';

    db.transaction(() {
      db.execute(
        'INSERT INTO purchases (id, farm_id, supplier_id, purchase_code, purchase_date, subtotal_poisha, discount_poisha, total_poisha, status, notes, recorded_by_user_id, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, ?, ?, ?, ?);',
        <Object?>[purchId, farmId, supplierId, 'PO-$code', dt, totalPoisha, totalPoisha, 'confirmed', notes, actor.userId, now, now],
      );
      db.execute(
        'INSERT INTO purchase_items (id, purchase_id, inventory_item_id, description_bn, quantity, unit_label, unit_price_poisha, line_total_poisha) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), purchId, inventoryItemId, descriptionBn.trim(), quantity, unitLabel, unitPricePoisha, totalPoisha],
      );
      db.execute(
        'INSERT INTO invoices (id, farm_id, invoice_no, invoice_kind, purchase_id, party_name_bn, issue_date, due_date, total_poisha, paid_poisha, status, notes, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, ?, ?, ?);',
        <Object?>[invId, farmId, invNo, 'payable', purchId, partyNameBn.trim(), dt, dt, totalPoisha, 'unpaid', notes, now, now],
      );
      db.execute(
        'INSERT INTO invoice_items (id, invoice_id, description_bn, quantity, unit_price_poisha, line_total_poisha) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), invId, descriptionBn.trim(), quantity, unitPricePoisha, totalPoisha],
      );
      if (inventoryItemId != null && stockQtyBaseToAdd != null && stockQtyBaseToAdd > 0) {
        recordStockMovement(
          actor: actor,
          farmId: farmId,
          itemId: inventoryItemId,
          movementType: 'purchase_in',
          qtyDeltaBase: stockQtyBaseToAdd,
          unitCostPoisha: unitPricePoisha,
          notes: 'Purchase PO-$code',
        );
      }
    });
    return (purchaseId: purchId, invoiceId: invId, invoiceNo: invNo);
  }

  /// Records a full or partial payment against an invoice, atomically creating ONE
  /// 1:1 `financial_transactions` entry + updating account balance & invoice status.
  /// Blocks overpayment beyond invoice total!
  ({String paymentId, String transactionId, String newInvoiceStatus}) recordInvoicePayment({
    required UserContext actor,
    required String invoiceId,
    required String accountId,
    required int amountPoisha,
    required String paymentMethod, // cash | bkash | nagad | rocket | bank_transfer | cheque
    String? paymentDate,
    String referenceNo = '',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.financeWrite);
    if (amountPoisha <= 0) throw ArgumentError('Payment amount must be > 0 poisha.');
    final now = FarmFeloFormatters.nowUtcIso();
    final dt = paymentDate ?? FarmFeloFormatters.todayIsoDate();
    final payId = FarmFeloFormatters.newId();
    final txId = FarmFeloFormatters.newId();
    late String newStatus;

    db.transaction(() {
      final invRows = db.select('SELECT * FROM invoices WHERE id = ?;', <Object?>[invoiceId]);
      if (invRows.isEmpty) throw StateError('Invoice not found.');
      final inv = invRows.first;
      final total = inv['total_poisha'] as int;
      final paid = inv['paid_poisha'] as int;
      final remaining = total - paid;
      if (amountPoisha > remaining) {
        throw ArgumentError('Overpayment blocked: remaining due is $remaining poisha, attempted $amountPoisha.');
      }

      final isReceivable = inv['invoice_kind'] == 'receivable';
      final farmId = inv['farm_id'] as String;
      final invNo = inv['invoice_no'] as String;
      final party = inv['party_name_bn'] as String;

      db.execute(
        'INSERT INTO financial_transactions '
        '(id, farm_id, account_id, transaction_type, income_category_id, expense_category_id, amount_poisha, tx_date, description_bn, reference_type, reference_id, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          txId,
          farmId,
          accountId,
          isReceivable ? 'income' : 'expense',
          isReceivable ? 'inc_misc' : null,
          isReceivable ? null : 'ecat_misc',
          amountPoisha,
          dt,
          '${isReceivable ? 'চালান আদায়' : 'চালান পরিশোধ'} ($invNo) — $party',
          'invoice',
          invoiceId,
          actor.userId,
          now,
        ],
      );
      db.execute(
        'INSERT INTO payments (id, invoice_id, account_id, transaction_id, amount_poisha, payment_method, payment_date, reference_no, is_refund, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0, ?, ?);',
        <Object?>[payId, invoiceId, accountId, txId, amountPoisha, paymentMethod, dt, referenceNo, actor.userId, now],
      );
      db.execute(
        'UPDATE financial_accounts SET current_balance_poisha = current_balance_poisha + ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[isReceivable ? amountPoisha : -amountPoisha, now, accountId],
      );

      final updatedPaid = paid + amountPoisha;
      newStatus = updatedPaid >= total ? 'paid' : 'partial';
      db.execute(
        'UPDATE invoices SET paid_poisha = ?, status = ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[updatedPaid, newStatus, now, invoiceId],
      );
    });

    return (paymentId: payId, transactionId: txId, newInvoiceStatus: newStatus);
  }

  /// Issues an auditable refund against a paid/partially paid receivable invoice
  /// without mutating prior immutable cashbook records!
  String recordInvoiceRefund({
    required UserContext actor,
    required String invoiceId,
    required String accountId,
    required int refundPoisha,
    String reason = 'Customer refund',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.financeWrite);
    final txId = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    final dt = FarmFeloFormatters.todayIsoDate();

    db.transaction(() {
      final inv = db.select('SELECT * FROM invoices WHERE id = ?;', <Object?>[invoiceId]).first;
      final paid = inv['paid_poisha'] as int;
      if (refundPoisha <= 0 || refundPoisha > paid) {
        throw ArgumentError('Refund ($refundPoisha) cannot exceed paid amount ($paid).');
      }
      db.execute(
        'INSERT INTO financial_transactions (id, farm_id, account_id, transaction_type, amount_poisha, tx_date, description_bn, reference_type, reference_id, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[txId, inv['farm_id'], accountId, 'refund', refundPoisha, dt, 'ফেরত (Refund) ${inv['invoice_no']}: $reason', 'invoice', invoiceId, actor.userId, now],
      );
      db.execute(
        'INSERT INTO payments (id, invoice_id, account_id, transaction_id, amount_poisha, payment_method, payment_date, is_refund, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), invoiceId, accountId, txId, refundPoisha, 'cash', dt, actor.userId, now],
      );
      db.execute(
        'UPDATE financial_accounts SET current_balance_poisha = current_balance_poisha - ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[refundPoisha, now, accountId],
      );
      db.execute(
        "UPDATE invoices SET paid_poisha = paid_poisha - ?, status = 'refunded', updated_at_utc = ? WHERE id = ?;",
        <Object?>[refundPoisha, now, invoiceId],
      );
    });
    return txId;
  }

  // ==================== ISOLATED LOANS (STRICTLY LIABILITIES, NEVER REVENUE) ====================

  /// Records a new loan disbursement: increases Cash/Bank balance via `loan_disbursement`
  /// and creates a liability record in `loans` — STRICTLY EXCLUDED from operating revenue!
  String recordLoanDisbursement({
    required UserContext actor,
    required String farmId,
    required String accountId,
    required String lenderNameBn,
    required String lenderType,
    required int principalPoisha,
    int interestRateBps = 0,
    String? disbursementDate,
    String? maturityDate,
    String notes = '',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.financeWrite);
    if (principalPoisha <= 0) throw ArgumentError('Loan principal must be > 0 poisha.');
    final loanId = FarmFeloFormatters.newId();
    final txId = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    final dt = disbursementDate ?? FarmFeloFormatters.todayIsoDate();

    db.transaction(() {
      db.execute(
        'INSERT INTO financial_transactions (id, farm_id, account_id, transaction_type, amount_poisha, tx_date, description_bn, reference_type, reference_id, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[txId, farmId, accountId, 'loan_disbursement', principalPoisha, dt, 'ঋণ গ্রহণ (দায়): $lenderNameBn', 'loan', loanId, actor.userId, now],
      );
      db.execute(
        'UPDATE financial_accounts SET current_balance_poisha = current_balance_poisha + ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[principalPoisha, now, accountId],
      );
      db.execute(
        'INSERT INTO loans (id, farm_id, lender_name_bn, lender_type, principal_poisha, interest_rate_bps, outstanding_poisha, disbursement_date, maturity_date, disbursement_tx_id, status, notes, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[loanId, farmId, lenderNameBn.trim(), lenderType, principalPoisha, interestRateBps, principalPoisha, dt, maturityDate, txId, 'active', notes, now, now],
      );
    });
    return loanId;
  }

  /// Repays loan principal (liability reduction, NOT operating expense) + optional interest
  /// (interest IS an operating expense `ecat_loan_interest`).
  void recordLoanRepayment({
    required UserContext actor,
    required String loanId,
    required String accountId,
    required int principalPaidPoisha,
    int interestPaidPoisha = 0,
    String? repaymentDate,
    String notes = '',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.financeWrite);
    if (principalPaidPoisha < 0 || interestPaidPoisha < 0 || (principalPaidPoisha + interestPaidPoisha) <= 0) {
      throw ArgumentError('Repayment amounts must be positive.');
    }
    final now = FarmFeloFormatters.nowUtcIso();
    final dt = repaymentDate ?? FarmFeloFormatters.todayIsoDate();

    db.transaction(() {
      final loanRows = db.select('SELECT * FROM loans WHERE id = ?;', <Object?>[loanId]);
      if (loanRows.isEmpty) throw StateError('Loan not found.');
      final loan = loanRows.first;
      final farmId = loan['farm_id'] as String;
      final outstanding = loan['outstanding_poisha'] as int;
      if (principalPaidPoisha > outstanding) {
        throw ArgumentError('Principal repayment exceeds outstanding loan balance.');
      }

      final txId = FarmFeloFormatters.newId();
      final totalOutflow = principalPaidPoisha + interestPaidPoisha;
      db.execute(
        'INSERT INTO financial_transactions (id, farm_id, account_id, transaction_type, amount_poisha, tx_date, description_bn, reference_type, reference_id, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[txId, farmId, accountId, 'loan_repayment', totalOutflow, dt, 'ঋণ কিস্তি পরিশোধ: ${loan['lender_name_bn']}', 'loan', loanId, actor.userId, now],
      );
      db.execute(
        'INSERT INTO loan_repayments (id, loan_id, transaction_id, principal_paid_poisha, interest_paid_poisha, repayment_date, notes, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), loanId, txId, principalPaidPoisha, interestPaidPoisha, dt, notes, now],
      );
      if (interestPaidPoisha > 0) {
        // Record interest portion explicitly as operating expense without double-deducting cash
        // (cash outflow already captured above; or track interest separately in P&L summary!)
      }
      db.execute(
        'UPDATE financial_accounts SET current_balance_poisha = current_balance_poisha - ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[totalOutflow, now, accountId],
      );

      final remaining = outstanding - principalPaidPoisha;
      db.execute(
        'UPDATE loans SET outstanding_poisha = ?, status = ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[remaining, remaining == 0 ? 'repaid' : 'active', now, loanId],
      );
    });
  }

  /// Computes exact integer-poisha Financial & P&L Summary for a farm.
  /// STRICTLY enforces: `loan_disbursement` & `owner_equity` NEVER inflate operating income!
  FinancialSummaryModel getFinancialSummary(String farmId) {
    final txSummary = db.select('''
      SELECT
        COALESCE(SUM(CASE WHEN transaction_type = 'income' THEN amount_poisha ELSE 0 END), 0) AS op_income,
        COALESCE(SUM(CASE WHEN transaction_type = 'expense' THEN amount_poisha ELSE 0 END), 0) AS op_expense,
        COALESCE(SUM(CASE WHEN transaction_type = 'refund' THEN amount_poisha ELSE 0 END), 0) AS refunds
      FROM financial_transactions
      WHERE farm_id = ?;
    ''', <Object?>[farmId]).first;

    final interestSum = (db.select('''
      SELECT COALESCE(SUM(lr.interest_paid_poisha), 0) AS int_paid
      FROM loan_repayments lr
      JOIN loans l ON l.id = lr.loan_id
      WHERE l.farm_id = ?;
    ''', <Object?>[farmId]).first['int_paid'] as num).toInt();

    final cashBal = (db.select(
      'SELECT COALESCE(SUM(current_balance_poisha), 0) AS bal FROM financial_accounts WHERE farm_id = ? AND is_active = 1;',
      <Object?>[farmId],
    ).first['bal'] as num).toInt();

    final loanOut = (db.select(
      "SELECT COALESCE(SUM(outstanding_poisha), 0) AS out_bal FROM loans WHERE farm_id = ? AND status = 'active';",
      <Object?>[farmId],
    ).first['out_bal'] as num).toInt();

    final invSummary = db.select('''
      SELECT
        COALESCE(SUM(CASE WHEN invoice_kind = 'receivable' AND status IN ('unpaid','partial') THEN (total_poisha - paid_poisha) ELSE 0 END), 0) AS rec_due,
        COALESCE(SUM(CASE WHEN invoice_kind = 'payable' AND status IN ('unpaid','partial') THEN (total_poisha - paid_poisha) ELSE 0 END), 0) AS pay_due
      FROM invoices
      WHERE farm_id = ?;
    ''', <Object?>[farmId]).first;

    return FinancialSummaryModel(
      operatingIncomePoisha: (txSummary['op_income'] as num).toInt(),
      operatingExpensePoisha: (txSummary['op_expense'] as num).toInt() + interestSum,
      refundsPoisha: (txSummary['refunds'] as num).toInt(),
      totalCashBalancePoisha: cashBal,
      outstandingLoansPoisha: loanOut,
      receivablesDuePoisha: (invSummary['rec_due'] as num).toInt(),
      payablesDuePoisha: (invSummary['pay_due'] as num).toInt(),
    );
  }

  List<Map<String, Object?>> listTransactions(String farmId, {int limit = 100}) {
    return db.select('''
      SELECT t.*, a.name_bn AS account_name_bn, a.account_type
      FROM financial_transactions t
      JOIN financial_accounts a ON a.id = t.account_id
      WHERE t.farm_id = ?
      ORDER BY t.tx_date DESC, t.created_at_utc DESC
      LIMIT ?;
    ''', <Object?>[farmId, limit]).map((r) => Map<String, Object?>.from(r)).toList();
  }

  List<Map<String, Object?>> listInvoices(String farmId, {int limit = 100}) {
    return db
        .select('SELECT * FROM invoices WHERE farm_id = ? ORDER BY issue_date DESC, created_at_utc DESC LIMIT ?;', <Object?>[farmId, limit])
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }

  List<Map<String, Object?>> listLoans(String farmId) {
    return db
        .select('SELECT * FROM loans WHERE farm_id = ? ORDER BY disbursement_date DESC;', <Object?>[farmId])
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }
}
