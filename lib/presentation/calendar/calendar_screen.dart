/// "క్యాలెండర్" — the monthly Panchangam grid.
///
/// A swipeable [PageView] of month grids across the dataset range
/// (2026-12 .. 2028-01). The header shows the Gregorian month/year (tap for a
/// month picker) with the lunar month, paksha and samvatsara of the selected
/// day. Each cell carries the standard marker system (design.md section 4):
/// vermilion Sunday numerals, a holiday underline, a festival diamond, a gold
/// Pournami ring and a solid Amavasya disc. Tapping a day opens its full
/// Panchangam in a draggable sheet.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/ist.dart';
import '../../core/telugu.dart';
import '../../data/panchang_repository.dart';
import '../../domain/calendar_range.dart';
import '../../domain/models.dart';
import '../theme/palette.dart';
import '../widgets/panchang_day_view.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.repo, this.clock = systemClock});

  final PanchangRepository repo;
  final Clock clock;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late final PageController _pageController;
  late int _index;

  /// The civil date whose summary the header and detail panel reflect.
  DateTime? _selected;

  /// The loaded Panchangam for [_selected], or null while it loads.
  PanchangDay? _selectedDay;

  @override
  void initState() {
    super.initState();
    final ({DateTime date, bool clamped}) c = CalendarRange.clamp(
      widget.clock(),
    );
    _index = CalendarRange.monthIndexOf(c.date.year, c.date.month);
    if (_index < 0) _index = 0;
    _pageController = PageController(initialPage: _index);
    _selectDefaultFor(_index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  YearMonth get _ym => CalendarRange.months[_index];

  /// Picks a sensible default day for month [index]: today when it falls in
  /// the month, otherwise the first of the month. Loads its Panchangam.
  Future<void> _selectDefaultFor(int index) async {
    final YearMonth ym = CalendarRange.months[index];
    final DateTime today = civilDate(widget.clock());
    final DateTime target =
        (today.year == ym.year && today.month == ym.month)
        ? today
        : DateTime.utc(ym.year, ym.month, 1);
    await _select(target);
  }

  Future<void> _select(DateTime date) async {
    setState(() {
      _selected = date;
      _selectedDay = null;
    });
    final PanchangDay? day = await widget.repo.day(date);
    if (!mounted) return;
    // Ignore a stale load if the user has since moved to another day.
    if (_selected != null && sameCivilDate(_selected!, date)) {
      setState(() => _selectedDay = day);
    }
  }

  void _onPageChanged(int index) {
    setState(() => _index = index);
    _selectDefaultFor(index);
  }

  void _goToMonth(int index) {
    if (index == _index) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  void _jumpToToday() {
    final ({DateTime date, bool clamped}) c = CalendarRange.clamp(
      widget.clock(),
    );
    final int idx = CalendarRange.monthIndexOf(c.date.year, c.date.month);
    if (idx < 0) return;
    if (idx == _index) {
      _select(c.date);
    } else {
      _goToMonth(idx);
      _select(c.date);
    }
  }

  Future<void> _openMonthPicker() async {
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Palette.ivory,
      showDragHandle: true,
      builder: (BuildContext context) => _MonthPickerSheet(current: _index),
    );
    if (picked != null) _goToMonth(picked);
  }

  void _openDayDetail(DateTime date, PanchangDay day) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.ivory,
      builder: (BuildContext context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        minChildSize: 0.45,
        maxChildSize: 0.95,
        builder: (BuildContext context, ScrollController controller) => Column(
          children: <Widget>[
            const _SheetHandle(),
            Expanded(
              child: PanchangDayView(
                day: day,
                repo: widget.repo,
                scrollController: controller,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool todayInRange = CalendarRange.contains(widget.clock());
    return Scaffold(
      appBar: AppBar(
        title: const Text('క్యాలెండర్'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.today_outlined),
            tooltip: 'ఈ రోజుకి',
            onPressed: todayInRange ? _jumpToToday : null,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _MonthHeader(
            year: _ym.year,
            month: _ym.month,
            selectedDay: _selectedDay,
            canGoBack: _index > 0,
            canGoForward: _index < CalendarRange.months.length - 1,
            onPrev: () => _goToMonth(_index - 1),
            onNext: () => _goToMonth(_index + 1),
            onPickMonth: _openMonthPicker,
          ),
          const _WeekdayStrip(),
          const Divider(height: Palette.hairlineWidth),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: CalendarRange.months.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (BuildContext context, int i) {
                final YearMonth ym = CalendarRange.months[i];
                return _MonthGrid(
                  repo: widget.repo,
                  year: ym.year,
                  month: ym.month,
                  today: civilDate(widget.clock()),
                  selected: _selected,
                  onDayTap: _select,
                  onDayOpen: _openDayDetail,
                );
              },
            ),
          ),
          _SelectedDayPanel(
            date: _selected,
            day: _selectedDay,
            onOpen: _selectedDay == null
                ? null
                : () => _openDayDetail(_selected!, _selectedDay!),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.year,
    required this.month,
    required this.selectedDay,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPrev,
    required this.onNext,
    required this.onPickMonth,
  });

  final int year;
  final int month;
  final PanchangDay? selectedDay;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPickMonth;

  String _lunarLine() {
    final PanchangDay? d = selectedDay;
    if (d == null) return ' ';
    return '${Te.masaWithKind(d.masa, d.masaKind)} · '
        '${Te.paksha[d.paksha]} · '
        '${Te.samvatsara[d.samvatsara]} నామ సంవత్సరం';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      child: Row(
        children: <Widget>[
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'గత నెల',
            onPressed: canGoBack ? onPrev : null,
          ),
          Expanded(
            child: InkWell(
              onTap: onPickMonth,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            Te.monthYear(year, month),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: text.headlineMedium,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_drop_down,
                          color: Palette.maroon,
                        ),
                      ],
                    ),
                    Text(
                      _lunarLine(),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'తర్వాత నెల',
            onPressed: canGoForward ? onNext : null,
          ),
        ],
      ),
    );
  }
}

class _WeekdayStrip extends StatelessWidget {
  const _WeekdayStrip();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < 7; i++)
            Expanded(
              child: Text(
                Te.weekdaysShort[i],
                textAlign: TextAlign.center,
                style: text.labelMedium?.copyWith(
                  color: i == 0 ? Palette.vermilion : Palette.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Grid
// ---------------------------------------------------------------------------

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.repo,
    required this.year,
    required this.month,
    required this.today,
    required this.selected,
    required this.onDayTap,
    required this.onDayOpen,
  });

  final PanchangRepository repo;
  final int year;
  final int month;
  final DateTime today;
  final DateTime? selected;
  final ValueChanged<DateTime> onDayTap;
  final void Function(DateTime date, PanchangDay day) onDayOpen;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PanchangDay>>(
      future: repo.month(year, month),
      builder: (BuildContext context, AsyncSnapshot<List<PanchangDay>> snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final Map<String, PanchangDay> byDate = <String, PanchangDay>{
          for (final PanchangDay d in snap.data ?? const <PanchangDay>[])
            formatCivilDate(d.date): d,
        };
        final List<DateTime?> cells = CalendarRange.monthGrid(year, month);
        final int rows = cells.length ~/ 7;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Column(
            children: <Widget>[
              for (int r = 0; r < rows; r++)
                Expanded(
                  child: Row(
                    children: <Widget>[
                      for (int c = 0; c < 7; c++)
                        Expanded(
                          child: _buildCell(cells[r * 7 + c], byDate),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCell(DateTime? date, Map<String, PanchangDay> byDate) {
    if (date == null) return const SizedBox.shrink();
    final PanchangDay? day = byDate[formatCivilDate(date)];
    return _DayCell(
      date: date,
      day: day,
      isToday: sameCivilDate(date, today),
      isSelected: selected != null && sameCivilDate(date, selected!),
      onTap: () {
        onDayTap(date);
        if (day != null) onDayOpen(date, day);
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime date;
  final PanchangDay? day;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  bool get _isSunday => date.weekday % 7 == 0;
  bool get _isHoliday => day?.isGeneralHoliday ?? false;
  bool get _isPournami => day?.isPournami ?? false;
  bool get _isAmavasya => day?.isAmavasya ?? false;

  bool get _hasFestival {
    final PanchangDay? d = day;
    if (d == null) return false;
    return d.festivalIds.any(
      (String id) => id != kPournamiId && id != kAmavasyaId,
    );
  }

  Color get _numeralColor {
    if (_isAmavasya) return Palette.ivory;
    if (_isSunday || _isHoliday) return Palette.vermilion;
    return Palette.ink;
  }

  String _semanticLabel() {
    final StringBuffer b = StringBuffer(Te.dateLong(date));
    final PanchangDay? d = day;
    if (d != null) {
      b.write(', ${Te.tithiWithPaksha(d.tithiAtSunrise.index)}');
      if (_isHoliday) b.write(', సెలవు');
      if (_hasFestival) b.write(', పండుగ');
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final PanchangDay? d = day;
    final String tithi = d == null ? '' : Te.tithi[d.tithiAtSunrise.index];

    return Semantics(
      button: true,
      selected: isSelected,
      label: _semanticLabel(),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: isSelected
              ? Palette.maroon.withValues(alpha: 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? Palette.maroon
                      : isToday
                      ? Palette.gold
                      : Colors.transparent,
                  width: isSelected ? 1.4 : 1.2,
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              alignment: Alignment.center,
              // Scale the whole cell down rather than overflow on very short
              // (e.g. landscape) viewports where each grid row is tight.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _Numeral(
                      text: '${date.day}',
                      color: _numeralColor,
                      pournami: _isPournami,
                      amavasya: _isAmavasya,
                      underline: _isHoliday,
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      height: 12,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (_hasFestival) ...<Widget>[
                            const _FestivalDiamond(),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            tithi,
                            maxLines: 1,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The date numeral with its optional Pournami ring or Amavasya disc and the
/// holiday underline bar.
class _Numeral extends StatelessWidget {
  const _Numeral({
    required this.text,
    required this.color,
    required this.pournami,
    required this.amavasya,
    required this.underline,
  });

  final String text;
  final Color color;
  final bool pournami;
  final bool amavasya;
  final bool underline;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 32,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (pournami)
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Palette.pournamiRing, width: 2),
              ),
            ),
          if (amavasya)
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Palette.amavasyaDisc,
              ),
            ),
          Text(
            text,
            style: TextStyle(
              fontFamily: 'NotoSansTelugu',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.0,
              color: color,
            ),
          ),
          if (underline)
            Positioned(
              bottom: 0,
              child: Container(
                width: 16,
                height: 2,
                decoration: const BoxDecoration(
                  color: Palette.holiday,
                  borderRadius: BorderRadius.all(Radius.circular(1)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small maroon diamond shown below a numeral when the day carries a festival.
class _FestivalDiamond extends StatelessWidget {
  const _FestivalDiamond();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 0.785398, // 45°
      child: Container(
        width: 5,
        height: 5,
        color: Palette.festivalMarker,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Selected-day panel
// ---------------------------------------------------------------------------

class _SelectedDayPanel extends StatelessWidget {
  const _SelectedDayPanel({
    required this.date,
    required this.day,
    required this.onOpen,
  });

  final DateTime? date;
  final PanchangDay? day;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final DateTime? d = date;
    if (d == null) return const SizedBox.shrink();
    final TextTheme text = Theme.of(context).textTheme;
    final PanchangDay? p = day;

    return Material(
      color: Palette.ivory,
      child: InkWell(
        onTap: onOpen,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Palette.hairline)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      Te.dateLong(d),
                      style: text.titleMedium?.copyWith(color: Palette.maroon),
                    ),
                    const SizedBox(height: 4),
                    if (p == null)
                      Text('…', style: text.bodySmall)
                    else ...<Widget>[
                      Text(
                        '${Te.tithiWithPaksha(p.tithiAtSunrise.index)}  ·  '
                        '${Te.nakshatra[p.nakshatraAtSunrise.index]}',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'సూర్యోదయం ${Te.time(p.sunrise)}  ·  '
                        'సూర్యాస్తమయం ${Te.time(p.sunset)}',
                        style: text.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              if (onOpen != null)
                const Icon(Icons.chevron_right, color: Palette.maroon),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Month picker
// ---------------------------------------------------------------------------

class _MonthPickerSheet extends StatelessWidget {
  const _MonthPickerSheet({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 12),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              'నెల ఎంచుకోండి',
              style: text.titleSmall?.copyWith(color: Palette.maroon),
            ),
          ),
          for (int i = 0; i < CalendarRange.months.length; i++)
            ListTile(
              selected: i == current,
              selectedColor: Palette.maroon,
              title: Text(
                Te.monthYear(
                  CalendarRange.months[i].year,
                  CalendarRange.months[i].month,
                ),
                style: text.bodyLarge?.copyWith(
                  color: i == current ? Palette.maroon : Palette.ink,
                  fontWeight: i == current ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              trailing: i == current
                  ? const Icon(Icons.check, color: Palette.maroon)
                  : null,
              onTap: () => Navigator.of(context).pop(i),
            ),
        ],
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Palette.gold,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
