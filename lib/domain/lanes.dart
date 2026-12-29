/// Greedy interval partitioning for timeline layouts.
library;

/// Packs [items] into the minimum number of lanes so that items in one lane
/// do not overlap. Intervals are half-open `[start, end)`, so an item that
/// starts exactly when another ends may share its lane.
///
/// Items are processed by start time (ties keep input order) and each goes
/// into the lowest-numbered free lane. Lanes are returned in order; each
/// lane's items are sorted by start.
List<List<T>> packLanes<T>(
  Iterable<T> items,
  DateTime Function(T item) start,
  DateTime Function(T item) end,
) {
  final List<(int, T)> indexed = <(int, T)>[
    for (final (int i, T item) in items.indexed) (i, item),
  ];
  indexed.sort(((int, T) a, (int, T) b) {
    final int c = start(a.$2).compareTo(start(b.$2));
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  final List<List<T>> lanes = <List<T>>[];
  final List<DateTime> laneEnds = <DateTime>[];
  for (final (int _, T item) in indexed) {
    final DateTime s = start(item);
    int lane = -1;
    for (int i = 0; i < laneEnds.length; i++) {
      if (!laneEnds[i].isAfter(s)) {
        lane = i;
        break;
      }
    }
    if (lane < 0) {
      lanes.add(<T>[item]);
      laneEnds.add(end(item));
    } else {
      lanes[lane].add(item);
      laneEnds[lane] = end(item);
    }
  }
  return lanes;
}
