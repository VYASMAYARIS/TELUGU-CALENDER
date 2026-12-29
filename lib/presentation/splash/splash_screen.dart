/// Signature splash for తెలుగు క్యాలెండర్ 2027.
///
/// One [AnimationController] drives one [CustomPainter]. Everything that is
/// expensive (text layout, the rasterised English wordmark, shard polygons,
/// particle seeds) is built once per (size, text scale, pixel ratio) in
/// [_SplashScene]; per frame the painter only evaluates closed-form motion.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:telugu_calendar_2027/presentation/theme/palette.dart';

/// Which splash variant to play.
enum SplashMode {
  /// First launch: the full ~1.8 s shatter animation.
  full,

  /// Repeat launches: the final title with a quick fade, ~0.4 s.
  short,
}

/// The animated splash. Calls [onFinished] exactly once, ending on the plain
/// ivory ground with the final title so the parent can cross-fade.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.mode, required this.onFinished});

  final SplashMode mode;
  final VoidCallback onFinished;

  /// Accessible name of the splash.
  static const String semanticLabel = 'తెలుగు క్యాలెండర్ 2027';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

// ---------------------------------------------------------------------------
// Timeline (milliseconds)
// ---------------------------------------------------------------------------

const int _kFullMs = 1800;
const int _kShortMs = 400;
const int _kReducedMs = 250;

const double _tDrop = 250; // Telugu word starts falling.
const double _tImpact = 750; // Telugu word lands; TELUGU shatters.
const double _fallMs = _tImpact - _tDrop;
const double _tResolve = 1100; // Final title starts resolving.
const double _tResolveEnd = 1500;
const double _tShortFadeMs = 200;

// ---------------------------------------------------------------------------
// Typography
// ---------------------------------------------------------------------------

const String _kLatin = 'NotoSansLatin';
const String _kTelugu = 'NotoSansTelugu';

const String _textEnglish = 'TELUGU';
const String _textCalendar = 'CALENDAR 2027';
const String _textTelugu = 'తెలుగు';
const String _textSubtitle = 'క్యాలెండర్ 2027';

/// Ink bounds of a string, in units of font size: x relative to the painter's
/// left edge, y relative to the alphabetic baseline. Measured from the bundled
/// fonts (alpha > 40/255). Used for optical, not box, alignment.
class _Ink {
  const _Ink(this.left, this.right, this.top, this.bottom);
  final double left, right, top, bottom;
}

const _Ink _inkEnglish = _Ink(0.02, 3.89, -0.727, 0.003);
const _Ink _inkCalendar = _Ink(0.05, 7.74, -0.727, 0.003); // before tracking
const _Ink _inkTelugu = _Ink(0.03, 3.11, -0.737, 0.013);
const _Ink _inkSubtitle = _Ink(0.01, 6.75, -0.867, 0.40);

const int _calendarGaps = _textCalendar.length - 1;
const double _calendarTracking = 0.55; // letter-spacing, x font size

// Size relations, all relative to the English font size `ef`.
const double _teluguScale = 1.2; // Telugu word vs TELUGU.
const double _subtitleScale = 0.43; // subtitle vs Telugu word.

double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
double _easeOutCubic(double t) {
  final double u = 1 - t;
  return 1 - u * u * u;
}

double _easeInOutCubic(double t) =>
    t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;

double _smoothstep(double a, double b, double x) {
  final double t = _clamp01((x - a) / (b - a));
  return t * t * (3 - 2 * t);
}

TextPainter _layout(
  String text,
  String family,
  FontWeight weight,
  double size,
  Color color, {
  double letterSpacing = 0,
}) {
  return TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: family,
        fontFamilyFallback: const <String>[_kLatin],
        fontWeight: weight,
        fontSize: size,
        letterSpacing: letterSpacing,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
    textScaler: TextScaler.noScaling,
    maxLines: 1,
  )..layout();
}

// ---------------------------------------------------------------------------
// Pre-computed scene
// ---------------------------------------------------------------------------

class _Shard {
  _Shard(this.path, this.centroid, this.velocity, this.spin, this.life);
  final Path path; // In wordmark-image logical coordinates.
  final Offset centroid;
  final Offset velocity; // logical px / s
  final double spin; // rad / s
  final double life; // s
}

class _Dust {
  _Dust(this.origin, this.velocity, this.radius, this.delay, this.life);
  final Offset origin;
  final Offset velocity;
  final double radius;
  final double delay; // s
  final double life; // s
}

class _SceneKey {
  const _SceneKey(this.size, this.scaler, this.dpr, this.withShards);
  final Size size;
  final TextScaler scaler;
  final double dpr;
  final bool withShards;

  @override
  bool operator ==(Object other) =>
      other is _SceneKey &&
      other.size == size &&
      other.scaler == scaler &&
      other.dpr == dpr &&
      other.withShards == withShards;

  @override
  int get hashCode => Object.hash(size, scaler, dpr, withShards);
}

class _SplashScene {
  _SplashScene._({
    required this.ef,
    required this.english,
    required this.englishOrigin,
    required this.englishInk,
    required this.calendar,
    required this.calendarOrigin,
    required this.calendarInk,
    required this.telugu,
    required this.teluguHalo,
    required this.teluguImpactOrigin,
    required this.teluguFinalOrigin,
    required this.teluguInk,
    required this.subtitle,
    required this.subtitleOrigin,
    required this.subtitleInk,
    required this.hairline,
    required this.dropStartDy,
    required this.gravity,
  });

  factory _SplashScene.build(_SceneKey key) {
    final Size size = key.size;
    final double w = size.width;
    final double h = size.height;
    final double base = math.min(size.shortestSide, 640);

    // English font size: TELUGU ink spans ~70 % of the base width, then text
    // scaling, then fit to the screen (width and height).
    final double englishInkUnit = _inkEnglish.right - _inkEnglish.left;
    double ef = base * 0.70 / englishInkUnit;
    ef = key.scaler.scale(ef);
    ef = math.min(ef, w * 0.84 / englishInkUnit);
    ef = math.min(ef, h * 0.62 / 2.0); // final lockup is ~2.0 ef tall

    // CALENDAR 2027: tracked out so its ink width equals TELUGU's.
    final double englishInkW = englishInkUnit * ef;
    final double calendarUnit =
        (_inkCalendar.right - _inkCalendar.left) +
        _calendarGaps * _calendarTracking;
    final double cf = englishInkW / calendarUnit;
    final double tf = ef * _teluguScale;
    final double sf = tf * _subtitleScale;

    final TextPainter english = _layout(
      _textEnglish,
      _kLatin,
      FontWeight.w900,
      ef,
      Palette.maroon,
    );
    final TextPainter calendar = _layout(
      _textCalendar,
      _kLatin,
      FontWeight.w600,
      cf,
      Palette.gold,
      letterSpacing: cf * _calendarTracking,
    );
    final TextPainter telugu = _layout(
      _textTelugu,
      _kTelugu,
      FontWeight.w900,
      tf,
      Palette.maroon,
    );
    final TextPainter teluguHalo = TextPainter(
      text: TextSpan(
        text: _textTelugu,
        style: TextStyle(
          fontFamily: _kTelugu,
          fontWeight: FontWeight.w900,
          fontSize: tf,
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = tf * 0.06
            ..strokeJoin = StrokeJoin.round
            ..color = Palette.ivory,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
      maxLines: 1,
    )..layout();
    final TextPainter subtitle = _layout(
      _textSubtitle,
      _kTelugu,
      FontWeight.w700,
      sf,
      Palette.ink,
    );

    double baseline(TextPainter tp) =>
        tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);

    final double cx = w / 2;
    final double cy = h * 0.48; // optical centre, a touch above geometric

    // --- Intro lockup: TELUGU / CALENDAR 2027 -------------------------------
    final double gapE = ef * 0.36; // TELUGU baseline -> CALENDAR cap top
    final double introH = -_inkEnglish.top * ef + gapE - _inkCalendar.top * cf;
    final double englishBaseY = cy - introH / 2 - _inkEnglish.top * ef;
    final Offset englishOrigin = Offset(
      cx - (_inkEnglish.left + _inkEnglish.right) / 2 * ef,
      englishBaseY - baseline(english),
    );
    final Rect englishInk = Rect.fromLTRB(
      englishOrigin.dx + _inkEnglish.left * ef,
      englishBaseY + _inkEnglish.top * ef,
      englishOrigin.dx + _inkEnglish.right * ef,
      englishBaseY + _inkEnglish.bottom * ef,
    );
    final double calendarBaseY = englishBaseY + gapE - _inkCalendar.top * cf;
    final double calInkL = _inkCalendar.left * cf;
    final double calInkR =
        _inkCalendar.right * cf + _calendarGaps * _calendarTracking * cf;
    final Offset calendarOrigin = Offset(
      cx - (calInkL + calInkR) / 2,
      calendarBaseY - baseline(calendar),
    );
    final Rect calendarInk = Rect.fromLTRB(
      calendarOrigin.dx + calInkL,
      calendarBaseY + _inkCalendar.top * cf,
      calendarOrigin.dx + calInkR,
      calendarBaseY + _inkCalendar.bottom * cf,
    );

    // --- Final lockup: తెలుగు / క్యాలెండర్ 2027 / hairline -------------------
    final double gapT = tf * 0.20; // Telugu ink bottom -> subtitle ink top
    final double gapH = sf * 0.55; // subtitle ink bottom -> hairline
    final double teluguInkH = (_inkTelugu.bottom - _inkTelugu.top) * tf;
    final double subtitleInkH = (_inkSubtitle.bottom - _inkSubtitle.top) * sf;
    final double finalH = teluguInkH + gapT + subtitleInkH + gapH;
    final double teluguFinalBaseY = cy - finalH / 2 - _inkTelugu.top * tf;
    final double teluguOriginX =
        cx - (_inkTelugu.left + _inkTelugu.right) / 2 * tf;
    final Offset teluguFinalOrigin = Offset(
      teluguOriginX,
      teluguFinalBaseY - baseline(telugu),
    );
    final Rect teluguInkLocal = Rect.fromLTRB(
      _inkTelugu.left * tf,
      baseline(telugu) + _inkTelugu.top * tf,
      _inkTelugu.right * tf,
      baseline(telugu) + _inkTelugu.bottom * tf,
    );

    // At impact the Telugu ink centre sits exactly on the TELUGU ink centre.
    final Offset teluguImpactOrigin = Offset(
      teluguOriginX,
      englishInk.center.dy - teluguInkLocal.center.dy,
    );

    final double subtitleBaseY =
        teluguFinalBaseY +
        _inkTelugu.bottom * tf +
        gapT -
        _inkSubtitle.top * sf;
    final Offset subtitleOrigin = Offset(
      cx - (_inkSubtitle.left + _inkSubtitle.right) / 2 * sf,
      subtitleBaseY - baseline(subtitle),
    );
    final Rect subtitleInk = Rect.fromLTRB(
      subtitleOrigin.dx + _inkSubtitle.left * sf,
      subtitleBaseY + _inkSubtitle.top * sf,
      subtitleOrigin.dx + _inkSubtitle.right * sf,
      subtitleBaseY + _inkSubtitle.bottom * sf,
    );
    final double hairY = subtitleInk.bottom + gapH;
    final double hairHalf = teluguInkLocal.width * 0.16;
    final Rect hairline = Rect.fromLTRB(
      cx - hairHalf,
      hairY,
      cx + hairHalf,
      hairY + 1.0,
    );

    // Start with the word's ink bottom just above the top edge.
    final double impactInkBottom =
        teluguImpactOrigin.dy + teluguInkLocal.bottom;
    final double dropStartDy = -(impactInkBottom + ef * 0.1);

    final _SplashScene scene = _SplashScene._(
      ef: ef,
      english: english,
      englishOrigin: englishOrigin,
      englishInk: englishInk,
      calendar: calendar,
      calendarOrigin: calendarOrigin,
      calendarInk: calendarInk,
      telugu: telugu,
      teluguHalo: teluguHalo,
      teluguImpactOrigin: teluguImpactOrigin,
      teluguFinalOrigin: teluguFinalOrigin,
      teluguInk: teluguInkLocal,
      subtitle: subtitle,
      subtitleOrigin: subtitleOrigin,
      subtitleInk: subtitleInk,
      hairline: hairline,
      dropStartDy: dropStartDy,
      gravity: ef * 26,
    );
    if (key.withShards) scene._buildShatter(key.dpr);
    return scene;
  }

  final double ef;
  final TextPainter english;
  final Offset englishOrigin;
  final Rect englishInk;
  final TextPainter calendar;
  final Offset calendarOrigin;
  final Rect calendarInk;
  final TextPainter telugu;
  final TextPainter teluguHalo; // ivory keyline separating word from shards
  final Offset teluguImpactOrigin;
  final Offset teluguFinalOrigin;
  final Rect teluguInk; // relative to the Telugu painter origin
  final TextPainter subtitle;
  final Offset subtitleOrigin;
  final Rect subtitleInk;
  final Rect hairline;
  final double dropStartDy; // added to impact origin at the start of the fall
  final double gravity;

  // Shatter assets (full mode only).
  ui.Image? wordmark;
  ImageShader? wordmarkShader;
  Rect shardField = Rect.zero;
  final List<_Shard> shards = <_Shard>[];
  final List<_Dust> dust = <_Dust>[];

  /// Union of every resting text box; used by tests to assert "no overflow".
  Rect get contentBounds => englishInk
      .expandToInclude(calendarInk)
      .expandToInclude(teluguInk.shift(teluguFinalOrigin))
      .expandToInclude(teluguInk.shift(teluguImpactOrigin))
      .expandToInclude(subtitleInk)
      .expandToInclude(hairline);

  void _buildShatter(double dpr) {
    final math.Random rnd = math.Random(2027);
    double r(double a, double b) => a + (b - a) * rnd.nextDouble();

    shardField = englishInk.inflate(ef * 0.04);
    final int pw = (shardField.width * dpr).ceil();
    final int ph = (shardField.height * dpr).ceil();
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas c = Canvas(recorder)..scale(dpr);
    english.paint(c, englishOrigin - shardField.topLeft);
    final ui.Picture picture = recorder.endRecording();
    wordmark = picture.toImageSync(pw, ph);
    picture.dispose();
    wordmarkShader = ImageShader(
      wordmark!,
      TileMode.decal,
      TileMode.decal,
      Matrix4.diagonal3Values(1 / dpr, 1 / dpr, 1).storage,
    );

    // Jittered grid in image-local logical coordinates.
    const int cols = 11;
    const int rows = 3;
    final double cw = shardField.width / cols;
    final double rh = shardField.height / rows;
    final List<List<Offset>> v = List<List<Offset>>.generate(rows + 1, (int j) {
      return List<Offset>.generate(cols + 1, (int i) {
        final double jx = (i == 0 || i == cols) ? 0 : r(-0.38, 0.38) * cw;
        final double jy = (j == 0 || j == rows) ? 0 : r(-0.30, 0.30) * rh;
        return Offset(i * cw + jx, j * rh + jy);
      });
    });

    final Offset field = Offset(shardField.width, shardField.height);
    // The Telugu word comes down from above: push from a point above centre.
    final Offset push = Offset(field.dx / 2, -field.dy * 0.9);

    void addShard(List<Offset> pts) {
      Offset sum = Offset.zero;
      for (final Offset p in pts) {
        sum += p;
      }
      final Offset centroid = sum / pts.length.toDouble();
      final Path path = Path()..addPolygon(pts, true);

      Offset dir = centroid - push;
      dir = dir / dir.distance;
      final double side = (centroid.dx / field.dx) * 2 - 1; // -1 .. 1
      final double speed = ef * r(3.0, 6.0);
      final Offset velocity = Offset(
        dir.dx * speed + side * ef * r(1.0, 2.6),
        dir.dy * speed * 0.55 - ef * r(0.6, 2.2),
      );
      shards.add(_Shard(path, centroid, velocity, r(-6, 6), r(0.30, 0.42)));
    }

    for (int j = 0; j < rows; j++) {
      for (int i = 0; i < cols; i++) {
        final Offset a = v[j][i], b = v[j][i + 1];
        final Offset c2 = v[j + 1][i + 1], d = v[j + 1][i];
        if (rnd.nextDouble() < 0.28) {
          addShard(<Offset>[a, b, c2, d]);
        } else if (rnd.nextBool()) {
          addShard(<Offset>[a, b, c2]);
          addShard(<Offset>[a, c2, d]);
        } else {
          addShard(<Offset>[a, b, d]);
          addShard(<Offset>[b, c2, d]);
        }
      }
    }

    // Restrained gold dust kicked up along the line of impact.
    final Offset centre = englishInk.center;
    for (int k = 0; k < 24; k++) {
      final double x = r(englishInk.left, englishInk.right);
      final double y = englishInk.bottom + r(0.02, 0.12) * englishInk.height;
      final double side = x < centre.dx ? -1 : 1;
      dust.add(
        _Dust(
          Offset(x, y),
          Offset(side * ef * r(0.5, 2.4), -ef * r(0.5, 2.0)),
          ef * r(0.014, 0.030),
          r(0, 0.05),
          r(0.26, 0.46),
        ),
      );
    }
  }

  void dispose() {
    english.dispose();
    calendar.dispose();
    telugu.dispose();
    teluguHalo.dispose();
    subtitle.dispose();
    wordmarkShader?.dispose();
    wordmark?.dispose();
  }
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

enum _Variant { full, short, still }

/// Shard fade as a colour filter (the wordmark is single-colour maroon), so
/// alpha works identically on every renderer. Quantised and built once.
const int _fadeSteps = 48;
final List<ColorFilter> _fadeFilters = List<ColorFilter>.generate(
  _fadeSteps + 1,
  (int i) => ColorFilter.mode(
    Palette.maroon.withValues(alpha: i / _fadeSteps),
    BlendMode.srcIn,
  ),
  growable: false,
);

class _SplashPainter extends CustomPainter {
  _SplashPainter({
    required this.scene,
    required this.clock,
    required this.variant,
    required this.totalMs,
  }) : super(repaint: clock);

  final _SplashScene scene;
  final Animation<double> clock;
  final _Variant variant;
  final int totalMs;

  final Paint _ground = Paint()..color = Palette.ivory;
  final Paint _layer = Paint();
  final Paint _shardPaint = Paint()..isAntiAlias = true;
  final Paint _dustPaint = Paint()..isAntiAlias = true;
  final Paint _hairPaint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, _ground);
    final double t = clock.value * totalMs;
    switch (variant) {
      case _Variant.still:
        _paintFinal(canvas, scene.teluguFinalOrigin, 1, 0, 1);
      case _Variant.short:
        final double a = _easeOutCubic(_clamp01(t / _tShortFadeMs));
        _withAlpha(
          canvas,
          a,
          scene.contentBounds.inflate(scene.ef),
          () => _paintFinal(canvas, scene.teluguFinalOrigin, 1, 0, 1),
        );
      case _Variant.full:
        _paintFull(canvas, t);
    }
  }

  void _withAlpha(Canvas canvas, double a, Rect bounds, VoidCallback draw) {
    if (a <= 0) return;
    if (a >= 1) {
      draw();
      return;
    }
    _layer.color = Palette.ink.withValues(alpha: a);
    canvas.saveLayer(bounds, _layer);
    draw();
    canvas.restore();
  }

  /// Telugu word at [teluguOrigin], subtitle at [subAlpha] / [subDy], and the
  /// hairline drawn to fraction [hair].
  void _paintFinal(
    Canvas canvas,
    Offset teluguOrigin,
    double subAlpha,
    double subDy,
    double hair,
  ) {
    _withAlpha(
      canvas,
      subAlpha,
      scene.subtitleInk.inflate(scene.ef * 0.3).translate(0, subDy),
      () => scene.subtitle.paint(
        canvas,
        scene.subtitleOrigin.translate(0, subDy),
      ),
    );
    if (hair > 0) {
      final Rect h = scene.hairline;
      final double half = h.width / 2 * hair;
      _hairPaint.color = Palette.gold.withValues(alpha: 0.9);
      canvas.drawRect(
        Rect.fromLTRB(h.center.dx - half, h.top, h.center.dx + half, h.bottom),
        _hairPaint,
      );
    }
    scene.telugu.paint(canvas, teluguOrigin);
  }

  void _paintFull(Canvas canvas, double t) {
    final _SplashScene s = scene;
    final double tau = (t - _tImpact) / 1000; // seconds since impact

    // 1. TELUGU: intact until impact, then shards.
    if (tau < 0) {
      s.english.paint(canvas, s.englishOrigin);
    } else {
      _paintShards(canvas, tau);
    }

    // 2. CALENDAR 2027 fades and sinks slightly after impact.
    final double calFade = _clamp01((t - _tImpact) / 260);
    final double calAlpha = 1 - _easeOutCubic(calFade);
    if (calAlpha > 0) {
      final double dy = s.ef * 0.12 * calFade;
      _withAlpha(
        canvas,
        calAlpha,
        s.calendarInk.inflate(s.ef * 0.2).translate(0, dy),
        () => s.calendar.paint(canvas, s.calendarOrigin.translate(0, dy)),
      );
    }

    // 3. Gold dust.
    if (tau >= 0 && tau < 0.6) _paintDust(canvas, tau);

    // 4. Final subtitle and hairline.
    final double subP = _clamp01((t - _tResolve) / 380);
    final double subAlpha = _easeOutCubic(subP);
    final double subDy = (1 - subAlpha) * s.subtitleInk.height * 0.35;
    final double hair = _easeInOutCubic(_clamp01((t - 1250) / 350));
    if (subAlpha > 0) {
      _withAlpha(
        canvas,
        subAlpha,
        s.subtitleInk.inflate(s.ef * 0.3).translate(0, subDy),
        () => s.subtitle.paint(canvas, s.subtitleOrigin.translate(0, subDy)),
      );
    }
    if (hair > 0) {
      final Rect h = s.hairline;
      final double half = h.width / 2 * hair;
      _hairPaint.color = Palette.gold.withValues(alpha: 0.9);
      canvas.drawRect(
        Rect.fromLTRB(h.center.dx - half, h.top, h.center.dx + half, h.bottom),
        _hairPaint,
      );
    }

    // 5. The Telugu word, always on top.
    if (t < _tDrop) return;
    if (tau < 0) {
      // Free fall: ease-in quadratic (constant acceleration).
      final double p = _clamp01((t - _tDrop) / _fallMs);
      final Offset origin = s.teluguImpactOrigin.translate(
        0,
        s.dropStartDy * (1 - p * p),
      );
      final double stretch = 1 + 0.035 * p * p; // speed-proportional
      final Offset anchor = s.teluguInk.center + origin;
      canvas
        ..save()
        ..translate(anchor.dx, anchor.dy)
        ..scale(1 / math.sqrt(stretch), stretch)
        ..translate(-anchor.dx, -anchor.dy);
      _paintTelugu(canvas, origin, halo: true);
      canvas.restore();
      return;
    }

    final double settle = _easeInOutCubic(
      _clamp01((t - _tResolve) / (_tResolveEnd - _tResolve)),
    );
    final Offset origin = Offset.lerp(
      s.teluguImpactOrigin,
      s.teluguFinalOrigin,
      settle,
    )!;
    // Damped squash-and-settle, anchored on the baseline (3 % max).
    final double k = math.exp(-tau / 0.07) * math.cos(2 * math.pi * tau / 0.2);
    if (k.abs() > 0.002) {
      final Offset anchor = Offset(
        origin.dx + s.teluguInk.center.dx,
        origin.dy + s.teluguInk.bottom,
      );
      canvas
        ..save()
        ..translate(anchor.dx, anchor.dy)
        ..scale(1 + 0.02 * k, 1 - 0.03 * k)
        ..translate(-anchor.dx, -anchor.dy);
      _paintTelugu(canvas, origin, halo: tau < 0.5);
      canvas.restore();
    } else {
      _paintTelugu(canvas, origin, halo: tau < 0.5);
    }
  }

  void _paintTelugu(Canvas canvas, Offset origin, {required bool halo}) {
    if (halo) scene.teluguHalo.paint(canvas, origin);
    scene.telugu.paint(canvas, origin);
  }

  void _paintShards(Canvas canvas, double tau) {
    final _SplashScene s = scene;
    final ImageShader? shader = s.wordmarkShader;
    if (shader == null) return;
    _shardPaint.shader = shader;
    final double g = s.gravity;
    for (final _Shard sh in s.shards) {
      if (tau >= sh.life) continue;
      final double alpha =
          0.92 * (1 - _smoothstep(sh.life * 0.15, sh.life, tau));
      if (alpha <= 0.004) continue;
      final double dx = sh.velocity.dx * tau;
      final double dy = sh.velocity.dy * tau + 0.5 * g * tau * tau;
      final double scale = 1 - 0.18 * (tau / sh.life);
      _shardPaint.colorFilter = _fadeFilters[(alpha * _fadeSteps).round()];
      canvas
        ..save()
        ..translate(
          s.shardField.left + sh.centroid.dx + dx,
          s.shardField.top + sh.centroid.dy + dy,
        )
        ..rotate(sh.spin * tau)
        ..scale(scale)
        ..translate(-sh.centroid.dx, -sh.centroid.dy)
        ..drawPath(sh.path, _shardPaint)
        ..restore();
    }
  }

  void _paintDust(Canvas canvas, double tau) {
    final double g = scene.gravity * 0.3;
    for (final _Dust d in scene.dust) {
      final double lt = tau - d.delay;
      if (lt < 0 || lt >= d.life) continue;
      final double u = lt / d.life;
      final double alpha = 0.95 * (1 - u * u);
      // Air drag: displacement saturates instead of growing linearly.
      final double drag = (1 - math.exp(-lt * 5)) / 5;
      final Offset p =
          d.origin +
          Offset(
            d.velocity.dx * drag,
            d.velocity.dy * drag + 0.5 * g * lt * lt,
          );
      _dustPaint.color = Palette.gold.withValues(alpha: alpha);
      canvas.drawCircle(p, d.radius * (1 - 0.4 * u), _dustPaint);
    }
  }

  @override
  bool shouldRepaint(_SplashPainter old) =>
      old.scene != scene || old.variant != variant || old.totalMs != totalMs;
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // `preserve`: durations are exact; reduced motion is handled explicitly.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  bool _started = false;
  bool _finished = false;
  bool _hapticFired = false;
  _Variant _variant = _Variant.full;
  int _totalMs = _kFullMs;

  _SplashScene? _scene;
  _SceneKey? _sceneKey;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final bool reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) {
      _variant = _Variant.still;
      _totalMs = _kReducedMs;
    } else if (widget.mode == SplashMode.short) {
      _variant = _Variant.short;
      _totalMs = _kShortMs;
    } else {
      _variant = _Variant.full;
      _totalMs = _kFullMs;
      _controller.addListener(_onTick);
    }
    _controller
      ..duration = Duration(milliseconds: _totalMs)
      ..addStatusListener(_onStatus)
      ..forward();
  }

  void _onTick() {
    if (!_hapticFired && _controller.value * _totalMs >= _tImpact) {
      _hapticFired = true;
      unawaited(HapticFeedback.lightImpact());
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_finished) {
      _finished = true;
      widget.onFinished();
    }
  }

  _SplashScene _sceneFor(Size size, TextScaler scaler, double dpr) {
    final _SceneKey key = _SceneKey(
      size,
      scaler,
      dpr,
      _variant == _Variant.full,
    );
    final _SplashScene? current = _scene;
    if (current != null && key == _sceneKey) return current;
    current?.dispose();
    _sceneKey = key;
    return _scene = _SplashScene.build(key);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scene?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.3);
    final double dpr = MediaQuery.devicePixelRatioOf(context);
    final Size screen = MediaQuery.sizeOf(context);
    return Semantics(
      container: true,
      label: SplashScreen.semanticLabel,
      child: ColoredBox(
        color: Palette.ivory,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size size = constraints.biggest.isFinite
                ? constraints.biggest
                : screen;
            return CustomPaint(
              size: size,
              painter: _SplashPainter(
                scene: _sceneFor(size, scaler, dpr),
                clock: _controller,
                variant: _variant,
                totalMs: _totalMs,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Test hook: the resting content bounds for a given screen, so tests can
/// assert the titles fit without overflow.
@visibleForTesting
Rect debugSplashContentBounds(Size size, TextScaler textScaler) {
  final _SplashScene scene = _SplashScene.build(
    _SceneKey(size, textScaler.clamp(maxScaleFactor: 1.3), 1, false),
  );
  final Rect r = scene.contentBounds;
  scene.dispose();
  return r;
}
