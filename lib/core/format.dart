import 'dart:math' as math;

import 'package:intl/intl.dart';

import 'package:uangku_mobile/models.dart';

import 'i18n.dart';

List<String> get monthNames => AppLocale.monthNames;

List<String> get monthShortNames => AppLocale.monthShortNames;

List<String> get dayShortNames => AppLocale.dayShortNames;

final NumberFormat _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);
final NumberFormat _decimal = NumberFormat.decimalPattern('id_ID');

String pad2(int value) => value.toString().padLeft(2, '0');

String monthKey(DateTime date) => '${date.year}-${pad2(date.month)}';

String todayString() => DateTime.now().toIso8601String().substring(0, 10);

String monthLabel(String month) {
  final parts = month.split('-');
  if (parts.length != 2) return month;
  final year = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (year == null || m == null || m < 1 || m > 12) return month;
  return '${monthNames[m - 1]} $year';
}

String shortMonthLabel(String month) {
  final parts = month.split('-');
  if (parts.length != 2) return month;
  final m = int.tryParse(parts[1]);
  if (m == null || m < 1 || m > 12) return month;
  return monthShortNames[m - 1];
}

String rupiah(int amount) => _rupiah.format(amount);

String decimalNumber(int amount) => _decimal.format(amount);

String litersText(double value) {
  final rounded = (value * 100).round() / 100;
  if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
  return rounded
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String dateLabel(String date) {
  final parsed = DateTime.tryParse(date);
  if (parsed == null) return date;
  return '${parsed.day} ${monthShortNames[parsed.month - 1]} ${parsed.year}';
}

String weekdayLabel(String date) {
  final parsed = DateTime.tryParse(date);
  if (parsed == null) return '';
  return dayShortNames[(parsed.weekday - 1).clamp(0, 6)];
}

class PeriodBounds {
  final DateTime start;
  final DateTime end;

  const PeriodBounds(this.start, this.end);

  String get startString => _ymd(start);
  String get endString => _ymd(end);
}

String _ymd(DateTime date) => '${date.year}-${pad2(date.month)}-${pad2(date.day)}';

int _lastDayOfMonth(int year, int month) => DateTime(year, month + 1, 0).day;

PeriodBounds periodBounds(String month, int startDay) {
  final parts = month.split('-');
  final year = int.tryParse(parts.first) ?? DateTime.now().year;
  final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 1) : 1;
  final day = startDay.clamp(1, 31);

  final last = _lastDayOfMonth(year, m);
  final start = DateTime(year, m, math.min(day, last));
  final nextMonth = DateTime(year, m + 1, 1);
  final nextLast = _lastDayOfMonth(nextMonth.year, nextMonth.month);
  final nextStart = DateTime(nextMonth.year, nextMonth.month, math.min(day, nextLast));
  final end = nextStart.subtract(const Duration(days: 1));
  return PeriodBounds(start, end);
}

String periodKeyForDate(String date, int startDay) {
  final parsed = DateTime.tryParse(date);
  if (parsed == null) return DateTime.now().toIso8601String().substring(0, 7);
  final day = startDay.clamp(1, 31);
  final last = _lastDayOfMonth(parsed.year, parsed.month);
  final start = DateTime(parsed.year, parsed.month, math.min(day, last));
  if (!parsed.isBefore(start)) return monthKey(parsed);
  final previous = DateTime(parsed.year, parsed.month - 1, 1);
  return monthKey(previous);
}

String currentPeriod(int startDay) => periodKeyForDate(todayString(), startDay);

String periodRangeLabel(String month, int startDay) {
  final bounds = periodBounds(month, startDay);
  final last = _lastDayOfMonth(bounds.start.year, bounds.start.month);
  final isFullMonth = bounds.start.day == 1 && bounds.end.day == last;
  if (isFullMonth) return monthLabel(month);
  final startText = '${bounds.start.day} ${monthShortNames[bounds.start.month - 1]}';
  final endYear = bounds.end.year != bounds.start.year ? ' ${bounds.end.year}' : '';
  return '$startText – ${bounds.end.day} ${monthShortNames[bounds.end.month - 1]}$endYear';
}

List<String> recentMonths(int count, {String? endMonth}) {
  final parts = (endMonth ?? DateTime.now().toIso8601String().substring(0, 7)).split('-');
  final year = int.tryParse(parts[0]) ?? DateTime.now().year;
  final month = int.tryParse(parts[1]) ?? DateTime.now().month;
  final result = <String>[];
  for (var i = count - 1; i >= 0; i--) {
    final date = DateTime(year, month - i, 1);
    result.add(monthKey(date));
  }
  return result;
}

String shiftDate(String date, int days) {
  final parsed = DateTime.tryParse(date);
  if (parsed == null) return date;
  return _ymd(parsed.add(Duration(days: days)));
}

List<WeekDay> buildWeekDays(Map<String, int> byDate) {
  final today = todayString();
  final start = shiftDate(today, -6);
  final days = <WeekDay>[];
  for (var i = 0; i < 7; i++) {
    final date = shiftDate(start, i);
    days.add(WeekDay(date, weekdayLabel(date), byDate[date] ?? 0));
  }
  return days;
}

String formatTime(String value) {
  if (value.isEmpty) return '';
  return value.length >= 5 ? value.substring(0, 5) : value;
}

String nowTime() {
  final now = DateTime.now();
  return '${pad2(now.hour)}:${pad2(now.minute)}';
}
