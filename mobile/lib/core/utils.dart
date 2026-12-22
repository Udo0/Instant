import 'package:flutter/widgets.dart' show TextDirection;
import 'package:intl/intl.dart' hide TextDirection;

/// Sortable, locale-independent key used as the slot/booking date.
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDateKey(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// Minutes since midnight -> "6:30 PM" / "٦:٣٠ م" style (Latin digits, Arabic suffix).
String fmtTime(int minutes, bool ar) {
  final h = (minutes ~/ 60) % 24; // 24:00 -> 12:00 AM
  final m = minutes % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  final suffix = h < 12 ? (ar ? 'ص' : 'AM') : (ar ? 'م' : 'PM');
  return '$h12:${m.toString().padLeft(2, '0')} $suffix';
}

String fmtDate(DateTime d, String lang) => DateFormat('EEE d MMM', lang).format(d);

String fmtPrice(num value, bool ar) {
  final text = value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  return '$text ${ar ? 'ج.م' : 'EGP'}';
}

/// 20 -> "20%", 12.5 -> "12.5%".
String fmtPercent(num v) => '${v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1)}%';

int nowMinutes() {
  final n = DateTime.now();
  return n.hour * 60 + n.minute;
}

// ── Arabic text helpers ────────────────────────────────────────────

const _easternDigits = '٠١٢٣٤٥٦٧٨٩';
const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

/// ٠١٢٣ / ۰۱۲۳ -> 0123. Arabic keyboards type Eastern digits by default.
String toLatinDigits(String input) {
  final b = StringBuffer();
  for (final ch in input.split('')) {
    var i = _easternDigits.indexOf(ch);
    if (i < 0) i = _persianDigits.indexOf(ch);
    b.write(i >= 0 ? '$i' : (ch == '٫' ? '.' : ch));
  }
  return b.toString();
}

final _tashkeel = RegExp('[ً-ْٰـ]'); // harakat + tatweel

/// Loose form used for searching, so "الاناقه" finds "الأناقة":
/// lower-case, no harakat/tatweel, unified alef / taa marbuta / yaa, Latin digits.
String normalizeForSearch(String input) => toLatinDigits(input)
    .toLowerCase()
    .replaceAll(_tashkeel, '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll('ئ', 'ي')
    .replaceAll('ؤ', 'و')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

final _rtlChar = RegExp('[֐-ࣿיִ-﷿ﹰ-﻿]');
final _ltrChar = RegExp('[A-Za-zÀ-ɏ]');

/// Direction of the first "strong" letter, or null if there is none yet
/// (empty, digits, symbols) so the field keeps the app's direction.
TextDirection? detectTextDirection(String text) {
  for (final ch in text.split('')) {
    if (_rtlChar.hasMatch(ch)) return TextDirection.rtl;
    if (_ltrChar.hasMatch(ch)) return TextDirection.ltr;
  }
  return null;
}

/// Name of a [DateTime.weekday] (1 = Monday … 7 = Sunday) in [lang].
/// 1 Jan 2024 was a Monday, so day N of that week has weekday N.
String weekdayName(int weekday, String lang, {bool short = false}) =>
    DateFormat(short ? 'E' : 'EEEE', lang).format(DateTime(2024, 1, weekday));

/// Picks the text for the current language, falling back to the other one
/// when that translation is missing.
String pickLang(bool ar, String arText, String enText) {
  if (ar) return arText.isNotEmpty ? arText : enText;
  return enText.isNotEmpty ? enText : arText;
}
