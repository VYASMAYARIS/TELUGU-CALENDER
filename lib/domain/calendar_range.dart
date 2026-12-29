/// The fixed date range covered by the bundled dataset.
library;

import '../core/ist.dart';

typedef YearMonth = ({int year, int month});

abstract final class CalendarRange {
  /// First civil date with data.
  static final DateTime first = DateTime.utc(2026, 12, 1);

  /// Last civil date with data.
  static final DateTime last = DateTime.utc(2028, 1, 31);

  /// Total days covered (427).
  static int get totalDays => civilDaysBetween(first, last) + 1;

  /// The 14 months 2026-12 .. 2028-01, in order.
  static final List<YearMonth> months = List<YearMonth>.unmodifiable(
    List<YearMonth>.generate(14, (int i) {
      final DateTime d = DateTime.utc(2026, 12 + i);
      return (year: d.year, month: d.month);
    }),
  );

  /// Index into [months], or -1 when outside the range.
  static int monthIndexOf(int year, int month) =>
      months.indexWhere((YearMonth m) => m.year == year && m.month == month);

  static bool containsMonth(int year, int month) =>
      monthIndexOf(year, month) >= 0;

  /// Whether the civil date of [d] is within [first]..[last].
  static bool contains(DateTime d) {
    final DateTime c = civilDate(d);
    return !c.isBefore(first) && !c.isAfter(last);
  }

  /// The civil date of [d] clamped into the range.
  static ({DateTime date, bool clamped}) clamp(DateTime d) {
    final DateTime c = civilDate(d);
    if (c.isBefore(first)) return (date: first, clamped: true);
    if (c.isAfter(last)) return (date: last, clamped: true);
    return (date: c, clamped: false);
  }

  static int daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  /// Sunday-first month grid: leading/trailing nulls, length 35 or 42.
  static List<DateTime?> monthGrid(int year, int month) {
    final int lead = DateTime.utc(year, month).weekday % 7;
    final int n = daysInMonth(year, month);
    final int cells = lead + n <= 35 ? 35 : 42;
    return List<DateTime?>.generate(cells, (int i) {
      final int day = i - lead + 1;
      return day >= 1 && day <= n ? DateTime.utc(year, month, day) : null;
    }, growable: false);
  }
}
