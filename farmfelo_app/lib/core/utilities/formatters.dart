import 'package:uuid/uuid.dart';

/// Immutable exact integer money value object in **poisha** (`1 BDT = 100 poisha`).
/// NEVER uses floating-point arithmetic for monetary storage or accounting math.
final class MoneyPoisha implements Comparable<MoneyPoisha> {
  const MoneyPoisha(this.poisha);

  factory MoneyPoisha.fromTaka(num taka) => MoneyPoisha((taka * 100).round());

  factory MoneyPoisha.fromBdtString(String input) {
    final normalized = FarmFeloFormatters.toAsciiDigits(input).replaceAll(',', '').trim();
    if (normalized.isEmpty) return const MoneyPoisha(0);
    final neg = normalized.startsWith('-');
    final clean = neg ? normalized.substring(1) : normalized;
    final parts = clean.split('.');
    final whole = int.parse(parts[0].isEmpty ? '0' : parts[0]);
    var frac = 0;
    if (parts.length > 1 && parts[1].isNotEmpty) {
      final f = parts[1].length >= 2 ? parts[1].substring(0, 2) : '${parts[1]}0';
      frac = int.parse(f);
    }
    final total = whole * 100 + frac;
    return MoneyPoisha(neg ? -total : total);
  }

  final int poisha;

  MoneyPoisha operator +(MoneyPoisha other) => MoneyPoisha(poisha + other.poisha);
  MoneyPoisha operator -(MoneyPoisha other) => MoneyPoisha(poisha - other.poisha);
  MoneyPoisha operator -() => MoneyPoisha(-poisha);

  @override
  int compareTo(MoneyPoisha other) => poisha.compareTo(other.poisha);

  @override
  bool operator ==(Object other) => other is MoneyPoisha && other.poisha == poisha;

  @override
  int get hashCode => poisha.hashCode;
}

/// Centralized Bangla-first regional formatting, South Asian lakh/crore grouping,
/// configurable Bangla numerals, UTC <-> Asia/Dhaka display, and portable UUIDv7 IDs.
final class FarmFeloFormatters {
  static const Uuid _uuid = Uuid();
  static const List<String> _bnDigits = <String>['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  static const List<String> _bnMonths = <String>[
    'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
    'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
  ];
  static const List<String> _enMonths = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Time-ordered portable RFC-9562 UUIDv7 (cross-platform Windows & Android safe).
  static String newId() => _uuid.v7();

  static String nowUtcIso() => DateTime.now().toUtc().toIso8601String();

  static String todayDateIso() {
    final dhaka = DateTime.now().toUtc().add(const Duration(hours: 6));
    return '${dhaka.year.toString().padLeft(4, '0')}-'
        '${dhaka.month.toString().padLeft(2, '0')}-'
        '${dhaka.day.toString().padLeft(2, '0')}';
  }

  static String todayIsoDate() => todayDateIso();

  static String digits(String input, {required bool bangla}) =>
      bangla ? toBanglaDigits(input) : input;

  static String toBanglaDigits(String input) {
    final buf = StringBuffer();
    for (final code in input.codeUnits) {
      if (code >= 48 && code <= 57) {
        buf.write(_bnDigits[code - 48]);
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  static String toAsciiDigits(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x09E6 && rune <= 0x09EF) {
        buf.writeCharCode(48 + (rune - 0x09E6));
      } else {
        buf.writeCharCode(rune);
      }
    }
    return buf.toString();
  }

  static String formatSouthAsianInt(int value) {
    final neg = value < 0;
    final digitsStr = value.abs().toString();
    if (digitsStr.length <= 3) return neg ? '-$digitsStr' : digitsStr;
    final last3 = digitsStr.substring(digitsStr.length - 3);
    final prefix = digitsStr.substring(0, digitsStr.length - 3);
    final buf = StringBuffer();
    for (var i = 0; i < prefix.length; i++) {
      if (i > 0 && (prefix.length - i) % 2 == 0) {
        buf.write(',');
      }
      buf.write(prefix[i]);
    }
    return '${neg ? '-' : ''}$buf,$last3';
  }

  /// Formats integer poisha as South Asian BDT (`৳ ১,৪৮,৫০০.৫০` or `৳ 1,48,500.50`).
  static String formatBdt(
    int poisha, {
    bool banglaDigits = true,
    bool? isBangla,
    bool? useBanglaNumerals,
    bool showPoisha = true,
  }) {
    final neg = poisha < 0;
    final abs = poisha.abs();
    final whole = abs ~/ 100;
    final frac = abs % 100;
    final grouped = formatSouthAsianInt(whole);
    final raw = showPoisha
        ? '${neg ? '-' : ''}৳ $grouped.${frac.toString().padLeft(2, '0')}'
        : '${neg ? '-' : ''}৳ $grouped';
    final useBn = (isBangla != null && useBanglaNumerals != null)
        ? (isBangla && useBanglaNumerals)
        : banglaDigits;
    return useBn ? toBanglaDigits(raw) : raw;
  }

  static String formatNumber(
    num value, {
    bool isBangla = true,
    bool useBanglaNumerals = true,
    int decimals = 0,
  }) {
    final str = decimals == 0
        ? formatSouthAsianInt(value.round())
        : '${formatSouthAsianInt(value.truncate())}.${value.abs().toStringAsFixed(decimals).split('.')[1]}';
    return (isBangla && useBanglaNumerals) ? toBanglaDigits(str) : str;
  }

  static String formatKgFromGrams(
    int grams, {
    bool banglaDigits = true,
    bool isBangla = true,
  }) {
    return formatWeightFromGrams(grams, isBangla: isBangla, useBanglaNumerals: banglaDigits);
  }

  static String formatWeightFromGrams(
    int grams, {
    bool isBangla = true,
    bool useBanglaNumerals = true,
  }) {
    if (grams >= 1000) {
      final kg = grams / 1000.0;
      final s = formatNumber(kg, isBangla: isBangla, useBanglaNumerals: useBanglaNumerals, decimals: kg % 1 == 0 ? 0 : 1);
      return isBangla ? '$s কেজি' : '$s kg';
    }
    final s = formatNumber(grams, isBangla: isBangla, useBanglaNumerals: useBanglaNumerals);
    return isBangla ? '$s গ্রাম' : '$s g';
  }

  static String formatLitersFromMl(
    int ml, {
    bool banglaDigits = true,
    bool isBangla = true,
    bool? useBanglaNumerals,
  }) {
    final useBn = useBanglaNumerals ?? banglaDigits;
    if (ml >= 1000) {
      final l = ml / 1000.0;
      final s = formatNumber(l, isBangla: isBangla, useBanglaNumerals: useBn, decimals: 1);
      return isBangla ? '$s লি.' : '$s L';
    }
    final s = formatNumber(ml, isBangla: isBangla, useBanglaNumerals: useBn);
    return isBangla ? '$s মিলি' : '$s ml';
  }

  static String formatCalendarDate(
    String isoDate, {
    bool isBangla = true,
    bool useBanglaNumerals = true,
  }) {
    final parts = isoDate.split('T').first.split('-');
    if (parts.length != 3) return isoDate;
    final y = int.tryParse(parts[0]) ?? 2026;
    final m = (int.tryParse(parts[1]) ?? 1).clamp(1, 12);
    final d = int.tryParse(parts[2]) ?? 1;
    final raw = isBangla ? '$d ${_bnMonths[m - 1]} $y' : '$d ${_enMonths[m - 1]} $y';
    return (isBangla && useBanglaNumerals) ? toBanglaDigits(raw) : raw;
  }

  static String formatUtcToDhaka(
    String utcIso, {
    bool isBangla = true,
    bool useBanglaNumerals = true,
  }) {
    final parsed = DateTime.tryParse(utcIso);
    if (parsed == null) return utcIso;
    final dhaka = parsed.toUtc().add(const Duration(hours: 6));
    final dateStr = formatCalendarDate(
      '${dhaka.year}-${dhaka.month.toString().padLeft(2, '0')}-${dhaka.day.toString().padLeft(2, '0')}',
      isBangla: isBangla,
      useBanglaNumerals: useBanglaNumerals,
    );
    final hh = dhaka.hour.toString().padLeft(2, '0');
    final mm = dhaka.minute.toString().padLeft(2, '0');
    final timeRaw = '$hh:$mm';
    final timeStr = (isBangla && useBanglaNumerals) ? toBanglaDigits(timeRaw) : timeRaw;
    return '$dateStr • $timeStr';
  }
}
