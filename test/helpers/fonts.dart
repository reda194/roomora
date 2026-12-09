import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the real Poppins font so text metrics (wrapping, line heights)
/// match the device instead of the default square-glyph test font.
Future<void> loadPoppins() async {
  final loader = FontLoader('Poppins');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final bytes = File('assets/fonts/Poppins-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}
