import 'package:flutter/material.dart';

/// Lightweight Indonesian date/time formatter without requiring async intl
/// locale initialization.
class DateFormatter {
  static const List<String> _monthsId = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// e.g. `28 Des 2026`
  static String formatDateId(DateTime dt) {
    return '${_two(dt.day)} ${_monthsId[dt.month - 1]} ${dt.year}';
  }

  /// e.g. `28 Des 2026, 15:05`
  static String formatDateTimeId(DateTime dt) {
    return '${formatDateId(dt)}, ${_two(dt.hour)}:${_two(dt.minute)}';
  }

  /// e.g. `Hari Ini · 28 Des 2026`, `Kemarin · 27 Des 2026`, or `25 Des 2026`
  static String formatDayHeaderId(DateTime date, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;

    final formatted = formatDateId(date);
    if (diffDays == 0) return 'Hari Ini · $formatted';
    if (diffDays == 1) return 'Kemarin · $formatted';
    return formatted;
  }

  /// e.g. `25 Des - 28 Des` or `28 Des 2026`
  static String formatDateRangeShort(DateTimeRange range) {
    final s = range.start;
    final e = range.end;
    if (s.year == e.year && s.month == e.month && s.day == e.day) {
      return formatDateId(s);
    }
    if (s.year == e.year) {
      return '${_two(s.day)} ${_monthsId[s.month - 1]} - '
          '${_two(e.day)} ${_monthsId[e.month - 1]}';
    }
    return '${formatDateId(s)} - ${formatDateId(e)}';
  }
}
