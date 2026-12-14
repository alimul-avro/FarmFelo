import 'dart:io';

import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/app/widgets/farmfelo_ui_kit.dart';
import 'package:farmfelo/core/export/bangla_pdf_service.dart';
import 'package:farmfelo/core/export/csv_exporter.dart';
import 'package:farmfelo/core/export/xlsx_writer.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:farmfelo/features/knowledge/knowledge_repository.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

/// Module I — Offline Veterinary Knowledge Library (FTS5 + Synonym Search, Safe PDF Import, Vet Approval).
class KnowledgeLibraryScreen extends StatefulWidget {
  const KnowledgeLibraryScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  State<KnowledgeLibraryScreen> createState() => _KnowledgeLibraryScreenState();
}

class _KnowledgeLibraryScreenState extends State<KnowledgeLibraryScreen> {
  String _query = '';
  String _species = 'all';
  String _trust = 'all';
  bool _bookmarkedOnly = false;

  Future<void> _importLocalFile(BuildContext context) async {
    final s = widget.controller.strings;
    final picked = await FilePicker.platform.pickFiles(
      dialogTitle: s.tr('অফলাইন রেফারেন্স ফাইল নির্বাচন করুন (PDF/TXT/MD)', 'Select Local Reference File (PDF/TXT/MD)'),
      type: FileType.custom,
      allowedExtensions: const <String>['pdf', 'txt', 'md'],
    );
    if (picked == null || picked.files.single.path == null || !context.mounted) return;
    final file = File(picked.files.single.path!);
    final titleCtrl = TextEditingController(text: picked.files.single.name);
    String sp = 'all';
    String topic = 'disease';
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.tr('স্থানীয় রেফারেন্স আমদানি (অযাচাইকৃত)', 'Import Local Reference (Unreviewed)')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: titleCtrl, decoration: InputDecoration(labelText: s.tr('শিরোনাম *', 'Title *'))),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: sp,
                decoration: InputDecoration(labelText: s.tr('প্রজাতি', 'Species')),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'all', child: Text('সকল প্রাণী / All')),
                  DropdownMenuItem(value: 'cattle', child: Text('গরু ও মহিষ / Cattle')),
                  DropdownMenuItem(value: 'goat', child: Text('ছাগল ও ভেড়া / Goat')),
                  DropdownMenuItem(value: 'poultry', child: Text('পোল্ট্রি / Poultry')),
                  DropdownMenuItem(value: 'pet', child: Text('পোষা প্রাণী / Pets')),
                ],
                onChanged: (v) => setS(() => sp = v ?? 'all'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: topic,
                decoration: InputDecoration(labelText: s.tr('বিষয়', 'Topic')),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'disease', child: Text('রোগ ও জৈব-নিরাপত্তা / Disease')),
                  DropdownMenuItem(value: 'vaccination', child: Text('টিকা / Vaccination')),
                  DropdownMenuItem(value: 'nutrition', child: Text('পুষ্টি / Nutrition')),
                  DropdownMenuItem(value: 'withdrawal', child: Text('প্রত্যাহার কাল / Withdrawal')),
                ],
                onChanged: (v) => setS(() => topic = v ?? 'disease'),
              ),
              if (err != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(err!, style: TextStyle(color: context.ff.statusError)),
              ],
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () async {
                try {
                  await widget.controller.knowledgeRepo.importLocalReferenceFile(
                    actor: widget.controller.actor,
                    sourceFile: file,
                    titleBn: titleCtrl.text.trim(),
                    speciesCode: sp,
                    topicCode: topic,
                  );
                  widget.controller.bumpData();
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setS(() => err = e.toString());
                }
              },
              child: Text(s.tr('আমদানি করুন', 'Import')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDocumentViewer(BuildContext context, KnowledgeDocumentModel doc) async {
    final s = widget.controller.strings;
    final tk = context.ff;
    final localPdf = widget.controller.knowledgeRepo.resolveLocalDocumentFile(doc.localPdfRelativePath);
    final isPdf = localPdf != null && localPdf.path.toLowerCase().endsWith('.pdf') && await localPdf.exists();
    final canApprove = RbacPolicyService.hasPermission(widget.controller.actor, PermissionKeys.knowledgeApprove);

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(doc.titleBn),
        content: SizedBox(
          width: 640,
          height: isPdf ? 520 : null,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: <Widget>[
                    _trustBadge(context, doc.trustStatus, s),
                    FfBadge(label: doc.sourceNameBn, foreground: tk.brandInk, background: tk.bgSecondary),
                    FfBadge(label: s.offlineReady, foreground: tk.statusPositive, background: tk.statusPositiveBg),
                  ],
                ),
                const SizedBox(height: 10),
                if (doc.titleEn.isNotEmpty)
                  Text(doc.titleEn, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
                const Divider(height: 18),
                if (isPdf)
                  SizedBox(
                    height: 360,
                    child: PdfPreview(
                      build: (_) => localPdf.readAsBytes(),
                      allowPrinting: true,
                      allowSharing: true,
                      canChangeOrientation: false,
                      canChangePageFormat: false,
                      canDebug: false,
                    ),
                  )
                else
                  SelectableText(doc.bodyText, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tk.bgSecondary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('${s.tr('উৎস ও কৃতজ্ঞতা', 'Source Attribution')}: ${doc.attributionText}', style: Theme.of(context).textTheme.bodySmall),
                      if (doc.licenseNotice.isNotEmpty)
                        Text('${s.tr('লাইসেন্স', 'License')}: ${doc.licenseNotice}', style: Theme.of(context).textTheme.bodySmall),
                      if (doc.externalUrl.isNotEmpty)
                        Text('URL: ${doc.externalUrl}', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          if (canApprove && doc.trustStatus == 'unreviewed_import')
            FilledButton.tonalIcon(
              onPressed: () {
                widget.controller.knowledgeRepo.reviewImportedDocument(
                  vetActor: widget.controller.actor,
                  documentId: doc.id,
                  decision: 'approved',
                  notes: 'Verified by local veterinarian',
                );
                widget.controller.bumpData();
                Navigator.pop(ctx);
              },
              icon: const Icon(Icons.verified_outlined, size: 18),
              label: Text(s.tr('ভেট অনুমোদন দিন', 'Approve (Vet)')),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }

  Widget _trustBadge(BuildContext context, String status, dynamic s) {
    final tk = context.ff;
    return switch (status) {
      'approved' => FfBadge(label: s.tr('যাচাইকৃত রেফারেন্স', 'Approved Reference'), foreground: tk.statusPositive, background: tk.statusPositiveBg, icon: Icons.verified),
      'unreviewed_import' => FfBadge(label: s.tr('অযাচাইকৃত আমদানি', 'Unreviewed Import'), foreground: tk.statusWarning, background: tk.statusWarningBg, icon: Icons.hourglass_top),
      'superseded' => FfBadge(label: s.tr('পূর্ববর্তী সংস্করণ', 'Superseded'), foreground: tk.textMuted, background: tk.bgSecondary),
      _ => FfBadge(label: s.tr('বাহ্যিক লিংক', 'External Link'), foreground: tk.statusInfo, background: tk.statusInfoBg),
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.strings;
    final tk = context.ff;
    final docs = widget.controller.knowledgeRepo.searchDocuments(
      query: _query,
      speciesCode: _species,
      trustStatus: _trust,
      bookmarkedOnly: _bookmarkedOnly,
      currentUserId: widget.controller.currentUser?.id,
    );
    final canImport = RbacPolicyService.hasPermission(widget.controller.actor, PermissionKeys.knowledgeImport);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navLibrary,
          subtitle: s.tr('অফলাইন বাংলা ও ইংরেজি ভেটেরিনারি তথ্যভান্ডার (DLS, BLRI, FAO, WOAH, WHO + স্থানীয় PDF)', 'Offline bilingual FTS5 veterinary reference library with synonym expansion & local PDF import'),
          actions: <Widget>[
            if (canImport)
              FilledButton.icon(
                onPressed: () => _importLocalFile(context),
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: Text(s.tr('PDF / ফাইল আমদানি', 'Import PDF/Text')),
              ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 320,
              child: TextField(
                decoration: InputDecoration(
                  hintText: s.tr('খুঁজুন: খুরারোগ / FMD / রানীক্ষেত / Mastitis / Rabies...', 'Search: FMD, খুরারোগ, Newcastle, PPR, Rabies...'),
                  prefixIcon: const Icon(Icons.search, size: 18),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            for (final sp in const <(String, String, String)>[
              ('all', 'সব', 'All'),
              ('cattle', 'গরু', 'Cattle'),
              ('goat', 'ছাগল', 'Goat'),
              ('poultry', 'পোল্ট্রি', 'Poultry'),
              ('pet', 'পোষা প্রাণী', 'Pets'),
            ])
              ChoiceChip(
                label: Text(s.tr(sp.$2, sp.$3)),
                selected: _species == sp.$1,
                onSelected: (_) => setState(() => _species = sp.$1),
              ),
            FilterChip(
              label: Text(s.tr('বুকমার্ক', 'Bookmarked')),
              selected: _bookmarkedOnly,
              onSelected: (v) => setState(() => _bookmarkedOnly = v),
            ),
            FilterChip(
              label: Text(s.tr('অযাচাইকৃত কিউ', 'Review Queue')),
              selected: _trust == 'unreviewed_import',
              onSelected: (v) => setState(() => _trust = v ? 'unreviewed_import' : 'all'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (docs.isEmpty)
          FfEmptyState(
            icon: Icons.menu_book_outlined,
            title: s.tr('কোনো রেফারেন্স পাওয়া যায়নি', 'No Matching References'),
            description: s.tr('অন্য শব্দ দিয়ে খুঁজুন অথবা আপনার স্থানীয় PDF/টেক্সট রেফারেন্স আমদানি করুন।', 'Try another Bangla/English term or import a local PDF/text reference.'),
          )
        else
          ...docs.map((doc) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _openDocumentViewer(context, doc),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(child: Text(doc.titleBn, style: Theme.of(context).textTheme.titleMedium)),
                              IconButton(
                                icon: Icon(doc.isBookmarked ? Icons.bookmark : Icons.bookmark_border, color: tk.brandTerracotta),
                                onPressed: () {
                                  if (widget.controller.currentUser == null) return;
                                  widget.controller.knowledgeRepo.toggleBookmark(
                                    userId: widget.controller.currentUser!.id,
                                    documentId: doc.id,
                                  );
                                  widget.controller.bumpData();
                                },
                              ),
                            ],
                          ),
                          if (doc.titleEn.isNotEmpty)
                            Text(doc.titleEn, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: tk.textSecondary)),
                          const SizedBox(height: 6),
                          Text(doc.summaryBn, style: Theme.of(context).textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: <Widget>[
                              _trustBadge(context, doc.trustStatus, s),
                              FfBadge(label: doc.sourceNameBn, foreground: tk.brandInk, background: tk.bgSecondary),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )),
      ],
    );
  }
}

/// Module N — Concept 06 Bilingual Reports & Export Hub (HarfBuzz Bengali PDF + OOXML XLSX + UTF-8 BOM CSV).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _exporting = false;
  String? _statusMsg;

  Future<void> _exportFarmPdf({required bool preview}) async {
    final farm = widget.controller.activeFarm;
    if (farm == null) return;
    final s = widget.controller.strings;
    final bnDigits = widget.controller.useBanglaNumerals && widget.controller.isBangla;

    setState(() {
      _exporting = true;
      _statusMsg = null;
    });
    try {
      final animals = widget.controller.animalRepo.listAnimals(farmId: farm.id);
      final batches = widget.controller.animalRepo.listPoultryBatches(farmId: farm.id);
      final fin = widget.controller.financeRepo.getFinancialSummary(farm.id);
      String fmt(int p) => FarmFeloFormatters.formatBdt(p, banglaDigits: bnDigits);

      final rows = <List<String>>[
        ...animals.map((a) => <String>[
              a.tagCode,
              '${a.nameBn} (${a.breed.isEmpty ? a.speciesCode : a.breed})',
              a.currentShedNameBn ?? '-',
              a.currentWeightGrams == null ? '-' : '${(a.currentWeightGrams! / 1000).toStringAsFixed(1)} kg',
            ]),
        ...batches.map((b) => <String>[
              b.batchCode,
              '${b.nameBn} (${b.poultryType})',
              'Live ${b.currentCount}/${b.initialCount}',
              'FCR ${b.estimatedFcr?.toStringAsFixed(2) ?? '-'}',
            ]),
      ];

      final spec = FarmFeloPdfReportSpec(
        title: s.tr('ফার্মফেলো — খামার ও আর্থিক প্রতিবেদন', 'FarmFelo — Farm & Financial Report'),
        subtitle: '${farm.nameBn} • ${farm.districtBn.isEmpty ? 'Bangladesh' : farm.districtBn}',
        metadataLines: <String>[
          '${s.tr('তারিখ', 'Date')}: ${FarmFeloFormatters.todayIsoDate()}',
          s.tr('মুদ্রা: BDT (৳) • অফলাইন রপ্তানি', 'Currency: BDT (৳) • Offline Export'),
        ],
        summaryCards: <MapEntry<String, String>>[
          MapEntry(s.tr('মোট নিবন্ধিত প্রাণী', 'Registered Animals'), '${animals.length}'),
          MapEntry(s.tr('নিট পরিচালন মুনাফা', 'Net Operating Profit'), fmt(fin.netOperatingProfitPoisha)),
          MapEntry(s.tr('পৃথক ঋণ দায়', 'Isolated Loans'), fmt(fin.outstandingLoansPoisha)),
        ],
        headers: <String>[
          s.tr('কোড / ট্যাগ', 'Code / Tag'),
          s.tr('নাম ও বিবরণ', 'Name & Details'),
          s.tr('শেড / অবস্থা', 'Shed / Status'),
          s.tr('ওজন / FCR', 'Weight / FCR'),
        ],
        rows: rows.isEmpty ? <List<String>>[<String>['-', s.tr('কোনো রেকর্ড নেই', 'No records yet'), '-', '-']] : rows,
        paragraphs: <String>[
          '${s.tr('পরিচালন আয়', 'Operating Revenue')}: ${fmt(fin.operatingIncomePoisha)} | ${s.tr('পরিচালন ব্যয়', 'Operating Expense')}: ${fmt(fin.operatingExpensePoisha)} | ${s.tr('মোট ক্যাশ/MFS ব্যালেন্স', 'Total Cash/MFS')}: ${fmt(fin.totalCashBalancePoisha)}।',
          s.clinicalDisclaimer,
        ],
      );

      final pdfBytes = await widget.controller.pdfService.renderReport(spec);
      final fileName = 'FarmFelo_Report_${FarmFeloFormatters.todayIsoDate()}.pdf';

      if (preview) {
        await Printing.layoutPdf(name: fileName, onLayout: (_) async => pdfBytes);
      } else {
        final savePath = await FilePicker.platform.saveFile(
          dialogTitle: s.tr('পিডিএফ সংরক্ষণ করুন', 'Save PDF Report'),
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: const <String>['pdf'],
        );
        if (savePath != null) {
          await File(savePath).writeAsBytes(pdfBytes, flush: true);
          widget.controller.backupService.logExportJob(
            actor: widget.controller.actor,
            exportType: 'pdf',
            reportCode: 'farm_summary',
            outputFilename: fileName,
            byteSize: pdfBytes.length,
            locale: widget.controller.localeCode,
          );
          setState(() => _statusMsg = '${s.tr('পিডিএফ সফলভাবে সংরক্ষিত হয়েছে', 'PDF saved successfully')}: $savePath');
        }
      }
    } catch (e) {
      setState(() => _statusMsg = 'Error: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportSpreadsheet({required bool isXlsx}) async {
    final farm = widget.controller.activeFarm;
    if (farm == null) return;
    final s = widget.controller.strings;
    setState(() {
      _exporting = true;
      _statusMsg = null;
    });
    try {
      final txs = widget.controller.financeRepo.listTransactions(farm.id, limit: 1000);
      final ext = isXlsx ? 'xlsx' : 'csv';
      final fileName = 'FarmFelo_Cashbook_${FarmFeloFormatters.todayIsoDate()}.$ext';
      final bytes = isXlsx
          ? FarmFeloXlsxWriter.buildWorkbook(<XlsxSheet>[
              XlsxSheet(
                name: 'আর্থিক হিসাব',
                headers: const <String>['তারিখ', 'ধরন', 'অ্যাকাউন্ট', 'বিবরণ', 'টাকা (৳)'],
                rows: txs
                    .map((t) => <XlsxCell>[
                          XlsxCell.text('${t['tx_date']}'),
                          XlsxCell.text('${t['transaction_type']}'),
                          XlsxCell.text('${t['account_name_bn']}'),
                          XlsxCell.text('${t['description_bn']}'),
                          XlsxCell.moneyBdt(t['amount_poisha'] as int),
                        ])
                    .toList(),
              ),
            ])
          : FarmFeloCsvExporter.buildUtf8BomCsv(
              headers: const <String>['তারিখ', 'ধরন', 'অ্যাকাউন্ট', 'বিবরণ', 'টাকা (BDT)'],
              rows: txs
                  .map((t) => <Object?>[
                        t['tx_date'],
                        t['transaction_type'],
                        t['account_name_bn'],
                        t['description_bn'],
                        ((t['amount_poisha'] as int) / 100.0).toStringAsFixed(2),
                      ])
                  .toList(),
            );

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: s.tr('ফাইল সংরক্ষণ করুন', 'Save Export File'),
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: <String>[ext],
      );
      if (savePath != null) {
        await File(savePath).writeAsBytes(bytes, flush: true);
        widget.controller.backupService.logExportJob(
          actor: widget.controller.actor,
          exportType: ext,
          reportCode: 'cashbook',
          outputFilename: fileName,
          byteSize: bytes.length,
          locale: widget.controller.localeCode,
        );
        setState(() => _statusMsg = '${s.tr('সফলভাবে সংরক্ষিত হয়েছে', 'Saved successfully')}: $savePath');
      }
    } catch (e) {
      setState(() => _statusMsg = 'Error: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.strings;
    final tk = context.ff;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        FfSectionHeader(
          title: s.navReports,
          subtitle: s.tr('HarfBuzz বাংলা পিডিএফ (কনসেপ্ট ০৬ ব্র্যান্ডেড), Excel (.xlsx) এবং UTF-8 BOM CSV রপ্তানি', 'Concept 06 HarfBuzz-shaped Bengali PDFs, binary Excel (.xlsx), and UTF-8 BOM CSV'),
        ),
        if (_statusMsg != null) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(color: tk.statusPositiveBg, borderRadius: BorderRadius.circular(10)),
            child: Text(_statusMsg!, style: TextStyle(color: tk.statusPositive, fontWeight: FontWeight.w600)),
          ),
        ],
        FfResponsiveGrid(
          minItemWidth: 280,
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.picture_as_pdf_outlined, color: tk.brandTerracotta, size: 32),
                    const SizedBox(height: 10),
                    Text(s.tr('খামার ও আর্থিক পিডিএফ (HarfBuzz বাংলা)', 'Farm & Financial PDF (HarfBuzz Bangla)'), style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(s.tr('সঠিক যুক্তাক্ষর, ৳ ফরম্যাট, কনসেপ্ট ০৬ হেডার এবং প্রিন্ট প্রিভিউসহ।', 'Accurate Bengali conjunct shaping, BDT formatting, Concept 06 branding & print preview.'), style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        FilledButton.icon(
                          onPressed: _exporting ? null : () => _exportFarmPdf(preview: true),
                          icon: const Icon(Icons.print_outlined, size: 18),
                          label: Text(s.tr('প্রিভিউ / প্রিন্ট', 'Preview / Print')),
                        ),
                        OutlinedButton.icon(
                          onPressed: _exporting ? null : () => _exportFarmPdf(preview: false),
                          icon: const Icon(Icons.save_alt, size: 18),
                          label: Text(s.tr('PDF সেভ', 'Save PDF')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.table_chart_outlined, color: tk.brandOlive, size: 32),
                    const SizedBox(height: 10),
                    Text(s.tr('ক্যাশবুক Excel (.xlsx) ও CSV রপ্তানি', 'Cashbook Excel (.xlsx) & UTF-8 BOM CSV'), style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(s.tr('Microsoft Excel-এ সরাসরি বাংলা ও সংখ্যাসহ খোলার উপযোগী আসল OOXML এবং BOM CSV।', 'True OOXML numeric spreadsheets and UTF-8 BOM CSVs ready for Microsoft Excel.'), style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        FilledButton.icon(
                          onPressed: _exporting ? null : () => _exportSpreadsheet(isXlsx: true),
                          icon: const Icon(Icons.grid_on, size: 18),
                          label: Text(s.tr('Excel (.xlsx)', 'Export XLSX')),
                        ),
                        OutlinedButton.icon(
                          onPressed: _exporting ? null : () => _exportSpreadsheet(isXlsx: false),
                          icon: const Icon(Icons.description_outlined, size: 18),
                          label: Text(s.tr('CSV (BOM)', 'Export CSV')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
