/// "క్యాలెండర్" — monthly calendar grid.
///
/// STUB: this is a placeholder that locks the constructor contract. It is
/// replaced by the full month-grid implementation. Do not ship as-is.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/ist.dart';
import '../../data/panchang_repository.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key, required this.repo, this.clock = systemClock});

  final PanchangRepository repo;
  final Clock clock;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('క్యాలెండర్')),
      body: const Center(child: Text('క్యాలెండర్')),
    );
  }
}
