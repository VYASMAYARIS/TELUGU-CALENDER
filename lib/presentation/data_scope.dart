/// Provides the shared [PanchangRepository] and [Clock] to the whole widget
/// tree, including routes pushed onto the root navigator (it is installed via
/// `MaterialApp.builder`, above the navigator).
library;

import 'package:material_ui/material_ui.dart';

import '../core/ist.dart';
import '../data/panchang_repository.dart';

class DataScope extends InheritedWidget {
  const DataScope({
    super.key,
    required this.repo,
    required this.clock,
    required super.child,
  });

  final PanchangRepository repo;
  final Clock clock;

  static DataScope of(BuildContext context) {
    final DataScope? scope = context
        .dependOnInheritedWidgetOfExactType<DataScope>();
    assert(scope != null, 'No DataScope found in context');
    return scope!;
  }

  @override
  bool updateShouldNotify(DataScope oldWidget) =>
      repo != oldWidget.repo || clock != oldWidget.clock;
}
