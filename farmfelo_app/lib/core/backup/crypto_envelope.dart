import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

/// Exceptions thrown during `.farmfelo` encryption, decryption, or validation.
sealed class BackupCryptoException implements Exception {
  const BackupCryptoException(this.code, this.message);
  final String code;
  final String message;

  @override
  String toString() => 'BackupCryptoException($code): $message';
}

final class InvalidFormatException extends BackupCryptoException {
  const InvalidFormatException(String message) : super('invalid_format', message);
}

final class UnsupportedVersionException extends BackupCryptoException {
  const UnsupportedVersionException(String message) : super('unsupported_version', message);
}

final class AuthenticationFailedException extends BackupCryptoException {
  const AuthenticationFailedException(String message) : super('auth_failed', message);
}

final class PathTraversalException extends BackupCryptoException {
  const PathTraversalException(String message) : super('path_traversal', message);
}

final class IntegrityMismatchException extends BackupCryptoException {
  const IntegrityMismatchException(String message) : super('integrity_mismatch', message);
}

/// Public unencrypted metadata header (authenticated as AAD on every chunk; contains NO PII).
final class FarmFeloArchiveHeader {
  const FarmFeloArchiveHeader({
    required this.formatVersion,
    required this.flags,
    required this.kdfMemoryKiB,
    required this.kdfIterations,
    required this.kdfParallelism,
    required this.salt,
    required this.noncePrefix,
    required this.publicMetadata,
    required this.rawHeaderBytes,
  });

  final int formatVersion;
  final int flags;
  final int kdfMemoryKiB;
  final int kdfIterations;
  final int kdfParallelism;
  final Uint8List salt;
  final Uint8List noncePrefix;
  final Map<String, Object?> publicMetadata;
  final Uint8List rawHeaderBytes;

  bool get isEncrypted => (flags & 0x01) != 0;
  bool get includesKnowledge => (flags & 0x02) != 0;
}

/// Portable `.farmfelo` chunked Argon2id + AES-256-GCM authenticated encryption engine.
///
/// Binary layout:
///   [0..3]   Magic "FFBK"
///   [4..5]   FormatVersion uint16 BE (1)
///   [6..7]   Flags uint16 BE (bit0=encrypted, bit1=includesKnowledge)
///   [8]      KdfAlgo (1 = Argon2id)
///   [9..12]  KdfMemoryKiB uint32 BE (default 32768 = 32 MiB)
///   [13..14] KdfIterations uint16 BE (default 3)
///   [15]     KdfParallelism uint8 (default 2)
///   [16]     CipherAlgo (1 = AES-256-GCM chunked)
///   [17..32] Salt (16 random bytes)
///   [33..40] NoncePrefix (8 random bytes)
///   [41..44] PublicHeaderJsonLength uint32 BE
///   [45..]   PublicHeaderJson UTF-8 bytes
/// Followed by N chunks (each <= 1 MiB plaintext):
///   [0..3]   PlaintextLen uint32 BE
///   [4]      IsFinalChunk uint8 (0 or 1)
///   [5..]    Ciphertext (PlaintextLen bytes) + GCM MAC Tag (16 bytes)
final class FarmFeloCryptoEnvelope {
  FarmFeloCryptoEnvelope({
    this.kdfMemoryKiB = 32768,
    this.kdfIterations = 3,
    this.kdfParallelism = 2,
    this.chunkSizeBytes = 1024 * 1024, // 1 MiB streaming chunks
  });

  static const List<int> magic = <int>[0x46, 0x46, 0x42, 0x4B]; // "FFBK"
  static const int currentFormatVersion = 1;
  static const int maxSupportedFormatVersion = 1;
  static const int _fixedHeaderSize = 45;
  static const int _gcmTagBytes = 16;

  final int kdfMemoryKiB;
  final int kdfIterations;
  final int kdfParallelism;
  final int chunkSizeBytes;

  static Uint8List _randomBytes(int count) {
    final rng = Random.secure();
    final out = Uint8List(count);
    for (var i = 0; i < count; i++) {
      out[i] = rng.nextInt(256);
    }
    return out;
  }

  Future<SecretKey> _deriveKey({
    required String password,
    required Uint8List salt,
    required int memoryKiB,
    required int iterations,
    required int parallelism,
  }) async {
    final kdf = Argon2id(
      memory: memoryKiB,
      iterations: iterations,
      parallelism: parallelism,
      hashLength: 32,
    );
    return kdf.deriveKeyFromPassword(password: password, nonce: salt);
  }

  Uint8List _chunkNonce(Uint8List prefix8, int chunkIndex) {
    final out = Uint8List(12);
    out.setRange(0, 8, prefix8);
    final bd = ByteData.sublistView(out);
    bd.setUint32(8, chunkIndex, Endian.big);
    return out;
  }

  Uint8List _chunkAad(Uint8List rawHeader, int chunkIndex, bool isFinal) {
    final out = Uint8List(rawHeader.length + 5);
    out.setRange(0, rawHeader.length, rawHeader);
    final bd = ByteData.sublistView(out);
    bd.setUint32(rawHeader.length, chunkIndex, Endian.big);
    out[rawHeader.length + 4] = isFinal ? 1 : 0;
    return out;
  }

  /// Parses & validates header without needing password (for fast pre-auth inspection).
  Future<FarmFeloArchiveHeader> readHeader(File archiveFile) async {
    final raf = await archiveFile.open(mode: FileMode.read);
    try {
      final length = await raf.length();
      if (length < _fixedHeaderSize) {
        throw const InvalidFormatException('File is too small to be a .farmfelo backup.');
      }
      final fixed = await raf.read(_fixedHeaderSize);
      for (var i = 0; i < 4; i++) {
        if (fixed[i] != magic[i]) {
          throw const InvalidFormatException('Invalid .farmfelo header magic bytes.');
        }
      }
      final bd = ByteData.sublistView(fixed);
      final formatVer = bd.getUint16(4, Endian.big);
      if (formatVer < 1 || formatVer > maxSupportedFormatVersion) {
        throw UnsupportedVersionException('Unsupported .farmfelo format version: $formatVer');
      }
      final flags = bd.getUint16(6, Endian.big);
      final kdfAlgo = fixed[8];
      if (kdfAlgo != 1) {
        throw UnsupportedVersionException('Unsupported KDF algorithm: $kdfAlgo');
      }
      final memKiB = bd.getUint32(9, Endian.big);
      final iters = bd.getUint16(13, Endian.big);
      final par = fixed[15];
      final cipherAlgo = fixed[16];
      if (cipherAlgo != 1) {
        throw UnsupportedVersionException('Unsupported cipher algorithm: $cipherAlgo');
      }
      final salt = Uint8List.sublistView(fixed, 17, 33);
      final noncePrefix = Uint8List.sublistView(fixed, 33, 41);
      final jsonLen = bd.getUint32(41, Endian.big);
      if (jsonLen > 65536 || _fixedHeaderSize + jsonLen > length) {
        throw const InvalidFormatException('Corrupted public header metadata length.');
      }
      final jsonBytes = await raf.read(jsonLen);
      final decoded = jsonDecode(utf8.decode(jsonBytes));
      if (decoded is! Map<String, Object?>) {
        throw const InvalidFormatException('Public header metadata must be a JSON object.');
      }
      final rawHeader = Uint8List(_fixedHeaderSize + jsonLen);
      rawHeader.setRange(0, _fixedHeaderSize, fixed);
      rawHeader.setRange(_fixedHeaderSize, rawHeader.length, jsonBytes);

      return FarmFeloArchiveHeader(
        formatVersion: formatVer,
        flags: flags,
        kdfMemoryKiB: memKiB,
        kdfIterations: iters,
        kdfParallelism: par,
        salt: Uint8List.fromList(salt),
        noncePrefix: Uint8List.fromList(noncePrefix),
        publicMetadata: decoded,
        rawHeaderBytes: rawHeader,
      );
    } finally {
      await raf.close();
    }
  }

  /// Streams [plaintextZipFile] into an encrypted `.farmfelo` file at [outputFile].
  /// Writes to a temp sibling file and renames atomically so interrupted writes never appear valid.
  Future<String> encryptFile({
    required File plaintextZipFile,
    required File outputFile,
    required String password,
    required Map<String, Object?> publicMetadata,
    bool includesKnowledge = false,
    void Function(double progress)? onProgress,
  }) async {
    if (password.length < 8) {
      throw ArgumentError('Backup password must be at least 8 characters.');
    }

    final salt = _randomBytes(16);
    final noncePrefix = _randomBytes(8);
    final metaBytes = Uint8List.fromList(utf8.encode(jsonEncode(publicMetadata)));

    final header = Uint8List(_fixedHeaderSize + metaBytes.length);
    header.setRange(0, 4, magic);
    final hbd = ByteData.sublistView(header);
    hbd.setUint16(4, currentFormatVersion, Endian.big);
    hbd.setUint16(6, 0x01 | (includesKnowledge ? 0x02 : 0x00), Endian.big);
    header[8] = 1; // Argon2id
    hbd.setUint32(9, kdfMemoryKiB, Endian.big);
    hbd.setUint16(13, kdfIterations, Endian.big);
    header[15] = kdfParallelism;
    header[16] = 1; // AES-256-GCM chunked
    header.setRange(17, 33, salt);
    header.setRange(33, 41, noncePrefix);
    hbd.setUint32(41, metaBytes.length, Endian.big);
    header.setRange(_fixedHeaderSize, header.length, metaBytes);

    final key = await _deriveKey(
      password: password,
      salt: salt,
      memoryKiB: kdfMemoryKiB,
      iterations: kdfIterations,
      parallelism: kdfParallelism,
    );
    final cipher = AesGcm.with256bits();

    final tempOut = File('${outputFile.path}.tmp_${DateTime.now().microsecondsSinceEpoch}');
    final inRaf = await plaintextZipFile.open(mode: FileMode.read);
    final outRaf = await tempOut.open(mode: FileMode.write);

    try {
      final totalLen = await inRaf.length();
      await outRaf.writeFrom(header);

      var offset = 0;
      var chunkIndex = 0;
      while (true) {
        final remaining = totalLen - offset;
        final toRead = remaining > chunkSizeBytes ? chunkSizeBytes : remaining;
        final plain = toRead > 0 ? await inRaf.read(toRead) : Uint8List(0);
        offset += plain.length;
        final isFinal = offset >= totalLen;

        final nonce = _chunkNonce(noncePrefix, chunkIndex);
        final aad = _chunkAad(header, chunkIndex, isFinal);
        final box = await cipher.encrypt(plain, secretKey: key, nonce: nonce, aad: aad);

        final chunkMeta = Uint8List(5);
        ByteData.sublistView(chunkMeta).setUint32(0, plain.length, Endian.big);
        chunkMeta[4] = isFinal ? 1 : 0;

        await outRaf.writeFrom(chunkMeta);
        await outRaf.writeFrom(box.cipherText);
        await outRaf.writeFrom(box.mac.bytes);

        chunkIndex++;
        onProgress?.call(totalLen == 0 ? 1.0 : offset / totalLen);
        if (isFinal) break;
      }

      await outRaf.flush();
      await outRaf.close();
      await inRaf.close();

      if (await outputFile.exists()) {
        await outputFile.delete();
      }
      await tempOut.rename(outputFile.path);
      return await sha256File(outputFile);
    } catch (_) {
      try {
        await outRaf.close();
      } catch (_) {}
      try {
        await inRaf.close();
      } catch (_) {}
      if (await tempOut.exists()) {
        await tempOut.delete();
      }
      rethrow;
    }
  }

  /// Authenticates and decrypts [encryptedArchiveFile] into [outputZipFile].
  /// Throws [AuthenticationFailedException] on wrong password, bit flips, or truncation.
  Future<FarmFeloArchiveHeader> decryptFile({
    required File encryptedArchiveFile,
    required File outputZipFile,
    required String password,
    void Function(double progress)? onProgress,
  }) async {
    final header = await readHeader(encryptedArchiveFile);
    final key = await _deriveKey(
      password: password,
      salt: header.salt,
      memoryKiB: header.kdfMemoryKiB,
      iterations: header.kdfIterations,
      parallelism: header.kdfParallelism,
    );
    final cipher = AesGcm.with256bits();

    final inRaf = await encryptedArchiveFile.open(mode: FileMode.read);
    final outRaf = await outputZipFile.open(mode: FileMode.write);
    try {
      final totalLen = await inRaf.length();
      await inRaf.setPosition(header.rawHeaderBytes.length);

      var chunkIndex = 0;
      var sawFinal = false;
      while (await inRaf.position() < totalLen) {
        final meta = await inRaf.read(5);
        if (meta.length < 5) {
          throw const AuthenticationFailedException('Truncated chunk header.');
        }
        final plainLen = ByteData.sublistView(meta).getUint32(0, Endian.big);
        final isFinal = meta[4] == 1;
        if (plainLen > 16 * 1024 * 1024) {
          throw const InvalidFormatException('Unexpected chunk size exceeding safety ceiling.');
        }
        final cipherBytes = await inRaf.read(plainLen);
        final macBytes = await inRaf.read(_gcmTagBytes);
        if (cipherBytes.length != plainLen || macBytes.length != _gcmTagBytes) {
          throw const AuthenticationFailedException('Truncated encrypted payload or MAC tag.');
        }

        final nonce = _chunkNonce(header.noncePrefix, chunkIndex);
        final aad = _chunkAad(header.rawHeaderBytes, chunkIndex, isFinal);
        final box = SecretBox(cipherBytes, nonce: nonce, mac: Mac(macBytes));

        try {
          final plain = await cipher.decrypt(box, secretKey: key, aad: aad);
          if (plain.isNotEmpty) {
            await outRaf.writeFrom(plain);
          }
        } on SecretBoxAuthenticationError {
          throw const AuthenticationFailedException('Incorrect backup password or tampered archive.');
        }

        chunkIndex++;
        final pos = await inRaf.position();
        onProgress?.call(pos / totalLen);
        if (isFinal) {
          sawFinal = true;
          if (pos != totalLen) {
            throw const AuthenticationFailedException('Trailing unauthenticated bytes detected after final chunk.');
          }
          break;
        }
      }

      if (!sawFinal) {
        throw const AuthenticationFailedException('Archive truncated before authenticated final chunk.');
      }
      await outRaf.flush();
      return header;
    } catch (_) {
      try {
        await outRaf.close();
      } catch (_) {}
      if (await outputZipFile.exists()) {
        await outputZipFile.delete();
      }
      rethrow;
    } finally {
      try {
        await outRaf.close();
      } catch (_) {}
      try {
        await inRaf.close();
      } catch (_) {}
    }
  }

  /// Safely extracts a ZIP archive into [targetDir], strictly blocking ZIP Slip path traversal.
  static Future<List<String>> safeExtractZip({
    required File zipFile,
    required Directory targetDir,
  }) async {
    final canonicalRoot = p.canonicalize(targetDir.path);
    final extracted = <String>[];
    final inputStream = InputFileStream(zipFile.path);
    try {
      final archive = ZipDecoder().decodeStream(inputStream);
      for (final entry in archive.files) {
        final rawName = entry.name.replaceAll('\\', '/');
        if (rawName.startsWith('/') ||
            rawName.contains('..') ||
            RegExp(r'^[A-Za-z]:').hasMatch(rawName)) {
          throw PathTraversalException('Blocked unsafe archive entry path: $rawName');
        }
        final destPath = p.canonicalize(p.join(canonicalRoot, rawName));
        if (!p.isWithin(canonicalRoot, destPath) && destPath != canonicalRoot) {
          throw PathTraversalException('Archive entry escapes staging directory: $rawName');
        }
        if (entry.isFile) {
          final outFile = File(destPath);
          await outFile.parent.create(recursive: true);
          final outStream = OutputFileStream(outFile.path);
          try {
            entry.writeContent(outStream);
          } finally {
            await outStream.close();
          }
          extracted.add(rawName);
        } else {
          await Directory(destPath).create(recursive: true);
        }
      }
    } finally {
      await inputStream.close();
    }
    return extracted;
  }

  /// Computes lowercase hex SHA-256 checksum by streaming file chunks.
  static Future<String> sha256File(File file) async {
    final digest = await crypto.sha256.bind(file.openRead()).first;
    return digest.toString();
  }
}
