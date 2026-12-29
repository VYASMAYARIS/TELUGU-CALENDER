import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:telugu_calendar_2027/core/launch_flag.dart';
import 'package:telugu_calendar_2027/presentation/splash/splash_screen.dart';

import 'splash_fonts.dart';

/// Counts 'HapticFeedback.vibrate' calls on the platform channel.
int _installHapticCounter(WidgetTester tester, List<String> log) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        log.add('${call.arguments}');
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return 0;
}

Widget _host(
  SplashMode mode,
  VoidCallback onFinished, {
  bool reduced = false,
  TextScaler textScaler = TextScaler.noScaling,
  Size size = const Size(412, 915),
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      disableAnimations: reduced,
      textScaler: textScaler,
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: SplashScreen(mode: mode, onFinished: onFinished),
    ),
  );
}

/// Pumps 16 ms frames until [done] or [limitMs] of pumped time; returns the
/// elapsed milliseconds.
Future<int> _pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  required int limitMs,
}) async {
  await tester.pump(); // first frame: ticker start time
  int elapsed = 0;
  while (!done() && elapsed < limitMs) {
    await tester.pump(const Duration(milliseconds: 16));
    elapsed += 16;
  }
  return elapsed;
}

void main() {
  setUpAll(loadSplashFonts);

  testWidgets('full mode: one haptic at impact, onFinished once at ~1.8 s', (
    WidgetTester tester,
  ) async {
    final List<String> haptics = <String>[];
    _installHapticCounter(tester, haptics);
    int finished = 0;

    await tester.pumpWidget(_host(SplashMode.full, () => finished++));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 700));
    expect(haptics, isEmpty, reason: 'no haptic before the impact');
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(haptics, <String>['HapticFeedbackType.lightImpact']);

    // Still running shortly before 1.8 s.
    await tester.pump(const Duration(milliseconds: 900)); // ~1760 ms
    expect(finished, 0);
    await tester.pump(const Duration(milliseconds: 60)); // ~1820 ms
    expect(finished, 1);

    // Nothing more happens afterwards.
    await tester.pump(const Duration(seconds: 2));
    expect(finished, 1);
    expect(haptics, hasLength(1));
    expect(find.bySemanticsLabel('తెలుగు క్యాలెండర్ 2027'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short mode finishes within 500 ms, no haptics', (
    WidgetTester tester,
  ) async {
    final List<String> haptics = <String>[];
    _installHapticCounter(tester, haptics);
    int finished = 0;

    await tester.pumpWidget(_host(SplashMode.short, () => finished++));
    final int elapsed = await _pumpUntil(
      tester,
      () => finished > 0,
      limitMs: 2000,
    );

    expect(finished, 1);
    expect(elapsed, lessThanOrEqualTo(500));
    expect(haptics, isEmpty);
  });

  for (final SplashMode mode in SplashMode.values) {
    testWidgets('reduced motion ($mode) finishes within 300 ms, no haptics', (
      WidgetTester tester,
    ) async {
      final List<String> haptics = <String>[];
      _installHapticCounter(tester, haptics);
      int finished = 0;

      await tester.pumpWidget(_host(mode, () => finished++, reduced: true));
      final int elapsed = await _pumpUntil(
        tester,
        () => finished > 0,
        limitMs: 2000,
      );

      expect(finished, 1);
      expect(elapsed, lessThanOrEqualTo(300));
      await tester.pump(const Duration(seconds: 2));
      expect(haptics, isEmpty);
      expect(finished, 1);
    });
  }

  for (final Size size in const <Size>[Size(320, 568), Size(1280, 800)]) {
    testWidgets('no overflow at ${size.width}x${size.height}, text scale 2.0', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final List<String> haptics = <String>[];
      _installHapticCounter(tester, haptics);

      const TextScaler scaler = TextScaler.linear(2.0);
      int finished = 0;
      await tester.pumpWidget(
        _host(
          SplashMode.full,
          () => finished++,
          textScaler: scaler,
          size: size,
        ),
      );
      await _pumpUntil(tester, () => finished > 0, limitMs: 2500);

      expect(finished, 1);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(SplashScreen)), size);

      final Rect bounds = debugSplashContentBounds(size, scaler);
      final Rect screen = Offset.zero & size;
      expect(
        screen.deflate(8).contains(bounds.topLeft) &&
            screen.deflate(8).contains(bounds.bottomRight),
        isTrue,
        reason: 'content $bounds must fit inside $screen',
      );
    });
  }

  group('LaunchFlag', () {
    late Directory temp;

    setUp(() => temp = Directory.systemTemp.createTempSync('launch_flag_'));
    tearDown(() => temp.deleteSync(recursive: true));

    test('first launch, then repeat launch', () async {
      final LaunchFlag flag = LaunchFlag(directory: () async => temp);
      expect(await flag.isFirstLaunch(), isTrue);
      await flag.markLaunched();
      expect(File('${temp.path}/splash_seen').existsSync(), isTrue);
      expect(await flag.isFirstLaunch(), isFalse);
      // A fresh instance (next process start) sees the marker too.
      expect(
        await LaunchFlag(directory: () async => temp).isFirstLaunch(),
        isFalse,
      );
    });

    test('IO errors fail to the short splash and are swallowed', () async {
      final LaunchFlag flag = LaunchFlag(
        directory: () async => throw const FileSystemException('denied'),
      );
      expect(await flag.isFirstLaunch(), isFalse);
      await flag.markLaunched(); // must not throw
    });
  });
}
