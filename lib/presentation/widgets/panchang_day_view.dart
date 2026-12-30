/// A full, scrollable Panchangam for one civil date, shared by the Today
/// screen and the calendar day detail. It renders no app bar or scaffold so it
/// can be embedded in a page or a bottom sheet.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/telugu.dart';
import '../../data/panchang_repository.dart';
import '../../domain/models.dart';
import '../theme/palette.dart';
import 'festival_art.dart';

class PanchangDayView extends StatelessWidget {
  const PanchangDayView({
    super.key,
    required this.day,
    required this.repo,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 32),
    this.scrollController,
  });

  final PanchangDay day;
  final PanchangRepository repo;
  final EdgeInsets padding;

  /// Optional controller, so the view can be driven by a surrounding
  /// [DraggableScrollableSheet]. When null the list scrolls on its own.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final List<Festival> festivals = repo.festivalsForDay(day);
    return ListView(
      controller: scrollController,
      padding: padding,
      children: <Widget>[
        _header(context),
        if (festivals.isNotEmpty || day.holidays.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          _festivalsBlock(context, festivals),
        ],
        const SizedBox(height: 20),
        _SunMoon(day: day),
        const SizedBox(height: 20),
        const _SectionTitle('పంచాంగం'),
        _angaRows(context),
        const SizedBox(height: 20),
        const _SectionTitle('శుభ సమయాలు'),
        if (day.abhijit case final TimeWindow w)
          _TimeRow(label: 'అభిజిత్ ముహూర్తం', window: w, civil: day.date),
        _TimeRow(label: 'బ్రహ్మ ముహూర్తం', window: day.brahma, civil: day.date),
        for (final TimeWindow w in day.amrita)
          _TimeRow(label: 'అమృత కాలం', window: w, civil: day.date, good: true),
        const SizedBox(height: 20),
        const _SectionTitle('వర్జ్య సమయాలు'),
        _TimeRow(label: 'రాహు కాలం', window: day.rahu, civil: day.date, bad: true),
        _TimeRow(
          label: 'యమగండం',
          window: day.yamaganda,
          civil: day.date,
          bad: true,
        ),
        _TimeRow(label: 'గుళిక కాలం', window: day.gulika, civil: day.date, bad: true),
        for (final TimeWindow w in day.varjyam)
          _TimeRow(label: 'వర్జ్యం', window: w, civil: day.date, bad: true),
        for (final TimeWindow w in day.durmuhurtham)
          _TimeRow(label: 'దుర్ముహూర్తం', window: w, civil: day.date, bad: true),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(Te.dateLong(day.date), style: text.headlineMedium),
        const SizedBox(height: 4),
        Text(
          '${Te.samvatsara[day.samvatsara]} నామ సంవత్సరం · '
          '${Te.rituFull(day.ritu)} · ${Te.ayana[day.ayana]}',
          style: text.bodyMedium,
        ),
        const SizedBox(height: 2),
        Text(
          '${Te.masaWithKind(day.masa, day.masaKind)} · '
          '${Te.paksha[day.paksha]} · '
          '${Te.tithiWithPaksha(day.tithiAtSunrise.index)}',
          style: text.titleMedium?.copyWith(color: Palette.maroon),
        ),
      ],
    );
  }

  Widget _festivalsBlock(BuildContext context, List<Festival> festivals) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final Festival f in festivals)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                SizedBox(
                  width: 22,
                  height: 22,
                  child: FestivalArt(artKey: f.art),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    f.displayName,
                    style: text.titleMedium?.copyWith(color: Palette.maroon),
                  ),
                ),
              ],
            ),
          ),
        for (final Holiday h in day.holidays)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${h.te} · ${Te.region(h.scope)} ${Te.holidayKind(h.kind)}',
              style: text.bodyMedium?.copyWith(color: Palette.holiday),
            ),
          ),
      ],
    );
  }

  Widget _angaRows(BuildContext context) {
    return Column(
      children: <Widget>[
        _SpanRow(
          label: 'తిథి',
          spans: day.tithi,
          civil: day.date,
          name: (int i) => Te.tithiWithPaksha(i),
        ),
        _SpanRow(
          label: 'నక్షత్రం',
          spans: day.nakshatra,
          civil: day.date,
          name: (int i) => Te.nakshatra[i],
        ),
        _SpanRow(
          label: 'యోగం',
          spans: day.yoga,
          civil: day.date,
          name: (int i) => Te.yoga[i],
        ),
        _SpanRow(
          label: 'కరణం',
          spans: day.karana,
          civil: day.date,
          name: Te.karana,
        ),
        _SpanRow(
          label: 'రాశి (చంద్ర)',
          spans: day.rashi,
          civil: day.date,
          name: (int i) => Te.rashi[i],
        ),
        _InfoRow(label: 'వారం', value: Te.weekdays[day.vara]),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(color: Palette.maroon),
      ),
    );
  }
}

/// One Panchangam anga: label on the left, each span (name + time range) on
/// the right, stacked when a day carries more than one.
class _SpanRow extends StatelessWidget {
  const _SpanRow({
    required this.label,
    required this.spans,
    required this.civil,
    required this.name,
  });

  final String label;
  final List<Span> spans;
  final DateTime civil;
  final String Function(int index) name;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 92,
            child: Text(label, style: text.bodyMedium),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final Span s in spans)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '${name(s.index)}  ·  '
                      '${Te.timeOnDay(s.end, civil)} వరకు',
                      style: text.titleSmall,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          SizedBox(width: 92, child: Text(label, style: text.bodyMedium)),
          Expanded(child: Text(value, style: text.titleSmall)),
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.window,
    required this.civil,
    this.good = false,
    this.bad = false,
  });

  final String label;
  final TimeWindow window;
  final DateTime civil;
  final bool good;
  final bool bad;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Color dot = good
        ? Palette.leaf
        : bad
        ? Palette.vermilion
        : Palette.gold;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            margin: const EdgeInsets.only(top: 6, right: 10),
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          SizedBox(width: 120, child: Text(label, style: text.bodyMedium)),
          Expanded(
            child: Text(Te.range(window, civil), style: text.titleSmall),
          ),
        ],
      ),
    );
  }
}

/// Sunrise / sunset / moonrise / moonset in a two-column block.
class _SunMoon extends StatelessWidget {
  const _SunMoon({required this.day});
  final PanchangDay day;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    Widget cell(String label, DateTime? t) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: text.bodySmall),
          const SizedBox(height: 2),
          Text(
            t == null ? '—' : Te.time(t),
            style: text.titleMedium,
          ),
        ],
      ),
    );
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            cell('సూర్యోదయం', day.sunrise),
            cell('సూర్యాస్తమయం', day.sunset),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            cell('చంద్రోదయం', day.moonrise),
            cell('చంద్రాస్తమయం', day.moonset),
          ],
        ),
      ],
    );
  }
}
