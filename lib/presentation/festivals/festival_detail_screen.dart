/// Full-page detail for one [Festival].
///
/// Shows the motif and names, a countdown to the next occurrence, the
/// significance and description, the observance rule, every computed date in
/// the dataset range and any attached government holidays. Renders no app data
/// of its own; everything comes from the [Festival] passed in.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/ist.dart';
import '../../core/telugu.dart';
import '../../domain/models.dart';
import '../theme/palette.dart';
import '../widgets/festival_art.dart';

class FestivalDetailScreen extends StatelessWidget {
  const FestivalDetailScreen({
    super.key,
    required this.festival,
    this.clock = systemClock,
  });

  final Festival festival;
  final Clock clock;

  String _tagLine() {
    final String regions = festival.region
        .map((Region r) => Te.region(r))
        .join(', ');
    final String type = Te.festivalType(festival.type);
    return regions.isEmpty ? type : '$type · $regions';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime now = clock();
    final DateTime? next = festival.nextOccurrence(now);

    return Scaffold(
      appBar: AppBar(title: Text(festival.displayName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 56,
                height: 56,
                child: ExcludeSemantics(
                  child: FestivalArt(artKey: festival.art),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      festival.displayName,
                      style: text.headlineMedium,
                    ),
                    if (festival.te != null && festival.te != festival.en)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(festival.en, style: text.bodySmall),
                      ),
                    const SizedBox(height: 4),
                    Text(_tagLine(), style: text.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          if (next != null) ...<Widget>[
            const SizedBox(height: 20),
            _Countdown(
              daysLeft: civilDaysBetween(now, next),
              date: next,
            ),
          ],
          if (festival.needsReview) ...<Widget>[
            const SizedBox(height: 16),
            const _ReviewNote(),
          ],
          if (festival.sig case final String sig) ...<Widget>[
            const SizedBox(height: 24),
            const _SectionTitle('ప్రాముఖ్యత'),
            Text(sig, style: text.bodyLarge),
          ],
          if (festival.desc case final String desc) ...<Widget>[
            const SizedBox(height: 24),
            const _SectionTitle('వివరణ'),
            Text(desc, style: text.bodyLarge),
          ],
          if (festival.ruleText.isNotEmpty) ...<Widget>[
            const SizedBox(height: 24),
            const _SectionTitle('నియమం'),
            Text(festival.ruleText, style: text.bodyMedium),
          ],
          if (festival.dates.isNotEmpty) ...<Widget>[
            const SizedBox(height: 24),
            const _SectionTitle('తేదీలు'),
            for (final DateTime d in festival.dates)
              _DateRow(date: d, upcoming: next != null && d == next),
          ],
          if (festival.holidays.isNotEmpty) ...<Widget>[
            const SizedBox(height: 24),
            const _SectionTitle('ప్రభుత్వ సెలవులు'),
            for (final FestivalHoliday h in festival.holidays)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${Te.dateMedium(h.date)} · ${Te.region(h.scope)} '
                  '${Te.holidayKind(h.kind)}',
                  style: text.bodyMedium?.copyWith(color: Palette.holiday),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.daysLeft, required this.date});

  final int daysLeft;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.ivory,
        border: Border.all(color: Palette.gold),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              Te.dateLong(date),
              style: text.titleMedium?.copyWith(color: Palette.maroon),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            Te.daysLeft(daysLeft),
            style: text.titleSmall?.copyWith(color: Palette.leaf),
          ),
        ],
      ),
    );
  }
}

class _ReviewNote extends StatelessWidget {
  const _ReviewNote();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Palette.hairline,
      child: Text(
        'ఈ పండుగ తేదీ సంప్రదాయ పరిశీలనలో ఉంది.',
        style: text.bodySmall,
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({required this.date, required this.upcoming});

  final DateTime date;
  final bool upcoming;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Container(
            margin: const EdgeInsets.only(right: 10),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: upcoming ? Palette.leaf : Palette.gold,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              Te.dateLong(date),
              style: upcoming
                  ? text.titleSmall?.copyWith(color: Palette.maroon)
                  : text.bodyMedium,
            ),
          ),
        ],
      ),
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
