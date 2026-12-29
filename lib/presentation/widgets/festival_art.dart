import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'package:telugu_calendar_2027/presentation/theme/palette.dart';

/// Original flat line-art festival motifs.
///
/// Every motif is drawn on a 100 x 100 design grid (scaled to [size]) in a
/// shared vocabulary: maroon outlines with round caps and joins, flat fills
/// from the app palette (at most three per motif) and generous negative
/// space. Unknown keys fall back to the `lotus` motif.
class FestivalArt extends StatelessWidget {
  const FestivalArt({
    super.key,
    required this.artKey,
    this.size = 48,
    this.semanticLabel,
  });

  /// Motif identifier, one of [keys]. Unknown values draw the lotus.
  final String artKey;

  /// Edge length of the square in logical pixels.
  final double size;

  /// Accessible description. When null the art is excluded from semantics.
  final String? semanticLabel;

  /// Every supported motif key.
  static const List<String> keys = [
    'kite',
    'bonfire',
    'cattle',
    'toran',
    'lingam',
    'bow',
    'bonam',
    'bathukamma',
    'kalasham',
    'modak',
    'jammi',
    'diya',
    'lamp_row',
    'karthika_deepam',
    'tulasi',
    'trident',
    'moon_modak',
    'full_moon',
    'new_moon',
    'flute',
    'lotus',
    'seal',
    'sun_chariot',
    'temple_car',
    'veena',
    'colours',
    'serpent',
    'palm_leaf',
    'conch',
    'pillar',
    'mace',
    'rakhi',
    'vel',
    'muggu',
  ];

  @override
  Widget build(BuildContext context) {
    final Widget art = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _FestivalArtPainter(artKey, size)),
    );
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: art);
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(child: art),
    );
  }
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

const double _kStroke = 3.2;
const double _kFine = 2.0;

typedef _Motif = void Function(_Pen p);

const Map<String, _Motif> _motifs = {
  'kite': _kite,
  'bonfire': _bonfire,
  'cattle': _cattle,
  'toran': _toran,
  'lingam': _lingam,
  'bow': _bow,
  'bonam': _bonam,
  'bathukamma': _bathukamma,
  'kalasham': _kalasham,
  'modak': _modak,
  'jammi': _jammi,
  'diya': _diya,
  'lamp_row': _lampRow,
  'karthika_deepam': _karthikaDeepam,
  'tulasi': _tulasi,
  'trident': _trident,
  'moon_modak': _moonModak,
  'full_moon': _fullMoon,
  'new_moon': _newMoon,
  'flute': _flute,
  'lotus': _lotus,
  'seal': _seal,
  'sun_chariot': _sunChariot,
  'temple_car': _templeCar,
  'veena': _veena,
  'colours': _colours,
  'serpent': _serpent,
  'palm_leaf': _palmLeaf,
  'conch': _conch,
  'pillar': _pillar,
  'mace': _mace,
  'rakhi': _rakhi,
  'vel': _vel,
  'muggu': _muggu,
};

class _FestivalArtPainter extends CustomPainter {
  const _FestivalArtPainter(this.artKey, this.extent);

  final String artKey;
  final double extent;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side <= 0) return;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side / 100);
    final motif = _motifs[artKey] ?? _lotus;
    motif(_Pen(canvas));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FestivalArtPainter oldDelegate) =>
      oldDelegate.artKey != artKey || oldDelegate.extent != extent;
}

/// Drawing helpers sharing one stroke vocabulary.
class _Pen {
  _Pen(this.canvas);

  final Canvas canvas;

  /// Accumulated local scale from [place], used to keep stroke widths
  /// constant in design-grid units.
  double _scale = 1;

  Paint _stroke(double width, Color color) => Paint()
    ..style = PaintingStyle.stroke
    ..color = color
    ..strokeWidth = width / _scale
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  Paint _fill(Color color) => Paint()
    ..style = PaintingStyle.fill
    ..color = color
    ..isAntiAlias = true;

  /// Fills (optionally) then outlines [path] in maroon.
  void shape(Path path, [Color? fill, double width = _kStroke]) {
    if (fill != null) canvas.drawPath(path, _fill(fill));
    canvas.drawPath(path, _stroke(width, Palette.maroon));
  }

  void fillOnly(Path path, Color fill) => canvas.drawPath(path, _fill(fill));

  void line(
    Path path, {
    double width = _kStroke,
    Color color = Palette.maroon,
  }) => canvas.drawPath(path, _stroke(width, color));

  void seg(
    Offset a,
    Offset b, {
    double width = _kStroke,
    Color color = Palette.maroon,
  }) => canvas.drawLine(a, b, _stroke(width, color));

  void circle(Offset c, double r, [Color? fill, double width = _kStroke]) =>
      shape(Path()..addOval(Rect.fromCircle(center: c, radius: r)), fill, width);

  void oval(Rect r, [Color? fill, double width = _kStroke]) =>
      shape(Path()..addOval(r), fill, width);

  void rrect(Rect r, double radius, [Color? fill, double width = _kStroke]) =>
      shape(
        Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius))),
        fill,
        width,
      );

  void dot(Offset c, double r, [Color color = Palette.maroon]) =>
      canvas.drawCircle(c, r, _fill(color));

  void poly(List<Offset> pts, [Color? fill, double width = _kStroke]) =>
      shape(Path()..addPolygon(pts, true), fill, width);

  /// Pointed leaf / petal from [base] to [tip], roughly [width] wide.
  Path leafPath(Offset base, Offset tip, double width) {
    final d = tip - base;
    final len = d.distance;
    final n = Offset(-d.dy / len, d.dx / len) * (width * 0.66);
    final a1 = base + d * 0.2 + n;
    final a2 = base + d * 0.65 + n;
    final b1 = base + d * 0.65 - n;
    final b2 = base + d * 0.2 - n;
    return Path()
      ..moveTo(base.dx, base.dy)
      ..cubicTo(a1.dx, a1.dy, a2.dx, a2.dy, tip.dx, tip.dy)
      ..cubicTo(b1.dx, b1.dy, b2.dx, b2.dy, base.dx, base.dy)
      ..close();
  }

  void leaf(
    Offset base,
    Offset tip,
    double width, {
    Color? fill = Palette.leaf,
    bool vein = true,
    double outline = _kStroke,
  }) {
    shape(leafPath(base, tip, width), fill, outline);
    if (vein) {
      seg(base + (tip - base) * 0.12, base + (tip - base) * 0.78,
          width: _kFine * 0.8);
    }
  }

  /// Rounded bar from [a] to [b].
  void capsule(Offset a, Offset b, double width, [Color? fill]) {
    final d = b - a;
    canvas.save();
    canvas.translate(a.dx, a.dy);
    canvas.rotate(math.atan2(d.dy, d.dx));
    rrect(Rect.fromLTWH(0, -width / 2, d.distance, width), width / 2, fill);
    canvas.restore();
  }

  /// Teardrop flame standing on [base], [h] tall.
  Path flamePath(Offset base, double h, double w) => Path()
    ..moveTo(base.dx, base.dy)
    ..cubicTo(base.dx - w * 1.15, base.dy, base.dx - w * 0.45,
        base.dy - h * 0.5, base.dx, base.dy - h)
    ..cubicTo(base.dx + w * 0.45, base.dy - h * 0.5, base.dx + w * 1.15,
        base.dy, base.dx, base.dy)
    ..close();

  /// Runs [body] in a local frame at [origin], scaled and rotated.
  void place(Offset origin, double scale, void Function() body,
      {double angle = 0}) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    if (angle != 0) canvas.rotate(angle);
    canvas.scale(scale);
    final previous = _scale;
    _scale = previous * scale;
    body();
    _scale = previous;
    canvas.restore();
  }

  /// Runs [body] rotated by [angle] about [pivot] (absolute coordinates).
  void rotated(Offset pivot, double angle, void Function() body) {
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angle);
    canvas.translate(-pivot.dx, -pivot.dy);
    body();
    canvas.restore();
  }
}

// ---------------------------------------------------------------------------
// Geometry helpers
// ---------------------------------------------------------------------------

Offset _quadAt(Offset a, Offset c, Offset b, double t) =>
    a * ((1 - t) * (1 - t)) + c * (2 * t * (1 - t)) + b * (t * t);

Offset _quadTangent(Offset a, Offset c, Offset b, double t) {
  final v = (c - a) * (2 * (1 - t)) + (b - c) * (2 * t);
  return v / v.distance;
}

Offset _rotate(Offset v, double angle) => Offset(
      v.dx * math.cos(angle) - v.dy * math.sin(angle),
      v.dx * math.sin(angle) + v.dy * math.cos(angle),
    );

Offset _polar(Offset c, double r, double angle) =>
    c + Offset(math.cos(angle), math.sin(angle)) * r;

Path _quad(Offset a, Offset c, Offset b) => Path()
  ..moveTo(a.dx, a.dy)
  ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);

/// Smooth closed curve through [pts] (Catmull-Rom converted to cubics).
Path _smoothClosed(List<Offset> pts) {
  final n = pts.length;
  final path = Path()..moveTo(pts[0].dx, pts[0].dy);
  for (var i = 0; i < n; i++) {
    final p0 = pts[(i - 1 + n) % n];
    final p1 = pts[i];
    final p2 = pts[(i + 1) % n];
    final p3 = pts[(i + 2) % n];
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return path..close();
}

/// A stem (quadratic curve) carrying paired leaflets.
void _sprig(
  _Pen p,
  Offset a,
  Offset c,
  Offset b, {
  required int pairs,
  required double length,
  required double width,
  double from = 0.25,
  double to = 0.86,
  double spread = 0.95,
  Color fill = Palette.leaf,
  Color? tipFill,
  double outline = 2.2,
}) {
  p.line(_quad(a, c, b), width: 2.6);
  for (var i = 0; i < pairs; i++) {
    final f = pairs == 1 ? 0.0 : i / (pairs - 1);
    final t = from + (to - from) * f;
    final pos = _quadAt(a, c, b, t);
    final dir = _quadTangent(a, c, b, t);
    final l = length * (1 - 0.3 * f);
    final w = width * (1 - 0.25 * f);
    for (final s in const [-1.0, 1.0]) {
      p.leaf(pos, pos + _rotate(dir, s * spread) * l, w,
          fill: fill, vein: false, outline: outline);
    }
  }
  final end = _quadTangent(a, c, b, 1);
  p.leaf(b, b + end * length * 0.85, width * 0.8,
      fill: tipFill ?? fill, vein: false, outline: outline);
}

/// Modakam outline: a pleated dome with a pinched tip.
Path _modakPath(double cx, double base, double w, double h) => Path()
  ..moveTo(cx, base - h)
  ..cubicTo(cx + w * 0.3, base - h * 0.72, cx + w, base - h * 0.5, cx + w,
      base - h * 0.16)
  ..quadraticBezierTo(cx + w, base, cx, base)
  ..quadraticBezierTo(cx - w, base, cx - w, base - h * 0.16)
  ..cubicTo(cx - w, base - h * 0.5, cx - w * 0.3, base - h * 0.72, cx,
      base - h)
  ..close();

void _drawModak(_Pen p, double cx, double base, double w, double h,
    Color fill) {
  p.shape(_modakPath(cx, base, w, h), fill);
  for (final f in const [-0.55, 0.0, 0.55]) {
    p.line(
      _quad(Offset(cx, base - h + 3), Offset(cx + f * w * 1.05, base - h * 0.5),
          Offset(cx + f * w * 0.8, base - 2.5)),
      width: _kFine,
    );
  }
}

/// Clay lamp in a local frame: origin at the bottom centre, 68 wide, 74 tall.
void _diyaLocal(_Pen p) {
  p.rrect(const Rect.fromLTRB(-11, -6, 11, 0), 2.5, Palette.vermilion);
  final bowl = Path()
    ..moveTo(-34, -30)
    ..lineTo(34, -30)
    ..cubicTo(32, -14, 18, -5, 0, -5)
    ..cubicTo(-18, -5, -32, -14, -34, -30)
    ..close();
  p.shape(bowl, Palette.vermilion);
  p.line(_quad(const Offset(-22, -18), const Offset(0, -9), const Offset(22, -18)),
      width: _kFine);
  p.oval(const Rect.fromLTRB(-34, -35, 34, -25), Palette.gold);
  p.shape(p.flamePath(const Offset(0, -32), 42, 13), Palette.gold);
  p.fillOnly(p.flamePath(const Offset(0, -35), 20, 6), Palette.vermilion);
}

// ---------------------------------------------------------------------------
// Motifs
// ---------------------------------------------------------------------------

/// Sankranti: diamond patang with a ribboned tail.
void _kite(_Pen p) {
  p.rotated(const Offset(50, 50), -0.2, () {
    p.line(
      Path()
        ..moveTo(50, 77)
        ..cubicTo(40, 82, 60, 86, 52, 93),
      width: 2.4,
    );
    p.leaf(const Offset(50, 84), const Offset(40, 81), 7,
        fill: Palette.vermilion, vein: false, outline: 2.2);
    p.leaf(const Offset(51, 84), const Offset(61, 87), 7,
        fill: Palette.vermilion, vein: false, outline: 2.2);
    p.poly(const [Offset(50, 68), Offset(42, 78), Offset(58, 78)], Palette.leaf);
    const top = Offset(50, 6);
    const right = Offset(81, 36);
    const bottom = Offset(50, 68);
    const left = Offset(19, 36);
    p.fillOnly(Path()..addPolygon(const [top, right, bottom], true), Palette.gold);
    p.fillOnly(Path()..addPolygon(const [top, left, bottom], true),
        Palette.vermilion);
    p.seg(top, bottom, width: 2.4);
    p.line(_quad(left, const Offset(50, 20), right), width: 2.4);
    p.poly(const [top, right, bottom, left]);
  });
}

/// Bhogi: crossed logs under a forked flame.
void _bonfire(_Pen p) {
  final outer = Path()
    ..moveTo(50, 77)
    ..cubicTo(31, 77, 23, 62, 29, 47)
    ..cubicTo(32, 54, 36, 56, 40, 54)
    ..cubicTo(37, 40, 44, 24, 52, 11)
    ..cubicTo(54, 26, 64, 32, 66, 46)
    ..cubicTo(68, 42, 70, 39, 71, 35)
    ..cubicTo(81, 52, 75, 77, 50, 77)
    ..close();
  p.shape(outer, Palette.vermilion);
  final inner = Path()
    ..moveTo(50, 75)
    ..cubicTo(40, 75, 36, 65, 41, 56)
    ..cubicTo(44, 60, 47, 60, 48, 57)
    ..cubicTo(48, 48, 52, 41, 55, 35)
    ..cubicTo(57, 45, 64, 51, 62, 61)
    ..cubicTo(61, 69, 57, 75, 50, 75)
    ..close();
  p.shape(inner, Palette.gold, _kFine);
  p.capsule(const Offset(16, 72), const Offset(84, 86), 10, Palette.gold);
  p.capsule(const Offset(16, 86), const Offset(84, 72), 10, Palette.gold);
  p.circle(const Offset(80, 73.2), 2.2, null, _kFine);
  p.circle(const Offset(20, 73.2), 2.2, null, _kFine);
  p.dot(const Offset(25, 30), 2.4, Palette.vermilion);
  p.dot(const Offset(78, 22), 2.0, Palette.vermilion);
  p.dot(const Offset(31, 18), 1.6, Palette.gold);
}

/// Kanuma: bull's head with painted horns and forehead ornament.
void _cattle(_Pen p) {
  for (final mirror in const [false, true]) {
    Offset f(double x, double y) =>
        mirror ? Offset(100 - x, y) : Offset(x, y);
    final horn = Path()
      ..moveTo(f(37, 36).dx, 36)
      ..cubicTo(f(25, 34).dx, 34, f(15, 24).dx, 24, f(17, 9).dx, 9)
      ..cubicTo(f(25, 20).dx, 20, f(32, 27).dx, 27, f(43, 31).dx, 31)
      ..close();
    p.shape(horn, Palette.vermilion);
    p.seg(f(21, 24), f(27, 21), width: _kFine);
    p.seg(f(26, 29), f(31, 25), width: _kFine);
    p.leaf(f(36, 42), f(14, 48), 10, fill: Palette.ivory, vein: false);
  }
  final face = Path()
    ..moveTo(34, 36)
    ..cubicTo(34, 29, 66, 29, 66, 36)
    ..cubicTo(66, 50, 62, 62, 60, 70)
    ..lineTo(40, 70)
    ..cubicTo(38, 62, 34, 50, 34, 36)
    ..close();
  p.shape(face, Palette.ivory);
  p.oval(const Rect.fromLTRB(36, 66, 64, 90), Palette.ivory);
  p.dot(const Offset(44.5, 80), 2.2);
  p.dot(const Offset(55.5, 80), 2.2);
  p.dot(const Offset(42.5, 54), 2.4);
  p.dot(const Offset(57.5, 54), 2.4);
  p.line(_quad(const Offset(36, 37), const Offset(50, 47), const Offset(64, 37)),
      width: _kFine);
  p.poly(const [Offset(50, 41), Offset(54, 46), Offset(50, 51), Offset(46, 46)],
      Palette.gold, _kFine);
}

/// Ugadi: mango-leaf festoon with marigolds.
void _toran(_Pen p) {
  const a = Offset(10, 18);
  const c = Offset(50, 34);
  const b = Offset(90, 18);
  p.line(_quad(a, c, b));
  p.dot(a, 3.2);
  p.dot(b, 3.2);
  const ts = [0.1, 0.3, 0.5, 0.7, 0.9];
  const lengths = [38.0, 47.0, 54.0, 47.0, 38.0];
  for (var i = 0; i < ts.length; i++) {
    final at = _quadAt(a, c, b, ts[i]);
    final tip = Offset(at.dx + (at.dx - 50) * 0.12, at.dy + lengths[i]);
    p.leaf(at, tip, 15);
  }
  const flowers = [0.2, 0.4, 0.6, 0.8];
  for (var i = 0; i < flowers.length; i++) {
    final at = _quadAt(a, c, b, flowers[i]);
    p.circle(at + const Offset(0, 1), 4.6,
        i.isEven ? Palette.vermilion : Palette.gold);
    p.dot(at + const Offset(0, 1), 1.2);
  }
}

/// Maha Shivaratri: lingam on its peetham, crowned by bilva leaves.
void _lingam(_Pen p) {
  p.leaf(const Offset(50, 31), const Offset(30, 15), 13);
  p.leaf(const Offset(50, 31), const Offset(70, 15), 13);
  p.leaf(const Offset(50, 31), const Offset(50, 8), 14);
  final linga = Path()
    ..moveTo(36, 70)
    ..lineTo(36, 47)
    ..arcToPoint(const Offset(64, 47), radius: const Radius.circular(14))
    ..lineTo(64, 70)
    ..close();
  p.shape(linga, Palette.ivory);
  for (final y in const [45.0, 50.0, 55.0]) {
    p.seg(Offset(41, y), Offset(59, y), width: _kFine);
  }
  p.dot(const Offset(50, 50), 2.6);
  p.rrect(const Rect.fromLTRB(24, 78, 76, 88), 3, Palette.gold);
  final peetham = Path()
    ..moveTo(18, 68)
    ..lineTo(78, 68)
    ..quadraticBezierTo(90, 68, 93, 73)
    ..quadraticBezierTo(90, 78, 78, 78)
    ..lineTo(18, 78)
    ..quadraticBezierTo(13, 73, 18, 68)
    ..close();
  p.shape(peetham, Palette.gold);
}

/// Sri Rama Navami: Kodanda bow with a nocked arrow.
void _bow(_Pen p) {
  p.place(const Offset(-3, 0), 1, () {
    p.seg(const Offset(40, 11), const Offset(40, 89), width: _kFine);
    final bow = Path()
      ..moveTo(40, 10)
      ..cubicTo(10, 26, 10, 74, 40, 90)
      ..cubicTo(19, 72, 19, 28, 40, 10)
      ..close();
    p.shape(bow, Palette.gold);
    p.rrect(const Rect.fromLTRB(16.5, 43, 23.5, 57), 2, Palette.vermilion, _kFine);
    p.seg(const Offset(36, 50), const Offset(84, 50));
    p.leaf(const Offset(56, 49), const Offset(43, 41), 9, vein: false);
    p.leaf(const Offset(56, 51), const Offset(43, 59), 9, vein: false);
    p.poly(const [Offset(80, 43), Offset(94, 50), Offset(80, 57)],
        Palette.vermilion);
  });
}

/// Bonalu: decorated pot with neem sprigs, a lit lamp on its mouth.
void _bonam(_Pen p) {
  for (final mirror in const [false, true]) {
    Offset f(double x, double y) =>
        mirror ? Offset(100 - x, y) : Offset(x, y);
    p.leaf(f(42, 46), f(15, 38), 8, vein: false);
    p.leaf(f(42, 48), f(17, 56), 8, vein: false);
    p.leaf(f(43, 44), f(25, 27), 8, vein: false);
  }
  p.circle(const Offset(50, 68), 22, Palette.gold);
  p.poly(const [Offset(40, 40), Offset(60, 40), Offset(58, 48), Offset(42, 48)],
      Palette.gold);
  p.oval(const Rect.fromLTRB(34, 36, 66, 44), Palette.gold);
  p.line(_quad(const Offset(30, 60), const Offset(50, 67), const Offset(70, 60)),
      width: _kFine);
  for (final x in const [37.0, 43.5, 50.0, 56.5, 63.0]) {
    p.dot(Offset(x, 69 - (x - 50).abs() * 0.12), 2.3, Palette.vermilion);
  }
  p.line(_quad(const Offset(32, 76), const Offset(50, 83), const Offset(68, 76)),
      width: _kFine);
  p.place(const Offset(50, 38), 0.36, () => _diyaLocal(p));
}

/// Bathukamma: conical flower tiers on a plate.
void _bathukamma(_Pen p) {
  p.oval(const Rect.fromLTRB(14, 78, 86, 91), Palette.gold);
  const bottoms = [82.0, 70.0, 58.0, 46.0, 35.0];
  const tops = [70.0, 58.0, 46.0, 35.0, 26.0];
  const colours = [
    Palette.leaf,
    Palette.vermilion,
    Palette.gold,
    Palette.leaf,
    Palette.vermilion,
  ];
  double hw(double y) => 8 + (y - 26) / 56 * 25;
  p.circle(const Offset(50, 22), 5.5, Palette.gold);
  for (var i = tops.length - 1; i >= 0; i--) {
    final yb = bottoms[i];
    final yt = tops[i];
    final wb = hw(yb);
    final wt = hw(yt);
    final path = Path()
      ..moveTo(50 - wb, yb)
      ..quadraticBezierTo(50, yb + 5, 50 + wb, yb)
      ..lineTo(50 + wt, yt);
    final n = math.max(2, (wt * 2 / 9).round());
    for (var k = 0; k < n; k++) {
      final x1 = 50 + wt - 2 * wt * k / n;
      final x2 = 50 + wt - 2 * wt * (k + 1) / n;
      path.quadraticBezierTo((x1 + x2) / 2, yt - 6, x2, yt);
    }
    path.close();
    p.shape(path, colours[i]);
  }
}

/// Purna kalasham: pot crowned with a coconut and mango leaves.
void _kalasham(_Pen p) {
  for (final mirror in const [false, true]) {
    Offset f(double x, double y) =>
        mirror ? Offset(100 - x, y) : Offset(x, y);
    p.leaf(f(48, 46), f(13, 40), 13);
    p.leaf(f(48, 45), f(19, 24), 13);
    p.leaf(f(49, 44), f(33, 12), 13);
  }
  p.oval(const Rect.fromLTRB(38, 19, 62, 46), Palette.ivory);
  p.line(_quad(const Offset(42, 24), const Offset(50, 19), const Offset(58, 24)),
      width: _kFine);
  p.leaf(const Offset(50, 21), const Offset(50, 11), 6,
      fill: Palette.gold, vein: false, outline: _kFine);
  p.circle(const Offset(50, 71), 20, Palette.gold);
  p.poly(const [Offset(40, 47), Offset(60, 47), Offset(63, 55), Offset(37, 55)],
      Palette.gold);
  p.oval(const Rect.fromLTRB(32, 42, 68, 50), Palette.gold);
  p.line(_quad(const Offset(31, 66), const Offset(50, 73), const Offset(69, 66)),
      width: _kFine);
  for (final x in const [39.0, 50.0, 61.0]) {
    p.dot(Offset(x, 78 - (x - 50).abs() * 0.2), 2.4);
  }
}

/// Vinayaka Chavithi: three modakams on a banana leaf.
void _modak(_Pen p) {
  p.leaf(const Offset(9, 83), const Offset(91, 83), 15);
  _drawModak(p, 50, 56, 15, 38, Palette.gold);
  _drawModak(p, 33, 82, 16, 37, Palette.gold);
  _drawModak(p, 67, 82, 16, 37, Palette.gold);
}

/// Dasara: jammi (shami) sprig with fine paired leaflets.
void _jammi(_Pen p) {
  const a = Offset(46, 93);
  const c = Offset(42, 52);
  const b = Offset(58, 16);
  final l = _quadAt(a, c, b, 0.3);
  final r = _quadAt(a, c, b, 0.52);
  _sprig(p, l, l + const Offset(-12, -6), const Offset(20, 46),
      pairs: 4, length: 14, width: 8, from: 0.22, tipFill: Palette.gold);
  _sprig(p, r, r + const Offset(14, -4), const Offset(80, 40),
      pairs: 4, length: 14, width: 8, from: 0.22, tipFill: Palette.gold);
  _sprig(p, a, c, b,
      pairs: 4, length: 14, width: 8.5, from: 0.64, to: 0.92,
      tipFill: Palette.gold);
}

/// A single clay diya.
void _diya(_Pen p) => p.place(const Offset(50, 90), 1, () => _diyaLocal(p));

/// Deepavali: three diyas on a tray.
void _lampRow(_Pen p) {
  p.place(const Offset(21, 70), 0.42, () => _diyaLocal(p));
  p.place(const Offset(79, 70), 0.42, () => _diyaLocal(p));
  p.place(const Offset(50, 70), 0.6, () => _diyaLocal(p));
  p.rrect(const Rect.fromLTRB(8, 70, 92, 78), 3.5, Palette.gold);
  for (final x in const [26.0, 38.0, 50.0, 62.0, 74.0]) {
    p.dot(Offset(x, 85), 2.0, Palette.vermilion);
  }
}

/// Karthika: lamp floating on a leaf boat.
void _karthikaDeepam(_Pen p) {
  p.place(const Offset(50, 72), 0.6, () => _diyaLocal(p));
  final boat = Path()
    ..moveTo(12, 59)
    ..cubicTo(26, 80, 74, 80, 88, 59)
    ..cubicTo(70, 70, 30, 70, 12, 59)
    ..close();
  p.shape(boat, Palette.leaf);
  p.line(_quad(const Offset(20, 64), const Offset(50, 80), const Offset(80, 64)),
      width: _kFine * 0.8);
  for (final row in const [(83.0, 14.0, 86.0), (90.0, 28.0, 72.0)]) {
    final path = Path()..moveTo(row.$2, row.$1);
    for (var x = row.$2; x < row.$3; x += 8) {
      path.quadraticBezierTo(x + 2, row.$1 - 3, x + 4, row.$1);
      path.quadraticBezierTo(x + 6, row.$1 + 3, x + 8, row.$1);
    }
    p.line(path, width: 2.4);
  }
}

/// Tulasi plant in a square brindavan.
void _tulasi(_Pen p) {
  _sprig(p, const Offset(50, 49), const Offset(40, 36), const Offset(28, 22),
      pairs: 3, length: 9, width: 8, from: 0.35, tipFill: Palette.vermilion);
  _sprig(p, const Offset(50, 49), const Offset(60, 36), const Offset(72, 22),
      pairs: 3, length: 9, width: 8, from: 0.35, tipFill: Palette.vermilion);
  _sprig(p, const Offset(50, 49), const Offset(50, 30), const Offset(50, 15),
      pairs: 3, length: 10, width: 8.5, from: 0.3, tipFill: Palette.vermilion);
  p.rrect(const Rect.fromLTRB(31, 54, 69, 85), 1.5, Palette.gold);
  final niche = Path()
    ..moveTo(43, 81)
    ..lineTo(43, 70)
    ..arcToPoint(const Offset(57, 70), radius: const Radius.circular(7))
    ..lineTo(57, 81)
    ..close();
  p.shape(niche, Palette.vermilion);
  p.rrect(const Rect.fromLTRB(25, 48, 75, 56), 2, Palette.gold);
  p.rrect(const Rect.fromLTRB(25, 84, 75, 91), 2, Palette.gold);
  p.dot(const Offset(36, 60), 1.6);
  p.dot(const Offset(64, 60), 1.6);
}

/// Trishula with a small damaru.
void _trident(_Pen p) {
  p.capsule(const Offset(50, 50), const Offset(50, 92), 6.5, Palette.gold);
  for (final mirror in const [false, true]) {
    Offset f(double x, double y) =>
        mirror ? Offset(100 - x, y) : Offset(x, y);
    final prong = Path()
      ..moveTo(f(46, 52).dx, 52)
      ..cubicTo(f(28, 52).dx, 52, f(18, 42).dx, 42, f(22, 15).dx, 15)
      ..cubicTo(f(28, 31).dx, 31, f(34, 40).dx, 40, f(46, 42).dx, 42)
      ..close();
    p.shape(prong, Palette.gold);
  }
  final spear = Path()
    ..moveTo(50, 8)
    ..cubicTo(58, 19, 58, 31, 54, 46)
    ..lineTo(46, 46)
    ..cubicTo(42, 31, 42, 19, 50, 8)
    ..close();
  p.shape(spear, Palette.gold);
  p.rrect(const Rect.fromLTRB(39, 43, 61, 51), 3, Palette.gold);
  p.poly(const [Offset(41, 59), Offset(59, 59), Offset(50, 67)],
      Palette.vermilion);
  p.poly(const [Offset(41, 75), Offset(59, 75), Offset(50, 67)],
      Palette.vermilion);
  p.line(_quad(const Offset(50, 67), const Offset(60, 70), const Offset(64, 78)),
      width: _kFine);
  p.dot(const Offset(64, 79), 2.2, Palette.maroon);
}

/// Sankashti: crescent moon rising over a modakam.
void _moonModak(_Pen p) {
  final crescent = Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: const Offset(46, 27), radius: 18)),
    Path()..addOval(Rect.fromCircle(center: const Offset(54, 20), radius: 15)),
  );
  p.shape(crescent, Palette.gold);
  p.dot(const Offset(76, 18), 2.2, Palette.gold);
  p.dot(const Offset(82, 34), 1.6, Palette.gold);
  p.leaf(const Offset(14, 85), const Offset(86, 85), 12);
  _drawModak(p, 50, 84, 21, 38, Palette.ivory);
}

/// Pournami: full disc with a soft halo ring.
void _fullMoon(_Pen p) {
  const c = Offset(50, 50);
  p.circle(c, 41, null, 2.4);
  p.circle(c, 31, Palette.gold);
  final crater = Palette.ivory.withValues(alpha: 0.55);
  p.dot(const Offset(40, 42), 6, crater);
  p.dot(const Offset(60, 58), 5, crater);
  p.dot(const Offset(59, 38), 3, crater);
  p.dot(const Offset(42, 62), 3.5, crater);
}

/// Amavasya: dark disc with a thin gold rim.
void _newMoon(_Pen p) {
  const c = Offset(50, 50);
  p.circle(c, 41, null, 2.4);
  p.circle(c, 31, Palette.ink);
  p.line(Path()..addOval(Rect.fromCircle(center: c, radius: 28.2)),
      width: 1.8, color: Palette.gold);
}

/// Krishna: bamboo flute with a peacock feather.
void _flute(_Pen p) {
  const base = Offset(60, 57);
  const tip = Offset(30, 11);
  final d = tip - base;
  p.line(_quad(base, base + d * 0.3 + const Offset(-3, 0), base + d * 0.55),
      width: _kFine);
  for (var i = 0; i < 4; i++) {
    final at = base + d * (0.25 + i * 0.09);
    final dir = d / d.distance;
    for (final s in const [-1.0, 1.0]) {
      p.seg(at, at + _rotate(dir, s * 1.15) * 8, width: 1.6);
    }
  }
  p.leaf(base + d * 0.3, tip, 27);
  p.place(base + d * 0.76, 1, () {
    p.oval(Rect.fromCenter(center: Offset.zero, width: 19, height: 15),
        Palette.gold, _kFine);
    p.oval(Rect.fromCenter(center: const Offset(1, 0), width: 9, height: 7.5),
        Palette.vermilion, _kFine);
  }, angle: math.atan2(d.dy, d.dx));
  const a = Offset(11, 73);
  const b = Offset(89, 45);
  p.capsule(a, b, 9, Palette.gold);
  final fd = b - a;
  final fn = Offset(-fd.dy, fd.dx) / fd.distance;
  for (final t in const [0.07, 0.12, 0.93]) {
    final at = a + fd * t;
    p.seg(at + fn * 3.6, at - fn * 3.6, width: _kFine);
  }
  for (var i = 0; i < 6; i++) {
    p.dot(a + fd * (0.42 + i * 0.075), 1.8);
  }
  p.dot(a + fd * 0.2, 2.2);
  final hang = a + fd * 0.27;
  p.line(_quad(hang, hang + const Offset(2, 8), hang + const Offset(-1, 14)),
      width: _kFine);
  p.circle(hang + const Offset(-1, 16), 2.6, Palette.vermilion, _kFine);
}

/// Open lotus on a pad.
void _lotus(_Pen p) {
  const base = Offset(50, 77);
  p.leaf(base, const Offset(10, 57), 19, fill: Palette.gold);
  p.leaf(base, const Offset(90, 57), 19, fill: Palette.gold);
  p.leaf(base, const Offset(25, 27), 25, fill: Palette.vermilion);
  p.leaf(base, const Offset(75, 27), 25, fill: Palette.vermilion);
  p.leaf(base, const Offset(50, 13), 29, fill: Palette.vermilion);
  final pad = Path()
    ..moveTo(22, 79)
    ..quadraticBezierTo(50, 94, 78, 79)
    ..quadraticBezierTo(50, 85, 22, 79)
    ..close();
  p.shape(pad, Palette.leaf);
}

/// Government holiday: scalloped rosette seal with ribbons.
void _seal(_Pen p) {
  p.poly(const [Offset(42, 60), Offset(29, 90), Offset(36, 85), Offset(41, 92),
    Offset(53, 64)], Palette.vermilion);
  p.poly(const [Offset(58, 60), Offset(71, 90), Offset(64, 85), Offset(59, 92),
    Offset(47, 64)], Palette.vermilion);
  const c = Offset(50, 42);
  const n = 18;
  const r = 28.0;
  final rosette = Path();
  for (var i = 0; i <= n; i++) {
    final at = _polar(c, r, -math.pi / 2 + i * 2 * math.pi / n);
    if (i == 0) {
      rosette.moveTo(at.dx, at.dy);
    } else {
      final ctrl = _polar(c, r + 8, -math.pi / 2 + (i - 0.5) * 2 * math.pi / n);
      rosette.quadraticBezierTo(ctrl.dx, ctrl.dy, at.dx, at.dy);
    }
  }
  rosette.close();
  p.shape(rosette, Palette.gold);
  p.circle(c, 20, Palette.ivory);
  for (var i = 0; i < 16; i++) {
    p.dot(_polar(c, 16.5, i * math.pi / 8), 1.1);
  }
  for (var i = 0; i < 8; i++) {
    final angle = i * math.pi / 4;
    p.leaf(_polar(c, 2, angle), _polar(c, 12.5, angle), 6.5,
        fill: Palette.vermilion, vein: false, outline: _kFine);
  }
  p.circle(c, 3, Palette.gold, _kFine);
}

/// Ratha Saptami: sun disc rising behind a chariot wheel.
void _sunChariot(_Pen p) {
  const sun = Offset(50, 29);
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    p.poly([
      _polar(sun, 15, a - 0.16),
      _polar(sun, 22, a),
      _polar(sun, 15, a + 0.16),
    ], Palette.vermilion, 2.4);
  }
  p.circle(sun, 13.5, Palette.gold);
  const w = Offset(50, 68);
  p.circle(w, 22, Palette.gold);
  p.circle(w, 16.5, Palette.ivory);
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    p.seg(_polar(w, 5, a), _polar(w, 16.5, a), width: 2.4);
    p.dot(_polar(w, 19.3, a + math.pi / 8), 1.4);
  }
  p.circle(w, 5, Palette.vermilion, 2.4);
}

/// Temple ratham on wheels.
void _templeCar(_Pen p) {
  for (final x in const [30.0, 70.0]) {
    p.circle(Offset(x, 82), 9, Palette.gold);
    p.seg(Offset(x - 6, 82), Offset(x + 6, 82), width: 1.8);
    p.seg(Offset(x, 76), Offset(x, 88), width: 1.8);
    p.circle(Offset(x, 82), 2.4, Palette.vermilion, 1.8);
  }
  p.rrect(const Rect.fromLTRB(14, 67, 86, 75), 2, Palette.gold);
  p.rrect(const Rect.fromLTRB(24, 46, 76, 67), 1, Palette.ivory);
  final arch = Path()
    ..moveTo(41, 67)
    ..lineTo(41, 58)
    ..arcToPoint(const Offset(59, 58), radius: const Radius.circular(9))
    ..lineTo(59, 67)
    ..close();
  p.shape(arch, Palette.vermilion);
  p.seg(const Offset(31, 50), const Offset(31, 63), width: _kFine);
  p.seg(const Offset(69, 50), const Offset(69, 63), width: _kFine);
  p.poly(const [Offset(20, 46), Offset(80, 46), Offset(72, 38), Offset(28, 38)],
      Palette.vermilion);
  p.poly(const [Offset(30, 38), Offset(70, 38), Offset(64, 30), Offset(36, 30)],
      Palette.gold);
  p.poly(const [Offset(37, 30), Offset(63, 30), Offset(58, 22), Offset(42, 22)],
      Palette.vermilion);
  final dome = Path()
    ..moveTo(40, 22)
    ..cubicTo(37, 15, 46, 13, 50, 8)
    ..cubicTo(54, 13, 63, 15, 60, 22)
    ..close();
  p.shape(dome, Palette.gold);
}

/// Saraswati veena: kudam, fretted neck, sorakaya and yali head.
void _veena(_Pen p) {
  p.place(const Offset(-2, 2), 1, () {
    const a = Offset(36, 62);
    const b = Offset(83, 22);
    final d = b - a;
    final n = Offset(-d.dy, d.dx) / d.distance;
    p.circle(const Offset(70, 33) + n * 12, 9.5, Palette.vermilion);
    p.capsule(a, b, 10, Palette.gold);
    for (var i = 0; i < 8; i++) {
      final at = a + d * (0.3 + i * 0.075);
      p.seg(at + n * 5, at - n * 5, width: 1.6);
    }
    final head = Path()
      ..moveTo(80, 21)
      ..cubicTo(82, 10, 94, 10, 92, 18)
      ..cubicTo(91, 23, 85, 23, 86, 18);
    p.line(head);
    p.circle(const Offset(30, 68), 21, Palette.gold);
    p.circle(const Offset(30, 68), 12.5, Palette.ivory);
    for (var i = 0; i < 8; i++) {
      p.dot(_polar(const Offset(30, 68), 8, i * math.pi / 4), 1.2);
    }
    p.seg(const Offset(30, 68), b - d * 0.06, width: 1.2);
    p.seg(const Offset(30, 68) + n * 3, b - d * 0.06 + n * 2.4, width: 1.2);
    p.seg(const Offset(23, 62) , const Offset(30, 75), width: 2.4);
  });
}

/// Holi: three overlapping colour splashes with droplets.
void _colours(_Pen p) {
  Path blob(Offset c, double r, double seed) {
    final pts = <Offset>[];
    for (var i = 0; i < 40; i++) {
      final t = i * 2 * math.pi / 40;
      final k = 1 + 0.1 * math.sin(5 * t + seed) + 0.05 * math.sin(3 * t + 2 * seed);
      pts.add(_polar(c, r * k, t));
    }
    return _smoothClosed(pts);
  }

  p.shape(blob(const Offset(63, 40), 20, 1.3), Palette.gold);
  p.shape(blob(const Offset(37, 41), 21, 0.2), Palette.vermilion);
  p.shape(blob(const Offset(51, 64), 21, 2.4), Palette.leaf);
  p.circle(const Offset(15, 22), 3.4, Palette.vermilion, 2.4);
  p.circle(const Offset(25, 13), 2.4, Palette.vermilion, 2.0);
  p.circle(const Offset(86, 20), 3.4, Palette.gold, 2.4);
  p.circle(const Offset(79, 11), 2.4, Palette.gold, 2.0);
  p.circle(const Offset(27, 86), 3.0, Palette.leaf, 2.4);
  p.circle(const Offset(80, 84), 3.6, Palette.leaf, 2.4);
}

/// Nagula Chavithi: coiled naga with a raised hood.
void _serpent(_Pen p) {
  p.oval(const Rect.fromLTRB(20, 74, 80, 90), Palette.leaf);
  p.line(_quad(const Offset(27, 83), const Offset(50, 92), const Offset(73, 83)),
      width: _kFine, color: Palette.gold);
  p.oval(const Rect.fromLTRB(26, 64, 74, 80), Palette.leaf);
  p.line(_quad(const Offset(32, 73), const Offset(50, 82), const Offset(68, 73)),
      width: _kFine, color: Palette.gold);
  p.capsule(const Offset(50, 62), const Offset(50, 44), 12, Palette.leaf);
  p.oval(const Rect.fromLTRB(32, 55, 68, 70), Palette.leaf);
  p.line(_quad(const Offset(37, 63), const Offset(50, 72), const Offset(63, 63)),
      width: _kFine, color: Palette.gold);
  Path hood(double s) {
    Offset q(double x, double y) =>
        Offset(50 + (x - 50) * s, 36 + (y - 36) * s);
    final o = [
      q(50, 16), q(63, 16), q(72, 28), q(68, 38), q(66, 44), q(58, 48),
      q(55, 53), q(45, 53), q(42, 48), q(34, 44), q(32, 38), q(28, 28),
      q(37, 16),
    ];
    return Path()
      ..moveTo(o[0].dx, o[0].dy)
      ..cubicTo(o[1].dx, o[1].dy, o[2].dx, o[2].dy, o[3].dx, o[3].dy)
      ..cubicTo(o[4].dx, o[4].dy, o[5].dx, o[5].dy, o[6].dx, o[6].dy)
      ..lineTo(o[7].dx, o[7].dy)
      ..cubicTo(o[8].dx, o[8].dy, o[9].dx, o[9].dy, o[10].dx, o[10].dy)
      ..cubicTo(o[11].dx, o[11].dy, o[12].dx, o[12].dy, o[0].dx, o[0].dy)
      ..close();
  }

  p.line(
    Path()
      ..moveTo(50, 16)
      ..lineTo(50, 11)
      ..lineTo(47, 8)
      ..moveTo(50, 11)
      ..lineTo(53, 8),
    width: 1.8,
    color: Palette.vermilion,
  );
  p.shape(hood(1), Palette.leaf);
  final mark = Path.combine(
    PathOperation.difference,
    hood(0.5).shift(const Offset(0, 6)),
    Path()..addOval(Rect.fromCircle(center: const Offset(50, 42), radius: 3)),
  );
  p.shape(mark, Palette.gold, _kFine);
  p.dot(const Offset(45, 25), 2.2);
  p.dot(const Offset(55, 25), 2.2);
}

/// Guru Purnima: tied bundle of palm-leaf manuscripts.
void _palmLeaf(_Pen p) {
  p.rotated(const Offset(50, 54), -0.12, () {
    p.rrect(const Rect.fromLTRB(11, 57, 89, 66), 4, Palette.gold);
    p.rrect(const Rect.fromLTRB(13, 51, 87, 58), 3.5, Palette.ivory);
    p.rrect(const Rect.fromLTRB(13, 45, 87, 52), 3.5, Palette.ivory);
    p.rrect(const Rect.fromLTRB(13, 28, 87, 46), 5, Palette.ivory);
    for (final y in const [34.0, 40.0]) {
      final script = Path()..moveTo(35, y);
      for (var x = 35.0; x < 65; x += 6) {
        script.quadraticBezierTo(x + 1.5, y - 3.2, x + 3, y);
        script.quadraticBezierTo(x + 4.5, y + 2.4, x + 6, y);
      }
      p.line(script, width: 1.5);
    }
    // Cord threaded through both holes, wrapped under the bundle and knotted.
    p.line(
      Path()
        ..moveTo(27, 37)
        ..lineTo(27, 66)
        ..quadraticBezierTo(29, 73, 50, 73)
        ..quadraticBezierTo(71, 73, 73, 66)
        ..lineTo(73, 37)
        ..moveTo(50, 73)
        ..quadraticBezierTo(45, 78, 43, 85)
        ..moveTo(50, 73)
        ..quadraticBezierTo(55, 78, 57, 84),
      width: 2.6,
      color: Palette.vermilion,
    );
    p.circle(const Offset(27, 37), 2.4, Palette.ivory, _kFine);
    p.circle(const Offset(73, 37), 2.4, Palette.ivory, _kFine);
    p.circle(const Offset(50, 73), 2.8, Palette.vermilion, _kFine);
    p.circle(const Offset(43, 87), 2.8, Palette.gold, _kFine);
    p.circle(const Offset(57, 86), 2.8, Palette.gold, _kFine);
  });
}

/// Shankha: conch with spiral whorls and an open lip.
void _conch(_Pen p) {
  p.rotated(const Offset(50, 50), 0.5, () {
    final body = Path()
      ..moveTo(50, 10)
      ..cubicTo(56, 18, 70, 24, 74, 36)
      ..cubicTo(80, 52, 66, 72, 53, 90)
      ..cubicTo(51, 92, 49, 92, 47, 90)
      ..cubicTo(34, 72, 22, 52, 28, 36)
      ..cubicTo(32, 24, 44, 18, 50, 10)
      ..close();
    p.shape(body, Palette.ivory);
    final band = Path()
      ..moveTo(28, 41)
      ..quadraticBezierTo(50, 52, 75, 40)
      ..lineTo(75.5, 47)
      ..quadraticBezierTo(50, 59, 29, 48)
      ..close();
    p.shape(band, Palette.gold, _kFine);
    final spiral = Path();
    for (var i = 0; i <= 40; i++) {
      final t = i / 40 * 3 * math.pi;
      final at = _polar(const Offset(50, 29), 1.2 + t * 0.8, t - math.pi / 2);
      if (i == 0) {
        spiral.moveTo(at.dx, at.dy);
      } else {
        spiral.lineTo(at.dx, at.dy);
      }
    }
    p.line(spiral, width: _kFine);
    p.line(_quad(const Offset(31, 34), const Offset(50, 42), const Offset(71, 32)),
        width: _kFine);
    final lip = Path()
      ..moveTo(63, 36)
      ..cubicTo(78, 46, 71, 66, 55, 84)
      ..cubicTo(59, 64, 59, 50, 63, 36)
      ..close();
    p.shape(lip, Palette.vermilion, _kFine);
  });
}

/// Narasimha Jayanti: carved temple pillar with a cracked shaft.
void _pillar(_Pen p) {
  p.rrect(const Rect.fromLTRB(28, 8, 72, 14), 1.5, Palette.gold);
  final bracket = Path()
    ..moveTo(20, 14)
    ..lineTo(80, 14)
    ..lineTo(80, 18)
    ..cubicTo(74, 18, 72, 22, 66, 22)
    ..lineTo(34, 22)
    ..cubicTo(28, 22, 26, 18, 20, 18)
    ..close();
  p.shape(bracket, Palette.gold);
  p.rrect(const Rect.fromLTRB(38, 29, 62, 75), 0.5, Palette.ivory);
  final capital = Path()
    ..moveTo(38, 30)
    ..cubicTo(32, 30, 30, 24, 34, 22)
    ..lineTo(66, 22)
    ..cubicTo(70, 24, 68, 30, 62, 30)
    ..close();
  p.shape(capital, Palette.vermilion);
  for (final x in const [44.0, 50.0, 56.0]) {
    p.seg(Offset(x, 23.5), Offset(x, 28.5), width: 1.6);
  }
  p.rrect(const Rect.fromLTRB(35, 46, 65, 58), 1.5, Palette.gold);
  p.poly(const [Offset(50, 48.5), Offset(55, 52), Offset(50, 55.5), Offset(45, 52)],
      Palette.vermilion, _kFine);
  p.seg(const Offset(38, 38), const Offset(62, 38), width: _kFine);
  p.seg(const Offset(38, 67), const Offset(62, 67), width: _kFine);
  p.line(
    Path()
      ..moveTo(52, 58)
      ..lineTo(47, 62)
      ..lineTo(53, 66)
      ..lineTo(48, 70)
      ..lineTo(51, 75),
    width: 1.8,
  );
  final pot = Path()
    ..moveTo(36, 84)
    ..cubicTo(30, 80, 32, 75, 40, 75)
    ..lineTo(60, 75)
    ..cubicTo(68, 75, 70, 80, 64, 84)
    ..close();
  p.shape(pot, Palette.vermilion);
  p.rrect(const Rect.fromLTRB(25, 84, 75, 91), 2, Palette.gold);
}

/// Hanuman Jayanti: gada with a banded head.
void _mace(_Pen p) {
  const c = Offset(50, 39);
  const r = 21.0;
  p.leaf(const Offset(50, 19), const Offset(50, 8), 8,
      fill: Palette.vermilion, vein: false, outline: _kFine);
  p.capsule(const Offset(50, 58), const Offset(50, 85), 8, Palette.gold);
  p.seg(const Offset(46, 73), const Offset(54, 73), width: _kFine);
  p.seg(const Offset(46, 79), const Offset(54, 79), width: _kFine);
  p.circle(const Offset(50, 87), 4, Palette.vermilion, 2.4);
  final head = Path()..addOval(Rect.fromCircle(center: c, radius: r));
  p.fillOnly(head, Palette.gold);
  p.fillOnly(
    Path.combine(PathOperation.intersect, head,
        Path()..addRect(const Rect.fromLTRB(20, 35, 80, 43))),
    Palette.vermilion,
  );
  p.seg(const Offset(29.4, 35), const Offset(70.6, 35), width: _kFine);
  p.seg(const Offset(29.4, 43), const Offset(70.6, 43), width: _kFine);
  p.oval(Rect.fromCenter(center: c, width: 20, height: 42), null, _kFine);
  p.line(head);
  p.rrect(const Rect.fromLTRB(42, 59, 58, 65), 2, Palette.vermilion, 2.4);
}

/// Raksha Bandhan: rakhi thread with a rosette.
void _rakhi(_Pen p) {
  final thread = Path()
    ..moveTo(12, 57)
    ..cubicTo(26, 46, 40, 50, 50, 50)
    ..cubicTo(60, 50, 74, 46, 88, 57);
  p.line(thread, width: 7.6);
  p.line(thread, width: 3.8, color: Palette.vermilion);
  p.leaf(const Offset(12, 58), const Offset(9, 74), 7,
      fill: Palette.gold, vein: false, outline: 2.4);
  p.leaf(const Offset(88, 58), const Offset(91, 74), 7,
      fill: Palette.gold, vein: false, outline: 2.4);
  const c = Offset(50, 50);
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6 - math.pi / 2;
    p.leaf(_polar(c, 6, a), _polar(c, 28, a), 11.5,
        fill: Palette.gold, vein: false, outline: 2.6);
  }
  p.circle(c, 14, Palette.leaf);
  p.circle(c, 7, Palette.vermilion, 2.4);
  for (var i = 0; i < 8; i++) {
    p.dot(_polar(c, 10.6, i * math.pi / 4), 1.2, Palette.ivory);
  }
}

/// Skanda Shashti: Murugan's vel.
void _vel(_Pen p) {
  p.capsule(const Offset(50, 60), const Offset(50, 92), 6.5, Palette.gold);
  Path blade(double s) {
    Offset q(double x, double y) =>
        Offset(50 + (x - 50) * s, 38 + (y - 38) * s);
    final o = [
      q(50, 8), q(58, 18), q(72, 34), q(66, 45), q(62, 52), q(54, 54),
      q(50, 58), q(46, 54), q(38, 52), q(34, 45), q(28, 34), q(42, 18),
    ];
    return Path()
      ..moveTo(o[0].dx, o[0].dy)
      ..cubicTo(o[1].dx, o[1].dy, o[2].dx, o[2].dy, o[3].dx, o[3].dy)
      ..cubicTo(o[4].dx, o[4].dy, o[5].dx, o[5].dy, o[6].dx, o[6].dy)
      ..cubicTo(o[7].dx, o[7].dy, o[8].dx, o[8].dy, o[9].dx, o[9].dy)
      ..cubicTo(o[10].dx, o[10].dy, o[11].dx, o[11].dy, o[0].dx, o[0].dy)
      ..close();
  }

  p.shape(blade(1), Palette.gold);
  p.shape(blade(0.5).shift(const Offset(0, 2)), Palette.vermilion, _kFine);
  p.seg(const Offset(50, 14), const Offset(50, 28), width: _kFine);
  p.rrect(const Rect.fromLTRB(43, 57, 57, 62), 2, Palette.vermilion, 2.4);
  p.rrect(const Rect.fromLTRB(45, 63, 55, 67), 1.5, Palette.vermilion, 2.4);
}

/// Muggu / kolam: dot grid with looping petals.
void _muggu(_Pen p) {
  const c = Offset(50, 50);
  for (final corner in const [
    Offset(28, 28),
    Offset(72, 28),
    Offset(72, 72),
    Offset(28, 72),
  ]) {
    p.leaf(c, c + (corner - c) * 1.6, 24, fill: Palette.gold, vein: false);
  }
  for (final edge in const [
    Offset(50, 25),
    Offset(75, 50),
    Offset(50, 75),
    Offset(25, 50),
  ]) {
    p.circle(edge, 8.5, null, 2.6);
    p.circle(c + (edge - c) * 1.52, 3.4, null, 2.2);
  }
  p.circle(c, 7, Palette.vermilion, 2.6);
  for (var i = 0; i < 3; i++) {
    for (var j = 0; j < 3; j++) {
      final at = Offset(28 + i * 22.0, 28 + j * 22.0);
      if (i == 1 && j == 1) {
        p.dot(at, 2.0, Palette.ivory);
      } else {
        p.dot(at, 2.4);
      }
    }
  }
}
