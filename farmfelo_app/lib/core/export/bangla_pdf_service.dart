import 'dart:io';
import 'dart:typed_data';

import 'package:bangla_pdf_fixer/bangla_pdf_fixer.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Reusable input model for Concept 06 branded Bengali/English PDF reports.
final class FarmFeloPdfReportSpec {
  const FarmFeloPdfReportSpec({
    required this.title,
    required this.subtitle,
    required this.metadataLines,
    required this.headers,
    required this.rows,
    this.paragraphs = const <String>[],
    this.footerNote = 'ফার্মফেলো (FarmFelo) • প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব।',
    this.summaryCards = const <MapEntry<String, String>>[],
  });

  final String title;
  final String subtitle;
  final List<String> metadataLines;
  final List<String> headers;
  final List<List<String>> rows;
  final List<String> paragraphs;
  final String footerNote;
  final List<MapEntry<String, String>> summaryCards;
}

/// Clean port isolating Bengali PDF backend so alternate shaping engines can be swapped cleanly.
abstract interface class PdfBackendPort {
  Future<Uint8List> renderReport(FarmFeloPdfReportSpec spec);
  void dispose();
}

/// Production HarfBuzz-shaped Bengali + English PDF renderer using `bangla_pdf_fixer` v3+
/// and FarmFelo's bundled SIL OFL 1.1 Hind Siliguri + Noto Sans Bengali + Inter fonts.
final class HarfBuzzBanglaPdfService implements PdfBackendPort {
  HarfBuzzBanglaPdfService({
    this.fontLoader,
    this.logoSvgLoader,
  });

  final Future<Uint8List> Function(String assetPath)? fontLoader;
  final Future<String?> Function()? logoSvgLoader;

  ShapedFont? _bnBold;
  ShapedFont? _bnRegular;
  ShapedFont? _enRegular;
  String? _concept06LogoSvg;

  static const PdfColor _ink = PdfColor.fromInt(0xFF1C252C);
  static const PdfColor _olive = PdfColor.fromInt(0xFF3D6B52);
  static const PdfColor _terracotta = PdfColor.fromInt(0xFFC85D3B);
  static const PdfColor _cream = PdfColor.fromInt(0xFFFAF7F2);
  static const PdfColor _border = PdfColor.fromInt(0xFFE5DFD5);
  static const PdfColor _muted = PdfColor.fromInt(0xFF535E65);

  Future<Uint8List> _loadBytes(String assetPath) async {
    if (fontLoader != null) return fontLoader!(assetPath);
    final data = await rootBundle.load(assetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Future<void> _ensureFontsLoaded() async {
    if (_bnBold != null && _bnRegular != null && _enRegular != null) return;
    final boldBytes = await _loadBytes('assets/fonts/HindSiliguri-Bold.ttf');
    final regBytes = await _loadBytes('assets/fonts/NotoSansBengali-Regular.ttf');
    final enBytes = await _loadBytes('assets/fonts/Inter-Regular.ttf');

    _bnBold = ShapedFont.fromBytes(boldBytes, name: 'Hind Siliguri Bold');
    _bnRegular = ShapedFont.fromBytes(regBytes, name: 'Noto Sans Bengali');
    _enRegular = ShapedFont.fromBytes(enBytes, name: 'Inter');

    if (logoSvgLoader != null) {
      _concept06LogoSvg = await logoSvgLoader!();
    } else {
      try {
        _concept06LogoSvg = await rootBundle.loadString(
          'assets/branding/lockup-bilingual-horizontal-light.svg',
        );
      } catch (_) {
        _concept06LogoSvg = null;
      }
    }
  }

  /// Helper for Flutter runtime loading directly from bundled assets.
  static HarfBuzzBanglaPdfService fromFlutterAssets() => HarfBuzzBanglaPdfService();

  /// Helper for pure Dart unit/spike tests loading directly from workspace file paths.
  static HarfBuzzBanglaPdfService fromDiskDirectory(String appRoot) {
    return HarfBuzzBanglaPdfService(
      fontLoader: (assetPath) async => File('$appRoot/$assetPath').readAsBytes(),
      logoSvgLoader: () async {
        final f = File('$appRoot/assets/branding/lockup-bilingual-horizontal-light.svg');
        return await f.exists() ? f.readAsString() : null;
      },
    );
  }

  @override
  Future<Uint8List> renderReport(FarmFeloPdfReportSpec spec) async {
    await _ensureFontsLoaded();
    final bnBold = _bnBold!;
    final bnReg = _bnRegular!;
    final enReg = _enRegular!;
    final fallbacks = <ShapedFont>[enReg];

    final doc = pw.Document(
      title: spec.title,
      author: 'FarmFelo (ফার্মফেলো)',
      creator: 'FarmFelo Offline Reporting Engine (Concept 06)',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 32),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          margin: const pw.EdgeInsets.only(bottom: 14),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _ink, width: 1.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (_concept06LogoSvg != null)
                    pw.SvgImage(svg: _concept06LogoSvg!, height: 32)
                  else
                    BanglaText(
                      'ফার্মফেলো • FarmFelo',
                      font: bnBold,
                      fallbackFonts: fallbacks,
                      fontSize: 16,
                      color: _ink,
                    ),
                  pw.SizedBox(height: 3),
                  BanglaText(
                    spec.title,
                    font: bnBold,
                    fallbackFonts: fallbacks,
                    fontSize: 14,
                    color: _olive,
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  for (final line in spec.metadataLines)
                    BanglaText(
                      line,
                      font: bnReg,
                      fallbackFonts: fallbacks,
                      fontSize: 9,
                      color: _muted,
                    ),
                ],
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: _border, width: 0.8)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              BanglaText(
                spec.footerNote,
                font: bnReg,
                fallbackFonts: fallbacks,
                fontSize: 8.5,
                color: _muted,
              ),
              BanglaText(
                'Page ${context.pageNumber} / ${context.pagesCount}',
                font: enReg,
                fontSize: 8.5,
                color: _muted,
              ),
            ],
          ),
        ),
        build: (context) => <pw.Widget>[
          BanglaText(
            spec.subtitle,
            font: bnReg,
            fallbackFonts: fallbacks,
            fontSize: 10.5,
            color: _muted,
          ),
          pw.SizedBox(height: 12),

          if (spec.summaryCards.isNotEmpty) ...[
            pw.Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final card in spec.summaryCards)
                  pw.Container(
                    width: 168,
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: _cream,
                      border: pw.Border.all(color: _border),
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        BanglaText(
                          card.key,
                          font: bnReg,
                          fallbackFonts: fallbacks,
                          fontSize: 8.5,
                          color: _muted,
                        ),
                        pw.SizedBox(height: 4),
                        BanglaText(
                          card.value,
                          font: bnBold,
                          fallbackFonts: fallbacks,
                          fontSize: 12.5,
                          color: _ink,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            pw.SizedBox(height: 14),
          ],

          if (spec.headers.isNotEmpty && spec.rows.isNotEmpty) ...[
            BanglaTable.fromRows(
              headers: spec.headers,
              rows: spec.rows,
              font: bnReg,
              headerFont: bnBold,
              fallbackFonts: fallbacks,
              headerFallbackFonts: fallbacks,
              fontSize: 9.5,
              headerFontSize: 10,
              lineHeight: 1.35,
              headerColor: _ink,
              headerTextColor: _cream,
              alternateRowColor: _cream,
              textColor: _ink,
              borderColor: _border,
              borderWidth: 0.7,
              repeatHeaderRows: true,
              preserveUnicodeText: true,
            ),
            pw.SizedBox(height: 14),
          ],

          for (final para in spec.paragraphs) ...[
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              margin: const pw.EdgeInsets.only(bottom: 10),
              decoration: pw.BoxDecoration(
                color: _cream,
                border: pw.Border(left: pw.BorderSide(color: _terracotta, width: 3)),
              ),
              child: BanglaText(
                para,
                font: bnReg,
                fallbackFonts: fallbacks,
                fontSize: 10,
                lineHeight: 1.5,
                color: _ink,
                preserveUnicodeText: true,
              ),
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  void dispose() {
    _bnBold?.dispose();
    _bnRegular?.dispose();
    _enRegular?.dispose();
    _bnBold = null;
    _bnRegular = null;
    _enRegular = null;
  }
}
