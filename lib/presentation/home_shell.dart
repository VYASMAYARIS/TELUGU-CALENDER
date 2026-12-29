/// Bottom-navigation shell holding the three screens. Each screen is its own
/// Scaffold (with app bar); this shell only switches between them and keeps
/// their state alive via an [IndexedStack].
library;

import 'package:material_ui/material_ui.dart';

import '../core/ist.dart';
import 'calendar/calendar_screen.dart';
import 'data_scope.dart';
import 'festivals/festivals_screen.dart';
import 'today/today_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialIndex = 1});

  final int initialIndex;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    final DataScope scope = DataScope.of(context);
    final Clock clock = scope.clock;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: <Widget>[
          CalendarScreen(repo: scope.repo, clock: clock),
          TodayScreen(repo: scope.repo, clock: clock),
          FestivalsScreen(repo: scope.repo, clock: clock),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int i) => setState(() => _index = i),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'క్యాలెండర్',
          ),
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'ఈ రోజు',
          ),
          NavigationDestination(
            icon: Icon(Icons.celebration_outlined),
            selectedIcon: Icon(Icons.celebration),
            label: 'పండుగలు',
          ),
        ],
      ),
    );
  }
}
