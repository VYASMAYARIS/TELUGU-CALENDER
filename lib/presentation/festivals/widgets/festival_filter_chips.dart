/// Type and region filter chips for the festival browser.
///
/// A horizontally scrolling row of toggle chips: the first group narrows the
/// catalogue to a single [FestivalType], the second to a single [Region].
/// At most one chip per group is selected; tapping the selected chip clears
/// that filter (reports null back to the caller).
library;

import 'package:material_ui/material_ui.dart';

import '../../../core/telugu.dart';
import '../../../domain/models.dart';
import '../../theme/palette.dart';

class FestivalFilterChips extends StatelessWidget {
  const FestivalFilterChips({
    super.key,
    required this.type,
    required this.region,
    required this.onTypeChanged,
    required this.onRegionChanged,
  });

  /// Currently selected type, or null when the type filter is off.
  final FestivalType? type;

  /// Currently selected region, or null when the region filter is off.
  final Region? region;

  /// Called with the new type, or null when the selected chip is tapped again.
  final ValueChanged<FestivalType?> onTypeChanged;

  /// Called with the new region, or null when the selected chip is tapped
  /// again.
  final ValueChanged<Region?> onRegionChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: <Widget>[
          for (final FestivalType t in FestivalType.values) ...<Widget>[
            _FilterChip(
              label: Te.festivalType(t),
              selected: type == t,
              onSelected: (bool on) => onTypeChanged(on ? t : null),
            ),
            const SizedBox(width: 8),
          ],
          const _GroupDivider(),
          for (final Region r in Region.values) ...<Widget>[
            _FilterChip(
              label: Te.region(r),
              selected: region == r,
              onSelected: (bool on) => onRegionChanged(on ? r : null),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      backgroundColor: Palette.ivory,
      selectedColor: Palette.maroon,
      labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: selected ? Palette.onMaroon : Palette.ink,
      ),
      side: BorderSide(color: selected ? Palette.maroon : Palette.gold),
      shape: const StadiumBorder(),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

/// A thin vertical gold hairline separating the type and region groups.
class _GroupDivider extends StatelessWidget {
  const _GroupDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: Palette.hairlineWidth,
      height: 24,
      margin: const EdgeInsets.only(right: 8),
      color: Palette.gold,
    );
  }
}
