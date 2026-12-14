import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:path/path.dart' as p;

class KnowledgeDocumentModel {
  const KnowledgeDocumentModel({
    required this.id,
    required this.sourceCode,
    required this.sourceNameBn,
    required this.sourceNameEn,
    required this.sourceTier,
    required this.topicCode,
    required this.speciesCode,
    required this.docType,
    required this.titleBn,
    required this.titleEn,
    required this.summaryBn,
    required this.bodyText,
    required this.attributionText,
    required this.externalUrl,
    required this.licenseNotice,
    required this.trustStatus,
    required this.isOfflineAvailable,
    this.isBookmarked = false,
    this.localPdfRelativePath,
  });

  final String id;
  final String sourceCode;
  final String sourceNameBn;
  final String sourceNameEn;
  final String sourceTier;
  final String topicCode;
  final String speciesCode;
  final String docType;
  final String titleBn;
  final String titleEn;
  final String summaryBn;
  final String bodyText;
  final String attributionText;
  final String externalUrl;
  final String licenseNotice;
  final String trustStatus; // 'approved' | 'unreviewed_import' | 'superseded' | 'external_link'
  final bool isOfflineAvailable;
  final bool isBookmarked;
  final String? localPdfRelativePath;
}

class MaliciousOrUnsupportedImportException implements Exception {
  MaliciousOrUnsupportedImportException(this.message);
  final String message;
  @override
  String toString() => 'MaliciousOrUnsupportedImportException: $message';
}

/// Core 6 Repository — Offline Veterinary Knowledge Library, Bilingual FTS5 + Synonym Search,
/// Safe Local PDF/Markdown/Text Import (magic-byte validated) & Veterinarian Approval Queue.
class KnowledgeRepository {
  KnowledgeRepository(this.db, {required this.appDataRootDir});

  final FarmFeloDatabase db;
  final String appDataRootDir;

  /// Expands a query term using `knowledge_synonyms` (e.g., `খুরারোগ` <-> `FMD` <-> `Foot and Mouth Disease`).
  Set<String> expandSynonyms(String rawQuery) {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return <String>{};
    final terms = <String>{trimmed};
    final tokens = trimmed.split(RegExp(r'\s+')).where((t) => t.length >= 2);
    for (final token in tokens) {
      terms.add(token);
      final rows = db.select(
        'SELECT term_a, term_b FROM knowledge_synonyms '
        'WHERE LOWER(term_a) = LOWER(?) OR LOWER(term_b) = LOWER(?);',
        <Object?>[token, token],
      );
      for (final r in rows) {
        terms.add(r['term_a'] as String);
        terms.add(r['term_b'] as String);
      }
    }
    return terms;
  }

  /// Searches offline veterinary references using SQLite FTS5 (`unicode61 remove_diacritics 0`)
  /// with automatic Bangla <-> English synonym expansion, species/topic/trust filters & bookmarks.
  List<KnowledgeDocumentModel> searchDocuments({
    String? query,
    String? speciesCode,
    String? topicCode,
    String? trustStatus,
    bool bookmarkedOnly = false,
    String? currentUserId,
    int limit = 100,
  }) {
    final where = <String>['1=1'];
    final args = <Object?>[];

    if (speciesCode != null && speciesCode.isNotEmpty && speciesCode != 'all') {
      where.add("(d.species_code = ? OR d.species_code = 'all')");
      args.add(speciesCode);
    }
    if (topicCode != null && topicCode.isNotEmpty && topicCode != 'all') {
      where.add('d.topic_code = ?');
      args.add(topicCode);
    }
    if (trustStatus != null && trustStatus.isNotEmpty && trustStatus != 'all') {
      where.add('d.trust_status = ?');
      args.add(trustStatus);
    }
    if (bookmarkedOnly && currentUserId != null) {
      where.add('EXISTS (SELECT 1 FROM knowledge_bookmarks b WHERE b.document_id = d.id AND b.user_id = ?)');
      args.add(currentUserId);
    }

    String ftsJoin = '';
    if (query != null && query.trim().isNotEmpty) {
      final expanded = expandSynonyms(query);
      // Build safe FTS5 OR expression with quoted literals to prevent FTS syntax injection
      final safeFtsTerms = expanded
          .map((t) => '"${t.replaceAll('"', ' ')}"*')
          .take(12)
          .join(' OR ');
      ftsJoin = 'JOIN knowledge_search_fts fts ON fts.doc_id = d.id';
      where.add('knowledge_search_fts MATCH ?');
      args.add(safeFtsTerms);
    }

    final bmUser = currentUserId ?? '';
    final finalArgs = <Object?>[bmUser, ...args, limit];

    final rows = db.select('''
      SELECT d.*, s.code AS src_code, s.name_bn AS src_name_bn, s.name_en AS src_name_en, s.source_tier,
             EXISTS (SELECT 1 FROM knowledge_bookmarks b WHERE b.document_id = d.id AND b.user_id = ?) AS is_bm,
             (SELECT kf.relative_path FROM knowledge_versions kv
              JOIN knowledge_files kf ON kf.version_id = kv.id
              WHERE kv.document_id = d.id ORDER BY kv.created_at_utc DESC LIMIT 1) AS pdf_rel_path
      FROM knowledge_documents d
      JOIN knowledge_sources s ON s.id = d.source_id
      $ftsJoin
      WHERE ${where.join(' AND ')}
      ORDER BY CASE d.trust_status WHEN 'approved' THEN 0 WHEN 'unreviewed_import' THEN 1 ELSE 2 END, d.updated_at_utc DESC
      LIMIT ?;
    ''', finalArgs);

    return rows.map((r) {
      return KnowledgeDocumentModel(
        id: r['id'] as String,
        sourceCode: r['src_code'] as String,
        sourceNameBn: r['src_name_bn'] as String,
        sourceNameEn: r['src_name_en'] as String,
        sourceTier: r['source_tier'] as String,
        topicCode: r['topic_code'] as String,
        speciesCode: r['species_code'] as String,
        docType: r['doc_type'] as String,
        titleBn: r['title_bn'] as String,
        titleEn: r['title_en'] as String,
        summaryBn: r['summary_bn'] as String,
        bodyText: r['body_text'] as String,
        attributionText: r['attribution_text'] as String,
        externalUrl: r['external_url'] as String,
        licenseNotice: r['license_notice'] as String,
        trustStatus: r['trust_status'] as String,
        isOfflineAvailable: (r['is_offline_available'] as int) == 1,
        isBookmarked: (r['is_bm'] as int? ?? 0) == 1,
        localPdfRelativePath: r['pdf_rel_path'] as String?,
      );
    }).toList();
  }

  /// Safely imports a local PDF, Markdown, or Plain Text file into app-private storage.
  /// Security checks:
  /// - Rejects dangerous extensions (`.exe`, `.bat`, `.ps1`, `.sh`, `.apk`, `.dll`, `.js`, `.html`)
  /// - Validates magic bytes (`%PDF-` for PDFs; valid UTF-8 for `.txt`/`.md`)
  /// - Enforces max size (25 MiB)
  /// - Always marks imported documents as `unreviewed_import` until a Veterinarian approves!
  Future<String> importLocalReferenceFile({
    required UserContext actor,
    required File sourceFile,
    required String titleBn,
    String titleEn = '',
    required String speciesCode,
    required String topicCode,
    String attributionText = 'স্থানীয় আমদানিকৃত নথি (ব্যবহারকারী)',
    String? extractedSummaryText,
  }) async {
    RbacPolicyService.requirePermission(actor, PermissionKeys.knowledgeImport);
    if (!await sourceFile.exists()) {
      throw MaliciousOrUnsupportedImportException('Source file does not exist.');
    }
    final size = await sourceFile.length();
    if (size <= 0 || size > 25 * 1024 * 1024) {
      throw MaliciousOrUnsupportedImportException('File must be between 1 byte and 25 MiB.');
    }

    final ext = p.extension(sourceFile.path).toLowerCase();
    final String mimeType;
    if (ext == '.pdf') {
      mimeType = 'application/pdf';
    } else if (ext == '.txt') {
      mimeType = 'text/plain';
    } else if (ext == '.md') {
      mimeType = 'text/markdown';
    } else {
      throw MaliciousOrUnsupportedImportException(
        'Unsupported or unsafe file type "$ext". Only .pdf, .txt, and .md are permitted.',
      );
    }

    final bytes = await sourceFile.readAsBytes();
    String bodyText = extractedSummaryText?.trim() ?? '';

    if (mimeType == 'application/pdf') {
      if (bytes.length < 5 || ascii.decode(bytes.sublist(0, 5), allowInvalid: true) != '%PDF-') {
        throw MaliciousOrUnsupportedImportException(
          'Invalid PDF magic header: file does not start with %PDF-. Import rejected.',
        );
      }
      if (bodyText.isEmpty) {
        bodyText = 'স্থানীয় পিডিএফ রেফারেন্স ফাইল (${p.basename(sourceFile.path)})। অফলাইনে দেখার জন্য সংরক্ষিত।';
      }
    } else {
      // Reject binary disguised as .txt/.md
      if (bytes.contains(0)) {
        throw MaliciousOrUnsupportedImportException('Binary NUL bytes detected in text/markdown import.');
      }
      try {
        bodyText = utf8.decode(bytes);
      } catch (_) {
        throw MaliciousOrUnsupportedImportException('Text/markdown file is not valid UTF-8.');
      }
    }

    final fileSha = sha256.convert(bytes).toString();
    final docId = FarmFeloFormatters.newId();
    final verId = FarmFeloFormatters.newId();
    final safeStoredName = '$docId$ext';
    final relPath = 'knowledge/$safeStoredName';
    final absDest = File(p.join(appDataRootDir, 'knowledge', safeStoredName));
    await absDest.parent.create(recursive: true);
    await absDest.writeAsBytes(bytes, flush: true);

    final now = FarmFeloFormatters.nowUtcIso();
    db.transaction(() {
      db.execute(
        'INSERT INTO knowledge_documents '
        '(id, source_id, topic_code, species_code, doc_type, language_code, title_bn, title_en, summary_bn, body_text, attribution_text, license_notice, trust_status, is_offline_available, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>[
          docId,
          'ksrc_local',
          topicCode,
          speciesCode,
          mimeType == 'application/pdf' ? 'local_pdf' : 'guideline',
          'bilingual',
          titleBn.trim(),
          titleEn.trim().isNotEmpty ? titleEn.trim() : titleBn.trim(),
          bodyText.length > 220 ? '${bodyText.substring(0, 220)}…' : bodyText,
          bodyText,
          attributionText.trim(),
          'Local user-imported reference (Unreviewed until veterinarian verification)',
          'unreviewed_import',
          now,
          now,
        ],
      );
      db.execute(
        'INSERT INTO knowledge_versions (id, document_id, version_label, sha256_hash, review_status, change_notes, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?);',
        <Object?>[verId, docId, 'v1.0', fileSha, 'unreviewed_import', 'Local import', now],
      );
      db.execute(
        'INSERT INTO knowledge_files (id, version_id, relative_path, original_filename, mime_type, byte_size, sha256_hash, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), verId, relPath, p.basename(sourceFile.path), mimeType, bytes.length, fileSha, now],
      );
      db.execute(
        'INSERT INTO knowledge_search_fts (doc_id, title_bn, title_en, summary_bn, body_text, tags_text) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        <Object?>[docId, titleBn.trim(), titleEn.trim(), bodyText.length > 220 ? bodyText.substring(0, 220) : bodyText, bodyText, '$speciesCode $topicCode'],
      );
    });

    return docId;
  }

  /// Veterinarian clinical approval workflow for imported references (strictly RBAC protected).
  void reviewImportedDocument({
    required UserContext vetActor,
    required String documentId,
    required String decision, // 'approved' | 'rejected' | 'superseded'
    String notes = '',
  }) {
    RbacPolicyService.requirePermission(vetActor, PermissionKeys.knowledgeApprove);
    final now = FarmFeloFormatters.nowUtcIso();
    db.transaction(() {
      final verRows = db.select(
        'SELECT id FROM knowledge_versions WHERE document_id = ? ORDER BY created_at_utc DESC LIMIT 1;',
        <Object?>[documentId],
      );
      final mappedDocStatus = decision == 'approved'
          ? 'approved'
          : (decision == 'superseded' ? 'superseded' : 'unreviewed_import');
      db.execute(
        'UPDATE knowledge_documents SET trust_status = ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[mappedDocStatus, now, documentId],
      );
      if (verRows.isNotEmpty) {
        final verId = verRows.first['id'] as String;
        db.execute(
          'UPDATE knowledge_versions SET review_status = ? WHERE id = ?;',
          <Object?>[decision, verId],
        );
        db.execute(
          'INSERT INTO knowledge_reviews (id, version_id, reviewer_user_id, decision, notes, reviewed_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?);',
          <Object?>[FarmFeloFormatters.newId(), verId, vetActor.userId, decision, notes, now],
        );
      }
    });
  }

  void toggleBookmark({required String userId, required String documentId}) {
    final exists = db.select(
      'SELECT 1 FROM knowledge_bookmarks WHERE user_id = ? AND document_id = ?;',
      <Object?>[userId, documentId],
    );
    if (exists.isNotEmpty) {
      db.execute(
        'DELETE FROM knowledge_bookmarks WHERE user_id = ? AND document_id = ?;',
        <Object?>[userId, documentId],
      );
    } else {
      db.execute(
        'INSERT INTO knowledge_bookmarks (user_id, document_id, created_at_utc) VALUES (?, ?, ?);',
        <Object?>[userId, documentId, FarmFeloFormatters.nowUtcIso()],
      );
    }
  }

  File? resolveLocalDocumentFile(String? relativePath) {
    if (relativePath == null || relativePath.isEmpty) return null;
    if (relativePath.contains('..') || p.isAbsolute(relativePath)) return null;
    return File(p.join(appDataRootDir, relativePath));
  }
}
