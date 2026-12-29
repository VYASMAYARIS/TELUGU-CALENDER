/// Festival search, month filter and upcoming list.
library;

import '../core/ist.dart';
import 'models.dart';

typedef FestivalOccurrence = ({Festival festival, DateTime date});
typedef UpcomingFestival = ({Festival festival, DateTime date, int daysLeft});

abstract final class FestivalSearch {
  static final RegExp _strip = RegExp(r'[\p{P}\p{S}\u200C\u200D]', unicode: true);
  static final RegExp _spaces = RegExp(r'\s+');

  /// Lowercases, removes punctuation, symbols, ZWJ and ZWNJ, collapses
  /// whitespace and trims.
  static String normalise(String s) =>
      s.toLowerCase().replaceAll(_strip, ' ').replaceAll(_spaces, ' ').trim();

  /// Festivals whose display name, Telugu name, English name or an alias
  /// matches [query]. Ranking: exact match, then prefix, then word prefix,
  /// then substring; ties keep catalogue order. Empty query returns [].
  static List<Festival> search(List<Festival> all, String query) {
    final String q = normalise(query);
    if (q.isEmpty) return <Festival>[];
    final List<(int, int, Festival)> hits = <(int, int, Festival)>[];
    for (final (int i, Festival f) in all.indexed) {
      int best = 99;
      for (final String raw in <String>[
        f.displayName,
        ?f.te,
        f.en,
        ...f.aliases,
      ]) {
        final String n = normalise(raw);
        final int r;
        if (n == q) {
          r = 0;
        } else if (n.startsWith(q)) {
          r = 1;
        } else if (n.contains(' $q')) {
          r = 2;
        } else if (n.contains(q)) {
          r = 3;
        } else {
          continue;
        }
        if (r < best) best = r;
      }
      if (best < 99) hits.add((best, i, f));
    }
    hits.sort(((int, int, Festival) a, (int, int, Festival) b) {
      final int c = a.$1.compareTo(b.$1);
      return c != 0 ? c : a.$2.compareTo(b.$2);
    });
    return <Festival>[for (final (int _, int _, Festival f) in hits) f];
  }

  /// Every occurrence in the given month, sorted by date then catalogue
  /// order. A monthly observance may appear more than once.
  static List<FestivalOccurrence> filterByMonth(
    List<Festival> all,
    int year,
    int month,
  ) {
    final List<(int, FestivalOccurrence)> out = <(int, FestivalOccurrence)>[];
    for (final (int i, Festival f) in all.indexed) {
      for (final DateTime d in f.dates) {
        if (d.year == year && d.month == month) {
          out.add((i, (festival: f, date: d)));
        }
      }
    }
    out.sort(((int, FestivalOccurrence) a, (int, FestivalOccurrence) b) {
      final int c = a.$2.date.compareTo(b.$2.date);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return <FestivalOccurrence>[
      for (final (int _, FestivalOccurrence o) in out) o,
    ];
  }

  /// Next occurrence (on or after [today]'s civil date) of each festival,
  /// soonest first, ties in catalogue order. Monthly observances are left
  /// out unless [includeMonthly].
  static List<UpcomingFestival> upcoming(
    List<Festival> all,
    DateTime today, {
    int limit = 20,
    bool includeMonthly = false,
  }) {
    final DateTime t = civilDate(today);
    final List<(int, UpcomingFestival)> out = <(int, UpcomingFestival)>[];
    for (final (int i, Festival f) in all.indexed) {
      if (f.isMonthly && !includeMonthly) continue;
      final DateTime? d = f.nextOccurrence(t);
      if (d == null) continue;
      out.add((
        i,
        (festival: f, date: d, daysLeft: civilDaysBetween(t, d)),
      ));
    }
    out.sort(((int, UpcomingFestival) a, (int, UpcomingFestival) b) {
      final int c = a.$2.date.compareTo(b.$2.date);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return <UpcomingFestival>[
      for (final (int _, UpcomingFestival u) in out.take(limit)) u,
    ];
  }
}
