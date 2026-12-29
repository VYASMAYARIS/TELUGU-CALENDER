import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:telugu_calendar_2027/presentation/widgets/festival_art.dart';

const List<String> _requiredKeys = [
  'kite', 'bonfire', 'cattle', 'toran', 'lingam', 'bow', 'bonam', //
  'bathukamma', 'kalasham', 'modak', 'jammi', 'diya', 'lamp_row',
  'karthika_deepam', 'tulasi', 'trident', 'moon_modak', 'full_moon',
  'new_moon', 'flute', 'lotus', 'seal', 'sun_chariot', 'temple_car', 'veena',
  'colours', 'serpent', 'palm_leaf', 'conch', 'pillar', 'mace', 'rakhi',
  'vel', 'muggu',
];

Widget _host(Widget child) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: child),
    );

void main() {
  test('keys cover every required motif exactly once', () {
    expect(FestivalArt.keys.toSet().length, FestivalArt.keys.length);
    expect(FestivalArt.keys.toSet(), containsAll(_requiredKeys));
  });

  for (final key in FestivalArt.keys) {
    for (final size in const [28.0, 160.0]) {
      testWidgets('$key paints at $size px', (tester) async {
        await tester.pumpWidget(_host(FestivalArt(artKey: key, size: size)));
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(FestivalArt)), Size(size, size));
        final paint = tester.renderObject<RenderCustomPaint>(find.descendant(
          of: find.byType(FestivalArt),
          matching: find.byType(CustomPaint),
        ));
        expect(paint, paints..path());
      });
    }
  }

  testWidgets('unknown key falls back without throwing', (tester) async {
    await tester.pumpWidget(
        _host(const FestivalArt(artKey: 'no_such_motif', size: 64)));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(FestivalArt)), const Size(64, 64));
  });

  testWidgets('semantic label is exposed when given', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const FestivalArt(
        artKey: 'kite', semanticLabel: 'సంక్రాంతి గాలిపటం')));
    expect(find.bySemanticsLabel('సంక్రాంతి గాలిపటం'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('సంక్రాంతి గాలిపటం')),
      isSemantics(label: 'సంక్రాంతి గాలిపటం', isImage: true),
    );
    handle.dispose();
  });

  testWidgets('art is excluded from semantics without a label',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const FestivalArt(artKey: 'kite')));
    final node = tester.getSemantics(find.byType(FestivalArt));
    expect(node.label, isEmpty);
    expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
    handle.dispose();
  });
}
