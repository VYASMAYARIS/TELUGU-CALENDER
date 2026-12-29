/// IST (Asia/Kolkata, UTC+05:30) wall-clock time model.
///
/// Every instant in the app is an IST wall-clock value stored in a
/// [DateTime] created with [DateTime.utc] whose *fields* are the IST
/// fields. Such values are never converted to device local time, so the
/// calendar shows Hyderabad times regardless of the phone's time zone.
/// Civil dates are `DateTime.utc(y, m, d)` (midnight, IST fields).
library;

/// A source of "now" as an IST wall-clock [DateTime] (utc-flagged).
typedef Clock = DateTime Function();

const Duration _istOffset = Duration(hours: 5, minutes: 30);

/// Current IST wall clock. [nowUtc] (any [DateTime]; converted with
/// `toUtc()`) is injectable for tests.
DateTime istNow([DateTime? nowUtc]) {
  final DateTime u = (nowUtc ?? DateTime.now()).toUtc();
  return u.add(_istOffset);
}

/// Default [Clock]: [istNow] at the moment of the call.
DateTime systemClock() => istNow();

final RegExp _istPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$');

/// Parses a strict IST wall-clock string `YYYY-MM-DDTHH:MM`.
///
/// Throws [FormatException] for any other shape or an impossible value
/// (e.g. month 13, 31 February, hour 24).
DateTime parseIst(String s) {
  final RegExpMatch? m = _istPattern.firstMatch(s);
  if (m == null) {
    throw FormatException('Expected YYYY-MM-DDTHH:MM', s);
  }
  final int y = int.parse(m.group(1)!);
  final int mo = int.parse(m.group(2)!);
  final int d = int.parse(m.group(3)!);
  final int h = int.parse(m.group(4)!);
  final int mi = int.parse(m.group(5)!);
  final DateTime t = DateTime.utc(y, mo, d, h, mi);
  if (t.year != y || t.month != mo || t.day != d || h > 23 || mi > 59) {
    throw FormatException('Invalid date/time value', s);
  }
  return t;
}

final RegExp _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Parses a strict civil date `YYYY-MM-DD` into `DateTime.utc(y, m, d)`.
/// Throws [FormatException] otherwise.
DateTime parseCivilDate(String s) {
  final RegExpMatch? m = _datePattern.firstMatch(s);
  if (m == null) {
    throw FormatException('Expected YYYY-MM-DD', s);
  }
  final int y = int.parse(m.group(1)!);
  final int mo = int.parse(m.group(2)!);
  final int d = int.parse(m.group(3)!);
  final DateTime t = DateTime.utc(y, mo, d);
  if (t.year != y || t.month != mo || t.day != d) {
    throw FormatException('Invalid date value', s);
  }
  return t;
}

/// The civil date (IST fields, midnight, utc-flagged) of wall-clock [t].
DateTime civilDate(DateTime t) => DateTime.utc(t.year, t.month, t.day);

/// Whether [a] and [b] fall on the same civil date (field comparison).
bool sameCivilDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Whole civil days from [from] to [to] (negative if [to] is earlier).
/// Uses field-based UTC dates, so it is immune to DST.
int civilDaysBetween(DateTime from, DateTime to) =>
    civilDate(to).difference(civilDate(from)).inDays;

/// The civil date [days] after (or before, if negative) the civil date of [d].
DateTime addCivilDays(DateTime d, int days) =>
    DateTime.utc(d.year, d.month, d.day + days);

/// `YYYY-MM-DD` for a civil date.
String formatCivilDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
