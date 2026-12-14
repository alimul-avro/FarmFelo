import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/app/widgets/farmfelo_ui_kit.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:farmfelo/features/farms/farm_repository.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// Module B — Executive & Operational Dashboard (100% live SQLite queries, zero mock stats).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final tk = context.ff;
    final farm = controller.activeFarm;
    final bnDigits = controller.useBanglaNumerals && controller.isBangla;

    if (farm == null) {
      return FfEmptyState(
        icon: Icons.agriculture_outlined,
        title: s.tr('কোনো খামার যুক্ত করা হয়নি', 'No Farm Created Yet'),
        description: s.tr(
          'শুরু করতে আপনার প্রথম খামার বা ক্লিনিক তৈরি করুন অথবা নমুনা বাংলাদেশি ডেটা যোগ করুন।',
          'Create your first farm or clinic to begin, or load the optional sample Bangladesh dataset.',
        ),
        actionLabel: s.tr('খামার তৈরি করুন', 'Create Farm'),
        onAction: () => controller.selectModule(FarmFeloModule.farms),
      );
    }

    final animals = controller.animalRepo.listAnimals(farmId: farm.id, limit: 1000);
    final livestockCount = animals.where((a) => a.registryKind == 'livestock' && a.status != 'sold' && a.status != 'deceased').length;
    final petCount = animals.where((a) => a.registryKind == 'pet').length;
    final batches = controller.animalRepo.listPoultryBatches(farmId: farm.id, status: 'active');
    final totalBirds = batches.fold<int>(0, (sum, b) => sum + b.currentCount);
    final withdrawals = controller.opsVetRepo.listActiveWithdrawals(farmId: farm.id);
    final pendingTasks = controller.opsVetRepo.listTasks(farm.id, status: 'pending');
    final fin = controller.financeRepo.getFinancialSummary(farm.id);
    final todayIso = FarmFeloFormatters.todayIsoDate();
    final todayMilkMl = (controller.db.select(
      'SELECT COALESCE(SUM(volume_ml), 0) AS ml FROM milk_records WHERE farm_id = ? AND record_date = ? AND discarded_for_withdrawal = 0;',
      <Object?>[farm.id, todayIso],
    ).first['ml'] as num).toInt();

    final lowStock = controller.financeRepo.listInventoryItems(farm.id).where((i) => i.isLowStock).toList();
    final isCompletelyEmpty = livestockCount == 0 && totalBirds == 0 && petCount == 0 && fin.operatingIncomePoisha == 0;

    String fmtBdt(int poisha) => FarmFeloFormatters.formatBdt(poisha, banglaDigits: bnDigits);
    String fmtNum(num v) => FarmFeloFormatters.digits(v.toString(), bangla: bnDigits);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: farm.nameBn,
          subtitle: '${s.tr('অবস্থান', 'Location')}: ${farm.districtBn.isNotEmpty ? farm.districtBn : s.tr('বাংলাদেশ', 'Bangladesh')} • ${s.offlineReady}',
          actions: <Widget>[
            FilledButton.icon(
              onPressed: () => controller.selectModule(FarmFeloModule.operations),
              icon: const Icon(Icons.add_task, size: 18),
              label: Text(s.tr('দৈনিক লগ', 'Quick Log')),
            ),
            OutlinedButton.icon(
              onPressed: () => controller.selectModule(FarmFeloModule.reports),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: Text(s.tr('পিডিএফ প্রতিবেদন', 'PDF Report')),
            ),
          ],
        ),

        // Optional clean empty-state helper (never auto-loaded)
        if (isCompletelyEmpty) ...<Widget>[
          Card(
            color: tk.brandOliveSoft,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      s.tr(
                        'আপনার খামারটি খালি অবস্থায় প্রস্তুত। সরাসরি নিজের তথ্য যোগ করুন অথবা অভিজ্ঞতা যাচাই করতে নমুনা বাংলাদেশি ডেটা যোগ করতে পারেন।',
                        'Your farm starts cleanly empty. Add your own live records or optionally load the Bangladesh sample dataset to explore.',
                      ),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: controller.loadSampleBangladeshDataset,
                    icon: const Icon(Icons.dataset_outlined, size: 18),
                    label: Text(s.tr('নমুনা ডেটা যোগ করুন', 'Load Sample Data')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Active Medicine Withdrawal Alert Banner (High-visibility food-safety guard!)
        if (withdrawals.isNotEmpty) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tk.statusErrorBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tk.statusError.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.warning_amber_rounded, color: tk.statusError, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.tr(
                          'সক্রিয় ওষুধ প্রত্যাহার সতর্কতা (${fmtNum(withdrawals.length)}টি) — দুধ/ডিম/মাংস বাজারজাত নিষিদ্ধ',
                          'Active Medicine Withdrawal Alerts (${withdrawals.length}) — Do Not Sell Restricted Products',
                        ),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: tk.statusError),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...withdrawals.take(3).map((w) {
                  final target = w.animalLabel ?? w.batchCode ?? '-';
                  final hrs = w.remainingHours(DateTime.now().toUtc());
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '• $target — ${w.medicineName} (${w.productType.toUpperCase()}) • ${s.tr('বাকি প্রায়', 'Remaining ~')} ${fmtNum(hrs)} ${s.tr('ঘণ্টা', 'hrs')}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: tk.textPrimary),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Core Live KPI Grid
        FfResponsiveGrid(
          minItemWidth: 210,
          children: <Widget>[
            FfKpiCard(
              label: s.tr('সক্রিয় গবাদিপশু', 'Active Livestock'),
              value: fmtNum(livestockCount),
              subtitle: '${s.tr('পোষা প্রাণী', 'Pets')}: ${fmtNum(petCount)}',
              icon: Icons.pets_outlined,
              accentColor: tk.brandOlive,
              onTap: () => controller.selectModule(FarmFeloModule.livestock),
            ),
            FfKpiCard(
              label: s.tr('সক্রিয় পোল্ট্রি পাখি', 'Active Poultry Birds'),
              value: fmtNum(totalBirds),
              subtitle: '${s.tr('সক্রিয় ব্যাচ', 'Active Batches')}: ${fmtNum(batches.length)}',
              icon: Icons.egg_outlined,
              accentColor: tk.brandTerracotta,
              onTap: () => controller.selectModule(FarmFeloModule.poultry),
            ),
            FfKpiCard(
              label: s.tr('আজকের নিরাপদ দুধ', 'Today Safe Milk'),
              value: FarmFeloFormatters.formatLitersFromMl(todayMilkMl, banglaDigits: bnDigits, isBangla: controller.isBangla),
              subtitle: '${s.tr('বাকি কাজ', 'Pending Tasks')}: ${fmtNum(pendingTasks.length)}',
              icon: Icons.water_drop_outlined,
              accentColor: tk.statusInfo,
              onTap: () => controller.selectModule(FarmFeloModule.operations),
            ),
            FfKpiCard(
              label: s.tr('নিট পরিচালন মুনাফা', 'Net Operating Profit'),
              value: fmtBdt(fin.netOperatingProfitPoisha),
              subtitle: '${s.tr('পৃথক ঋণ দায়', 'Isolated Loans')}: ${fmtBdt(fin.outstandingLoansPoisha)}',
              icon: Icons.account_balance_wallet_outlined,
              accentColor: fin.netOperatingProfitPoisha >= 0 ? tk.statusPositive : tk.statusError,
              onTap: () => controller.selectModule(FarmFeloModule.finance),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Financial Overview Chart + Pending Operations Side-by-Side (Responsive)
        LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 780;
            final chartCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      s.tr('আর্থিক সারসংক্ষেপ (ঋণ ব্যতীত পরিচালন হিসাব)', 'Financial Overview (Operating — Excludes Loans)'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 185,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: true, drawVerticalLine: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, meta) {
                                  final label = switch (val.toInt()) {
                                    0 => s.tr('আয়', 'Income'),
                                    1 => s.tr('ব্যয়', 'Expense'),
                                    2 => s.tr('ক্যাশ', 'Cash'),
                                    _ => s.tr('ঋণ দায়', 'Loans'),
                                  };
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(label, style: Theme.of(context).textTheme.bodySmall),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: <BarChartGroupData>[
                            BarChartGroupData(x: 0, barRods: <BarChartRodData>[
                              BarChartRodData(toY: fin.operatingIncomePoisha / 100.0, color: tk.statusPositive, width: 26, borderRadius: BorderRadius.circular(6)),
                            ]),
                            BarChartGroupData(x: 1, barRods: <BarChartRodData>[
                              BarChartRodData(toY: fin.operatingExpensePoisha / 100.0, color: tk.brandTerracotta, width: 26, borderRadius: BorderRadius.circular(6)),
                            ]),
                            BarChartGroupData(x: 2, barRods: <BarChartRodData>[
                              BarChartRodData(toY: (fin.totalCashBalancePoisha < 0 ? 0 : fin.totalCashBalancePoisha) / 100.0, color: tk.brandInk, width: 26, borderRadius: BorderRadius.circular(6)),
                            ]),
                            BarChartGroupData(x: 3, barRods: <BarChartRodData>[
                              BarChartRodData(toY: fin.outstandingLoansPoisha / 100.0, color: tk.statusWarning, width: 26, borderRadius: BorderRadius.circular(6)),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );

            final alertCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      s.tr('আজকের করণীয় ও মজুত সতর্কতা', 'Pending Tasks & Low-Stock Alerts'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    if (pendingTasks.isEmpty && lowStock.isEmpty)
                      Text(
                        s.tr('কোনো বকেয়া কাজ বা স্বল্প মজুত সতর্কতা নেই।', 'All caught up — no pending tasks or low-stock warnings.'),
                        style: Theme.of(context).textTheme.bodySmall,
                      )
                    else ...<Widget>[
                      ...pendingTasks.take(4).map((t) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.radio_button_unchecked, size: 18, color: tk.brandOlive),
                            title: Text(t['title_bn'] as String, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${s.tr('তারিখ', 'Due')}: ${t['due_date']}'),
                            trailing: TextButton(
                              onPressed: () {
                                controller.opsVetRepo.completeTask(actor: controller.actor, taskId: t['id'] as String);
                                controller.bumpData();
                              },
                              child: Text(s.tr('সম্পন্ন', 'Done')),
                            ),
                          )),
                      ...lowStock.take(3).map((item) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.inventory_2_outlined, size: 18, color: tk.statusWarning),
                            title: Text(item.nameBn, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(
                              '${s.tr('স্বল্প মজুত', 'Low Stock')}: ${item.currentQtyBase} / ${item.reorderLevelBase} ${item.baseUnit}',
                              style: TextStyle(color: tk.statusWarning),
                            ),
                          )),
                    ],
                  ],
                ),
              ),
            );

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(flex: 6, child: chartCard),
                  const SizedBox(width: 14),
                  Expanded(flex: 5, child: alertCard),
                ],
              );
            }
            return Column(
              children: <Widget>[
                chartCard,
                const SizedBox(height: 14),
                alertCard,
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Module C (1/2) — Multi-Farm Management & Shed Capacity Planner.
class FarmsScreen extends StatelessWidget {
  const FarmsScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  Future<void> _showCreateFarmDialog(BuildContext context) async {
    final s = controller.strings;
    final nameCtrl = TextEditingController();
    final districtCtrl = TextEditingController(text: 'ঢাকা');
    final phoneCtrl = TextEditingController();
    String farmType = 'mixed';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন খামার / ক্লিনিক যোগ করুন', 'Add New Farm / Clinic')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('খামারের নাম *', 'Farm Name *'))),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: farmType,
                  decoration: InputDecoration(labelText: s.tr('ধরন', 'Type')),
                  items: <DropdownMenuItem<String>>[
                    DropdownMenuItem(value: 'mixed', child: Text(s.tr('মিশ্র খামার', 'Mixed'))),
                    DropdownMenuItem(value: 'dairy', child: Text(s.tr('ডেইরি', 'Dairy'))),
                    DropdownMenuItem(value: 'poultry', child: Text(s.tr('পোল্ট্রি', 'Poultry'))),
                    DropdownMenuItem(value: 'goat_sheep', child: Text(s.tr('ছাগল ও ভেড়া', 'Goat & Sheep'))),
                    DropdownMenuItem(value: 'vet_clinic', child: Text(s.tr('ভেটেরিনারি ক্লিনিক', 'Vet Clinic'))),
                  ],
                  onChanged: (v) => setS(() => farmType = v ?? 'mixed'),
                ),
                const SizedBox(height: 10),
                TextField(controller: districtCtrl, decoration: InputDecoration(labelText: s.tr('জেলা', 'District'))),
                const SizedBox(height: 10),
                TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: s.tr('ফোন', 'Phone'))),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                final created = controller.farmRepo.createFarm(
                  actor: controller.actor,
                  nameBn: nameCtrl.text.trim(),
                  farmType: farmType,
                  districtBn: districtCtrl.text.trim(),
                  phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                );
                controller.bumpData();
                controller.selectFarm(created.id);
                Navigator.pop(ctx);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateShedDialog(BuildContext context, String farmId) async {
    final s = controller.strings;
    final codeCtrl = TextEditingController(text: 'SH-${DateTime.now().millisecond % 90 + 10}');
    final nameCtrl = TextEditingController();
    final capCtrl = TextEditingController(text: '20');
    String kind = 'cattle';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন শেড যোগ করুন', 'Add Shed')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: codeCtrl, decoration: InputDecoration(labelText: s.tr('শেড কোড *', 'Shed Code *'))),
              const SizedBox(height: 10),
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('শেডের নাম *', 'Shed Name *'))),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: kind,
                decoration: InputDecoration(labelText: s.tr('শেডের ধরন', 'Shed Kind')),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'cattle', child: Text('Cattle / গরু')),
                  DropdownMenuItem(value: 'goat_sheep', child: Text('Goat & Sheep / ছাগল-ভেড়া')),
                  DropdownMenuItem(value: 'poultry', child: Text('Poultry / পোল্ট্রি')),
                  DropdownMenuItem(value: 'quarantine', child: Text('Quarantine / কোয়ারেন্টাইন')),
                  DropdownMenuItem(value: 'mixed', child: Text('Mixed / মিশ্র')),
                ],
                onChanged: (v) => setS(() => kind = v ?? 'cattle'),
              ),
              const SizedBox(height: 10),
              TextField(controller: capCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('ধারণক্ষমতা', 'Capacity'))),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty || codeCtrl.text.trim().isEmpty) return;
                controller.farmRepo.createShed(
                  actor: controller.actor,
                  farmId: farmId,
                  code: codeCtrl.text.trim(),
                  nameBn: nameCtrl.text.trim(),
                  shedKind: kind,
                  capacity: int.tryParse(capCtrl.text.trim()) ?? 0,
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
    final farms = controller.farms;
    final activeFarm = controller.activeFarm;
    final sheds = activeFarm == null ? const <ShedModel>[] : controller.farmRepo.listSheds(activeFarm.id);
    final canWrite = RbacPolicyService.hasPermission(controller.actor, PermissionKeys.farmWrite);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navFarms,
          subtitle: s.tr('একাধিক খামার ও শেড ধারণক্ষমতা পৃথকভাবে পরিচালনা করুন', 'Manage isolated multi-farm workspaces and shed capacities'),
          actions: <Widget>[
            if (canWrite)
              FilledButton.icon(
                onPressed: () => _showCreateFarmDialog(context),
                icon: const Icon(Icons.add_business, size: 18),
                label: Text(s.tr('নতুন খামার', 'New Farm')),
              ),
            if (canWrite && activeFarm != null)
              OutlinedButton.icon(
                onPressed: () => _showCreateShedDialog(context, activeFarm.id),
                icon: const Icon(Icons.warehouse_outlined, size: 18),
                label: Text(s.tr('নতুন শেড', 'Add Shed')),
              ),
          ],
        ),
        FfResponsiveGrid(
          minItemWidth: 260,
          children: farms.map((f) {
            final isSelected = f.id == activeFarm?.id;
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: isSelected ? tk.brandOlive : tk.borderSubtle, width: isSelected ? 2 : 1),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => controller.selectFarm(f.id),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(child: Text(f.nameBn, style: Theme.of(context).textTheme.titleMedium)),
                          if (isSelected)
                            FfBadge(label: s.tr('সক্রিয়', 'Active'), foreground: tk.brandOlive, background: tk.brandOliveSoft),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${f.farmType.toUpperCase()} • ${f.districtBn.isEmpty ? 'Bangladesh' : f.districtBn}', style: Theme.of(context).textTheme.bodySmall),
                      if (f.phone != null && f.phone!.isNotEmpty) Text(f.phone!, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        Text(
          '${s.tr('শেড ও ধারণক্ষমতা', 'Sheds & Capacity')} — ${activeFarm?.nameBn ?? ''}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (sheds.isEmpty)
          FfEmptyState(
            icon: Icons.warehouse_outlined,
            title: s.tr('কোনো শেড যুক্ত করা হয়নি', 'No Sheds Yet'),
            description: s.tr('প্রাণী ও পোল্ট্রি ব্যাচ সাজাতে শেড তৈরি করুন।', 'Create sheds to organize animals, poultry batches, and quarantine areas.'),
            actionLabel: canWrite && activeFarm != null ? s.tr('শেড যোগ করুন', 'Add Shed') : null,
            onAction: canWrite && activeFarm != null ? () => _showCreateShedDialog(context, activeFarm.id) : null,
          )
        else
          FfResponsiveGrid(
            minItemWidth: 260,
            children: sheds.map((sh) {
              final pct = sh.utilizationPct.clamp(0, 100);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Expanded(child: Text('${sh.code} — ${sh.nameBn}', style: Theme.of(context).textTheme.titleMedium)),
                          FfBadge(label: sh.shedKind, foreground: tk.brandInk, background: tk.bgSecondary),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: sh.capacity <= 0 ? 0 : (sh.currentOccupancy / sh.capacity).clamp(0.0, 1.0),
                        backgroundColor: tk.bgInset,
                        color: pct > 90 ? tk.statusError : tk.brandOlive,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${s.tr('বর্তমান', 'Occupied')}: ${sh.currentOccupancy} / ${sh.capacity} (${pct.toStringAsFixed(0)}%)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

/// Module C (2/2) — Staff, Attendance & Salaries.
class EmployeesScreen extends StatelessWidget {
  const EmployeesScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  Future<void> _showAddEmployeeDialog(BuildContext context, String farmId) async {
    final s = controller.strings;
    final nameCtrl = TextEditingController();
    final roleCtrl = TextEditingController(text: 'খামার কর্মী');
    final phoneCtrl = TextEditingController();
    final salCtrl = TextEditingController(text: '12000');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tr('নতুন কর্মী যোগ করুন', 'Add Employee')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('পূর্ণ নাম *', 'Full Name *'))),
            const SizedBox(height: 10),
            TextField(controller: roleCtrl, decoration: InputDecoration(labelText: s.tr('পদবি', 'Designation'))),
            const SizedBox(height: 10),
            TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: s.tr('ফোন', 'Phone'))),
            const SizedBox(height: 10),
            TextField(controller: salCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('মাসিক বেতন (৳)', 'Monthly Salary (BDT)'))),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              controller.farmRepo.createEmployee(
                actor: controller.actor,
                farmId: farmId,
                fullNameBn: nameCtrl.text.trim(),
                designation: roleCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                monthlySalaryPoisha: ((double.tryParse(salCtrl.text.trim()) ?? 0) * 100).round(),
              );
              controller.bumpData();
              Navigator.pop(ctx);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final tk = context.ff;
    final farm = controller.activeFarm;
    if (farm == null) return const SizedBox.shrink();
    final employees = controller.farmRepo.listEmployees(farm.id);
    final bnDigits = controller.useBanglaNumerals && controller.isBangla;
    final today = FarmFeloFormatters.todayIsoDate();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navEmployees,
          subtitle: s.tr('কর্মী তালিকা, দৈনিক হাজিরা ও মাসিক বেতন হিসাব', 'Staff directory, daily attendance, and monthly salaries'),
          actions: <Widget>[
            if (RbacPolicyService.hasPermission(controller.actor, PermissionKeys.farmWrite))
              FilledButton.icon(
                onPressed: () => _showAddEmployeeDialog(context, farm.id),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: Text(s.tr('কর্মী যোগ করুন', 'Add Staff')),
              ),
          ],
        ),
        if (employees.isEmpty)
          FfEmptyState(
            icon: Icons.groups_outlined,
            title: s.tr('কোনো কর্মী যুক্ত নেই', 'No Employees Added'),
            description: s.tr('খামারের কর্মী, হাজিরা ও বেতন পরিচালনা করতে কর্মী যোগ করুন।', 'Add farm staff to manage attendance and monthly payroll.'),
            actionLabel: s.tr('কর্মী যোগ করুন', 'Add Staff'),
            onAction: () => _showAddEmployeeDialog(context, farm.id),
          )
        else
          ...employees.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: tk.brandOliveSoft,
                      child: Icon(Icons.person_outline, color: tk.brandOlive),
                    ),
                    title: Text('${e.fullNameBn} (${e.designation})'),
                    subtitle: Text(
                      '${e.phone ?? ''} • ${s.tr('মাসিক বেতন', 'Salary')}: ${FarmFeloFormatters.formatBdt(e.monthlySalaryPoisha, banglaDigits: bnDigits)}',
                    ),
                    trailing: Wrap(
                      spacing: 6,
                      children: <Widget>[
                        OutlinedButton(
                          onPressed: () {
                            controller.farmRepo.markAttendance(
                              actor: controller.actor,
                              farmId: farm.id,
                              employeeId: e.id,
                              dateIso: today,
                              status: 'present',
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(s.tr('${e.fullNameBn} — আজ উপস্থিত নথিভুক্ত হয়েছে', '${e.fullNameBn} marked present today'))),
                            );
                          },
                          child: Text(s.tr('উপস্থিত', 'Present')),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
      ],
    );
  }
}
