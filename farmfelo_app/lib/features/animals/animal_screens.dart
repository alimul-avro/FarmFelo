import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/app/widgets/farmfelo_ui_kit.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:farmfelo/features/animals/animal_repository.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Module D — Livestock Registry (Cattle, Buffalo, Goat, Sheep) with QR ID, Weights & Movements.
class LivestockScreen extends StatefulWidget {
  const LivestockScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  State<LivestockScreen> createState() => _LivestockScreenState();
}

class _LivestockScreenState extends State<LivestockScreen> {
  String _speciesFilter = 'all';
  String _search = '';

  Future<void> _showAddLivestockDialog(BuildContext context, String farmId) async {
    final s = widget.controller.strings;
    final tagCtrl = TextEditingController(text: 'COW-${DateTime.now().millisecond % 900 + 100}');
    final nameCtrl = TextEditingController();
    final breedCtrl = TextEditingController();
    final weightCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '0');
    String species = 'cattle';
    String sex = 'female';
    final sheds = widget.controller.farmRepo.listSheds(farmId);
    String? shedId = sheds.isNotEmpty ? sheds.first.id : null;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন গবাদিপশু নিবন্ধন', 'Register Livestock')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(controller: tagCtrl, decoration: InputDecoration(labelText: s.tr('ট্যাগ আইডি *', 'Tag ID *'))),
                const SizedBox(height: 10),
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('প্রাণীর নাম *', 'Animal Name *'))),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: species,
                        decoration: InputDecoration(labelText: s.tr('প্রজাতি', 'Species')),
                        items: const <DropdownMenuItem<String>>[
                          DropdownMenuItem(value: 'cattle', child: Text('গরু / Cattle')),
                          DropdownMenuItem(value: 'buffalo', child: Text('মহিষ / Buffalo')),
                          DropdownMenuItem(value: 'goat', child: Text('ছাগল / Goat')),
                          DropdownMenuItem(value: 'sheep', child: Text('ভেড়া / Sheep')),
                        ],
                        onChanged: (v) => setS(() => species = v ?? 'cattle'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: sex,
                        decoration: InputDecoration(labelText: s.tr('লিঙ্গ', 'Sex')),
                        items: const <DropdownMenuItem<String>>[
                          DropdownMenuItem(value: 'female', child: Text('স্ত্রী / Female')),
                          DropdownMenuItem(value: 'male', child: Text('পুরুষ / Male')),
                        ],
                        onChanged: (v) => setS(() => sex = v ?? 'female'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: breedCtrl, decoration: InputDecoration(labelText: s.tr('জাত', 'Breed'))),
                const SizedBox(height: 10),
                if (sheds.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    value: shedId,
                    decoration: InputDecoration(labelText: s.tr('শেড', 'Shed')),
                    items: sheds.map((sh) => DropdownMenuItem<String?>(value: sh.id, child: Text('${sh.code} — ${sh.nameBn}'))).toList(),
                    onChanged: (v) => setS(() => shedId = v),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.tr('ওজন (কেজি)', 'Weight (kg)')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.tr('ক্রয়মূল্য (৳)', 'Purchase (BDT)')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (tagCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) return;
                final wtKg = double.tryParse(weightCtrl.text.trim());
                widget.controller.animalRepo.createAnimal(
                  actor: widget.controller.actor,
                  farmId: farmId,
                  registryKind: 'livestock',
                  speciesCode: species,
                  tagCode: tagCtrl.text.trim(),
                  nameBn: nameCtrl.text.trim(),
                  breed: breedCtrl.text.trim(),
                  sex: sex,
                  shedId: shedId,
                  initialWeightGrams: wtKg != null && wtKg > 0 ? (wtKg * 1000).round() : null,
                  purchasePricePoisha: ((double.tryParse(priceCtrl.text.trim()) ?? 0) * 100).round(),
                );
                widget.controller.bumpData();
                Navigator.pop(ctx);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAnimalDetailDialog(BuildContext context, AnimalModel animal) async {
    final s = widget.controller.strings;
    final tk = context.ff;
    final weights = widget.controller.animalRepo.listWeightHistory(animal.id);
    final wtCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${animal.nameBn} (${animal.tagCode})'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    QrImageView(data: 'farmfelo:animal:${animal.tagCode}:${animal.id}', size: 84),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('${s.tr('প্রজাতি', 'Species')}: ${animal.speciesCode.toUpperCase()}'),
                          Text('${s.tr('জাত', 'Breed')}: ${animal.breed.isEmpty ? '-' : animal.breed}'),
                          Text('${s.tr('শেড', 'Shed')}: ${animal.currentShedNameBn ?? '-'}'),
                          Text('${s.tr('অবস্থা', 'Status')}: ${animal.status}'),
                        ],
                      ),
                    ),
                  ],
                ),
                if (animal.hasActiveWithdrawal) ...<Widget>[
                  const SizedBox(height: 10),
                  FfBadge(
                    label: s.tr('সক্রিয় ওষুধ প্রত্যাহার সতর্কতা!', 'Active Medicine Withdrawal!'),
                    foreground: tk.statusError,
                    background: tk.statusErrorBg,
                    icon: Icons.warning_amber_rounded,
                  ),
                ],
                const Divider(height: 22),
                Text(s.tr('নতুন ওজন যোগ করুন', 'Record New Weight'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: wtCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.tr('ওজন (কেজি)', 'Weight (kg)')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        final kg = double.tryParse(wtCtrl.text.trim());
                        if (kg == null || kg <= 0) return;
                        widget.controller.animalRepo.recordAnimalWeight(
                          actor: widget.controller.actor,
                          animalId: animal.id,
                          weightGrams: (kg * 1000).round(),
                        );
                        widget.controller.bumpData();
                        Navigator.pop(ctx);
                      },
                      child: Text(s.save),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(s.tr('ওজনের ইতিহাস', 'Weight History'), style: Theme.of(context).textTheme.titleMedium),
                ...weights.take(5).map((w) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${((w['weight_grams'] as int) / 1000.0).toStringAsFixed(1)} kg'),
                      trailing: Text(w['recorded_date'] as String),
                    )),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.strings;
    final tk = context.ff;
    final farm = widget.controller.activeFarm;
    if (farm == null) return const SizedBox.shrink();
    final list = widget.controller.animalRepo.listAnimals(
      farmId: farm.id,
      registryKind: 'livestock',
      speciesCode: _speciesFilter,
      searchQuery: _search,
    );
    final canWrite = RbacPolicyService.hasPermission(widget.controller.actor, PermissionKeys.animalWrite);
    final bnDigits = widget.controller.useBanglaNumerals && widget.controller.isBangla;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navLivestock,
          subtitle: s.tr('গরু, মহিষ, ছাগল ও ভেড়ার একক প্রোফাইল, ওজন ও QR ট্যাগ', 'Individual cattle, buffalo, goat & sheep profiles, weights, and QR IDs'),
          actions: <Widget>[
            if (canWrite)
              FilledButton.icon(
                onPressed: () => _showAddLivestockDialog(context, farm.id),
                icon: const Icon(Icons.add, size: 18),
                label: Text(s.tr('পশু নিবন্ধন', 'Register Animal')),
              ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 260,
              child: TextField(
                decoration: InputDecoration(
                  hintText: s.tr('ট্যাগ, নাম বা জাত খুঁজুন...', 'Search tag, name or breed...'),
                  prefixIcon: const Icon(Icons.search, size: 18),
                ),
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            for (final sp in const <(String, String, String)>[
              ('all', 'সব', 'All'),
              ('cattle', 'গরু', 'Cattle'),
              ('buffalo', 'মহিষ', 'Buffalo'),
              ('goat', 'ছাগল', 'Goat'),
              ('sheep', 'ভেড়া', 'Sheep'),
            ])
              ChoiceChip(
                label: Text(s.tr(sp.$2, sp.$3)),
                selected: _speciesFilter == sp.$1,
                onSelected: (_) => setState(() => _speciesFilter = sp.$1),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (list.isEmpty)
          FfEmptyState(
            icon: Icons.pets_outlined,
            title: s.tr('কোনো গবাদিপশু পাওয়া যায়নি', 'No Livestock Found'),
            description: s.tr('নতুন গরু, মহিষ, ছাগল বা ভেড়া নিবন্ধন করুন।', 'Register cattle, buffalo, goats, or sheep to track weights, milk, and health.'),
            actionLabel: canWrite ? s.tr('পশু নিবন্ধন', 'Register Animal') : null,
            onAction: canWrite ? () => _showAddLivestockDialog(context, farm.id) : null,
          )
        else
          FfResponsiveGrid(
            minItemWidth: 280,
            children: list.map((a) {
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _showAnimalDetailDialog(context, a),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            FfBadge(label: a.tagCode, foreground: tk.brandInk, background: tk.bgSecondary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(a.nameBn, style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                            if (a.hasActiveWithdrawal)
                              Icon(Icons.warning_amber_rounded, color: tk.statusError, size: 20),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('${a.breed.isEmpty ? a.speciesCode : a.breed} • ${a.sex == 'female' ? s.tr('স্ত্রী', 'Female') : s.tr('পুরুষ', 'Male')}', style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(a.currentShedNameBn ?? s.tr('শেড অনির্ধারিত', 'Unassigned Shed'), style: Theme.of(context).textTheme.bodySmall),
                            Text(
                              a.currentWeightGrams == null
                                  ? '-'
                                  : FarmFeloFormatters.formatKgFromGrams(a.currentWeightGrams!, banglaDigits: bnDigits, isBangla: widget.controller.isBangla),
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: tk.brandOlive),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

/// Module E — Batch-Based Poultry Management (Broiler, Layer, Sonali, Native, Duck, Quail).
class PoultryScreen extends StatelessWidget {
  const PoultryScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  Future<void> _showCreateBatchDialog(BuildContext context, String farmId) async {
    final s = controller.strings;
    final codeCtrl = TextEditingController(text: 'BR-${DateTime.now().year}-${DateTime.now().millisecond % 90 + 10}');
    final nameCtrl = TextEditingController();
    final countCtrl = TextEditingController(text: '1000');
    final costCtrl = TextEditingController(text: '48');
    String pType = 'broiler';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন পোল্ট্রি ব্যাচ তৈরি', 'Create Poultry Batch')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(controller: codeCtrl, decoration: InputDecoration(labelText: s.tr('ব্যাচ কোড *', 'Batch Code *'))),
                const SizedBox(height: 10),
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('ব্যাচের নাম *', 'Batch Name *'))),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: pType,
                  decoration: InputDecoration(labelText: s.tr('পোল্ট্রির ধরন', 'Poultry Type')),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem(value: 'broiler', child: Text('ব্রয়লার / Broiler')),
                    DropdownMenuItem(value: 'layer', child: Text('লেয়ার / Layer')),
                    DropdownMenuItem(value: 'sonali', child: Text('সোনালী / Sonali')),
                    DropdownMenuItem(value: 'native', child: Text('দেশি মুরগি / Native')),
                    DropdownMenuItem(value: 'duck', child: Text('হাঁস / Duck')),
                    DropdownMenuItem(value: 'quail', child: Text('কোয়েল / Quail')),
                  ],
                  onChanged: (v) => setS(() => pType = v ?? 'broiler'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(child: TextField(controller: countCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('বাচ্চার সংখ্যা *', 'Initial Birds *')))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('প্রতি বাচ্চা (৳)', 'Cost/Chick (৳)')))),
                  ],
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                final cnt = int.tryParse(countCtrl.text.trim()) ?? 0;
                if (codeCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty || cnt <= 0) return;
                controller.animalRepo.createPoultryBatch(
                  actor: controller.actor,
                  farmId: farmId,
                  batchCode: codeCtrl.text.trim(),
                  nameBn: nameCtrl.text.trim(),
                  poultryType: pType,
                  initialCount: cnt,
                  chickUnitCostPoisha: ((double.tryParse(costCtrl.text.trim()) ?? 0) * 100).round(),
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

  Future<void> _showDailyLogDialog(BuildContext context, PoultryBatchModel batch) async {
    final s = controller.strings;
    final mortCtrl = TextEditingController(text: '0');
    final soldCtrl = TextEditingController(text: '0');
    final feedKgCtrl = TextEditingController(text: '50');
    final avgWtCtrl = TextEditingController();
    final eggsCtrl = TextEditingController(text: '0');
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('${s.tr('দৈনিক ব্যাচ লগ', 'Daily Batch Log')} — ${batch.batchCode}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('${s.tr('বর্তমান জীবিত পাখি', 'Current Opening Count')}: ${batch.currentCount}'),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(child: TextField(controller: mortCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('মৃত্যু', 'Mortality')))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: soldCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('বিক্রি', 'Sold')))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(child: TextField(controller: feedKgCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('খাদ্য (কেজি)', 'Feed (kg)')))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: avgWtCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('গড় ওজন (গ্রাম)', 'Avg Weight (g)')))),
                  ],
                ),
                if (batch.poultryType == 'layer' || batch.poultryType == 'duck' || batch.poultryType == 'quail') ...<Widget>[
                  const SizedBox(height: 10),
                  TextField(controller: eggsCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('সংগৃহীত ডিম', 'Eggs Collected'))),
                ],
                if (err != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(err!, style: TextStyle(color: context.ff.statusError)),
                ],
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                try {
                  controller.animalRepo.logPoultryDailyRecord(
                    actor: controller.actor,
                    batchId: batch.id,
                    recordDate: FarmFeloFormatters.todayIsoDate(),
                    mortalityCount: int.tryParse(mortCtrl.text.trim()) ?? 0,
                    soldCount: int.tryParse(soldCtrl.text.trim()) ?? 0,
                    feedGrams: ((double.tryParse(feedKgCtrl.text.trim()) ?? 0) * 1000).round(),
                    avgWeightGrams: int.tryParse(avgWtCtrl.text.trim()),
                    eggsCollected: int.tryParse(eggsCtrl.text.trim()),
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
    final batches = controller.animalRepo.listPoultryBatches(farmId: farm.id);
    final canWrite = RbacPolicyService.hasPermission(controller.actor, PermissionKeys.animalWrite);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navPoultry,
          subtitle: s.tr('ব্রয়লার, লেয়ার, সোনালী, দেশি, হাঁস ও কোয়েল ব্যাচভিত্তিক ব্যবস্থাপনা ও FCR', 'Batch-based flock management, strict daily bird reconciliation, FCR & mortality %'),
          actions: <Widget>[
            if (canWrite)
              FilledButton.icon(
                onPressed: () => _showCreateBatchDialog(context, farm.id),
                icon: const Icon(Icons.add, size: 18),
                label: Text(s.tr('নতুন ব্যাচ', 'New Batch')),
              ),
          ],
        ),
        if (batches.isEmpty)
          FfEmptyState(
            icon: Icons.egg_outlined,
            title: s.tr('কোনো পোল্ট্রি ব্যাচ নেই', 'No Poultry Batches Yet'),
            description: s.tr('ব্রয়লার, সোনালী বা লেয়ার ব্যাচ তৈরি করে দৈনিক খাদ্য, মৃত্যুহার ও FCR হিসাব রাখুন।', 'Create a flock batch to track daily feed, mortality %, egg laying %, and FCR.'),
            actionLabel: canWrite ? s.tr('নতুন ব্যাচ', 'New Batch') : null,
            onAction: canWrite ? () => _showCreateBatchDialog(context, farm.id) : null,
          )
        else
          FfResponsiveGrid(
            minItemWidth: 320,
            children: batches.map((b) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          FfBadge(label: b.batchCode, foreground: tk.brandTerracotta, background: tk.brandTerracottaSoft),
                          const SizedBox(width: 8),
                          Expanded(child: Text(b.nameBn, style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                          FfBadge(
                            label: b.status == 'active' ? s.tr('চলমান', 'Active') : s.tr('বন্ধ', 'Closed'),
                            foreground: b.status == 'active' ? tk.statusPositive : tk.textMuted,
                            background: b.status == 'active' ? tk.statusPositiveBg : tk.bgSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: <Widget>[
                          Text('${s.tr('জীবিত', 'Live')}: ${b.currentCount}/${b.initialCount}'),
                          Text('${s.tr('মৃত্যুহার', 'Mortality')}: ${b.mortalityPct.toStringAsFixed(2)}%'),
                          Text('${s.tr('মোট খাদ্য', 'Feed')}: ${(b.totalFeedGrams / 1000).toStringAsFixed(1)} kg'),
                          Text('FCR: ${b.estimatedFcr?.toStringAsFixed(2) ?? '-'}'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (b.status == 'active')
                        Wrap(
                          spacing: 8,
                          children: <Widget>[
                            FilledButton.tonalIcon(
                              onPressed: () => _showDailyLogDialog(context, b),
                              icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                              label: Text(s.tr('দৈনিক লগ', 'Daily Log')),
                            ),
                          ],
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

/// Module F — Companion Animals (Dogs, Cats, Pet Birds) Health & Vaccination Cards.
class PetsScreen extends StatelessWidget {
  const PetsScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  Future<void> _showAddPetDialog(BuildContext context, String farmId) async {
    final s = controller.strings;
    final nameCtrl = TextEditingController();
    final breedCtrl = TextEditingController();
    final chipCtrl = TextEditingController();
    final ownerCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String species = 'cat';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন পোষা প্রাণী যোগ করুন', 'Register Companion Pet')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('পোষা প্রাণীর নাম *', 'Pet Name *'))),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: species,
                  decoration: InputDecoration(labelText: s.tr('ধরন', 'Species')),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem(value: 'cat', child: Text('বিড়াল / Cat')),
                    DropdownMenuItem(value: 'dog', child: Text('কুকুর / Dog')),
                    DropdownMenuItem(value: 'bird_pet', child: Text('পাখি / Pet Bird')),
                    DropdownMenuItem(value: 'rabbit', child: Text('খরগোশ / Rabbit')),
                  ],
                  onChanged: (v) => setS(() => species = v ?? 'cat'),
                ),
                const SizedBox(height: 10),
                TextField(controller: breedCtrl, decoration: InputDecoration(labelText: s.tr('জাত', 'Breed'))),
                const SizedBox(height: 10),
                TextField(controller: chipCtrl, decoration: InputDecoration(labelText: s.tr('মাইক্রোচিপ নম্বর (ঐচ্ছিক)', 'Microchip No. (Optional)'))),
                const SizedBox(height: 10),
                TextField(controller: ownerCtrl, decoration: InputDecoration(labelText: s.tr('অভিভাবকের নাম', 'Owner Name'))),
                const SizedBox(height: 10),
                TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: s.tr('ফোন নম্বর', 'Phone'))),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                controller.animalRepo.createAnimal(
                  actor: controller.actor,
                  farmId: farmId,
                  registryKind: 'pet',
                  speciesCode: species,
                  tagCode: 'PET-${DateTime.now().millisecond % 900 + 100}',
                  nameBn: nameCtrl.text.trim(),
                  breed: breedCtrl.text.trim(),
                  microchipNo: chipCtrl.text.trim(),
                  petOwnerNameBn: ownerCtrl.text.trim(),
                  petOwnerPhone: phoneCtrl.text.trim(),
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
    final pets = controller.animalRepo.listAnimals(farmId: farm.id, registryKind: 'pet');
    final canWrite = RbacPolicyService.hasPermission(controller.actor, PermissionKeys.animalWrite);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navPets,
          subtitle: s.tr('কুকুর, বিড়াল ও অন্যান্য পোষা প্রাণীর হেলথ কার্ড, টিকা ও অ্যালার্জি তথ্য', 'Companion animal health cards, microchips, vaccines, and allergies'),
          actions: <Widget>[
            if (canWrite)
              FilledButton.icon(
                onPressed: () => _showAddPetDialog(context, farm.id),
                icon: const Icon(Icons.add, size: 18),
                label: Text(s.tr('পোষা প্রাণী যোগ করুন', 'Add Pet')),
              ),
          ],
        ),
        if (pets.isEmpty)
          FfEmptyState(
            icon: Icons.favorite_outline,
            title: s.tr('কোনো পোষা প্রাণী নিবন্ধিত নেই', 'No Companion Pets Yet'),
            description: s.tr('কুকুর, বিড়াল বা পোষা পাখির টিকা ও চিকিৎসা রেকর্ড রাখতে প্রোফাইল তৈরি করুন।', 'Add a dog, cat, or companion animal to keep vaccination and clinic history.'),
            actionLabel: canWrite ? s.tr('পোষা প্রাণী যোগ করুন', 'Add Pet') : null,
            onAction: canWrite ? () => _showAddPetDialog(context, farm.id) : null,
          )
        else
          FfResponsiveGrid(
            minItemWidth: 280,
            children: pets.map((pet) {
              final vaxes = controller.opsVetRepo.listVaccinations(farmId: farm.id, animalId: pet.id);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          CircleAvatar(
                            backgroundColor: tk.brandTerracottaSoft,
                            child: Icon(Icons.pets, color: tk.brandTerracotta, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text('${pet.nameBn} (${pet.tagCode})', style: Theme.of(context).textTheme.titleMedium),
                                Text('${pet.speciesCode.toUpperCase()} • ${pet.breed}', style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (pet.microchipNo != null && pet.microchipNo!.isNotEmpty)
                        Text('Microchip: ${pet.microchipNo}', style: Theme.of(context).textTheme.bodySmall),
                      if (pet.ownerNameBn != null && pet.ownerNameBn!.isNotEmpty)
                        Text('${s.tr('অভিভাবক', 'Owner')}: ${pet.ownerNameBn} (${pet.ownerPhone ?? ''})', style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      FfBadge(
                        label: '${s.tr('টিকা রেকর্ড', 'Vaccines')}: ${vaxes.length}',
                        foreground: tk.brandOlive,
                        background: tk.brandOliveSoft,
                        icon: Icons.vaccines_outlined,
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
