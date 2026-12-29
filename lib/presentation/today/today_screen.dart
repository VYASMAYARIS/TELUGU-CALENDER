/// "ఈ రోజు" — today's Panchangam. When the real date is outside the dataset
/// range it clamps to the nearest covered date and says so.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/ist.dart';
import '../../core/telugu.dart';
import '../../data/panchang_repository.dart';
import '../../domain/calendar_range.dart';
import '../../domain/models.dart';
import '../theme/palette.dart';
import '../widgets/panchang_day_view.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.repo, this.clock = systemClock});

  final PanchangRepository repo;
  final Clock clock;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late Future<PanchangDay?> _day;
  late bool _clamped;

  @override
  void initState() {
    super.initState();
    final ({DateTime date, bool clamped}) c = CalendarRange.clamp(
      widget.clock(),
    );
    _clamped = c.clamped;
    _day = widget.repo.day(c.date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ఈ రోజు')),
      body: FutureBuilder<PanchangDay?>(
        future: _day,
        builder: (BuildContext context, AsyncSnapshot<PanchangDay?> snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final PanchangDay? day = snap.data;
          if (day == null) {
            return const Center(child: Text('డేటా అందుబాటులో లేదు'));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (_clamped)
                Container(
                  width: double.infinity,
                  color: Palette.hairline,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Text(
                    'ఈ క్యాలెండర్ ${Te.dateMedium(CalendarRange.first)} – '
                    '${Te.dateMedium(CalendarRange.last)} మధ్య కాలానికి మాత్రమే. '
                    'సమీప తేదీ చూపబడుతోంది.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              Expanded(
                child: PanchangDayView(day: day, repo: widget.repo),
              ),
            ],
          );
        },
      ),
    );
  }
}
