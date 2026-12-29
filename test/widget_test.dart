import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:telugu_calendar_2027/core/launch_flag.dart';
import 'package:telugu_calendar_2027/data/panchang_repository.dart';
import 'package:telugu_calendar_2027/presentation/app.dart';
import 'package:telugu_calendar_2027/presentation/home_shell.dart';
import 'package:telugu_calendar_2027/presentation/splash/splash_screen.dart';
import 'package:telugu_calendar_2027/presentation/theme/app_theme.dart';
import 'package:telugu_calendar_2027/presentation/theme/palette.dart';

/// A launch flag that does no file IO, so the boot flow is deterministic under
/// `tester.pump` (which does not flush real filesystem futures).
class _FakeLaunchFlag implements LaunchFlag {
  _FakeLaunchFlag(this._first);
  final bool _first;
  @override
  Future<bool> isFirstLaunch() async => _first;
  @override
  Future<void> markLaunched() async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  // A fixed clock inside the dataset range keeps the Today screen deterministic.
  DateTime fixedClock() => DateTime.utc(2027, 1, 15, 10, 0);

  /// Boots the app with a repository already initialised (so the asset load,
  /// which `pump` cannot flush, is done up front) and no-IO launch flag.
  Future<void> bootApp(WidgetTester tester, {bool firstLaunch = false}) async {
    final PanchangRepository repo = PanchangRepository();
    await tester.runAsync(repo.init);
    await tester.pumpWidget(
      TeluguCalendarApp(
        repository: repo,
        clock: fixedClock,
        launchFlag: _FakeLaunchFlag(firstLaunch),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('app boots past the splash to the home shell', (
    WidgetTester tester,
  ) async {
    await bootApp(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
    // The three bottom-navigation destinations are present.
    expect(find.text('క్యాలెండర్'), findsWidgets);
    expect(find.text('ఈ రోజు'), findsWidgets);
    expect(find.text('పండుగలు'), findsWidgets);
  });

  test('theme uses the bundled Telugu font and ivory ground', () {
    final ThemeData theme = AppTheme.build();
    expect(theme.textTheme.bodyMedium?.fontFamily, kFontFamily);
    expect(theme.scaffoldBackgroundColor, Palette.ivory);
    expect(theme.colorScheme.primary, Palette.maroon);
  });

  test('palette matches the design document exactly', () {
    expect(Palette.maroon, const Color(0xFF812E2D));
    expect(Palette.ivory, const Color(0xFFFBF7EE));
    expect(Palette.gold, const Color(0xFFC49A50));
    expect(Palette.ink, const Color(0xFF24231F));
    expect(Palette.leaf, const Color(0xFF466B50));
    expect(Palette.vermilion, const Color(0xFFC94B32));
  });
}
