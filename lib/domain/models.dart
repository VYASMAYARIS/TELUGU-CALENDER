/// Immutable domain model for the bundled Panchangam dataset.
///
/// All instants are IST wall-clock values (see `core/ist.dart`): utc-flagged
/// [DateTime]s whose fields are the IST fields. Civil dates are
/// `DateTime.utc(y, m, d)`.
library;

import 'package:flutter/foundation.dart';

import '../core/ist.dart';

/// A half-open IST wall-clock interval `[start, end)`.
@immutable
class TimeWindow {
  const TimeWindow(this.start, this.end);

  final DateTime start;
  final DateTime end;

  Duration get duration => end.difference(start);

  /// True when `start <= t < end`.
  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  /// True when the two windows share any instant.
  bool overlaps(TimeWindow other) =>
      start.isBefore(other.end) && other.start.isBefore(end);

  @override
  bool operator ==(Object other) =>
      other is TimeWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'TimeWindow($start, $end)';
}

/// One Panchangam element (tithi, nakshatra, yoga, karana or rashi) with its
/// absolute IST start and end. Karana indices are raw 0..59.
@immutable
class Span {
  const Span(this.index, this.start, this.end);

  final int index;
  final DateTime start;
  final DateTime end;

  TimeWindow get window => TimeWindow(start, end);

  Duration get duration => end.difference(start);

  /// True when `start <= t < end`.
  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  @override
  bool operator ==(Object other) =>
      other is Span &&
      other.index == index &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(index, start, end);

  @override
  String toString() => 'Span($index, $start, $end)';
}

/// Lunar month kind. `adhika` = intercalary month, `nija` = the regular
/// month that follows an adhika month of the same name.
enum MasaKind {
  normal('normal'),
  adhika('adhika'),
  nija('nija');

  const MasaKind(this.wire);

  /// Value used in the JSON dataset.
  final String wire;

  /// Returns null for an unknown wire value.
  static MasaKind? tryParse(String s) {
    for (final MasaKind k in values) {
      if (k.wire == s) return k;
    }
    return null;
  }
}

/// Holiday / festival region scope.
enum Region {
  telangana('TG'),
  andhraPradesh('AP'),
  india('IN');

  const Region(this.code);

  /// `TG`, `AP` or `IN` as used in the dataset.
  final String code;

  static Region? tryParse(String s) {
    for (final Region r in values) {
      if (r.code == s) return r;
    }
    return null;
  }
}

enum HolidayKind {
  general('general'),
  optional('optional');

  const HolidayKind(this.wire);

  final String wire;

  static HolidayKind? tryParse(String s) {
    for (final HolidayKind k in values) {
      if (k.wire == s) return k;
    }
    return null;
  }
}

/// A government holiday attached to a specific civil date (day records).
@immutable
class Holiday {
  const Holiday({
    required this.te,
    required this.en,
    required this.scope,
    required this.kind,
    required this.moonSighting,
    required this.source,
  });

  final String te;
  final String en;
  final Region scope;
  final HolidayKind kind;

  /// The date depends on moon sighting and may shift by a day.
  final bool moonSighting;

  /// Government order citation.
  final String source;

  bool get isGeneral => kind == HolidayKind.general;

  @override
  bool operator ==(Object other) =>
      other is Holiday &&
      other.te == te &&
      other.en == en &&
      other.scope == scope &&
      other.kind == kind &&
      other.moonSighting == moonSighting &&
      other.source == source;

  @override
  int get hashCode => Object.hash(te, en, scope, kind, moonSighting, source);
}

/// A holiday listed on a festival catalogue entry.
@immutable
class FestivalHoliday {
  const FestivalHoliday({
    required this.date,
    required this.scope,
    required this.kind,
  });

  /// Civil date.
  final DateTime date;
  final Region scope;
  final HolidayKind kind;

  @override
  bool operator ==(Object other) =>
      other is FestivalHoliday &&
      other.date == date &&
      other.scope == scope &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(date, scope, kind);
}

/// Festival ids that mark full and new moon days in [PanchangDay.festivalIds].
const String kPournamiId = 'pournami';
const String kAmavasyaId = 'amavasya';

/// One civil date's Panchangam. The Panchangam day runs from [sunrise] to
/// the next sunrise; element lists contain every element overlapping that
/// window, in order, the first one containing [sunrise].
@immutable
class PanchangDay {
  const PanchangDay({
    required this.date,
    required this.vara,
    required this.sunrise,
    required this.sunset,
    required this.moonrise,
    required this.moonset,
    required this.samvatsara,
    required this.ayana,
    required this.ritu,
    required this.masa,
    required this.masaKind,
    required this.paksha,
    required this.tithi,
    required this.nakshatra,
    required this.yoga,
    required this.karana,
    required this.rashi,
    required this.rahu,
    required this.yamaganda,
    required this.gulika,
    required this.brahma,
    required this.abhijit,
    required this.durmuhurtham,
    required this.varjyam,
    required this.amrita,
    required this.festivalIds,
    required this.holidays,
  });

  /// Civil date, `DateTime.utc(y, m, d)`.
  final DateTime date;

  /// Weekday, 0 = Sunday .. 6 = Saturday.
  final int vara;
  final DateTime sunrise;
  final DateTime sunset;

  /// Null when the Moon does not rise / set on this civil date.
  final DateTime? moonrise;
  final DateTime? moonset;

  /// 0..59, 0 = Prabhava.
  final int samvatsara;

  /// 0 = Uttarayana, 1 = Dakshinayana.
  final int ayana;

  /// 0..5, 0 = Vasanta.
  final int ritu;

  /// 0..11, 0 = Chaitra.
  final int masa;
  final MasaKind masaKind;

  /// 0 = Shukla, 1 = Bahula (Krishna), at sunrise.
  final int paksha;

  final List<Span> tithi;
  final List<Span> nakshatra;
  final List<Span> yoga;

  /// Raw karana indices 0..59 (see `Te.karana`).
  final List<Span> karana;

  /// Moon's sidereal sign.
  final List<Span> rashi;

  final TimeWindow rahu;
  final TimeWindow yamaganda;
  final TimeWindow gulika;
  final TimeWindow brahma;

  /// Null on Wednesdays (convention: not prescribed).
  final TimeWindow? abhijit;
  final List<TimeWindow> durmuhurtham;
  final List<TimeWindow> varjyam;
  final List<TimeWindow> amrita;

  /// Festival catalogue ids, named festivals first, then monthly observances.
  final List<String> festivalIds;
  final List<Holiday> holidays;

  Span get tithiAtSunrise => tithi.first;
  Span get nakshatraAtSunrise => nakshatra.first;
  Span get yogaAtSunrise => yoga.first;
  Span get karanaAtSunrise => karana.first;
  Span get rashiAtSunrise => rashi.first;

  bool get isSunday => vara == 0;
  bool get isPournami => festivalIds.contains(kPournamiId);
  bool get isAmavasya => festivalIds.contains(kAmavasyaId);
  bool get hasFestival => festivalIds.isNotEmpty;

  /// Any general (non-optional) government holiday in any scope.
  bool get isGeneralHoliday => holidays.any((Holiday h) => h.isGeneral);

  /// General holiday in the given scope.
  bool isGeneralHolidayIn(Region scope) =>
      holidays.any((Holiday h) => h.isGeneral && h.scope == scope);

  DateTime get nextCivilDate => addCivilDays(date, 1);

  TimeWindow get daylight => TimeWindow(sunrise, sunset);

  /// The element of [spans] in force at [t], or null if [t] is outside the
  /// listed spans.
  static Span? spanAt(List<Span> spans, DateTime t) {
    for (final Span s in spans) {
      if (s.contains(t)) return s;
    }
    return null;
  }

  @override
  String toString() => 'PanchangDay(${formatCivilDate(date)})';
}

enum FestivalType {
  festival('festival'),
  regional('regional'),
  observance('observance'),
  monthly('monthly'),
  holiday('holiday');

  const FestivalType(this.wire);

  final String wire;

  static FestivalType? tryParse(String s) {
    for (final FestivalType t in values) {
      if (t.wire == s) return t;
    }
    return null;
  }
}

/// A festival catalogue entry with every computed date in the dataset range.
@immutable
class Festival {
  const Festival({
    required this.id,
    required this.te,
    required this.en,
    required this.aliases,
    required this.type,
    required this.region,
    required this.art,
    required this.desc,
    required this.sig,
    required this.dates,
    required this.ruleText,
    required this.needsReview,
    required this.holidays,
    required this.moonSighting,
  });

  final String id;
  final String? te;
  final String en;
  final List<String> aliases;
  final FestivalType type;
  final List<Region> region;

  /// Art motif key for `FestivalArt`.
  final String art;

  /// Description and significance; null for `holiday`-type entries.
  final String? desc;
  final String? sig;

  /// Sorted ascending civil dates.
  final List<DateTime> dates;
  final String ruleText;

  /// The observance rule awaits traditional review.
  final bool needsReview;
  final List<FestivalHoliday> holidays;
  final bool moonSighting;

  String get displayName => te ?? en;

  bool get isMonthly => type == FestivalType.monthly;

  /// First date on or after the civil date of [today], or null.
  DateTime? nextOccurrence(DateTime today) {
    final DateTime t = civilDate(today);
    for (final DateTime d in dates) {
      if (!d.isBefore(t)) return d;
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is Festival && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Festival($id)';
}

/// `assets/data/metadata.json` summary.
@immutable
class DatasetMeta {
  const DatasetMeta({
    required this.first,
    required this.last,
    required this.days,
    required this.dataVersion,
    required this.locationNameTe,
    required this.locationNameEn,
    required this.lat,
    required this.lon,
    required this.conventions,
    required this.validation,
  });

  /// Civil dates.
  final DateTime first;
  final DateTime last;
  final int days;
  final String dataVersion;
  final String locationNameTe;
  final String locationNameEn;
  final double lat;
  final double lon;

  /// Convention key -> description.
  final Map<String, String> conventions;

  /// Validation group -> status (e.g. `automated_pass`, `pending`, `verified`).
  final Map<String, String> validation;

  /// True only when there is at least one group and every group is `verified`.
  bool get isVerified =>
      validation.isNotEmpty &&
      validation.values.every((String s) => s == 'verified');
}
