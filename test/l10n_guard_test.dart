import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

// Guards against template leftovers: category keys that do not exist in the
// manifest, and wording from other RoidNet apps in any locale.
void main() {
  final src = File('lib/core/l10n/strings.dart').readAsStringSync();
  final manifest = jsonDecode(
      File('assets/questions/manifest.json').readAsStringSync()) as Map;
  final catIds = (manifest['categories'] as List)
      .map((c) => (c as Map)['id'] as String)
      .toSet();
  final locales = RegExp(r"^  '([a-z]{2})': \{", multiLine: true)
      .allMatches(src)
      .toList();
  final foreign = RegExp(
      r'cdl|fmcsa|forklift|nclex|asvab|hazmat|ham radio|series 7|notary|plumber|osha|motorcycle|cpt exam|dkt|commercial driver|tpl_quiz|@@',
      caseSensitive: false);
  final own = RegExp(r'plumb|ipc|upc|osha', caseSensitive: false);

  for (var i = 0; i < locales.length; i++) {
    final loc = locales[i].group(1)!;
    final end = i + 1 < locales.length ? locales[i + 1].start : src.length;
    final block = src.substring(locales[i].start, end);
    test('$loc locale has only this app\'s categories', () {
      final cats = RegExp(r"^    'cat_([^']+)':", multiLine: true)
          .allMatches(block)
          .map((m) => m.group(1)!)
          .toSet();
      expect(cats, catIds);
    });
    test('$loc locale has no other-app wording', () {
      for (final line in block.split('\n')) {
        for (final m in foreign.allMatches(line)) {
          final hit = m.group(0)!;
          expect(own.hasMatch(hit), isTrue, reason: '$loc: $line');
        }
      }
    });
  }
}
