import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:telugu_calendar_2027/presentation/theme/palette.dart';
import 'package:telugu_calendar_2027/presentation/widgets/festival_art.dart';

/// Renders every motif to build/art_sheet.png (120 px, six per row) and
/// build/art_sheet_small.png (28 px and 48 px) for human review.
void main() {
  const columns = 6;

  Future<void> loadFont(WidgetTester tester) async {
    await tester.runAsync(() async {
      final bytes =
          File('assets/fonts/NotoSansLatin-Regular.ttf').readAsBytesSync();
      final loader = FontLoader('NotoSansLatin')
        ..addFont(Future.value(ByteData.view(bytes.buffer)));
      await loader.load();
    });
  }

  Future<void> capture(
    WidgetTester tester, {
    required String path,
    required List<double> sizes,
    required double cellWidth,
    required double cellHeight,
  }) async {
    final rows = (FestivalArt.keys.length / columns).ceil();
    final width = columns * cellWidth + 24;
    final height = rows * cellHeight + 24;
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final boundary = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: boundary,
          child: Container(
            color: Palette.ivory,
            padding: const EdgeInsets.all(12),
            child: Wrap(
              children: [
                for (final key in FestivalArt.keys)
                  SizedBox(
                    width: cellWidth,
                    height: cellHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (final s in sizes)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: FestivalArt(artKey: key, size: s),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          key,
                          style: const TextStyle(
                            fontFamily: 'NotoSansLatin',
                            fontSize: 12,
                            color: Palette.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      File(path)
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
    expect(File(path).existsSync(), isTrue);
  }

  testWidgets('writes build/art_sheet.png', (tester) async {
    await loadFont(tester);
    await capture(
      tester,
      path: 'build/art_sheet.png',
      sizes: const [120],
      cellWidth: 140,
      cellHeight: 156,
    );
  });

  testWidgets('writes build/art_sheet_small.png', (tester) async {
    await loadFont(tester);
    await capture(
      tester,
      path: 'build/art_sheet_small.png',
      sizes: const [28, 48],
      cellWidth: 120,
      cellHeight: 84,
    );
  });
}
