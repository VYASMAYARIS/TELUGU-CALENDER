/// Loads the bundled Panchangam dataset from `assets/data` into the domain
/// models. All data ships inside the APK; nothing is fetched over the network.
///
/// Months are parsed lazily and cached, so only the months the user actually
/// opens are decoded. The catalogue ([festivals]) and [meta] are small and are
/// loaded once by [init] before the app shell is built.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../core/ist.dart';
import '../domain/calendar_range.dart';
import '../domain/models.dart';

/// Thrown when a bundled asset is missing or does not match the expected
/// schema. A release build should never see this; the release gate validates
/// the data before it ships.
class DatasetException implements Exception {
  DatasetException(this.message);
  final String message;
  @override
  String toString() => 'DatasetException: $message';
}

class PanchangRepository {
  PanchangRepository({Future<String> Function(String key)? loadAsset})
    : _loadAsset = loadAsset ?? rootBundle.loadString;

  final Future<String> Function(String key) _loadAsset;

  DatasetMeta? _meta;
  List<Festival>? _festivals;
  Map<String, Festival>? _festivalsById;
  final Map<String, List<PanchangDay>> _monthCache = <String, List<PanchangDay>>{};

  /// Loads [meta] and [festivals]. Call once before building the UI.
  Future<void> init() async {
    if (_meta != null) return;
    _meta = _parseMeta(await _loadJson('assets/data/metadata.json'));
    final List<Festival> list = _parseFestivals(
      await _loadJson('assets/data/festivals.json'),
    );
    _festivals = List<Festival>.unmodifiable(list);
    _festivalsById = <String, Festival>{for (final Festival f in list) f.id: f};
  }

  /// Dataset metadata. Valid only after [init].
  DatasetMeta get meta {
    final DatasetMeta? m = _meta;
    if (m == null) throw StateError('PanchangRepository.init() not awaited');
    return m;
  }

  /// Festival catalogue in catalogue order. Valid only after [init].
  List<Festival> get festivals {
    final List<Festival>? f = _festivals;
    if (f == null) throw StateError('PanchangRepository.init() not awaited');
    return f;
  }

  Festival? festivalById(String id) => _festivalsById?[id];

  /// Resolves the ids on a day into festival entries, skipping any unknown id.
  List<Festival> festivalsForDay(PanchangDay day) => <Festival>[
    for (final String id in day.festivalIds)
      if (festivalById(id) case final Festival f) f,
  ];

  /// Every day of the given month, cached. Returns an empty list for a month
  /// outside the dataset range.
  Future<List<PanchangDay>> month(int year, int month) async {
    if (!CalendarRange.containsMonth(year, month)) return const <PanchangDay>[];
    final String key =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    final List<PanchangDay>? cached = _monthCache[key];
    if (cached != null) return cached;
    final Map<String, dynamic> json = await _loadJson(
      'assets/data/months/$key.json',
    );
    final List<PanchangDay> days = _parseMonth(key, json);
    _monthCache[key] = days;
    return days;
  }

  /// The Panchangam for a civil date, or null when outside the range.
  Future<PanchangDay?> day(DateTime civil) async {
    final DateTime c = civilDate(civil);
    if (!CalendarRange.contains(c)) return null;
    final List<PanchangDay> days = await month(c.year, c.month);
    for (final PanchangDay d in days) {
      if (sameCivilDate(d.date, c)) return d;
    }
    return null;
  }

  // ---- parsing -----------------------------------------------------------

  Future<Map<String, dynamic>> _loadJson(String key) async {
    final String raw;
    try {
      raw = await _loadAsset(key);
    } catch (e) {
      throw DatasetException('Could not load asset $key: $e');
    }
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw DatasetException('$key is not a JSON object');
    }
    return decoded;
  }

  DatasetMeta _parseMeta(Map<String, dynamic> j) {
    final Map<String, dynamic> coverage = _obj(j, 'coverage');
    final Map<String, dynamic> location = _obj(j, 'location');
    return DatasetMeta(
      first: parseCivilDate(_str(coverage, 'first')),
      last: parseCivilDate(_str(coverage, 'last')),
      days: _int(coverage, 'days'),
      dataVersion: _str(j, 'dataVersion'),
      locationNameTe: _str(location, 'name_te'),
      locationNameEn: _str(location, 'name_en'),
      lat: _num(location, 'latitude').toDouble(),
      lon: _num(location, 'longitude').toDouble(),
      conventions: _stringMap(_obj(j, 'conventions')),
      validation: _stringMap(_obj(j, 'validation')),
    );
  }

  List<Festival> _parseFestivals(Map<String, dynamic> j) {
    final Object? raw = j['festivals'];
    if (raw is! List) throw DatasetException('festivals.json: "festivals" is not a list');
    return <Festival>[
      for (final Object? e in raw) _parseFestival(e as Map<String, dynamic>),
    ];
  }

  Festival _parseFestival(Map<String, dynamic> j) {
    final String id = _str(j, 'id');
    final FestivalType? type = FestivalType.tryParse(_str(j, 'type'));
    if (type == null) throw DatasetException('festival $id: bad type');
    return Festival(
      id: id,
      te: _strOrNull(j, 'te'),
      en: _str(j, 'en'),
      aliases: _strList(j, 'aliases'),
      type: type,
      region: _regions(j, 'region'),
      art: _str(j, 'art'),
      desc: _strOrNull(j, 'desc'),
      sig: _strOrNull(j, 'sig'),
      dates: <DateTime>[
        for (final String s in _strList(j, 'dates')) parseCivilDate(s),
      ],
      ruleText: _str(j, 'ruleText'),
      needsReview: j['needsReview'] == true,
      holidays: _festivalHolidays(j['holidays']),
      moonSighting: j['moonSighting'] == true,
    );
  }

  List<FestivalHoliday> _festivalHolidays(Object? raw) {
    if (raw is! List) return const <FestivalHoliday>[];
    return <FestivalHoliday>[
      for (final Object? e in raw)
        if (e is Map<String, dynamic>)
          FestivalHoliday(
            date: parseCivilDate(_str(e, 'date')),
            scope: _region(_str(e, 'scope')),
            kind: _holidayKind(_str(e, 'kind')),
          ),
    ];
  }

  List<PanchangDay> _parseMonth(String key, Map<String, dynamic> j) {
    final Object? raw = j['days'];
    if (raw is! List) throw DatasetException('$key: "days" is not a list');
    return List<PanchangDay>.unmodifiable(<PanchangDay>[
      for (final Object? e in raw) _parseDay(key, e as Map<String, dynamic>),
    ]);
  }

  PanchangDay _parseDay(String key, Map<String, dynamic> j) {
    return PanchangDay(
      date: parseCivilDate(_str(j, 'date')),
      vara: _int(j, 'vara'),
      sunrise: parseIst(_str(j, 'sunrise')),
      sunset: parseIst(_str(j, 'sunset')),
      moonrise: _istOrNull(j, 'moonrise'),
      moonset: _istOrNull(j, 'moonset'),
      samvatsara: _int(j, 'samvatsara'),
      ayana: _int(j, 'ayana'),
      ritu: _int(j, 'ritu'),
      masa: _int(j, 'masa'),
      masaKind: MasaKind.tryParse(_str(j, 'masaKind')) ?? MasaKind.normal,
      paksha: _int(j, 'paksha'),
      tithi: _spans(j, 'tithi'),
      nakshatra: _spans(j, 'nakshatra'),
      yoga: _spans(j, 'yoga'),
      karana: _spans(j, 'karana'),
      rashi: _spans(j, 'rashi'),
      rahu: _window(j, 'rahu'),
      yamaganda: _window(j, 'yamaganda'),
      gulika: _window(j, 'gulika'),
      brahma: _window(j, 'brahma'),
      abhijit: _windowOrNull(j, 'abhijit'),
      durmuhurtham: _windows(j, 'durmuhurtham'),
      varjyam: _windows(j, 'varjyam'),
      amrita: _windows(j, 'amrita'),
      festivalIds: _strList(j, 'festivals'),
      holidays: _holidays(j['holidays']),
    );
  }

  List<Holiday> _holidays(Object? raw) {
    if (raw is! List) return const <Holiday>[];
    return <Holiday>[
      for (final Object? e in raw)
        if (e is Map<String, dynamic>)
          Holiday(
            te: _str(e, 'te'),
            en: _str(e, 'en'),
            scope: _region(_str(e, 'scope')),
            kind: _holidayKind(_str(e, 'kind')),
            moonSighting: e['moonSighting'] == true,
            source: _str(e, 'source'),
          ),
    ];
  }

  // ---- field helpers -----------------------------------------------------

  List<Span> _spans(Map<String, dynamic> j, String key) {
    final Object? raw = j[key];
    if (raw is! List) throw DatasetException('$key is not a list');
    return <Span>[
      for (final Object? e in raw)
        if (e is List && e.length == 3)
          Span(e[0] as int, parseIst(e[1] as String), parseIst(e[2] as String))
        else
          throw DatasetException('$key: malformed span $e'),
    ];
  }

  TimeWindow _window(Map<String, dynamic> j, String key) {
    final TimeWindow? w = _windowOrNull(j, key);
    if (w == null) throw DatasetException('$key missing');
    return w;
  }

  TimeWindow? _windowOrNull(Map<String, dynamic> j, String key) {
    final Object? raw = j[key];
    if (raw == null) return null;
    if (raw is List && raw.length == 2) {
      return TimeWindow(parseIst(raw[0] as String), parseIst(raw[1] as String));
    }
    throw DatasetException('$key: malformed window $raw');
  }

  List<TimeWindow> _windows(Map<String, dynamic> j, String key) {
    final Object? raw = j[key];
    if (raw == null) return const <TimeWindow>[];
    if (raw is! List) throw DatasetException('$key is not a list');
    return <TimeWindow>[
      for (final Object? e in raw)
        if (e is List && e.length == 2)
          TimeWindow(parseIst(e[0] as String), parseIst(e[1] as String))
        else
          throw DatasetException('$key: malformed window $e'),
    ];
  }

  List<Region> _regions(Map<String, dynamic> j, String key) => <Region>[
    for (final String s in _strList(j, key)) _region(s),
  ];

  Region _region(String s) {
    final Region? r = Region.tryParse(s);
    if (r == null) throw DatasetException('unknown region $s');
    return r;
  }

  HolidayKind _holidayKind(String s) {
    final HolidayKind? k = HolidayKind.tryParse(s);
    if (k == null) throw DatasetException('unknown holiday kind $s');
    return k;
  }

  Map<String, dynamic> _obj(Map<String, dynamic> j, String key) {
    final Object? v = j[key];
    if (v is! Map<String, dynamic>) throw DatasetException('$key is not an object');
    return v;
  }

  Map<String, String> _stringMap(Map<String, dynamic> j) => <String, String>{
    for (final MapEntry<String, dynamic> e in j.entries)
      if (e.value is String) e.key: e.value as String,
  };

  String _str(Map<String, dynamic> j, String key) {
    final Object? v = j[key];
    if (v is! String) throw DatasetException('$key is not a string');
    return v;
  }

  String? _strOrNull(Map<String, dynamic> j, String key) {
    final Object? v = j[key];
    if (v == null) return null;
    if (v is! String) throw DatasetException('$key is not a string');
    return v;
  }

  DateTime? _istOrNull(Map<String, dynamic> j, String key) {
    final Object? v = j[key];
    if (v == null) return null;
    if (v is! String) throw DatasetException('$key is not a string');
    return parseIst(v);
  }

  List<String> _strList(Map<String, dynamic> j, String key) {
    final Object? v = j[key];
    if (v == null) return const <String>[];
    if (v is! List) throw DatasetException('$key is not a list');
    return <String>[
      for (final Object? e in v)
        if (e is String) e else throw DatasetException('$key: non-string element'),
    ];
  }

  int _int(Map<String, dynamic> j, String key) {
    final Object? v = j[key];
    if (v is! int) throw DatasetException('$key is not an int');
    return v;
  }

  num _num(Map<String, dynamic> j, String key) {
    final Object? v = j[key];
    if (v is! num) throw DatasetException('$key is not a number');
    return v;
  }
}
