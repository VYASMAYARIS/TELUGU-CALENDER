import 'package:flutter_test/flutter_test.dart';
import 'package:telugu_calendar_2027/data/panchang_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('repository loads meta, festivals and a month', () async {
    final PanchangRepository repo = PanchangRepository();
    await repo.init();
    expect(repo.meta.days, 427);
    expect(repo.festivals, isNotEmpty);
    final day = await repo.day(DateTime.utc(2027, 1, 15));
    expect(day, isNotNull);
    expect(day!.festivalIds, contains('makara_sankranti'));
  });
}
