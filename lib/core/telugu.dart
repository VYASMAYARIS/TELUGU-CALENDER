/// Telugu names, labels and IST time formatting.
library;

import '../domain/models.dart';
import 'ist.dart';

abstract final class Te {
  static const List<String> gregorianMonths = <String>[
    'జనవరి', 'ఫిబ్రవరి', 'మార్చి', 'ఏప్రిల్', 'మే', 'జూన్', //
    'జూలై', 'ఆగస్టు', 'సెప్టెంబర్', 'అక్టోబర్', 'నవంబర్', 'డిసెంబర్',
  ];

  static const List<String> gregorianMonthsShort = <String>[
    'జన.', 'ఫిబ్ర.', 'మార్చి', 'ఏప్రి.', 'మే', 'జూన్', //
    'జూలై', 'ఆగ.', 'సెప్టెం.', 'అక్టో.', 'నవం.', 'డిసెం.',
  ];

  /// Index 0 = Sunday (matches `PanchangDay.vara`).
  static const List<String> weekdays = <String>[
    'ఆదివారం', 'సోమవారం', 'మంగళవారం', 'బుధవారం', //
    'గురువారం', 'శుక్రవారం', 'శనివారం',
  ];

  static const List<String> weekdaysShort = <String>[
    'ఆది', 'సోమ', 'మంగళ', 'బుధ', 'గురు', 'శుక్ర', 'శని',
  ];

  /// Lunar months, 0 = Chaitra.
  static const List<String> masa = <String>[
    'చైత్రము', 'వైశాఖము', 'జ్యేష్ఠము', 'ఆషాఢము', 'శ్రావణము', 'భాద్రపదము', //
    'ఆశ్వయుజము', 'కార్తీకము', 'మార్గశిరము', 'పుష్యము', 'మాఘము', 'ఫాల్గుణము',
  ];

  /// 60-year cycle, 0 = Prabhava.
  static const List<String> samvatsara = <String>[
    'ప్రభవ', 'విభవ', 'శుక్ల', 'ప్రమోదూత', 'ప్రజోత్పత్తి', //
    'ఆంగీరస', 'శ్రీముఖ', 'భావ', 'యువ', 'ధాత', //
    'ఈశ్వర', 'బహుధాన్య', 'ప్రమాది', 'విక్రమ', 'వృష', //
    'చిత్రభాను', 'స్వభాను', 'తారణ', 'పార్థివ', 'వ్యయ', //
    'సర్వజిత్', 'సర్వధారి', 'విరోధి', 'వికృతి', 'ఖర', //
    'నందన', 'విజయ', 'జయ', 'మన్మథ', 'దుర్ముఖి', //
    'హేవిళంబి', 'విళంబి', 'వికారి', 'శార్వరి', 'ప్లవ', //
    'శుభకృత్', 'శోభకృత్', 'క్రోధి', 'విశ్వావసు', 'పరాభవ', //
    'ప్లవంగ', 'కీలక', 'సౌమ్య', 'సాధారణ', 'విరోధికృత్', //
    'పరీధావి', 'ప్రమాదీచ', 'ఆనంద', 'రాక్షస', 'నల', //
    'పింగళ', 'కాళయుక్తి', 'సిద్ధార్థి', 'రౌద్రి', 'దుర్మతి', //
    'దుందుభి', 'రుధిరోద్గారి', 'రక్తాక్షి', 'క్రోధన', 'అక్షయ',
  ];

  static const List<String> ritu = <String>[
    'వసంత', 'గ్రీష్మ', 'వర్ష', 'శరద్', 'హేమంత', 'శిశిర',
  ];

  /// 'వసంత ఋతువు'.
  static String rituFull(int i) => '${ritu[i]} ఋతువు';

  /// 0 = Uttarayana, 1 = Dakshinayana.
  static const List<String> ayana = <String>['ఉత్తరాయణం', 'దక్షిణాయనం'];

  static const List<String> paksha = <String>['శుక్ల పక్షం', 'బహుళ పక్షం'];

  static const List<String> _tithiBase = <String>[
    'పాడ్యమి', 'విదియ', 'తదియ', 'చవితి', 'పంచమి', 'షష్ఠి', 'సప్తమి', //
    'అష్టమి', 'నవమి', 'దశమి', 'ఏకాదశి', 'ద్వాదశి', 'త్రయోదశి', 'చతుర్దశి',
  ];

  /// Tithi 0..29: 0..13 Shukla, 14 Pournami, 15..28 Bahula, 29 Amavasya.
  static const List<String> tithi = <String>[
    ..._tithiBase,
    'పౌర్ణమి',
    ..._tithiBase,
    'అమావాస్య',
  ];

  /// 'శుక్ల పాడ్యమి', 'బహుళ దశమి'; Pournami / Amavasya unprefixed.
  static String tithiWithPaksha(int i) {
    if (i == 14 || i == 29) return tithi[i];
    return '${i < 15 ? 'శుక్ల' : 'బహుళ'} ${tithi[i]}';
  }

  static const List<String> nakshatra = <String>[
    'అశ్విని', 'భరణి', 'కృత్తిక', 'రోహిణి', 'మృగశిర', 'ఆరుద్ర', 'పునర్వసు', //
    'పుష్యమి', 'ఆశ్లేష', 'మఖ', 'పుబ్బ', 'ఉత్తర', 'హస్త', 'చిత్త', //
    'స్వాతి', 'విశాఖ', 'అనూరాధ', 'జ్యేష్ఠ', 'మూల', 'పూర్వాషాఢ', //
    'ఉత్తరాషాఢ', 'శ్రవణం', 'ధనిష్ఠ', 'శతభిషం', 'పూర్వాభాద్ర', //
    'ఉత్తరాభాద్ర', 'రేవతి',
  ];

  static const List<String> yoga = <String>[
    'విష్కంభం', 'ప్రీతి', 'ఆయుష్మాన్', 'సౌభాగ్యం', 'శోభనం', 'అతిగండం', //
    'సుకర్మ', 'ధృతి', 'శూలం', 'గండం', 'వృద్ధి', 'ధ్రువం', 'వ్యాఘాతం', //
    'హర్షణం', 'వజ్రం', 'సిద్ధి', 'వ్యతీపాతం', 'వరీయాన్', 'పరిఘం', //
    'శివం', 'సిద్ధం', 'సాధ్యం', 'శుభం', 'శుక్లం', 'బ్రహ్మం', 'ఐంద్రం', //
    'వైధృతి',
  ];

  static const List<String> _movableKarana = <String>[
    'బవ', 'బాలవ', 'కౌలవ', 'తైతుల', 'గరజి', 'వణిజ', 'విష్టి',
  ];

  /// Karana name for a raw index 0..59 (half-tithi of the lunar month).
  static String karana(int k) {
    if (k < 0 || k > 59) throw RangeError.range(k, 0, 59, 'karana');
    if (k == 0) return 'కింస్తుఘ్నం';
    if (k == 57) return 'శకుని';
    if (k == 58) return 'చతుష్పాత్';
    if (k == 59) return 'నాగవం';
    return _movableKarana[(k - 1) % 7];
  }

  static const List<String> rashi = <String>[
    'మేషం', 'వృషభం', 'మిథునం', 'కర్కాటకం', 'సింహం', 'కన్య', //
    'తుల', 'వృశ్చికం', 'ధనుస్సు', 'మకరం', 'కుంభం', 'మీనం',
  ];

  // ---- labels ----

  /// '' for normal, 'అధిక' / 'నిజ' otherwise.
  static String masaKind(MasaKind k) => switch (k) {
    MasaKind.normal => '',
    MasaKind.adhika => 'అధిక',
    MasaKind.nija => 'నిజ',
  };

  /// 'చైత్రము' or 'అధిక శ్రావణము'.
  static String masaWithKind(int m, MasaKind k) =>
      k == MasaKind.normal ? masa[m] : '${masaKind(k)} ${masa[m]}';

  static String festivalType(FestivalType t) => switch (t) {
    FestivalType.festival => 'పండుగ',
    FestivalType.regional => 'ప్రాంతీయ పండుగ',
    FestivalType.observance => 'పర్వదినం / వ్రతం',
    FestivalType.monthly => 'మాస వ్రతం',
    FestivalType.holiday => 'ప్రభుత్వ సెలవు',
  };

  static String region(Region r) => switch (r) {
    Region.telangana => 'తెలంగాణ',
    Region.andhraPradesh => 'ఆంధ్రప్రదేశ్',
    Region.india => 'జాతీయ',
  };

  static String holidayKind(HolidayKind k) => switch (k) {
    HolidayKind.general => 'సాధారణ సెలవు',
    HolidayKind.optional => 'ఐచ్ఛిక సెలవు',
  };

  // ---- formatting ----

  /// Part-of-day prefix for an IST hour 0..23.
  static String dayPartPrefix(int hour) {
    if (hour >= 3 && hour < 6) return 'తె.';
    if (hour >= 6 && hour < 12) return 'ఉ.';
    if (hour >= 12 && hour < 16) return 'మ.';
    if (hour >= 16 && hour < 19) return 'సా.';
    return 'రా.';
  }

  /// 'ఉ. 6:32', 'మ. 2:05', 'రా. 12:40' from IST wall-clock fields.
  static String time(DateTime t) {
    final int h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final String mm = t.minute.toString().padLeft(2, '0');
    return '${dayPartPrefix(t.hour)} $h12:$mm';
  }

  /// '16 జన.'
  static String dayMonthShort(DateTime d) =>
      '${d.day} ${gregorianMonthsShort[d.month - 1]}';

  /// [time], plus ' (16 జన.)' when [t] is not on the civil date [civil].
  static String timeOnDay(DateTime t, DateTime civil) => sameCivilDate(t, civil)
      ? time(t)
      : '${time(t)} (${dayMonthShort(t)})';

  /// 'ఉ. 9:00 – ఉ. 10:30' relative to the civil date [civil].
  static String range(TimeWindow w, DateTime civil) =>
      '${timeOnDay(w.start, civil)} – ${timeOnDay(w.end, civil)}';

  /// '15 జనవరి 2027, శుక్రవారం'.
  static String dateLong(DateTime d) =>
      '${d.day} ${gregorianMonths[d.month - 1]} ${d.year}, '
      '${weekdays[d.weekday % 7]}';

  /// '15 జనవరి 2027'.
  static String dateMedium(DateTime d) =>
      '${d.day} ${gregorianMonths[d.month - 1]} ${d.year}';

  /// 'జనవరి 2027'.
  static String monthYear(int year, int month) =>
      '${gregorianMonths[month - 1]} $year';

  /// 'ఈ రోజే', 'రేపు', 'ఇంకా n రోజులు'.
  static String daysLeft(int n) => switch (n) {
    0 => 'ఈ రోజే',
    1 => 'రేపు',
    _ => 'ఇంకా $n రోజులు',
  };

  /// '1 గం. 36 ని.', '45 ని.', '2 గం.'
  static String duration(Duration d) {
    final int total = d.inMinutes;
    final int h = total ~/ 60;
    final int m = total % 60;
    if (h == 0) return '$m ని.';
    if (m == 0) return '$h గం.';
    return '$h గం. $m ని.';
  }
}
