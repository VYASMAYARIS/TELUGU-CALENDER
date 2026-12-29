import 'dart:io';

import 'package:flutter/services.dart';

/// Registers the bundled fonts with the test engine, read straight from
/// assets/fonts so Telugu glyphs render instead of the Ahem test font.
Future<void> loadSplashFonts() async {
  Future<void> load(String family, String prefix) async {
    final FontLoader loader = FontLoader(family);
    final List<File> files = Directory('assets/fonts')
        .listSync()
        .whereType<File>()
        .where((File f) {
          final String name = f.uri.pathSegments.last;
          return name.startsWith(prefix) && name.endsWith('.ttf');
        })
        .toList();
    for (final File f in files) {
      loader.addFont(
        f.readAsBytes().then((Uint8List b) => ByteData.view(b.buffer)),
      );
    }
    await loader.load();
  }

  await load('NotoSansTelugu', 'NotoSansTelugu-');
  await load('NotoSansLatin', 'NotoSansLatin-');
}
