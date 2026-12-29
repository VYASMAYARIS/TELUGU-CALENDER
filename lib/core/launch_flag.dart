import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Remembers whether the full splash has been shown on this install, via an
/// empty marker file in the application support directory.
class LaunchFlag {
  LaunchFlag({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  static const String markerName = 'splash_seen';

  final Future<Directory> Function() _directory;

  Future<File> _marker() async =>
      File('${(await _directory()).path}${Platform.pathSeparator}$markerName');

  /// True when the marker is absent. Any IO error yields false, so a broken
  /// filesystem degrades to the short splash instead of replaying the full one.
  Future<bool> isFirstLaunch() async {
    try {
      return !(await (await _marker()).exists());
    } catch (_) {
      return false;
    }
  }

  /// Creates the marker. IO errors are swallowed: the worst case is that the
  /// full splash plays again next launch.
  Future<void> markLaunched() async {
    try {
      final File marker = await _marker();
      await marker.parent.create(recursive: true);
      await marker.writeAsString('1', flush: true);
    } catch (_) {
      // Intentionally ignored.
    }
  }
}
