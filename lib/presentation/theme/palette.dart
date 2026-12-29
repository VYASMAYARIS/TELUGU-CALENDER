import 'package:material_ui/material_ui.dart';

/// The complete colour palette for తెలుగు క్యాలెండర్ 2027.
///
/// These six colours are the entire palette defined in design.md section 4.
/// No other file should introduce a raw colour literal; add a semantic alias
/// to this class instead so the palette stays auditable in one place.
abstract final class Palette {
  Palette._();

  // ---------------------------------------------------------------------
  // Base palette (design.md section 4)
  // ---------------------------------------------------------------------

  /// Header, primary brand colour, festival diamond marker.
  static const Color maroon = Color(0xFF812E2D);

  /// Page / sheet surface.
  static const Color ivory = Color(0xFFFBF7EE);

  /// Hairline dividers and the Pournami ring.
  static const Color gold = Color(0xFFC49A50);

  /// Body and numeral text.
  static const Color ink = Color(0xFF24231F);

  /// Pournami / positive states and the Ekadashi dot.
  static const Color leaf = Color(0xFF466B50);

  /// Sundays, government holidays and the filled Amavasya dot.
  static const Color vermilion = Color(0xFFC94B32);

  // ---------------------------------------------------------------------
  // Semantic aliases — named by role so widgets read declaratively.
  // ---------------------------------------------------------------------

  /// Colour drawn on top of [maroon] (header title, app bar icons).
  static const Color onMaroon = ivory;

  /// Default text colour on [ivory].
  static const Color onIvory = ink;

  /// Row separators: 0.5 dp gold-tinted hairline, per design.md section 4.
  static const Color hairline = Color(0x33C49A50);

  /// Sunday numerals and holiday underline bars.
  static const Color sunday = vermilion;

  /// Government holiday emphasis.
  static const Color holiday = vermilion;

  /// Small diamond shown below a numeral when the day carries a festival.
  static const Color festivalMarker = maroon;

  /// Ring stroked around a Pournami numeral.
  static const Color pournamiRing = gold;

  /// Solid disc painted behind an Amavasya numeral (numeral inverts to ivory).
  static const Color amavasyaDisc = ink;

  /// Secondary / supporting text such as tithi labels.
  static const Color inkMuted = Color(0x9924231F);

  /// Width of the hairline divider in logical pixels.
  static const double hairlineWidth = 0.5;
}
