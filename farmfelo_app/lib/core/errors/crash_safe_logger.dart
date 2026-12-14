import 'dart:developer' as dev;

/// Centralized logger that scrubs passwords, PINs, encryption keys, `PRAGMA key`,
/// and Bangladesh phone numbers before emitting any diagnostic output.
final class CrashSafeLogger {
  static final List<RegExp> _secretPatterns = <RegExp>[
    RegExp(r"PRAGMA\s+key\s*=\s*'[^']*'", caseSensitive: false),
    RegExp(r'(password|passphrase|pin|secret|key|token)\s*[:=]\s*[^\s,;]+', caseSensitive: false),
    RegExp(r'\b01[3-9]\d{8}\b'), // Bangladesh mobile numbers
  ];

  static final List<String> _ringBuffer = <String>[];

  static String redact(String message) {
    var out = message;
    for (final rx in _secretPatterns) {
      out = out.replaceAll(rx, '[REDACTED]');
    }
    return out;
  }

  static void info(String tagOrMessage, [String? message]) =>
      message == null ? _emit('INFO', 'App', tagOrMessage) : _emit('INFO', tagOrMessage, message);
  static void warn(String tagOrMessage, [String? message]) =>
      message == null ? _emit('WARN', 'App', tagOrMessage) : _emit('WARN', tagOrMessage, message);
  static void error(String tagOrMessage, [String? message, Object? err]) {
    final tag = message == null ? 'App' : tagOrMessage;
    final msg = message ?? tagOrMessage;
    final combined = err == null ? msg : '$msg | err=${redact(err.toString())}';
    _emit('ERROR', tag, combined);
  }

  static void _emit(String level, String tag, String message) {
    final safe = redact(message);
    final line = '${DateTime.now().toUtc().toIso8601String()} [$level][$tag] $safe';
    _ringBuffer.add(line);
    if (_ringBuffer.length > 200) {
      _ringBuffer.removeAt(0);
    }
    dev.log(safe, name: 'FarmFelo.$tag');
  }

  static List<String> recentSafeLogs() => List<String>.unmodifiable(_ringBuffer);
}
