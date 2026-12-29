/// Application root: loads the dataset, plays the splash once per the launch
/// flag, then shows the home shell. The splash stays on its final frame if the
/// data is still loading, so the user never sees an empty screen.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/ist.dart';
import '../core/launch_flag.dart';
import '../data/panchang_repository.dart';
import 'data_scope.dart';
import 'home_shell.dart';
import 'splash/splash_screen.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';

class TeluguCalendarApp extends StatefulWidget {
  const TeluguCalendarApp({
    super.key,
    this.repository,
    this.clock = systemClock,
    this.launchFlag,
  });

  /// Injectable for tests; a default repository is created when null.
  final PanchangRepository? repository;
  final Clock clock;
  final LaunchFlag? launchFlag;

  @override
  State<TeluguCalendarApp> createState() => _TeluguCalendarAppState();
}

class _TeluguCalendarAppState extends State<TeluguCalendarApp> {
  late final PanchangRepository _repo =
      widget.repository ?? PanchangRepository();
  late final LaunchFlag _launchFlag = widget.launchFlag ?? LaunchFlag();

  SplashMode? _mode;
  bool _initDone = false;
  bool _splashDone = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final bool first = await _launchFlag.isFirstLaunch();
    if (first) unawaited(_launchFlag.markLaunched());
    if (mounted) {
      setState(() => _mode = first ? SplashMode.full : SplashMode.short);
    }
    try {
      await _repo.init();
    } catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _initDone = true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'తెలుగు క్యాలెండర్ 2027',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      builder: (BuildContext context, Widget? child) => DataScope(
        repo: _repo,
        clock: widget.clock,
        child: child ?? const ColoredBox(color: Palette.ivory),
      ),
      home: Builder(builder: _buildGate),
    );
  }

  Widget _buildGate(BuildContext context) {
    final SplashMode? mode = _mode;
    if (mode == null) return const ColoredBox(color: Palette.ivory);
    final bool ready = _initDone && _splashDone && _error == null;
    return Stack(
      children: <Widget>[
        if (_error != null)
          _DataError(error: _error!)
        else if (_initDone)
          const HomeShell()
        else
          const ColoredBox(color: Palette.ivory),
        if (!ready && _error == null)
          SplashScreen(
            mode: mode,
            onFinished: () {
              if (mounted) setState(() => _splashDone = true);
            },
          ),
      ],
    );
  }
}

class _DataError extends StatelessWidget {
  const _DataError({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'డేటా లోడ్ చేయడంలో లోపం.\n$error',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}
