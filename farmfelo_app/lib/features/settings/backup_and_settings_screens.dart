import 'dart:io';

import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/app/widgets/farmfelo_ui_kit.dart';
import 'package:farmfelo/core/app_version.dart';
import 'package:farmfelo/core/backup/backup_restore_service.dart';
import 'package:farmfelo/core/local_sync/local_sync_widgets.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/services/update_widgets.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Module O — Encrypted `.farmfelo` Backup, Safe Restore (Replace & UUIDv7 Merge) & Integrity Check.
class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _busy = false;
  String? _statusMessage;
  bool _isError = false;

  Future<void> _createBackup(BuildContext context) async {
    final s = widget.controller.strings;
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? err;

    final password = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('এনক্রিপ্টেড .farmfelo ব্যাকআপ তৈরি', 'Create Encrypted .farmfelo Backup')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                s.tr('Argon2id + AES-256-GCM এনক্রিপশন ব্যবহার করা হবে। এই পাসওয়ার্ডটি নিরাপদে মনে রাখুন।',
                    'Protected with Argon2id + AES-256-GCM. Remember this password — it cannot be recovered.'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(controller: passCtrl, obscureText: true, decoration: InputDecoration(labelText: s.tr('ব্যাকআপ পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর) *', 'Backup Password (min 6 chars) *'))),
              const SizedBox(height: 10),
              TextField(controller: confirmCtrl, obscureText: true, decoration: InputDecoration(labelText: s.tr('পাসওয়ার্ড নিশ্চিত করুন *', 'Confirm Password *'))),
              if (err != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(err!, style: TextStyle(color: context.ff.statusError)),
              ],
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (passCtrl.text.length < 6) {
                  setS(() => err = s.tr('কমপক্ষে ৬ অক্ষরের পাসওয়ার্ড দিন।', 'Password must be at least 6 characters.'));
                  return;
                }
                if (passCtrl.text != confirmCtrl.text) {
                  setS(() => err = s.tr('পাসওয়ার্ড দুটি মেলেনি।', 'Passwords do not match.'));
                  return;
                }
                Navigator.pop(ctx, passCtrl.text);
              },
              child: Text(s.tr('ব্যাকআপ সংরক্ষণ', 'Save Backup')),
            ),
          ],
        ),
      ),
    );
    if (password == null || !context.mounted) return;

    final savePath = await FilePicker.platform.saveFile(
      dialogTitle: s.tr('.farmfelo ব্যাকআপ ফাইল সংরক্ষণ করুন', 'Save .farmfelo Backup'),
      fileName: 'FarmFelo_Backup_${FarmFeloFormatters.todayIsoDate()}.farmfelo',
    );
    if (savePath == null) return;

    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      await widget.controller.backupService.createEncryptedBackup(
        actor: widget.controller.actor,
        outputBackupFile: File(savePath),
        password: password,
      );
      widget.controller.bumpData();
      setState(() {
        _statusMessage = '${s.tr('এনক্রিপ্টেড ব্যাকআপ সফলভাবে তৈরি হয়েছে', 'Encrypted backup created successfully')}: $savePath';
      });
    } catch (e) {
      setState(() {
        _isError = true;
        _statusMessage = e.toString();
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final s = widget.controller.strings;
    final picked = await FilePicker.platform.pickFiles(
      dialogTitle: s.tr('.farmfelo ব্যাকআপ ফাইল নির্বাচন করুন', 'Select .farmfelo Backup File'),
    );
    if (picked == null || picked.files.single.path == null || !context.mounted) return;
    final file = File(picked.files.single.path!);

    BackupPreviewInfo preview;
    try {
      preview = await widget.controller.backupService.inspectBackupHeader(file);
    } catch (e) {
      setState(() {
        _isError = true;
        _statusMessage = '${s.tr('অবৈধ ব্যাকআপ ফাইল', 'Invalid backup file')}: $e';
      });
      return;
    }

    if (!context.mounted) return;
    final passCtrl = TextEditingController();
    RestoreStrategy strategy = RestoreStrategy.merge;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('ব্যাকআপ প্রিভিউ ও নিরাপদ রিস্টোর', 'Backup Preview & Safe Restore')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('${s.tr('প্ল্যাটফর্ম', 'Source Platform')}: ${preview.sourcePlatform.toUpperCase()} (v${preview.appVersion})'),
                Text('${s.tr('স্কিমা সংস্করণ', 'Schema Version')}: v${preview.schemaVersion}'),
                Text('${s.tr('খামার', 'Farms')}: ${preview.farmCount} • ${s.tr('প্রাণী', 'Animals')}: ${preview.animalCount} • ${s.tr('পোল্ট্রি ব্যাচ', 'Poultry')}: ${preview.poultryBatchCount}'),
                Text('${s.tr('ভেট ভিজিট', 'Vet Visits')}: ${preview.vetVisitCount} • ${s.tr('লেনদেন', 'Transactions')}: ${preview.transactionCount}'),
                const Divider(height: 18),
                RadioListTile<RestoreStrategy>(
                  value: RestoreStrategy.merge,
                  groupValue: strategy,
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.tr('নিরাপদ মার্জ (UUIDv7 Merge — স্থানীয় তথ্য অক্ষুণ্ণ)', 'Safe Merge (UUIDv7 — Preserves Local & Vet Records)')),
                  onChanged: (v) => setS(() => strategy = v!),
                ),
                RadioListTile<RestoreStrategy>(
                  value: RestoreStrategy.replace,
                  groupValue: strategy,
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.tr('সম্পূর্ণ প্রতিস্থাপন (Replace All — স্বয়ংক্রিয় রোলব্যাকসহ)', 'Replace All (Automatic Pre-Restore Rollback Snapshot)')),
                  onChanged: (v) => setS(() => strategy = v!),
                ),
                const SizedBox(height: 8),
                TextField(controller: passCtrl, obscureText: true, decoration: InputDecoration(labelText: s.tr('ব্যাকআপ পাসওয়ার্ড *', 'Backup Password *'))),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.tr('রিস্টোর শুরু করুন', 'Run Verified Restore')),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final outcome = await widget.controller.backupService.restoreFromBackup(
        actor: widget.controller.actor,
        backupFile: file,
        password: passCtrl.text,
        strategy: strategy,
      );
      widget.controller.reloadAll(checkLock: false);
      setState(() {
        _statusMessage = s.tr(
          'রিস্টোর সম্পন্ন! আমদানিকৃত রেকর্ড: ${outcome.recordsImported}, মীমাংসিত দ্বন্দ্ব: ${outcome.conflictsResolved}।',
          'Restore completed! Imported: ${outcome.recordsImported}, Conflicts resolved: ${outcome.conflictsResolved}.',
        );
      });
    } catch (e) {
      setState(() {
        _isError = true;
        _statusMessage = '${s.tr('রিস্টোর ব্যর্থ (স্বয়ংক্রিয় রোলব্যাক সম্পন্ন)', 'Restore failed (automatic rollback protected your live DB)')}: $e';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _runIntegrityCheck() {
    final s = widget.controller.strings;
    final report = widget.controller.db.runIntegrityCheck(persistRecord: true);
    setState(() {
      _isError = !report.isHealthy;
      _statusMessage = s.tr(
        'ডেটাবেস স্বাস্থ্য যাচাই: ${report.isHealthy ? 'সম্পূর্ণ সুস্থ (OK)' : report.details} • স্কিমা v${report.schemaVersion} • টেবিল: ${report.tableCount} + FTS5 (${report.hasFts5 ? 'সক্রিয়' : 'নিষ্ক্রিয়'})',
        'Database Health Check: ${report.isHealthy ? 'HEALTHY (OK)' : report.details} • Schema v${report.schemaVersion} • Tables: ${report.tableCount} + FTS5 (${report.hasFts5 ? 'Active' : 'Missing'})',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.strings;
    final tk = context.ff;
    final bkHistory = widget.controller.backupService.listBackupHistory();
    final restHistory = widget.controller.backupService.listRestoreHistory();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navBackup,
          subtitle: s.tr('উইন্ডোজ ↔ অ্যান্ড্রয়েড বহনযোগ্য এনক্রিপ্টেড .farmfelo ব্যাকআপ ও নিরাপদ রিস্টোর', 'Cross-platform Windows <-> Android encrypted .farmfelo backup & safe rollback restore'),
          actions: <Widget>[
            FilledButton.icon(
              onPressed: _busy ? null : () => _createBackup(context),
              icon: const Icon(Icons.backup_outlined, size: 18),
              label: Text(s.tr('ব্যাকআপ তৈরি করুন', 'Create .farmfelo Backup')),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _restoreBackup(context),
              icon: const Icon(Icons.restore, size: 18),
              label: Text(s.tr('রিস্টোর করুন', 'Restore Backup')),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _runIntegrityCheck,
              icon: const Icon(Icons.verified_outlined, size: 18),
              label: Text(s.tr('ডেটাবেস যাচাই', 'Integrity Check')),
            ),
          ],
        ),
        if (_statusMessage != null) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: _isError ? tk.statusErrorBg : tk.statusPositiveBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(_statusMessage!, style: TextStyle(color: _isError ? tk.statusError : tk.statusPositive, fontWeight: FontWeight.w600)),
          ),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(s.tr('সাম্প্রতিক ব্যাকআপ ইতিহাস', 'Recent Backup History'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (bkHistory.isEmpty)
                  Text(s.tr('এখনও কোনো .farmfelo ব্যাকআপ তৈরি করা হয়নি।', 'No .farmfelo backups created yet.'), style: Theme.of(context).textTheme.bodySmall)
                else
                  ...bkHistory.take(6).map((b) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.lock_outline, color: tk.brandOlive, size: 18),
                        title: Text('${b['file_name']} (${((b['byte_size'] as int) / 1024).toStringAsFixed(1)} KB)'),
                        subtitle: Text('${b['source_platform']} • v${b['schema_version']} • ${(b['created_at_utc'] as String).substring(0, 16)}'),
                      )),
                const Divider(height: 22),
                Text(s.tr('রিস্টোর ইতিহাস', 'Restore Audit Log'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (restHistory.isEmpty)
                  Text(s.tr('কোনো রিস্টোর চালানো হয়নি।', 'No restore runs yet.'), style: Theme.of(context).textTheme.bodySmall)
                else
                  ...restHistory.take(6).map((r) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.history, color: tk.brandInk, size: 18),
                        title: Text('${r['backup_file_name']} (${r['strategy']} — ${r['status']})'),
                        subtitle: Text('${r['notes']} • ${(r['restored_at_utc'] as String).substring(0, 16)}'),
                      )),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Module P — Settings, Bilingual Toggle, Theme, Local Role Profiles, PIN Lock & Open-Source Licenses.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  Future<void> _showAddProfileDialog(BuildContext context) async {
    final s = controller.strings;
    final nameCtrl = TextEditingController();
    final bvcCtrl = TextEditingController();
    FarmRole role = FarmRole.veterinarian;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('নতুন স্থানীয় প্রোফাইল তৈরি করুন', 'Create Local User Profile')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.tr('নাম *', 'Display Name *'))),
              const SizedBox(height: 10),
              DropdownButtonFormField<FarmRole>(
                value: role,
                decoration: InputDecoration(labelText: s.tr('ভূমিকা (RBAC Role)', 'RBAC Role')),
                items: FarmRole.values
                    .map((r) => DropdownMenuItem<FarmRole>(value: r, child: Text(controller.isBangla ? r.labelBn : r.labelEn)))
                    .toList(),
                onChanged: (v) => setS(() => role = v ?? FarmRole.veterinarian),
              ),
              if (role == FarmRole.veterinarian) ...<Widget>[
                const SizedBox(height: 10),
                TextField(controller: bvcCtrl, decoration: InputDecoration(labelText: 'BVC Registration No.')),
              ],
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final created = await controller.identityRepo.createUserProfile(
                  displayNameBn: nameCtrl.text.trim(),
                  role: role,
                  bvcRegistrationNo: bvcCtrl.text.trim().isEmpty ? null : bvcCtrl.text.trim(),
                  locale: controller.localeCode,
                );
                controller.switchActiveUserProfile(created.id);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPinDialog(BuildContext context) async {
    final s = controller.strings;
    final pinCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tr('অ্যাপ লক পিন সেট করুন', 'Configure App Lock PIN')),
        content: TextField(
          controller: pinCtrl,
          obscureText: true,
          decoration: InputDecoration(labelText: s.tr('নতুন পিন (কমপক্ষে ৪ অক্ষর)', 'New PIN (min 4 chars)')),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            onPressed: () async {
              if (pinCtrl.text.trim().length < 4 || controller.currentUser == null) return;
              await controller.identityRepo.setUserPin(userId: controller.currentUser!.id, pin: pinCtrl.text.trim());
              controller.reloadAll(checkLock: false);
              if (ctx.mounted) Navigator.pop(ctx);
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
    final users = controller.identityRepo.listActiveUsers();
    final cur = controller.currentUser;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navSettings,
          subtitle: s.tr('ভাষা, থিম, স্থানীয় ভূমিকা (RBAC), অ্যাপ লক এবং ওপেন-সোর্স লাইসেন্স', 'Language, theme, local RBAC profiles, PIN lock & open-source notices'),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Concept06Logo(height: 36),
                    const Spacer(),
                    FfBadge(label: 'v$kAppVersion • Concept 06', foreground: tk.brandOlive, background: tk.brandOliveSoft),
                  ],
                ),
                const SizedBox(height: 6),
                Text(s.tagline, style: Theme.of(context).textTheme.bodySmall),
                const Divider(height: 24),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.tr('অ্যাপের ভাষা (Language)', 'Application Language')),
                  trailing: SegmentedButton<String>(
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment<String>(value: 'bn', label: Text('বাংলা')),
                      ButtonSegment<String>(value: 'en', label: Text('English')),
                    ],
                    selected: <String>{controller.localeCode},
                    onSelectionChanged: (v) => controller.setLocale(v.first),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.tr('বাংলা সংখ্যা ব্যবহার করুন (০–৯)', 'Use Bangla Numerals (০–৯)')),
                  value: controller.useBanglaNumerals,
                  onChanged: controller.setUseBanglaNumerals,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.tr('থিম (Light / Dark / System)', 'Theme Mode')),
                  trailing: SegmentedButton<ThemeMode>(
                    segments: <ButtonSegment<ThemeMode>>[
                      ButtonSegment<ThemeMode>(value: ThemeMode.light, label: Text(s.tr('লাইট', 'Light'))),
                      ButtonSegment<ThemeMode>(value: ThemeMode.dark, label: Text(s.tr('ডার্ক', 'Dark'))),
                      ButtonSegment<ThemeMode>(value: ThemeMode.system, label: Text(s.tr('অটো', 'Auto'))),
                    ],
                    selected: <ThemeMode>{controller.themeMode},
                    onSelectionChanged: (v) => controller.setThemeMode(v.first),
                  ),
                ),
                const Divider(height: 24),
                Text(UpdateTexts(bengali: controller.isBangla).title, style: Theme.of(context).textTheme.titleMedium),
                UpdateSettings(bengali: controller.isBangla),
                const Divider(height: 24),
                // The other device gets all data, as with a backup.
                if (RbacPolicyService.hasPermission(controller.actor, PermissionKeys.backupCreate)) ...<Widget>[
                  LocalSyncSettings(
                    controller.localSync,
                    bengali: controller.isBangla,
                    extra: s.tr(
                      'প্রোফাইল ও তাদের পিনও দুই ডিভাইসে থাকবে। ভাষা, থিম ও অডিট লগ প্রতিটি ডিভাইসে আলাদা থাকে।',
                      'Profiles and their PINs are on both devices too. Language, theme and audit log stay separate.',
                    ),
                  ),
                  const Divider(height: 24),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(s.tr('স্থানীয় ব্যবহারকারী ও ভূমিকা (RBAC)', 'Local Profiles & RBAC Roles'), style: Theme.of(context).textTheme.titleMedium),
                    OutlinedButton.icon(
                      onPressed: () => _showAddProfileDialog(context),
                      icon: const Icon(Icons.person_add_outlined, size: 18),
                      label: Text(s.tr('প্রোফাইল যোগ', 'Add Profile')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...users.map((u) => RadioListTile<String>(
                      value: u.id,
                      groupValue: cur?.id,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${u.displayNameBn} (${controller.isBangla ? u.role.labelBn : u.role.labelEn})'),
                      subtitle: u.bvcRegistrationNo != null && u.bvcRegistrationNo!.isNotEmpty ? Text('BVC: ${u.bvcRegistrationNo}') : null,
                      onChanged: (id) {
                        if (id != null) controller.switchActiveUserProfile(id);
                      },
                    )),
                const Divider(height: 24),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: () => _showPinDialog(context),
                      icon: const Icon(Icons.pin_outlined, size: 18),
                      label: Text(cur?.hasPin == true ? s.tr('পিন পরিবর্তন', 'Change PIN') : s.tr('পিন লক চালু করুন', 'Set App PIN')),
                    ),
                    if (cur?.hasPin == true)
                      OutlinedButton.icon(
                        onPressed: controller.lockApp,
                        icon: const Icon(Icons.lock_outline, size: 18),
                        label: Text(s.tr('এখনই লক করুন', 'Lock Now')),
                      ),
                    OutlinedButton.icon(
                      onPressed: controller.loadSampleBangladeshDataset,
                      icon: const Icon(Icons.dataset_outlined, size: 18),
                      label: Text(s.tr('নমুনা ডেটা যোগ করুন', 'Load Sample Data')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showLicensePage(
                        context: context,
                        applicationName: 'FarmFelo (ফার্মফেলো)',
                        applicationVersion: kAppVersion,
                        applicationLegalese:
                            'Concept 06 — Matra Seal / Ink & Harvest.\n'
                            'Bundled Fonts (SIL OFL 1.1): Hind Siliguri, Noto Sans Bengali, Manrope, Inter, IBM Plex Mono.\n'
                            'Encrypted Local Database: SQLite3MultipleCiphers (MIT / Public Domain SQLite).\n'
                            'Bengali PDF Shaping: HarfBuzz (Old MIT) via bangla_pdf_fixer.\n'
                            'Offline-First — Zero Mandatory Cloud Lock-in.',
                      ),
                      icon: const Icon(Icons.gavel_outlined, size: 18),
                      label: Text(s.tr('ওপেন-সোর্স ও ফন্ট লাইসেন্স', 'Open-Source & Font Licenses')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
