import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Represents a typed spreadsheet cell for authentic OOXML `.xlsx` output.
final class XlsxCell {
  const XlsxCell.text(String value) : _text = value, _number = null, _isMoney = false;
  const XlsxCell.number(num value) : _text = null, _number = value, _isMoney = false;
  const XlsxCell.moneyBdt(int poisha)
      : _text = null,
        _number = poisha / 100.0,
        _isMoney = true;

  final String? _text;
  final num? _number;
  final bool _isMoney;

  bool get isNumeric => _number != null;
  bool get isMoney => _isMoney;
  num? get numberValue => _number;
  String? get textValue => _text;
}

final class XlsxSheet {
  const XlsxSheet({
    required this.name,
    required this.headers,
    required this.rows,
  });

  final String name;
  final List<String> headers;
  final List<List<XlsxCell>> rows;
}

/// Pure-Dart standards-compliant OOXML `.xlsx` workbook writer.
///
/// Produces genuine Microsoft Excel / LibreOffice Calc `.xlsx` workbooks with:
/// - True numeric cells (`t="n"`) and currency number format (`#,##0.00`) so `=SUM()` works natively
/// - Full UTF-8 Unicode Bengali & English support
/// - Bold Concept 06 styled header rows
/// - Zero dependency conflicts with `xml ^7.0.1` and `bangla_pdf_fixer ^3.1.0`
final class FarmFeloXlsxWriter {
  static Uint8List buildWorkbook(List<XlsxSheet> sheets) {
    if (sheets.isEmpty) {
      throw ArgumentError('At least one worksheet is required.');
    }

    final archive = Archive();

    void addXml(String path, XmlDocument doc) {
      final bytes = utf8.encode(doc.toXmlString(pretty: false));
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    // 1. [Content_Types].xml
    final ctBuilder = XmlBuilder();
    ctBuilder.processing('xml', 'version="1.0" encoding="UTF-8" standalone="yes"');
    ctBuilder.element('Types', attributes: {
      'xmlns': 'http://schemas.openxmlformats.org/package/2006/content-types',
    }, nest: () {
      ctBuilder.element('Default', attributes: {
        'Extension': 'rels',
        'ContentType': 'application/vnd.openxmlformats-package.relationships+xml',
      });
      ctBuilder.element('Default', attributes: {
        'Extension': 'xml',
        'ContentType': 'application/xml',
      });
      ctBuilder.element('Override', attributes: {
        'PartName': '/xl/workbook.xml',
        'ContentType': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml',
      });
      ctBuilder.element('Override', attributes: {
        'PartName': '/xl/styles.xml',
        'ContentType': 'application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml',
      });
      for (var i = 0; i < sheets.length; i++) {
        ctBuilder.element('Override', attributes: {
          'PartName': '/xl/worksheets/sheet${i + 1}.xml',
          'ContentType': 'application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml',
        });
      }
    });
    addXml('[Content_Types].xml', ctBuilder.buildDocument());

    // 2. _rels/.rels
    final rootRels = XmlBuilder();
    rootRels.processing('xml', 'version="1.0" encoding="UTF-8" standalone="yes"');
    rootRels.element('Relationships', attributes: {
      'xmlns': 'http://schemas.openxmlformats.org/package/2006/relationships',
    }, nest: () {
      rootRels.element('Relationship', attributes: {
        'Id': 'rId1',
        'Type': 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument',
        'Target': 'xl/workbook.xml',
      });
    });
    addXml('_rels/.rels', rootRels.buildDocument());

    // 3. xl/workbook.xml & xl/_rels/workbook.xml.rels
    final wbBuilder = XmlBuilder();
    wbBuilder.processing('xml', 'version="1.0" encoding="UTF-8" standalone="yes"');
    wbBuilder.element('workbook', attributes: {
      'xmlns': 'http://schemas.openxmlformats.org/spreadsheetml/2006/main',
      'xmlns:r': 'http://schemas.openxmlformats.org/officeDocument/2006/relationships',
    }, nest: () {
      wbBuilder.element('sheets', nest: () {
        for (var i = 0; i < sheets.length; i++) {
          final safeName = _sanitizeSheetName(sheets[i].name, i + 1);
          wbBuilder.element('sheet', attributes: {
            'name': safeName,
            'sheetId': '${i + 1}',
            'r:id': 'rId${i + 1}',
          });
        }
      });
    });
    addXml('xl/workbook.xml', wbBuilder.buildDocument());

    final wbRels = XmlBuilder();
    wbRels.processing('xml', 'version="1.0" encoding="UTF-8" standalone="yes"');
    wbRels.element('Relationships', attributes: {
      'xmlns': 'http://schemas.openxmlformats.org/package/2006/relationships',
    }, nest: () {
      for (var i = 0; i < sheets.length; i++) {
        wbRels.element('Relationship', attributes: {
          'Id': 'rId${i + 1}',
          'Type': 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet',
          'Target': 'worksheets/sheet${i + 1}.xml',
        });
      }
      wbRels.element('Relationship', attributes: {
        'Id': 'rId${sheets.length + 1}',
        'Type': 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles',
        'Target': 'styles.xml',
      });
    });
    addXml('xl/_rels/workbook.xml.rels', wbRels.buildDocument());

    // 4. xl/styles.xml (Style 0=Normal, Style 1=Bold Concept06 Header, Style 2=Money #,##0.00)
    final stBuilder = XmlBuilder();
    stBuilder.processing('xml', 'version="1.0" encoding="UTF-8" standalone="yes"');
    stBuilder.element('styleSheet', attributes: {
      'xmlns': 'http://schemas.openxmlformats.org/spreadsheetml/2006/main',
    }, nest: () {
      stBuilder.element('fonts', attributes: {'count': '2'}, nest: () {
        stBuilder.element('font', nest: () {
          stBuilder.element('sz', attributes: {'val': '11'});
          stBuilder.element('name', attributes: {'val': 'Noto Sans Bengali'});
        });
        stBuilder.element('font', nest: () {
          stBuilder.element('b');
          stBuilder.element('sz', attributes: {'val': '11'});
          stBuilder.element('color', attributes: {'rgb': 'FFFAF7F2'});
          stBuilder.element('name', attributes: {'val': 'Hind Siliguri'});
        });
      });
      stBuilder.element('fills', attributes: {'count': '3'}, nest: () {
        stBuilder.element('fill', nest: () => stBuilder.element('patternFill', attributes: {'patternType': 'none'}));
        stBuilder.element('fill', nest: () => stBuilder.element('patternFill', attributes: {'patternType': 'gray125'}));
        stBuilder.element('fill', nest: () {
          stBuilder.element('patternFill', attributes: {'patternType': 'solid'}, nest: () {
            stBuilder.element('fgColor', attributes: {'rgb': 'FF1C252C'});
          });
        });
      });
      stBuilder.element('borders', attributes: {'count': '1'}, nest: () {
        stBuilder.element('border', nest: () {
          stBuilder.element('left');
          stBuilder.element('right');
          stBuilder.element('top');
          stBuilder.element('bottom');
        });
      });
      stBuilder.element('cellXfs', attributes: {'count': '3'}, nest: () {
        stBuilder.element('xf', attributes: {'numFmtId': '0', 'fontId': '0', 'fillId': '0', 'borderId': '0'});
        stBuilder.element('xf', attributes: {
          'numFmtId': '0',
          'fontId': '1',
          'fillId': '2',
          'borderId': '0',
          'applyFont': '1',
          'applyFill': '1',
        });
        stBuilder.element('xf', attributes: {
          'numFmtId': '4', // #,##0.00 built-in Excel money format
          'fontId': '0',
          'fillId': '0',
          'borderId': '0',
          'applyNumberFormat': '1',
        });
      });
    });
    addXml('xl/styles.xml', stBuilder.buildDocument());

    // 5. Worksheets
    for (var sIdx = 0; sIdx < sheets.length; sIdx++) {
      final sheet = sheets[sIdx];
      final sb = XmlBuilder();
      sb.processing('xml', 'version="1.0" encoding="UTF-8" standalone="yes"');
      sb.element('worksheet', attributes: {
        'xmlns': 'http://schemas.openxmlformats.org/spreadsheetml/2006/main',
      }, nest: () {
        sb.element('cols', nest: () {
          for (var c = 0; c < sheet.headers.length; c++) {
            sb.element('col', attributes: {
              'min': '${c + 1}',
              'max': '${c + 1}',
              'width': '22',
              'customWidth': '1',
            });
          }
        });
        sb.element('sheetData', nest: () {
          // Header row (Row 1)
          sb.element('row', attributes: {'r': '1'}, nest: () {
            for (var c = 0; c < sheet.headers.length; c++) {
              final ref = '${_colLetter(c)}1';
              sb.element('c', attributes: {'r': ref, 't': 'inlineStr', 's': '1'}, nest: () {
                sb.element('is', nest: () {
                  sb.element('t', nest: sheet.headers[c]);
                });
              });
            }
          });

          // Data rows
          for (var r = 0; r < sheet.rows.length; r++) {
            final rowNum = r + 2;
            final row = sheet.rows[r];
            sb.element('row', attributes: {'r': '$rowNum'}, nest: () {
              for (var c = 0; c < row.length; c++) {
                final cell = row[c];
                final ref = '${_colLetter(c)}$rowNum';
                if (cell.isNumeric) {
                  sb.element('c', attributes: {
                    'r': ref,
                    't': 'n',
                    if (cell.isMoney) 's': '2',
                  }, nest: () {
                    sb.element('v', nest: cell.numberValue.toString());
                  });
                } else {
                  sb.element('c', attributes: {'r': ref, 't': 'inlineStr'}, nest: () {
                    sb.element('is', nest: () {
                      sb.element('t', nest: cell.textValue ?? '');
                    });
                  });
                }
              }
            });
          }
        });
      });
      addXml('xl/worksheets/sheet${sIdx + 1}.xml', sb.buildDocument());
    }

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  static String _colLetter(int index) {
    var n = index;
    final buf = StringBuffer();
    while (n >= 0) {
      buf.writeCharCode(65 + (n % 26));
      n = (n ~/ 26) - 1;
    }
    return buf.toString().split('').reversed.join();
  }

  static String _sanitizeSheetName(String raw, int fallbackIndex) {
    final cleaned = raw.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
    if (cleaned.isEmpty) return 'Sheet$fallbackIndex';
    return cleaned.length > 31 ? cleaned.substring(0, 31) : cleaned;
  }
}
