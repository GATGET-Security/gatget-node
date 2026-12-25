import 'dart:io';

import 'package:flutter/services.dart';

/// Loads real fonts: the one of the tests is wider than any on a phone.
Future<void> loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    final bytes = File(p).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

String flutterRoot() {
  final env = Platform.environment['FLUTTER_ROOT'];
  if (env != null) return env;
  return File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
}

String pubCache() => Platform.environment['PUB_CACHE'] ?? '${Platform.environment['HOME']}/.pub-cache';
