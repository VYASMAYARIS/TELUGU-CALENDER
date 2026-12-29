/// "పండుగలు" — the offline festival browser.
///
/// An empty query shows a countdown list of upcoming festivals; a non-empty
/// query runs [FestivalSearch.search] over the catalogue. Type and region
/// chips narrow the full catalogue. Tapping a row opens [FestivalDetailScreen].
library;

import 'package:material_ui/material_ui.dart';

import '../../core/ist.dart';
import '../../core/telugu.dart';
import '../../data/panchang_repository.dart';
import '../../domain/festival_search.dart';
import '../../domain/models.dart';
import '../theme/palette.dart';
import '../widgets/festival_art.dart';
import 'festival_detail_screen.dart';
import 'widgets/festival_filter_chips.dart';
import 'widgets/festival_row.dart';

class FestivalsScreen extends StatefulWidget {
  const FestivalsScreen({
    super.key,
    required this.repo,
    this.clock = systemClock,
  });

  final PanchangRepository repo;
  final Clock clock;

  @override
  State<FestivalsScreen> createState() => _FestivalsScreenState();
}

class _FestivalsScreenState extends State<FestivalsScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  FestivalType? _type;
  Region? _region;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _passesFilters(Festival f) {
    if (_type != null && f.type != _type) return false;
    if (_region != null && !f.region.contains(_region)) return false;
    return true;
  }

  /// True when nothing is narrowing the catalogue, so the upcoming list shows.
  bool get _isUpcomingMode =>
      _query.trim().isEmpty && _type == null && _region == null;

  List<Festival> _catalogue() {
    final String q = _query.trim();
    final List<Festival> base = q.isEmpty
        ? widget.repo.festivals
        : FestivalSearch.search(widget.repo.festivals, q);
    return <Festival>[
      for (final Festival f in base)
        if (_passesFilters(f)) f,
    ];
  }

  void _open(Festival f) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) =>
            FestivalDetailScreen(festival: f, clock: widget.clock),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('పండుగలు')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onChanged: (String v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'పండుగ పేరు వెతకండి',
                prefixIcon: const Icon(Icons.search, color: Palette.maroon),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, color: Palette.inkMuted),
                        tooltip: 'తొలగించు',
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                      ),
                isDense: true,
                filled: true,
                fillColor: Palette.ivory,
                enabledBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: Palette.gold),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: Palette.maroon),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          FestivalFilterChips(
            type: _type,
            region: _region,
            onTypeChanged: (FestivalType? t) => setState(() => _type = t),
            onRegionChanged: (Region? r) => setState(() => _region = r),
          ),
          const Divider(height: Palette.hairlineWidth),
          Expanded(
            child: _isUpcomingMode ? _upcomingList() : _catalogueList(),
          ),
        ],
      ),
    );
  }

  Widget _upcomingList() {
    final List<UpcomingFestival> upcoming = FestivalSearch.upcoming(
      widget.repo.festivals,
      widget.clock(),
      limit: 20,
    );
    if (upcoming.isEmpty) return _empty();
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: upcoming.length + 1,
      separatorBuilder: (BuildContext _, int i) =>
          i == 0 ? const SizedBox.shrink() : const Divider(height: 1),
      itemBuilder: (BuildContext context, int i) {
        if (i == 0) return const _ListHeader('రాబోయే పండుగలు');
        final UpcomingFestival u = upcoming[i - 1];
        return FestivalRow(
          festival: u.festival,
          date: u.date,
          daysLeft: u.daysLeft,
          onTap: () => _open(u.festival),
        );
      },
    );
  }

  Widget _catalogueList() {
    final List<Festival> list = _catalogue();
    if (list.isEmpty) return _empty();
    final DateTime now = widget.clock();
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: list.length,
      separatorBuilder: (BuildContext _, int _) => const Divider(height: 1),
      itemBuilder: (BuildContext context, int i) {
        final Festival f = list[i];
        final DateTime? next = f.nextOccurrence(now);
        return FestivalRow(
          festival: f,
          date: next ?? (f.dates.isNotEmpty ? f.dates.last : null),
          daysLeft: next == null ? null : civilDaysBetween(now, next),
          onTap: () => _open(f),
        );
      },
    );
  }

  Widget _empty() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        'ఫలితాలు లేవు',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
  );
}

class _ListHeader extends StatelessWidget {
  const _ListHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(color: Palette.maroon),
      ),
    );
  }
}
