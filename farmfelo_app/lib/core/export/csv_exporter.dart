import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';

/// UTF-8 with BOM (`\uFEFF`) CSV exporter ensuring Bengali text opens cleanly in Windows Excel.
final class FarmFeloCsvExporter {
  static Uint8List buildUtf8BomCsv({
    required List<String> headers,
    required List<List<Object?>> rows,
  }) {
    final table = <List<dynamic>>[headers, ...rows];
    final csvString = const ListToCsvConverter().convert(table);
    final bom = <int>[0xEF, 0xBB, 0xBF];
    return Uint8List.fromList(<int>[...bom, ...utf8.encode(csvString)]);
  }
}
