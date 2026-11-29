import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('correct answer is the strictly longest choice in at most 45% of items',
      () {
    final cats = (_json('assets/questions/manifest.json')['categories'] as List)
        .cast<Map<String, dynamic>>();
    var total = 0;
    var longest = 0;
    for (final c in cats) {
      final qs = (_json('assets/questions/${c['id']}.json')['questions'] as List)
          .cast<Map<String, dynamic>>();
      for (final q in qs) {
        final ch = (q['choices'] as List).cast<String>();
        final a = (q['answer'] ?? q['answerIndex']) as int;
        total++;
        final others = [for (var i = 0; i < ch.length; i++) if (i != a) ch[i].length];
        if (ch[a].length > others.reduce((x, y) => x > y ? x : y)) longest++;
      }
    }
    expect(total, greaterThan(100));
    expect(longest / total, lessThanOrEqualTo(0.45),
        reason: '$longest of $total correct answers are strictly longest');
  });
}
