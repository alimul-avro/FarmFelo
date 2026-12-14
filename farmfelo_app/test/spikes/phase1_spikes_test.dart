import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:farmfelo/core/backup/crypto_envelope.dart';
import 'package:farmfelo/core/export/bangla_pdf_service.dart';
import 'package:farmfelo/core/export/csv_exporter.dart';
import 'package:farmfelo/core/export/xlsx_writer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('farmfelo_phase1_spikes_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Phase 1 Spike 1 — Encrypted SQLite (sqlite3mc) + WAL + FTS5 + Ciphertext Proof', () {
    test('proves ciphertext on disk, wrong-key rejection, FK enforcement, WAL, rollback & Bangla FTS5', () async {
      final dbPath = p.join(tempDir.path, 'spike_encrypted.sqlite');
      const secretKey = 'FarmFelo-Test-256bit-Key-01935a8c-7f12';
      const secretMarker = 'SECRET_COW_LAKSHMI_9981';

      // 1. Create encrypted DB with SQLCipher v4 compatible sqlite3mc profile
      final db = sqlite3.open(dbPath);
      try {
        db.execute("PRAGMA cipher = 'sqlcipher';");
        db.execute('PRAGMA legacy = 4;');
        db.execute("PRAGMA key = '$secretKey';");
        db.execute('PRAGMA foreign_keys = ON;');
        db.execute('PRAGMA journal_mode = WAL;');

        final activeCipher = db.select('PRAGMA cipher;');
        expect(activeCipher.isNotEmpty, isTrue, reason: 'sqlite3mc encryption engine must be active');
        expect(activeCipher.first.values.first, 'sqlcipher');

        // Verify FK & schema creation + FTS5 Bangla virtual table
        db.execute('''
          CREATE TABLE farms (
            id TEXT PRIMARY KEY,
            name_bn TEXT NOT NULL
          );
          CREATE TABLE animals (
            id TEXT PRIMARY KEY,
            farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE RESTRICT,
            name_bn TEXT NOT NULL,
            secret_note TEXT NOT NULL
          );
          CREATE VIRTUAL TABLE kb_fts USING fts5(
            doc_id UNINDEXED,
            title_bn,
            body_text,
            tokenize='unicode61 remove_diacritics 0'
          );
        ''');

        // Verify FK constraint blocks orphan animal
        expect(
          () => db.execute("INSERT INTO animals VALUES ('a1','missing-farm','লক্ষ্মী','$secretMarker')"),
          throwsA(isA<SqliteException>()),
        );

        // Verify transaction + rollback
        db.execute('BEGIN;');
        db.execute("INSERT INTO farms VALUES ('f1', 'রহমান ডেইরি ও মিশ্র খামার');");
        db.execute('ROLLBACK;');
        expect(db.select('SELECT COUNT(*) AS c FROM farms').first['c'], 0);

        // Commit real Bengali + sensitive data
        db.execute('BEGIN;');
        db.execute("INSERT INTO farms VALUES ('f1', 'রহমান ডেইরি ও মিশ্র খামার');");
        db.execute("INSERT INTO animals VALUES ('COW-001', 'f1', 'লক্ষ্মী', '$secretMarker');");
        db.execute("INSERT INTO kb_fts VALUES ('REF-001', 'খুরারোগ (FMD) — জৈব-নিরাপত্তা', 'ফার্মফেলো স্বাস্থ্য ও চিকিৎসা নির্দেশিকা');");
        db.execute('COMMIT;');

        // Verify FTS5 Bangla search works cleanly
        final ftsHit = db.select("SELECT doc_id FROM kb_fts WHERE kb_fts MATCH 'খুরারোগ'");
        expect(ftsHit.length, 1);
        expect(ftsHit.first['doc_id'], 'REF-001');

        // Check WAL file while open does not leak plaintext
        final walFile = File('$dbPath-wal');
        if (await walFile.exists()) {
          final walBytes = await walFile.readAsBytes();
          final walLatin1 = latin1.decode(walBytes, allowInvalid: true);
          expect(walLatin1.contains(secretMarker), isFalse, reason: 'WAL file must not leak plaintext');
        }
      } finally {
        db.close();
      }

      // 2. Prove RAW DISK BYTES are encrypted (no "SQLite format 3" header & no plaintext strings!)
      final rawBytes = await File(dbPath).readAsBytes();
      expect(rawBytes.length, greaterThan(4096));
      final headerStr = ascii.decode(rawBytes.sublist(0, 16), allowInvalid: true);
      expect(headerStr.startsWith('SQLite format 3'), isFalse,
          reason: 'Encrypted SQLite file MUST NOT contain plaintext SQLite header');
      final rawLatin1 = latin1.decode(rawBytes, allowInvalid: true);
      expect(rawLatin1.contains(secretMarker), isFalse, reason: 'Encrypted DB must not expose plaintext marker');
      final bnUtf8 = utf8.encode('লক্ষ্মী');
      expect(_containsSublist(rawBytes, bnUtf8), isFalse, reason: 'Encrypted DB must not expose plaintext Bangla UTF-8');

      // 3. Wrong-key & no-key rejection
      final wrongDb = sqlite3.open(dbPath);
      try {
        wrongDb.execute("PRAGMA cipher = 'sqlcipher';");
        wrongDb.execute('PRAGMA legacy = 4;');
        wrongDb.execute("PRAGMA key = 'WRONG-PASSWORD-XYZ';");
        expect(() => wrongDb.select('SELECT * FROM animals'), throwsA(isA<SqliteException>()));
      } finally {
        wrongDb.close();
      }

      final plainDb = sqlite3.open(dbPath);
      try {
        expect(() => plainDb.select('SELECT * FROM animals'), throwsA(isA<SqliteException>()));
      } finally {
        plainDb.close();
      }

      // 4. Clean reopen with correct key + integrity check + migration step
      final reopened = sqlite3.open(dbPath);
      try {
        reopened.execute("PRAGMA cipher = 'sqlcipher';");
        reopened.execute('PRAGMA legacy = 4;');
        reopened.execute("PRAGMA key = '$secretKey';");
        reopened.execute('PRAGMA foreign_keys = ON;');
        expect(reopened.select('PRAGMA integrity_check;').first.values.first, 'ok');
        expect(reopened.select("SELECT name_bn FROM animals WHERE id='COW-001'").first['name_bn'], 'লক্ষ্মী');

        // Migration v1 -> v2 preserving encryption
        reopened.execute('ALTER TABLE animals ADD COLUMN ear_tag TEXT DEFAULT "BD-001";');
        expect(reopened.select("SELECT ear_tag FROM animals WHERE id='COW-001'").first['ear_tag'], 'BD-001');
      } finally {
        reopened.close();
      }
    });
  });

  group('Phase 1 Spike 2 — HarfBuzz Bengali PDF Shaping (bangla_pdf_fixer v3)', () {
    test('generates multi-page selectable Unicode Bengali PDF with conjuncts, numerals, tables & headers', () async {
      final appRoot = Directory.current.path;
      final service = HarfBuzzBanglaPdfService.fromDiskDirectory(appRoot);
      try {
        final rows = List<List<String>>.generate(28, (i) {
          final n = i + 1;
          return <String>[
            'COW-${n.toString().padLeft(3, '0')}',
            n.isEven ? 'লক্ষ্মী (হলস্টেইন–দেশি)' : 'বাদশা (শাহীওয়াল)',
            'খুরারোগ (FMD) বুস্টার',
            '৳ ${(14500 + n * 350)}',
          ];
        });

        final pdfBytes = await service.renderReport(
          FarmFeloPdfReportSpec(
            title: 'ফার্মফেলো — স্বাস্থ্য, চিকিৎসা ও খামার প্রতিবেদন',
            subtitle: 'দায়িত্বশীল প্রাণিপালন ও সঠিক হিসাব • রহমান ডেইরি ও মিশ্র খামার (Savar, Dhaka)',
            metadataLines: const <String>[
              'তারিখ: ২২ নভেম্বর ২০২৬',
              'মুদ্রা: BDT (৳) • অফলাইন রপ্তানি',
            ],
            summaryCards: const <MapEntry<String, String>>[
              MapEntry('মোট গবাদিপশু', '৫টি (দৈনিক দুধ ২৭.৭ লি.)'),
              MapEntry('পোল্ট্রি ব্যাচ (FCR)', 'BR-2026-01 • ১.৬৮'),
              MapEntry('মাসিক নিট মুনাফা', '৳ ১,১৩,৬০০.০০'),
            ],
            headers: const <String>['আইডি', 'প্রাণীর নাম ও জাত', 'টিকা / স্বাস্থ্য তথ্য', 'হিসাব (৳)'],
            rows: rows,
            paragraphs: const <String>[
              'যুক্তাক্ষর ও রেফ পরীক্ষা: ফার্মফেলো, স্বাস্থ্য, চিকিৎসা, প্রতিবেদন, উৎপাদন, ব্যবস্থাপনা, দায়িত্বশীল পরিচর্যা, খুরারোগ, রানীক্ষেত ও জৈব-নিরাপত্তা।',
              'Mixed Bangla & English verification: Cow COW-001 (লক্ষ্মী) produced 16.5 L milk today; Sonali Batch SN-2026-03 FCR 2.21; Monthly revenue ৳ 3,42,500 (৳ ৩,৪২,৫০০.০০).',
            ],
          ),
        );

        expect(pdfBytes.length, greaterThan(15000));
        expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');

        // Save PDF artifact for visual inspection via Chromium/pdfrx
        final outDir = Directory(p.join(appRoot, 'test', 'spikes', 'output'));
        await outDir.create(recursive: true);
        final pdfOut = File(p.join(outDir.path, 'spike_bengali_report.pdf'));
        await pdfOut.writeAsBytes(pdfBytes, flush: true);
        expect(await pdfOut.exists(), isTrue);
      } finally {
        service.dispose();
      }
    });
  });

  group('Phase 1 Spike 3 — Backup Cryptography (.farmfelo Argon2id + Chunked AES-256-GCM)', () {
    test('streams 3.5 MiB archive across multiple chunks, verifies auth, rejects wrong password, tamper & truncation', () async {
      // Lower memory slightly in unit test only if needed? No — test REAL production 32 MiB Argon2id!
      final envelope = FarmFeloCryptoEnvelope(
        kdfMemoryKiB: 32768,
        kdfIterations: 3,
        kdfParallelism: 2,
        chunkSizeBytes: 1024 * 1024, // 1 MiB -> 3.5 MiB creates 4 distinct chunks/nonces!
      );

      final plainFile = File(p.join(tempDir.path, 'payload.zip'));
      final encFile = File(p.join(tempDir.path, 'FarmFelo_test.farmfelo'));
      final decFile = File(p.join(tempDir.path, 'decrypted.zip'));

      // Build realistic 3.5 MiB pseudo-random binary payload (simulating DB + photos)
      final payload = Uint8List(3600 * 1024);
      for (var i = 0; i < payload.length; i++) {
        payload[i] = (i * 31 + 17) & 0xFF;
      }
      await plainFile.writeAsBytes(payload);
      final origSha = await FarmFeloCryptoEnvelope.sha256File(plainFile);

      // Encrypt
      await envelope.encryptFile(
        plaintextZipFile: plainFile,
        outputFile: encFile,
        password: 'StrongFarmPassword#2026',
        publicMetadata: const <String, Object?>{
          'schema_version': 1,
          'source_platform': 'windows',
          'app_version': '1.0.0+1',
        },
      );

      // Header readable without password (no PII)
      final hdr = await envelope.readHeader(encFile);
      expect(hdr.formatVersion, 1);
      expect(hdr.isEncrypted, isTrue);
      expect(hdr.publicMetadata['source_platform'], 'windows');

      // Decrypt with correct password -> exact SHA-256 match
      await envelope.decryptFile(
        encryptedArchiveFile: encFile,
        outputZipFile: decFile,
        password: 'StrongFarmPassword#2026',
      );
      expect(await FarmFeloCryptoEnvelope.sha256File(decFile), origSha);

      // Wrong password MUST fail
      final wrongOut = File(p.join(tempDir.path, 'wrong.zip'));
      await expectLater(
        envelope.decryptFile(
          encryptedArchiveFile: encFile,
          outputZipFile: wrongOut,
          password: 'WrongPassword#2026',
        ),
        throwsA(isA<AuthenticationFailedException>()),
      );
      expect(await wrongOut.exists(), isFalse, reason: 'Failed decryption must clean up partial output');

      // 1-bit tamper in ciphertext MUST fail
      final tampered = File(p.join(tempDir.path, 'tampered.farmfelo'));
      final encBytes = await encFile.readAsBytes();
      encBytes[encBytes.length - 50] ^= 0x01;
      await tampered.writeAsBytes(encBytes);
      await expectLater(
        envelope.decryptFile(
          encryptedArchiveFile: tampered,
          outputZipFile: wrongOut,
          password: 'StrongFarmPassword#2026',
        ),
        throwsA(isA<AuthenticationFailedException>()),
      );

      // Truncated archive MUST fail
      final truncated = File(p.join(tempDir.path, 'truncated.farmfelo'));
      await truncated.writeAsBytes(encBytes.sublist(0, encBytes.length ~/ 2));
      await expectLater(
        envelope.decryptFile(
          encryptedArchiveFile: truncated,
          outputZipFile: wrongOut,
          password: 'StrongFarmPassword#2026',
        ),
        throwsA(isA<AuthenticationFailedException>()),
      );

      // ZIP Slip path traversal attack MUST be blocked
      final maliciousZip = File(p.join(tempDir.path, 'evil.zip'));
      final badArch = Archive()..addFile(ArchiveFile('../../evil.txt', 4, utf8.encode('pwn!')));
      await maliciousZip.writeAsBytes(ZipEncoder().encode(badArch));
      await expectLater(
        FarmFeloCryptoEnvelope.safeExtractZip(
          zipFile: maliciousZip,
          targetDir: Directory(p.join(tempDir.path, 'extract_safe')),
        ),
        throwsA(isA<PathTraversalException>()),
      );
    }, timeout: const Timeout(Duration(seconds: 90)));
  });

  group('Phase 1 Spike 4 — True OOXML XLSX & UTF-8 BOM CSV Export', () {
    test('generates valid binary OOXML .xlsx with numeric cells & Bangla strings + UTF-8 BOM CSV', () async {
      final xlsxBytes = FarmFeloXlsxWriter.buildWorkbook(<XlsxSheet>[
        const XlsxSheet(
          name: 'আর্থিক হিসাব',
          headers: <String>['খাত', 'ধরন', 'টাকা (৳)'],
          rows: <List<XlsxCell>>[
            <XlsxCell>[XlsxCell.text('দুধ বিক্রয়'), XlsxCell.text('আয়'), XlsxCell.moneyBdt(1638000)],
            <XlsxCell>[XlsxCell.text('ব্রয়লার ফিড'), XlsxCell.text('ব্যয়'), XlsxCell.moneyBdt(3400000)],
          ],
        ),
      ]);
      // Verify ZIP magic PK\x03\x04 & internal OOXML XML structure
      expect(xlsxBytes.sublist(0, 2), <int>[0x50, 0x4B]);
      final decoded = ZipDecoder().decodeBytes(xlsxBytes);
      final names = decoded.files.map((f) => f.name).toSet();
      expect(names.contains('[Content_Types].xml'), isTrue);
      expect(names.contains('xl/workbook.xml'), isTrue);
      expect(names.contains('xl/worksheets/sheet1.xml'), isTrue);
      final sheetXml = utf8.decode(decoded.findFile('xl/worksheets/sheet1.xml')!.content as List<int>);
      expect(sheetXml.contains('দুধ বিক্রয়'), isTrue);
      expect(sheetXml.contains('16380.0'), isTrue);

      final csvBytes = FarmFeloCsvExporter.buildUtf8BomCsv(
        headers: const <String>['আইডি', 'নাম', 'টাকা'],
        rows: const <List<Object?>>[
          <Object?>['COW-001', 'লক্ষ্মী', '16380.00'],
        ],
      );
      expect(csvBytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF], reason: 'CSV must start with UTF-8 BOM');
      expect(utf8.decode(csvBytes.sublist(3)).contains('লক্ষ্মী'), isTrue);
    });
  });
}

bool _containsSublist(Uint8List haystack, List<int> needle) {
  if (needle.isEmpty || needle.length > haystack.length) return false;
  for (var i = 0; i <= haystack.length - needle.length; i++) {
    var match = true;
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        match = false;
        break;
      }
    }
    if (match) return true;
  }
  return false;
}
