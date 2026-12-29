// Renders key frames of the full splash to build/splash_frames/*.png for
// human review. Not a golden test: it only asserts that frames were written.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:telugu_calendar_2027/presentation/splash/splash_screen.dart';

import 'splash_fonts.dart';

const List<int> _frameTimesMs = <int>[100, 500, 760, 900, 1200, 1600];
const Size _size = Size(412, 915);
const double _pixelRatio = 2.0;

void main() {
  setUpAll(loadSplashFonts);

  for (final int ms in _frameTimesMs) {
    testWidgets('frame at $ms ms', (WidgetTester tester) async {
      tester.view.physicalSize = _size * _pixelRatio;
      tester.view.devicePixelRatio = _pixelRatio;
      addTearDown(tester.view.reset);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async => null,
      );

      final GlobalKey boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SplashScreen(mode: SplashMode.full, onFinished: () {}),
          ),
        ),
      );
      await tester.pump(); // ticker start
      // Step in frames so frame-driven listeners behave as on device.
      int t = 0;
      while (t + 16 < ms) {
        await tester.pump(const Duration(milliseconds: 16));
        t += 16;
      }
      await tester.pump(Duration(milliseconds: ms - t));

      final RenderRepaintBoundary render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final File out = File(
        'build/splash_frames/splash_${ms.toString().padLeft(4, '0')}ms.png',
      );
      await tester.runAsync(() async {
        final ui.Image image = await render.toImage(pixelRatio: _pixelRatio);
        final ByteData? png = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        image.dispose();
        await out.parent.create(recursive: true);
        await out.writeAsBytes(png!.buffer.asUint8List());
      });
      expect(out.existsSync(), isTrue);
    });
  }
}
