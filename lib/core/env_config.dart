import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;

/// Tiny `.env` reader. Values come from the bundled `.env.example`
/// (edit it before building) and can be overridden by a `.env` file placed
/// next to the executable.
class EnvConfig {
  EnvConfig._();
  static final Map<String, String> _v = {};

  static String get(String key, [String fallback = '']) {
    final v = _v[key];
    return (v == null || v.isEmpty) ? fallback : v;
  }

  static Future<void> load() async {
    try {
      _parse(await rootBundle.loadString('.env.example'));
    } catch (_) {}
    try {
      final f = File('${File(Platform.resolvedExecutable).parent.path}'
          '${Platform.pathSeparator}.env');
      if (await f.exists()) _parse(await f.readAsString());
    } catch (_) {}
  }

  static void _parse(String text) {
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final i = line.indexOf('=');
      if (i <= 0) continue;
      _v[line.substring(0, i).trim()] = line.substring(i + 1).trim();
    }
  }
}
