/// One tappable festival row: motif thumbnail, Telugu name, a type/region
/// tag line and, on the right, the countdown and next civil date.
///
/// Rendered with a leading [FestivalArt] box, maroon display name and a
/// gold-hairline divider supplied by the surrounding list. No card chrome.
library;

import 'package:material_ui/material_ui.dart';

import '../../../core/telugu.dart';
import '../../../domain/models.dart';
import '../../theme/palette.dart';
import '../../widgets/festival_art.dart';

class FestivalRow extends StatelessWidget {
  const FestivalRow({
    super.key,
    required this.festival,
    required this.onTap,
    this.date,
    this.daysLeft,
  });

  final Festival festival;
  final VoidCallback onTap;

  /// Date to show on the right. When null the date column is omitted.
  final DateTime? date;

  /// Days until [date]. When non-null a 'ఈ రోజే / రేపు / ఇంకా n రోజులు'
  /// countdown is shown above the date.
  final int? daysLeft;

  String _tagLine() {
    final String regions = festival.region
        .map((Region r) => Te.region(r))
        .join(', ');
    final String type = Te.festivalType(festival.type);
    return regions.isEmpty ? type : '$type · $regions';
  }

  String _semanticLabel() {
    final StringBuffer b = StringBuffer(festival.displayName);
    if (daysLeft != null) b.write(', ${Te.daysLeft(daysLeft!)}');
    if (date != null) b.write(', ${Te.dateMedium(date!)}');
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: _semanticLabel(),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 40,
                height: 40,
                child: ExcludeSemantics(
                  child: FestivalArt(artKey: festival.art),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      festival.displayName,
                      style: text.titleMedium?.copyWith(color: Palette.maroon),
                    ),
                    const SizedBox(height: 2),
                    Text(_tagLine(), style: text.bodySmall),
                  ],
                ),
              ),
              if (date != null) ...<Widget>[
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    if (daysLeft != null)
                      Text(
                        Te.daysLeft(daysLeft!),
                        style: text.titleSmall?.copyWith(color: Palette.leaf),
                      ),
                    Text(Te.dateMedium(date!), style: text.bodySmall),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
