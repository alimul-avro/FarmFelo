import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/app/widgets/farmfelo_ui_kit.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:flutter/material.dart';

/// Module G — Daily Farm Operations (Milk with live Withdrawal Guard, Feed, Vaccinations & Tasks).
class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  int _tab = 0;

  Future<void> _showMilkLogDialog(BuildContext context, String farmId) async {
    final s = widget.controller.strings;
    final livestock = widget.controller.animalRepo
        .listAnimals(farmId: farmId, registryKind: 'livestock')
        .where((a) => a.sex == 'female')
        .toList();
    if (livestock.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.tr('আগে কমপক্ষে একটি স্ত্রী গবাদিপশু নিবন্ধন করুন।', 'Register at least one female livestock animal first.'))),
      );
      return;
    }

    String animalId = livestock.first.id;
    String session = 'morning';
    final litersCtrl = TextEditingController(text: '8.5');
    final fatCtrl = TextEditingController(text: '4.1');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final activeWps = widget.controller.opsVetRepo.listActiveWithdrawals(animalId: animalId, productType: 'milk');
          return AlertDialog(
            title: Text(s.tr('দুধ উৎপাদন লগ', 'Log Milk Production')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    value: animalId,
                    decoration: InputDecoration(labelText: s.tr('গাভী / ছাগী নির্বাচন করুন', 'Select Dairy Animal')),
                    items: livestock
                        .map((a) => DropdownMenuItem<String>(value: a.id, child: Text('${a.tagCode} — ${a.nameBn}')))
                        .toList(),
                    onChanged: (v) => setS(() => animalId = v ?? animalId),
                  ),
                  if (activeWps.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: context.ff.statusErrorBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: context.ff.statusError),
                      ),
                      child: Text(
                        s.tr(
                          'সতর্কতা: এই প্রাণীটি বর্তমানে ওষুধ প্রত্যাহার কালে (${activeWps.first.medicineName}) রয়েছে! এই দুধ স্বয়ংক্রিয়ভাবে "বাতিল" হিসেবে চিহ্নিত হবে।',
                          'WARNING: Animal has an active milk withdrawal period (${activeWps.first.medicineName}). This milk will automatically be flagged as DISCARDED.',
                        ),
                        style: TextStyle(color: context.ff.statusError, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: session,
                    decoration: InputDecoration(labelText: s.tr('সময় (সেশন)', 'Session')),
                    items: <DropdownMenuItem<String>>[
                      DropdownMenuItem(value: 'morning', child: Text(s.tr('সকাল', 'Morning'))),
                      DropdownMenuItem(value: 'afternoon', child: Text(s.tr('দুপুর', 'Afternoon'))),
                      DropdownMenuItem(value: 'evening', child: Text(s.tr('বিকাল/সন্ধ্যা', 'Evening'))),
                      DropdownMenuItem(value: 'daily_total', child: Text(s.tr('দৈনিক মোট', 'Daily Total'))),
                    ],
                    onChanged: (v) => setS(() => session = v ?? 'morning'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(child: TextField(controller: litersCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('পরিমাণ (লিটার) *', 'Volume (Liters) *')))),
                      const SizedBox(width: 10),
                      Expanded(child: TextField(controller: fatCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('ফ্যাট %', 'Fat %')))),
                    ],
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
              FilledButton(
                onPressed: () {
                  final liters = double.tryParse(litersCtrl.text.trim()) ?? 0;
                  if (liters <= 0) return;
                  widget.controller.opsVetRepo.logMilkProduction(
                    actor: widget.controller.actor,
                    farmId: farmId,
                    animalId: animalId,
                    recordDate: FarmFeloFormatters.todayIsoDate(),
                    session: session,
                    volumeMl: (liters * 1000).round(),
                    fatPct: double.tryParse(fatCtrl.text.trim()),
                  );
                  widget.controller.bumpData();
                  Navigator.pop(ctx);
                },
                child: Text(s.save),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAddTaskDialog(BuildContext context, String farmId) async {
    final s = widget.controller.strings;
    final titleCtrl = TextEditingController();
    String priority = 'medium';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন কাজ যোগ করুন', 'Add Daily Task')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: titleCtrl, decoration: InputDecoration(labelText: s.tr('কাজের বিবরণ *', 'Task Description *'))),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: priority,
                decoration: InputDecoration(labelText: s.tr('অগ্রাধিকার', 'Priority')),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'low', child: Text('কম / Low')),
                  DropdownMenuItem(value: 'medium', child: Text('মাঝারি / Medium')),
                  DropdownMenuItem(value: 'high', child: Text('উচ্চ / High')),
                  DropdownMenuItem(value: 'urgent', child: Text('জরুরি / Urgent')),
                ],
                onChanged: (v) => setS(() => priority = v ?? 'medium'),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                widget.controller.opsVetRepo.createTask(
                  actor: widget.controller.actor,
                  farmId: farmId,
                  titleBn: titleCtrl.text.trim(),
                  priority: priority,
                  dueDate: FarmFeloFormatters.todayIsoDate(),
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

  Future<void> _showAddVaccinationDialog(BuildContext context, String farmId) async {
    final s = widget.controller.strings;
    final animals = widget.controller.animalRepo.listAnimals(farmId: farmId);
    String? animalId = animals.isNotEmpty ? animals.first.id : null;
    final vaxCtrl = TextEditingController(text: 'FMD Trivalent');
    final diseaseCtrl = TextEditingController(text: 'খুরারোগ (FMD)');
    final doseCtrl = TextEditingController(text: '2 ml');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('টিকা প্রদান রেকর্ড', 'Log Vaccination')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (animals.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    value: animalId,
                    decoration: InputDecoration(labelText: s.tr('প্রাণী', 'Animal')),
                    items: animals.map((a) => DropdownMenuItem<String?>(value: a.id, child: Text('${a.tagCode} — ${a.nameBn}'))).toList(),
                    onChanged: (v) => setS(() => animalId = v),
                  ),
                const SizedBox(height: 10),
                TextField(controller: vaxCtrl, decoration: InputDecoration(labelText: s.tr('টিকার নাম *', 'Vaccine Name *'))),
                const SizedBox(height: 10),
                TextField(controller: diseaseCtrl, decoration: InputDecoration(labelText: s.tr('রোগের নাম', 'Disease Target'))),
                const SizedBox(height: 10),
                TextField(controller: doseCtrl, decoration: InputDecoration(labelText: s.tr('ডোজ', 'Dose'))),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (vaxCtrl.text.trim().isEmpty) return;
                widget.controller.opsVetRepo.recordVaccination(
                  actor: widget.controller.actor,
                  farmId: farmId,
                  animalId: animalId,
                  vaccineName: vaxCtrl.text.trim(),
                  diseaseTarget: diseaseCtrl.text.trim(),
                  doseText: doseCtrl.text.trim(),
                  administeredDate: FarmFeloFormatters.todayIsoDate(),
                  nextDueDate: DateTime.now().add(const Duration(days: 180)).toIso8601String().substring(0, 10),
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

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.strings;
    final tk = context.ff;
    final farm = widget.controller.activeFarm;
    if (farm == null) return const SizedBox.shrink();

    final milkRows = widget.controller.opsVetRepo.listMilkRecords(farm.id);
    final tasks = widget.controller.opsVetRepo.listTasks(farm.id);
    final vaxes = widget.controller.opsVetRepo.listVaccinations(farmId: farm.id);
    final canOps = RbacPolicyService.hasPermission(widget.controller.actor, PermissionKeys.operationsWrite);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navOperations,
          subtitle: s.tr('দৈনিক দুধ দোহন, কাজ, টিকা ও জৈব-নিরাপত্তা লগ', 'Daily milk logging with withdrawal safety, tasks & vaccinations'),
          actions: <Widget>[
            if (canOps) ...<Widget>[
              FilledButton.icon(
                onPressed: () => _showMilkLogDialog(context, farm.id),
                icon: const Icon(Icons.water_drop_outlined, size: 18),
                label: Text(s.tr('দুধ লগ', 'Log Milk')),
              ),
              OutlinedButton.icon(
                onPressed: () => _showAddTaskDialog(context, farm.id),
                icon: const Icon(Icons.add_task, size: 18),
                label: Text(s.tr('নতুন কাজ', 'Add Task')),
              ),
              OutlinedButton.icon(
                onPressed: () => _showAddVaccinationDialog(context, farm.id),
                icon: const Icon(Icons.vaccines_outlined, size: 18),
                label: Text(s.tr('টিকা লগ', 'Log Vaccine')),
              ),
            ],
          ],
        ),
        SegmentedButton<int>(
          segments: <ButtonSegment<int>>[
            ButtonSegment<int>(value: 0, label: Text('${s.tr('দুধ', 'Milk')} (${milkRows.length})')),
            ButtonSegment<int>(value: 1, label: Text('${s.tr('কাজ', 'Tasks')} (${tasks.length})')),
            ButtonSegment<int>(value: 2, label: Text('${s.tr('টিকা', 'Vaccines')} (${vaxes.length})')),
          ],
          selected: <int>{_tab},
          onSelectionChanged: (v) => setState(() => _tab = v.first),
        ),
        const SizedBox(height: 14),
        if (_tab == 0) ...<Widget>[
          if (milkRows.isEmpty)
            FfEmptyState(
              icon: Icons.water_drop_outlined,
              title: s.tr('কোনো দুধের রেকর্ড নেই', 'No Milk Records Yet'),
              description: s.tr('প্রতিদিনের সকাল-বিকালের দুধের পরিমাণ ও ফ্যাট % এখানে লিপিবদ্ধ করুন।', 'Record daily milk sessions with automatic withdrawal-period safety.'),
            )
          else
            ...milkRows.map((m) {
              final discarded = (m['discarded_for_withdrawal'] as int? ?? 0) == 1;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Icon(Icons.water_drop, color: discarded ? tk.statusError : tk.statusInfo),
                    title: Text('${m['animal_name_bn']} (${m['tag_code']}) — ${((m['volume_ml'] as int) / 1000.0).toStringAsFixed(1)} L'),
                    subtitle: Text('${m['record_date']} • ${m['session']}${m['fat_pct'] != null ? ' • Fat ${m['fat_pct']}%' : ''}'),
                    trailing: discarded
                        ? FfBadge(label: s.tr('প্রত্যাহার — বাতিল', 'Withheld / Discarded'), foreground: tk.statusError, background: tk.statusErrorBg)
                        : FfBadge(label: s.tr('নিরাপদ', 'Safe'), foreground: tk.statusPositive, background: tk.statusPositiveBg),
                  ),
                ),
              );
            }),
        ] else if (_tab == 1) ...<Widget>[
          if (tasks.isEmpty)
            FfEmptyState(icon: Icons.checklist, title: s.tr('কোনো কাজ নেই', 'No Tasks'), description: s.tr('খামারের দৈনিক করণীয় যুক্ত করুন।', 'Add daily farm tasks and biosecurity checklists.'))
          else
            ...tasks.map((t) {
              final done = t['status'] == 'completed';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? tk.statusPositive : tk.brandOlive),
                    title: Text(t['title_bn'] as String, style: TextStyle(decoration: done ? TextDecoration.lineThrough : null)),
                    subtitle: Text('${t['due_date']} • ${t['priority']}'),
                    trailing: done
                        ? FfBadge(label: s.tr('সম্পন্ন', 'Completed'), foreground: tk.statusPositive, background: tk.statusPositiveBg)
                        : FilledButton.tonal(
                            onPressed: () {
                              widget.controller.opsVetRepo.completeTask(actor: widget.controller.actor, taskId: t['id'] as String);
                              widget.controller.bumpData();
                            },
                            child: Text(s.tr('সম্পন্ন করুন', 'Complete')),
                          ),
                  ),
                ),
              );
            }),
        ] else ...<Widget>[
          if (vaxes.isEmpty)
            FfEmptyState(icon: Icons.vaccines_outlined, title: s.tr('কোনো টিকা রেকর্ড নেই', 'No Vaccinations Logged'), description: s.tr('গবাদিপশু, পোল্ট্রি ও পোষা প্রাণীর টিকার ইতিহাস সংরক্ষণ করুন।', 'Track vaccine lots, administration dates, and booster schedules.'))
          else
            ...vaxes.map((v) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Icon(Icons.vaccines, color: tk.brandOlive),
                      title: Text('${v['vaccine_name']} — ${v['disease_target']}'),
                      subtitle: Text('${v['animal_name_bn'] ?? v['batch_code'] ?? '-'} • ${v['administered_date']} • ${s.tr('পরবর্তী', 'Next')}: ${v['next_due_date'] ?? '-'}'),
                      trailing: FfBadge(
                        label: v['provenance_kind'] == 'vet_authored' ? s.tr('ভেট নথি', 'Vet Authored') : s.tr('মালিকের তথ্য', 'Owner Logged'),
                        foreground: v['provenance_kind'] == 'vet_authored' ? tk.brandOlive : tk.statusInfo,
                        background: v['provenance_kind'] == 'vet_authored' ? tk.brandOliveSoft : tk.statusInfoBg,
                      ),
                    ),
                  ),
                )),
        ],
      ],
    );
  }
}

/// Module H — Veterinary Clinical SOAP Desk (Strict Vet Provenance, Zero AI Diagnosis, Withdrawal Engine).
class VetDeskScreen extends StatelessWidget {
  const VetDeskScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  Future<void> _showNewSoapCaseDialog(BuildContext context, String farmId) async {
    final s = controller.strings;
    final animals = controller.animalRepo.listAnimals(farmId: farmId);
    String? animalId = animals.isNotEmpty ? animals.first.id : null;
    final complaintCtrl = TextEditingController();
    final examCtrl = TextEditingController();
    final tempCtrl = TextEditingController(text: '39.2');
    final diagCtrl = TextEditingController();
    final planCtrl = TextEditingController();
    final medCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final milkWpCtrl = TextEditingController(text: '0');
    final meatWpCtrl = TextEditingController(text: '0');
    final feeCtrl = TextEditingController(text: '500');
    String diagType = 'working';
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন ভেটেরিনারি SOAP কেস ও প্রেসক্রিপশন', 'New Veterinary SOAP Case & Prescription')),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (animals.isNotEmpty)
                    DropdownButtonFormField<String?>(
                      value: animalId,
                      decoration: InputDecoration(labelText: s.tr('রোগী প্রাণী নির্বাচন করুন', 'Select Patient Animal')),
                      items: animals.map((a) => DropdownMenuItem<String?>(value: a.id, child: Text('${a.tagCode} — ${a.nameBn} (${a.speciesCode})'))).toList(),
                      onChanged: (v) => setS(() => animalId = v),
                    ),
                  const SizedBox(height: 10),
                  TextField(controller: complaintCtrl, decoration: InputDecoration(labelText: s.tr('S — মালিকের অভিযোগ (Owner Reported) *', 'S — Subjective Chief Complaint (Owner) *'))),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(flex: 2, child: TextField(controller: examCtrl, decoration: InputDecoration(labelText: s.tr('O — ক্লিনিক্যাল পরীক্ষা (Vet Findings) *', 'O — Objective Exam Findings (Vet) *')))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: tempCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('তাপমাত্রা (°C)', 'Temp (°C)')))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(flex: 2, child: TextField(controller: diagCtrl, decoration: InputDecoration(labelText: s.tr('A — ভেটেরিনারি রোগনির্ণয় *', 'A — Vet Diagnosis *')))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: diagType,
                          decoration: InputDecoration(labelText: s.tr('ধরন', 'Type')),
                          items: const <DropdownMenuItem<String>>[
                            DropdownMenuItem(value: 'differential', child: Text('Differential')),
                            DropdownMenuItem(value: 'working', child: Text('Working')),
                            DropdownMenuItem(value: 'confirmed', child: Text('Confirmed')),
                          ],
                          onChanged: (v) => setS(() => diagType = v ?? 'working'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: planCtrl, decoration: InputDecoration(labelText: s.tr('P — চিকিৎসা পরিকল্পনা *', 'P — Treatment Plan *'))),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(child: TextField(controller: medCtrl, decoration: InputDecoration(labelText: s.tr('ওষুধের নাম (ঐচ্ছিক)', 'Medicine (Optional)')))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: doseCtrl, decoration: InputDecoration(labelText: s.tr('মাত্রা / ডোজ', 'Dosage')))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(child: TextField(controller: milkWpCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('দুধ প্রত্যাহার (দিন)', 'Milk Withdrawal (d)')))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: meatWpCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('মাংস প্রত্যাহার (দিন)', 'Meat Withdrawal (d)')))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.tr('ভিজিট ফি (৳)', 'Fee (BDT)')))),
                    ],
                  ),
                  if (err != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(err!, style: TextStyle(color: context.ff.statusError)),
                  ],
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (complaintCtrl.text.trim().isEmpty || examCtrl.text.trim().isEmpty || diagCtrl.text.trim().isEmpty || planCtrl.text.trim().isEmpty) {
                  setS(() => err = s.tr('S, O, A, P চারটি ক্ষেত্রই পূরণ করুন।', 'Please complete all S, O, A, and P fields.'));
                  return;
                }
                final selectedAnimal = animals.where((a) => a.id == animalId).firstOrNull;
                try {
                  controller.opsVetRepo.createFullVetSoapVisit(
                    vetActor: controller.actor,
                    farmId: farmId,
                    clientNameBn: controller.activeFarm?.nameBn ?? 'Farm Client',
                    animalId: animalId,
                    patientNameBn: selectedAnimal != null ? '${selectedAnimal.nameBn} (${selectedAnimal.tagCode})' : 'Walk-in Patient',
                    speciesLabel: selectedAnimal?.speciesCode ?? 'livestock',
                    visitType: 'farm_call',
                    chiefComplaintBn: complaintCtrl.text.trim(),
                    reportedByName: controller.activeFarm?.nameBn ?? 'Owner',
                    tempCelsius: double.tryParse(tempCtrl.text.trim()),
                    examFindings: examCtrl.text.trim(),
                    diagnosisType: diagType,
                    diagnosisNameBn: diagCtrl.text.trim(),
                    treatmentPlanBn: planCtrl.text.trim(),
                    medicineName: medCtrl.text.trim().isEmpty ? null : medCtrl.text.trim(),
                    dosageInstruction: doseCtrl.text.trim(),
                    milkWithdrawalDays: int.tryParse(milkWpCtrl.text.trim()) ?? 0,
                    meatWithdrawalDays: int.tryParse(meatWpCtrl.text.trim()) ?? 0,
                    consultationFeePoisha: ((double.tryParse(feeCtrl.text.trim()) ?? 0) * 100).round(),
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

  Future<void> _showCaseDetailDialog(BuildContext context, String visitId) async {
    final s = controller.strings;
    final tk = context.ff;
    final detail = controller.opsVetRepo.getClinicalVisitDetail(visitId);
    if (detail == null) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${detail.visit.caseCode} — ${detail.visit.patientNameBn}'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text('${s.tr('চিকিৎসক', 'Attending Vet')}: ${detail.visit.vetNameBn} • ${detail.visit.visitDate}'),
                const Divider(height: 18),
                FfBadge(label: s.tr('S — মালিকের পর্যবেক্ষণ (Owner Reported)', 'S — Subjective (Owner Reported)'), foreground: tk.statusInfo, background: tk.statusInfoBg),
                const SizedBox(height: 6),
                ...detail.complaints.map((c) => Text(c['chief_complaint_bn'] as String)),
                const SizedBox(height: 12),
                FfBadge(label: s.tr('O — ভেটেরিনারি পরীক্ষা (Vet Authored)', 'O — Objective Exam (Vet Authored)'), foreground: tk.brandOlive, background: tk.brandOliveSoft),
                const SizedBox(height: 6),
                ...detail.observations.map((o) => Text('${o['exam_findings']} ${o['temp_celsius'] != null ? '(${o['temp_celsius']}°C)' : ''}')),
                const SizedBox(height: 12),
                FfBadge(label: s.tr('A — ভেটেরিনারি রোগনির্ণয় (Vet Authored)', 'A — Assessment & Diagnosis (Vet Authored)'), foreground: tk.brandTerracotta, background: tk.brandTerracottaSoft),
                const SizedBox(height: 6),
                ...detail.diagnoses.map((d) => Text('[${d['diagnosis_type']}] ${d['diagnosis_name_bn']}')),
                const SizedBox(height: 12),
                FfBadge(label: s.tr('P — চিকিৎসা ও প্রেসক্রিপশন (Vet Authored)', 'P — Plan & Prescriptions (Vet Authored)'), foreground: tk.brandInk, background: tk.bgSecondary),
                const SizedBox(height: 6),
                ...detail.treatments.map((t) => Text(t['procedure_or_plan_bn'] as String)),
                if (detail.prescriptions.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  ...detail.prescriptions.where((rx) => rx['medicine_name'] != null).map((rx) => Text(
                        'Rx (${rx['rx_code']}): ${rx['medicine_name']} — ${rx['dosage_instruction']} | Milk WP: ${rx['milk_withdrawal_days']}d, Meat WP: ${rx['meat_withdrawal_days']}d',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      )),
                ],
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
    final s = controller.strings;
    final tk = context.ff;
    final farm = controller.activeFarm;
    if (farm == null) return const SizedBox.shrink();

    final visits = controller.opsVetRepo.listClinicalVisits(farmId: farm.id);
    final withdrawals = controller.opsVetRepo.listActiveWithdrawals(farmId: farm.id);
    final isVet = controller.actor.role == FarmRole.veterinarian;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navVetDesk,
          subtitle: s.tr('পেশাদার ভেটেরিনারি SOAP ক্লিনিক্যাল রেকর্ড, প্রেসক্রিপশন ও ওষুধ প্রত্যাহার ট্র্যাকার', 'Structured SOAP clinical records, prescriptions, and withdrawal enforcement'),
          actions: <Widget>[
            if (isVet)
              FilledButton.icon(
                onPressed: () => _showNewSoapCaseDialog(context, farm.id),
                icon: const Icon(Icons.medical_services_outlined, size: 18),
                label: Text(s.tr('নতুন SOAP কেস', 'New SOAP Case')),
              ),
          ],
        ),
        // Mandatory Non-Diagnostic Safety & RBAC Notice
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: tk.statusInfoBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tk.statusInfo.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.verified_user_outlined, color: tk.statusInfo),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isVet
                      ? s.clinicalDisclaimer
                      : '${s.clinicalDisclaimer} (${s.tr('বর্তমান ভূমিকা', 'Current role')}: ${controller.isBangla ? controller.actor.role.labelBn : controller.actor.role.labelEn} — ${s.tr('চিকিৎসাপত্র লেখার জন্য পশু চিকিৎসক প্রোফাইল প্রয়োজন', 'Switch to a Veterinarian profile in Settings to author SOAP diagnoses/Rx.')})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: tk.textPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (withdrawals.isNotEmpty) ...<Widget>[
          Text(s.tr('সক্রিয় ওষুধ প্রত্যাহার তালিকা', 'Active Medicine Withdrawal Periods'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...withdrawals.map((w) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  color: tk.statusErrorBg,
                  child: ListTile(
                    leading: Icon(Icons.warning_amber_rounded, color: tk.statusError),
                    title: Text('${w.animalLabel ?? w.batchCode ?? '-'} — ${w.medicineName}'),
                    subtitle: Text('${w.productType.toUpperCase()} • ${s.tr('মুক্তির সময় (UTC)', 'Clears at')}: ${w.clearanceAtUtc.substring(0, 16)}'),
                    trailing: FfBadge(
                      label: '${w.remainingHours(DateTime.now().toUtc())}h left',
                      foreground: tk.statusError,
                      background: Colors.white,
                    ),
                  ),
                ),
              )),
          const SizedBox(height: 14),
        ],
        if (visits.isEmpty)
          FfEmptyState(
            icon: Icons.medical_information_outlined,
            title: s.tr('কোনো ক্লিনিক্যাল কেস নেই', 'No Clinical Visits Recorded'),
            description: s.tr('নিবন্ধিত পশু চিকিৎসক প্রোফাইল থেকে SOAP ভিজিট, রোগনির্ণয় ও প্রেসক্রিপশন যোগ করুন।', 'Log structured SOAP cases, lab results, and prescriptions from a Veterinarian profile.'),
            actionLabel: isVet ? s.tr('নতুন SOAP কেস', 'New SOAP Case') : null,
            onAction: isVet ? () => _showNewSoapCaseDialog(context, farm.id) : null,
          )
        else
          ...visits.map((v) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    onTap: () => _showCaseDetailDialog(context, v.id),
                    leading: CircleAvatar(
                      backgroundColor: tk.brandOliveSoft,
                      child: Icon(Icons.assignment_outlined, color: tk.brandOlive),
                    ),
                    title: Text('${v.caseCode} — ${v.patientNameBn}'),
                    subtitle: Text(
                      '${s.tr('রোগনির্ণয়', 'Diagnosis')}: ${v.latestDiagnosisBn ?? '-'} • ${v.vetNameBn} (${v.visitDate})',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: FfBadge(label: v.status, foreground: tk.brandInk, background: tk.bgSecondary),
                  ),
                ),
              )),
      ],
    );
  }
}
