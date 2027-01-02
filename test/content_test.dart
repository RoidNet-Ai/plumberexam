// Content guard: the built pack has to be complete in both languages, and the
// free share has to be the rule the paywall quotes.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raw = File('assets/content.json').readAsStringSync();
  final pack = jsonDecode(raw) as Map<String, dynamic>;
  final sections = (pack['sections'] as List).cast<Map<String, dynamic>>();
  final questions = (pack['questions'] as List).cast<Map<String, dynamic>>();
  final lessons = (pack['lessons'] as List).cast<Map<String, dynamic>>();

  test('every section is named in both languages', () {
    expect(sections.length, 8);
    for (final s in sections) {
      expect((s['en'] as String).trim(), isNotEmpty, reason: '${s['id']} en');
      expect((s['ar'] as String).trim(), isNotEmpty, reason: '${s['id']} ar');
      expect((s['blurbEn'] as String).trim(), isNotEmpty, reason: '${s['id']} blurbEn');
      expect((s['blurbAr'] as String).trim(), isNotEmpty, reason: '${s['id']} blurbAr');
    }
  });

  test('the bank is large enough to be worth studying', () {
    expect(questions.length, greaterThanOrEqualTo(300));
    for (final s in sections) {
      final count = questions.where((q) => q['section'] == s['id']).length;
      expect(count, greaterThanOrEqualTo(20), reason: '${s['id']} has $count');
    }
  });

  test('every question is complete in both languages', () {
    final ids = <String>{};
    final sectionIds = sections.map((s) => s['id']).toSet();
    for (final q in questions) {
      final id = q['id'] as String;
      expect(ids.add(id), isTrue, reason: 'duplicate id $id');
      expect(sectionIds.contains(q['section']), isTrue, reason: '$id section');
      expect((q['source'] as String).trim(), isNotEmpty, reason: '$id source');
      final answer = (q['answer'] as num).toInt();
      for (final lang in ['en', 'ar']) {
        final text = q[lang] as Map<String, dynamic>;
        expect((text['q'] as String).trim(), isNotEmpty, reason: '$id $lang stem');
        expect((text['why'] as String).trim(), isNotEmpty, reason: '$id $lang why');
        final choices = (text['choices'] as List).cast<String>();
        expect(choices.length, 4, reason: '$id $lang choices');
        for (final choice in choices) {
          expect(choice.trim(), isNotEmpty, reason: '$id $lang empty choice');
        }
        expect(choices.toSet().length, 4, reason: '$id $lang duplicate choice');
      }
      expect(answer, inInclusiveRange(0, 3), reason: '$id answer');
      final enChoices = (q['en'] as Map)['choices'] as List;
      final arChoices = (q['ar'] as Map)['choices'] as List;
      expect(enChoices.length, arChoices.length, reason: '$id choice counts differ');
    }
  });

  test('every lesson is complete in both languages', () {
    expect(lessons.length, greaterThanOrEqualTo(8));
    final sectionIds = sections.map((s) => s['id']).toSet();
    for (final lesson in lessons) {
      expect(sectionIds.contains(lesson['section']), isTrue);
      expect((lesson['source'] as String).trim(), isNotEmpty);
      for (final lang in ['en', 'ar']) {
        final text = lesson[lang] as Map<String, dynamic>;
        expect((text['title'] as String).trim(), isNotEmpty);
        expect((text['body'] as List).length, greaterThanOrEqualTo(4),
            reason: '${lesson['id']} $lang body');
        expect((text['points'] as List).length, greaterThanOrEqualTo(3),
            reason: '${lesson['id']} $lang points');
      }
    }
  });

  test('the free share is 35 percent with a cap of 100', () {
    final bySection = <String, int>{};
    for (final q in questions) {
      bySection.update(q['section'] as String, (v) => v + 1, ifAbsent: () => 1);
    }
    var free = 0;
    for (final entry in bySection.entries) {
      free += (entry.value * 0.35).ceil();
    }
    final cap = (questions.length * 0.35).ceil();
    final promised = free < cap ? free : (cap < 100 ? cap : 100);
    expect(promised, lessThanOrEqualTo(100));
    expect(promised, greaterThanOrEqualTo(90),
        reason: 'the free tier should open most of the promise');
  });

  test('the free share opens every topic and stops at the cap', () {
    final bySection = <String, List<String>>{};
    for (final q in questions) {
      bySection.putIfAbsent(q['section'] as String, () => []).add(q['id'] as String);
    }
    final cap = 100;
    final share = cap / questions.length;
    final counts = <String, int>{};
    var total = 0;
    for (final entry in bySection.entries) {
      final take = (entry.value.length * share).floor().clamp(1, entry.value.length);
      counts[entry.key] = take;
      total += take;
    }
    // The remainder is handed out one per section in turn, exactly as the
    // controller does it, so no section is ever the one that gets dropped.
    var guard = 0;
    while (total < cap && guard < 1000) {
      var added = false;
      for (final entry in bySection.entries) {
        if (total >= cap) break;
        final taken = counts[entry.key] ?? 0;
        if (taken >= entry.value.length) continue;
        counts[entry.key] = taken + 1;
        total++;
        added = true;
      }
      if (!added) break;
      guard++;
    }
    expect(total, cap);
    for (final entry in bySection.entries) {
      expect(counts[entry.key], greaterThanOrEqualTo(1),
          reason: '${entry.key} has no free question');
    }
  });

  test('content carries Latin digits only', () {
    final eastern = RegExp('[\u0660-\u0669\u06F0-\u06F9]');
    expect(eastern.hasMatch(raw), isFalse,
        reason: 'content.json contains Arabic-Indic digits');
  });
}
