import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plumberexam/core/models/question.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('question bank is well formed', () {
    final cats = (_json('assets/questions/manifest.json')['categories'] as List)
        .cast<Map<String, dynamic>>();
    expect(cats.length, greaterThanOrEqualTo(4));
    final ids = <String>{};
    final texts = <String>{};
    var total = 0;
    for (final c in cats) {
      final qs = (_json('assets/questions/${c['id']}.json')['questions'] as List)
          .cast<Map<String, dynamic>>();
      expect(qs.length, greaterThanOrEqualTo(15), reason: c['id'] as String);
      total += qs.length;
      for (final j in qs) {
        final q = Question.fromJson(c['id'] as String, j);
        expect(ids.add(q.id), isTrue, reason: 'duplicate id ${q.id}');
        expect(texts.add(q.question), isTrue, reason: 'duplicate text ${q.id}');
        expect(q.choices.length, 4, reason: q.id);
        expect(q.choices.toSet().length, 4, reason: q.id);
        expect(q.answerIndex, inInclusiveRange(0, 3));
        expect(q.explanation, isNotEmpty);
        expect(q.source, isNotEmpty);
        expect(q.generated, isFalse);
      }
    }
    expect(total, greaterThanOrEqualTo(100));
  });

  test('ar strings cover every English key', () {
    final src = File('lib/core/l10n/strings.dart').readAsStringSync();
    final key = RegExp(r"^    '([^']+)':", multiLine: true);
    Set<String?> keysOf(String loc) {
      final start = src.indexOf("'$loc': {");
      final end = src.indexOf('\n  },', start);
      final block = src.substring(start, end > 0 ? end : src.length);
      return key.allMatches(block).map((m) => m.group(1)).toSet();
    }
    final enKeys = keysOf('en');
    final otherKeys = keysOf('ar');
    expect(enKeys.difference(otherKeys), isEmpty);
  });
  test('es strings cover every English key', () {
    final src = File('lib/core/l10n/strings.dart').readAsStringSync();
    final key = RegExp(r"^    '([^']+)':", multiLine: true);
    Set<String?> keysOf(String loc) {
      final start = src.indexOf("'$loc': {");
      final end = src.indexOf('\n  },', start);
      final block = src.substring(start, end > 0 ? end : src.length);
      return key.allMatches(block).map((m) => m.group(1)).toSet();
    }
    final enKeys = keysOf('en');
    final otherKeys = keysOf('es');
    expect(enKeys.difference(otherKeys), isEmpty);
  });
}
