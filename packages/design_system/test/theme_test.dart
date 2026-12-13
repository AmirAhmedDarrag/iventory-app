import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';

double contrast(Color a, Color b) {
  final high = max(a.computeLuminance(), b.computeLuminance());
  final low = min(a.computeLuminance(), b.computeLuminance());
  return (high + 0.05) / (low + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    test('${brightness.name} mode text is readable', () {
      final theme = khazantiTheme(brightness);
      final c = theme.colorScheme;
      final pairs = {
        'text on surface': (c.onSurface, c.surface),
        'text on background': (c.onSurface, theme.scaffoldBackgroundColor),
        'muted on surface': (c.onSurfaceVariant, c.surface),
        'primary on surface': (c.primary, c.surface),
        'primary on background': (c.primary, theme.scaffoldBackgroundColor),
        'button label': (c.onPrimary, c.primary),
        'app bar': (theme.appBarTheme.foregroundColor!, theme.appBarTheme.backgroundColor!),
      };
      for (final MapEntry(key: name, value: (foreground, background)) in pairs.entries) {
        expect(contrast(foreground, background), greaterThanOrEqualTo(4.5), reason: name);
      }
    });
  }
}
