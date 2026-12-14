import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/app/widgets/farmfelo_ui_kit.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:flutter/material.dart';

/// Module J — Feed, Medicine & Supplies Inventory with Auditable Stock Movements & Low-Stock Alerts.
class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  Future<void> _showAddItemDialog(BuildContext context, String farmId) async {
    final s = controller.strings;
    final nameCtrl = TextEditingController();
    final skuCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '100');
    final reorderCtrl = TextEditingController(text: '25');
    String catId = 'icat_feed';
    String unit = 'grams';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন মজুত পণ্য যোগ করুন', 'Add Inventory Item')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('পণ্যের নাম *', 'Item Name *'))),
                const SizedBox(height: 10),
                TextField(controller: skuCtrl, decoration: InputDecoration(labelText: 'SKU / Code')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: catId,
                  decoration: InputDecoration(labelText: s.tr('বিভাগ', 'Category')),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem(value: 'icat_feed', child: Text('পশুখাদ্য ও ফিড / Feed')),
                    DropdownMenuItem(value: 'icat_medicine', child: Text('ওষুধ / Medicine')),
                    DropdownMenuItem(value: 'icat_vaccine', child: Text('টিকা / Vaccine')),
                    DropdownMenuItem(value: 'icat_supplement', child: Text('ভিটামিন / Supplement')),
                    DropdownMenuItem(value: 'icat_disinfectant', child: Text('জীবাণুনাশক / Disinfectant')),
                  ],
                  onChanged: (v) => setS(() => catId = v ?? 'icat_feed'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: unit,
                  decoration: InputDecoration(labelText: s.tr('মূল একক', 'Base Unit')),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem(value: 'grams', child: Text('grams (গ্রাম)')),
                    DropdownMenuItem(value: 'ml', child: Text('ml (মি.লি.)')),
                    DropdownMenuItem(value: 'bags', child: Text('bags (বস্তা)')),
                    DropdownMenuItem(value: 'doses', child: Text('doses (ডোজ)')),
                    DropdownMenuItem(value: 'units', child: Text('units (পিস)')),
                  ],
                  onChanged: (v) => setS(() => unit = v ?? 'grams'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(child: TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('প্রারম্ভিক মজুত', 'Initial Qty')))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: reorderCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('সতর্কতা স্তর', 'Reorder Level')))),
                  ],
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                controller.financeRepo.createInventoryItem(
                  actor: controller.actor,
                  farmId: farmId,
                  categoryId: catId,
                  nameBn: nameCtrl.text.trim(),
                  sku: skuCtrl.text.trim(),
                  baseUnit: unit,
                  initialQtyBase: int.tryParse(qtyCtrl.text.trim()) ?? 0,
                  reorderLevelBase: int.tryParse(reorderCtrl.text.trim()) ?? 0,
                );
                controller.bumpData();
                Navigator.pop(ctx);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAdjustStockDialog(BuildContext context, String farmId, String itemId, String itemName) async {
    final s = controller.strings;
    final qtyCtrl = TextEditingController(text: '10');
    final noteCtrl = TextEditingController();
    String moveType = 'purchase_in';
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('${s.tr('মজুত হালনাগাদ', 'Stock Movement')} — $itemName'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                value: moveType,
                decoration: InputDecoration(labelText: s.tr('ধরন', 'Movement Type')),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'purchase_in', child: Text('ক্রয় / যোগ (+ In)')),
                  DropdownMenuItem(value: 'usage_out', child: Text('ব্যবহার (- Out)')),
                  DropdownMenuItem(value: 'spoilage', child: Text('নষ্ট / মেয়াদোত্তীর্ণ (- Spoilage)')),
                ],
                onChanged: (v) => setS(() => moveType = v ?? 'purchase_in'),
              ),
              const SizedBox(height: 10),
              TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('পরিমাণ *', 'Quantity *'))),
              const SizedBox(height: 10),
              TextField(controller: noteCtrl, decoration: InputDecoration(labelText: s.tr('মন্তব্য', 'Notes'))),
              if (err != null) Text(err!, style: TextStyle(color: context.ff.statusError)),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                final rawQty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                if (rawQty <= 0) return;
                final delta = moveType == 'purchase_in' ? rawQty : -rawQty;
                try {
                  controller.financeRepo.recordStockMovement(
                    actor: controller.actor,
                    farmId: farmId,
                    itemId: itemId,
                    movementType: moveType,
                    qtyDeltaBase: delta,
                    notes: noteCtrl.text.trim(),
                  );
                  controller.bumpData();
                  Navigator.pop(ctx);
                } catch (e) {
                  setS(() => err = e.toString());
                }
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final tk = context.ff;
    final farm = controller.activeFarm;
    if (farm == null) return const SizedBox.shrink();
    final items = controller.financeRepo.listInventoryItems(farm.id);
    final moves = controller.financeRepo.listStockMovements(farm.id, limit: 15);
    final canWrite = RbacPolicyService.hasPermission(controller.actor, PermissionKeys.inventoryWrite);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navInventory,
          subtitle: s.tr('খাদ্য, ওষুধ, টিকা ও সরঞ্জামের অডিটযোগ্য মজুত হিসাব', 'Auditable feed, medicine, vaccine, and supply stock ledger'),
          actions: <Widget>[
            if (canWrite)
              FilledButton.icon(
                onPressed: () => _showAddItemDialog(context, farm.id),
                icon: const Icon(Icons.add_box_outlined, size: 18),
                label: Text(s.tr('নতুন পণ্য', 'Add Item')),
              ),
          ],
        ),
        if (items.isEmpty)
          FfEmptyState(
            icon: Icons.inventory_2_outlined,
            title: s.tr('কোনো মজুত পণ্য নেই', 'No Inventory Items Yet'),
            description: s.tr('খাদ্য, ওষুধ ও টিকার মজুত এবং রি-অর্ডার সতর্কতা পরিচালনা করুন।', 'Track stock balances, batch expiries, and low-stock alerts.'),
            actionLabel: canWrite ? s.tr('নতুন পণ্য', 'Add Item') : null,
            onAction: canWrite ? () => _showAddItemDialog(context, farm.id) : null,
          )
        else
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: Icon(Icons.inventory_2_outlined, color: item.isLowStock ? tk.statusWarning : tk.brandOlive),
                    title: Text('${item.nameBn} ${item.sku.isNotEmpty ? '(${item.sku})' : ''}'),
                    subtitle: Text('${item.categoryNameBn} • ${s.tr('বর্তমান', 'Stock')}: ${item.currentQtyBase} ${item.baseUnit} (${s.tr('সতর্কতা', 'Min')}: ${item.reorderLevelBase})'),
                    trailing: Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (item.isLowStock)
                          FfBadge(label: s.tr('স্বল্প মজুত', 'Low Stock'), foreground: tk.statusWarning, background: tk.statusWarningBg),
                        if (canWrite)
                          OutlinedButton(
                            onPressed: () => _showAdjustStockDialog(context, farm.id, item.id, item.nameBn),
                            child: Text(s.tr('হালনাগাদ', 'Adjust')),
                          ),
                      ],
                    ),
                  ),
                ),
              )),
        if (moves.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Text(s.tr('সাম্প্রতিক মজুত লেনদেন (Audit Trail)', 'Recent Stock Movements'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...moves.take(8).map((m) {
            final delta = m['qty_delta_base'] as int;
            return ListTile(
              dense: true,
              leading: Icon(delta > 0 ? Icons.arrow_downward : Icons.arrow_upward, color: delta > 0 ? tk.statusPositive : tk.brandTerracotta, size: 18),
              title: Text('${m['item_name_bn']} (${delta > 0 ? '+$delta' : '$delta'} ${m['base_unit']})'),
              subtitle: Text('${m['movement_type']} • ${m['notes']}'),
            );
          }),
        ],
      ],
    );
  }
}

/// Module K — Sales, Purchases, Invoices & 1:1 Payments (Zero Double-Counted Revenue!).
class SalesPurchasesScreen extends StatelessWidget {
  const SalesPurchasesScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  Future<void> _showCreateSaleOrPurchaseDialog(BuildContext context, String farmId, {required bool isSale}) async {
    final s = controller.strings;
    final partyCtrl = TextEditingController();
    final descCtrl = TextEditingController(text: isSale ? 'দুধ বিক্রয়' : 'পোল্ট্রি ফিড ক্রয়');
    final qtyCtrl = TextEditingController(text: '10');
    final priceCtrl = TextEditingController(text: '85');
    final unitCtrl = TextEditingController(text: isSale ? 'লিটার' : 'কেজি');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isSale ? s.tr('নতুন বিক্রয় ও চালান', 'New Sale & Invoice') : s.tr('নতুন ক্রয় ও বিল', 'New Purchase & Bill')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: partyCtrl, decoration: InputDecoration(labelText: isSale ? s.tr('ক্রেতার নাম *', 'Customer Name *') : s.tr('সরবরাহকারীর নাম *', 'Supplier Name *'))),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, decoration: InputDecoration(labelText: s.tr('বিবরণ *', 'Description *'))),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(child: TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('পরিমাণ', 'Qty')))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: unitCtrl, decoration: InputDecoration(labelText: s.tr('একক', 'Unit')))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('দর (৳)', 'Rate (৳)')))),
                ],
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            onPressed: () {
              final q = double.tryParse(qtyCtrl.text.trim()) ?? 0;
              final rate = ((double.tryParse(priceCtrl.text.trim()) ?? 0) * 100).round();
              if (partyCtrl.text.trim().isEmpty || q <= 0 || rate <= 0) return;
              if (isSale) {
                controller.financeRepo.createSaleWithInvoice(
                  actor: controller.actor,
                  farmId: farmId,
                  partyNameBn: partyCtrl.text.trim(),
                  itemKind: 'milk',
                  descriptionBn: descCtrl.text.trim(),
                  quantity: q,
                  unitLabel: unitCtrl.text.trim(),
                  unitPricePoisha: rate,
                );
              } else {
                controller.financeRepo.createPurchaseWithInvoice(
                  actor: controller.actor,
                  farmId: farmId,
                  partyNameBn: partyCtrl.text.trim(),
                  descriptionBn: descCtrl.text.trim(),
                  quantity: q,
                  unitLabel: unitCtrl.text.trim(),
                  unitPricePoisha: rate,
                );
              }
              controller.bumpData();
              Navigator.pop(ctx);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }

  Future<void> _showPaymentDialog(BuildContext context, String farmId, Map<String, Object?> inv) async {
    final s = controller.strings;
    final accounts = controller.financeRepo.listAccounts(farmId);
    if (accounts.isEmpty) return;
    final remaining = (inv['total_poisha'] as int) - (inv['paid_poisha'] as int);
    String accId = accounts.first['id'] as String;
    String method = 'cash';
    final amtCtrl = TextEditingController(text: (remaining / 100.0).toStringAsFixed(2));
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('${s.tr('টাকা আদায় / পরিশোধ', 'Record Payment')} — ${inv['invoice_no']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                value: accId,
                decoration: InputDecoration(labelText: s.tr('অ্যাকাউন্ট', 'Account')),
                items: accounts.map((a) => DropdownMenuItem<String>(value: a['id'] as String, child: Text(a['name_bn'] as String))).toList(),
                onChanged: (v) => setS(() => accId = v ?? accId),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: method,
                decoration: InputDecoration(labelText: s.tr('মাধ্যম', 'Method')),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'cash', child: Text('নগদ / Cash')),
                  DropdownMenuItem(value: 'bkash', child: Text('বিকাশ / bKash')),
                  DropdownMenuItem(value: 'nagad', child: Text('নগদ MFS / Nagad')),
                  DropdownMenuItem(value: 'rocket', child: Text('রকেট / Rocket')),
                  DropdownMenuItem(value: 'bank_transfer', child: Text('ব্যাংক ট্রান্সফার / Bank')),
                ],
                onChanged: (v) => setS(() => method = v ?? 'cash'),
              ),
              const SizedBox(height: 10),
              TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('পরিমাণ (৳)', 'Amount (BDT)'))),
              if (err != null) Text(err!, style: TextStyle(color: context.ff.statusError)),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                final poisha = ((double.tryParse(amtCtrl.text.trim()) ?? 0) * 100).round();
                try {
                  controller.financeRepo.recordInvoicePayment(
                    actor: controller.actor,
                    invoiceId: inv['id'] as String,
                    accountId: accId,
                    amountPoisha: poisha,
                    paymentMethod: method,
                  );
                  controller.bumpData();
                  Navigator.pop(ctx);
                } catch (e) {
                  setS(() => err = e.toString());
                }
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final tk = context.ff;
    final farm = controller.activeFarm;
    if (farm == null) return const SizedBox.shrink();
    final invoices = controller.financeRepo.listInvoices(farm.id);
    final bnDigits = controller.useBanglaNumerals && controller.isBangla;
    final canWrite = RbacPolicyService.hasPermission(controller.actor, PermissionKeys.financeWrite);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navSales,
          subtitle: s.tr('বিক্রয়, ক্রয়, চালান এবং আংশিক/পূর্ণ পেমেন্ট (১:১ ক্যাশবুক সংযোগ)', 'Sales, purchases, invoices, and 1:1 cashbook-linked partial/full payments'),
          actions: <Widget>[
            if (canWrite) ...<Widget>[
              FilledButton.icon(
                onPressed: () => _showCreateSaleOrPurchaseDialog(context, farm.id, isSale: true),
                icon: const Icon(Icons.point_of_sale_outlined, size: 18),
                label: Text(s.tr('নতুন বিক্রয়', 'New Sale')),
              ),
              OutlinedButton.icon(
                onPressed: () => _showCreateSaleOrPurchaseDialog(context, farm.id, isSale: false),
                icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                label: Text(s.tr('নতুন ক্রয়', 'New Purchase')),
              ),
            ],
          ],
        ),
        if (invoices.isEmpty)
          FfEmptyState(
            icon: Icons.receipt_long_outlined,
            title: s.tr('কোনো চালান তৈরি হয়নি', 'No Invoices Yet'),
            description: s.tr('বিক্রয় বা ক্রয় যোগ করে বকেয়া, আংশিক পেমেন্ট এবং ক্যাশবুক মিলিয়ে রাখুন।', 'Create sales or purchases to manage receivables, payables, and bKash/Cash settlements.'),
          )
        else
          ...invoices.map((inv) {
            final total = inv['total_poisha'] as int;
            final paid = inv['paid_poisha'] as int;
            final due = total - paid;
            final isRec = inv['invoice_kind'] == 'receivable';
            final status = inv['status'] as String;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isRec ? tk.statusPositiveBg : tk.brandTerracottaSoft,
                    child: Icon(isRec ? Icons.call_received : Icons.call_made, color: isRec ? tk.statusPositive : tk.brandTerracotta, size: 18),
                  ),
                  title: Text('${inv['invoice_no']} — ${inv['party_name_bn']}'),
                  subtitle: Text(
                    '${s.tr('মোট', 'Total')}: ${FarmFeloFormatters.formatBdt(total, banglaDigits: bnDigits)} • ${s.tr('পরিশোধিত', 'Paid')}: ${FarmFeloFormatters.formatBdt(paid, banglaDigits: bnDigits)} • ${inv['issue_date']}',
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      FfBadge(
                        label: status.toUpperCase(),
                        foreground: status == 'paid' ? tk.statusPositive : tk.statusWarning,
                        background: status == 'paid' ? tk.statusPositiveBg : tk.statusWarningBg,
                      ),
                      if (canWrite && due > 0 && status != 'void' && status != 'refunded')
                        FilledButton.tonal(
                          onPressed: () => _showPaymentDialog(context, farm.id, inv),
                          child: Text(s.tr('পেমেন্ট', 'Pay')),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// Module L & M — Integer-Poisha Cashbook, Accounts, P&L & Strictly Isolated Loans (Never Revenue!).
class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  Future<void> _showRecordTxDialog(BuildContext context, String farmId, {required bool isIncome}) async {
    final s = controller.strings;
    final accounts = controller.financeRepo.listAccounts(farmId);
    if (accounts.isEmpty) return;
    String accId = accounts.first['id'] as String;
    final descCtrl = TextEditingController();
    final amtCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(isIncome ? s.tr('নতুন আয় লিপিবদ্ধ করুন', 'Record Operating Income') : s.tr('নতুন ব্যয় লিপিবদ্ধ করুন', 'Record Operating Expense')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                value: accId,
                decoration: InputDecoration(labelText: s.tr('অ্যাকাউন্ট', 'Account')),
                items: accounts.map((a) => DropdownMenuItem<String>(value: a['id'] as String, child: Text(a['name_bn'] as String))).toList(),
                onChanged: (v) => setS(() => accId = v ?? accId),
              ),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, decoration: InputDecoration(labelText: s.tr('বিবরণ *', 'Description *'))),
              const SizedBox(height: 10),
              TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('টাকার পরিমাণ (৳) *', 'Amount (BDT) *'))),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                final poisha = ((double.tryParse(amtCtrl.text.trim()) ?? 0) * 100).round();
                if (descCtrl.text.trim().isEmpty || poisha <= 0) return;
                controller.financeRepo.recordDirectTransaction(
                  actor: controller.actor,
                  farmId: farmId,
                  accountId: accId,
                  transactionType: isIncome ? 'income' : 'expense',
                  incomeCategoryId: isIncome ? 'inc_misc' : null,
                  expenseCategoryId: isIncome ? null : 'ecat_misc',
                  amountPoisha: poisha,
                  txDate: FarmFeloFormatters.todayIsoDate(),
                  descriptionBn: descCtrl.text.trim(),
                );
                controller.bumpData();
                Navigator.pop(ctx);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showNewLoanDialog(BuildContext context, String farmId) async {
    final s = controller.strings;
    final accounts = controller.financeRepo.listAccounts(farmId);
    if (accounts.isEmpty) return;
    String accId = accounts.first['id'] as String;
    final lenderCtrl = TextEditingController();
    final principalCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন ঋণ গ্রহণ (দায় — আয় নয়)', 'Record Loan Disbursement (Liability — NOT Revenue)')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                value: accId,
                decoration: InputDecoration(labelText: s.tr('জমার অ্যাকাউন্ট', 'Deposit Account')),
                items: accounts.map((a) => DropdownMenuItem<String>(value: a['id'] as String, child: Text(a['name_bn'] as String))).toList(),
                onChanged: (v) => setS(() => accId = v ?? accId),
              ),
              const SizedBox(height: 10),
              TextField(controller: lenderCtrl, decoration: InputDecoration(labelText: s.tr('ব্যাংক / ঋণদাতার নাম *', 'Bank / Lender Name *'))),
              const SizedBox(height: 10),
              TextField(controller: principalCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('মূল ঋণ (৳) *', 'Principal Amount (BDT) *'))),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                final poisha = ((double.tryParse(principalCtrl.text.trim()) ?? 0) * 100).round();
                if (lenderCtrl.text.trim().isEmpty || poisha <= 0) return;
                controller.financeRepo.recordLoanDisbursement(
                  actor: controller.actor,
                  farmId: farmId,
                  accountId: accId,
                  lenderNameBn: lenderCtrl.text.trim(),
                  lenderType: 'bank',
                  principalPoisha: poisha,
                );
                controller.bumpData();
                Navigator.pop(ctx);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final tk = context.ff;
    final farm = controller.activeFarm;
    if (farm == null) return const SizedBox.shrink();

    final sum = controller.financeRepo.getFinancialSummary(farm.id);
    final accounts = controller.financeRepo.listAccounts(farm.id);
    final txs = controller.financeRepo.listTransactions(farm.id, limit: 30);
    final loans = controller.financeRepo.listLoans(farm.id);
    final bnDigits = controller.useBanglaNumerals && controller.isBangla;
    final canWrite = RbacPolicyService.hasPermission(controller.actor, PermissionKeys.financeWrite);
    String fmt(int p) => FarmFeloFormatters.formatBdt(p, banglaDigits: bnDigits);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navFinance,
          subtitle: s.tr('পয়সা-নির্ভুল ক্যাশবুক, লাভ-ক্ষতি (P&L) এবং পৃথক ঋণ-দায় খতিয়ান', 'Integer-poisha cashbook, operating P&L, and isolated loan liabilities'),
          actions: <Widget>[
            if (canWrite) ...<Widget>[
              FilledButton.icon(
                onPressed: () => _showRecordTxDialog(context, farm.id, isIncome: true),
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: Text(s.tr('আয় যোগ', '+ Income')),
              ),
              OutlinedButton.icon(
                onPressed: () => _showRecordTxDialog(context, farm.id, isIncome: false),
                icon: const Icon(Icons.remove_circle_outline, size: 18),
                label: Text(s.tr('ব্যয় যোগ', '- Expense')),
              ),
              OutlinedButton.icon(
                onPressed: () => _showNewLoanDialog(context, farm.id),
                icon: const Icon(Icons.account_balance_outlined, size: 18),
                label: Text(s.tr('ঋণ গ্রহণ (দায়)', '+ Loan')),
              ),
            ],
          ],
        ),
        FfResponsiveGrid(
          minItemWidth: 210,
          children: <Widget>[
            FfKpiCard(label: s.tr('পরিচালন আয়', 'Operating Revenue'), value: fmt(sum.operatingIncomePoisha), accentColor: tk.statusPositive, icon: Icons.trending_up),
            FfKpiCard(label: s.tr('পরিচালন ব্যয়', 'Operating Expense'), value: fmt(sum.operatingExpensePoisha), accentColor: tk.brandTerracotta, icon: Icons.trending_down),
            FfKpiCard(label: s.tr('নিট মুনাফা (P&L)', 'Net Operating Profit'), value: fmt(sum.netOperatingProfitPoisha), accentColor: tk.brandOlive, icon: Icons.savings_outlined),
            FfKpiCard(label: s.tr('মোট ক্যাশ/ব্যাংক/MFS', 'Total Cash & MFS'), value: fmt(sum.totalCashBalancePoisha), accentColor: tk.brandInk, icon: Icons.account_balance_wallet),
          ],
        ),
        const SizedBox(height: 16),
        // Isolated Loans Card (NEVER mixed into operating revenue)
        Card(
          color: tk.statusWarningBg,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.account_balance, color: tk.statusWarning),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${s.tr('পৃথক ঋণ ও দায় খতিয়ান (আয় হিসেবে গণ্য নয়)', 'Isolated Loans & Liabilities (Excluded from Revenue)')}: ${fmt(sum.outstandingLoansPoisha)}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: tk.statusWarning),
                      ),
                    ),
                  ],
                ),
                if (loans.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  ...loans.map((l) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(l['lender_name_bn'] as String),
                        subtitle: Text('${s.tr('মূল ঋণ', 'Principal')}: ${fmt(l['principal_poisha'] as int)} • ${s.tr('বাকি', 'Outstanding')}: ${fmt(l['outstanding_poisha'] as int)}'),
                        trailing: FfBadge(label: (l['status'] as String).toUpperCase(), foreground: tk.statusWarning, background: Colors.white),
                      )),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(s.tr('ক্যাশ, ব্যাংক ও MFS অ্যাকাউন্ট', 'Cash, Bank & MFS Accounts'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        FfResponsiveGrid(
          minItemWidth: 230,
          children: accounts.map((a) => Card(
                child: ListTile(
                  leading: Icon(a['account_type'] == 'mfs' ? Icons.phone_android : Icons.account_balance_wallet_outlined, color: tk.brandOlive),
                  title: Text(a['name_bn'] as String),
                  subtitle: Text('${(a['account_type'] as String).toUpperCase()} ${a['account_no_masked']}'),
                  trailing: Text(fmt(a['current_balance_poisha'] as int), style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              )).toList(),
        ),
        const SizedBox(height: 16),
        Text(s.tr('সাম্প্রতিক ক্যাশবুক লেনদেন', 'Recent Cashbook Transactions'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...txs.map((t) {
          final type = t['transaction_type'] as String;
          final isIn = type == 'income' || type == 'loan_disbursement' || type == 'owner_equity';
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Card(
              child: ListTile(
                dense: true,
                leading: Icon(isIn ? Icons.arrow_downward : Icons.arrow_upward, color: type == 'loan_disbursement' ? tk.statusWarning : (isIn ? tk.statusPositive : tk.brandTerracotta)),
                title: Text(t['description_bn'] as String),
                subtitle: Text('${t['tx_date']} • ${t['account_name_bn']} • $type'),
                trailing: Text(
                  '${isIn ? '+' : '-'}${fmt(t['amount_poisha'] as int)}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: type == 'loan_disbursement' ? tk.statusWarning : (isIn ? tk.statusPositive : tk.brandTerracotta)),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
