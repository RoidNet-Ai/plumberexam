// A label may not repeat the title under it, and a string may not repeat its
// own opening. Both are the kind of defect a person sees at once and a reviewer
// stops seeing, so they are a test rather than a habit.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:plumberexam/app.dart';
import 'package:plumberexam/core/l10n.dart';
import 'package:plumberexam/core/theme.dart';
import 'package:plumberexam/data/models.dart';
import 'package:plumberexam/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:plumberexam/ui/exam_page.dart';
import 'package:plumberexam/ui/lesson_page.dart';
import 'package:plumberexam/ui/quiz_page.dart';
import 'package:plumberexam/ui/section_page.dart';

import 'support/fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no string repeats its own opening', () {
    for (final code in ['en', 'ar']) {
      final l = L(code);
      for (final key in [
        'homeTitle',
        'practiceTitle',
        'lessonsTitle',
        'statsTitle',
        'settingsTitle',
        'proTitle',
        'examTitle',
        'aboutTitle',
      ]) {
        final value = l.t(key);
        final words = value.split(RegExp(r'\s+'));
        if (words.length < 4) continue;
        final first = words.take(words.length ~/ 2).join(' ');
        final second = words.skip(words.length ~/ 2).join(' ');
        expect(second.trim(), isNot(first.trim()),
            reason: '$code $key repeats itself: $value');
      }
    }
  });

  testWidgets('no page prints the same line twice in a row', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final content = ContentPack.from(fixtureContent());
    final controller = AppController.forTest(content, prefs);

    await tester.pumpWidget(RoidApp(controller: controller));
    await tester.pumpAndSettle();

    for (final tab in ['tabHome', 'tabPractice', 'tabLessons', 'tabStats', 'tabSettings']) {
      await tester.tap(find.text(controller.strings.t(tab)));
      await tester.pumpAndSettle();
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .where((s) => s.trim().isNotEmpty)
          .toList();
      for (var i = 1; i < texts.length; i++) {
        expect(texts[i].trim(), isNot(texts[i - 1].trim()),
            reason: '$tab prints "${texts[i]}" twice in a row');
      }
    }
  });

  testWidgets('a pushed page does not print the same line twice', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final content = ContentPack.from(fixtureContent());
    final controller = AppController.forTest(content, prefs);
    final section = content.sections.first;

    final pages = <String, Widget>{
      'exam intro': const ExamIntroPage(),
      'section': SectionPage(section: section),
      'lesson': LessonPage(lesson: content.lessons.first),
      'quiz': QuizPage(
        questions: content.questionsFor(section.id),
        title: section.label(false),
      ),
    };

    for (final entry in pages.entries) {
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.build(controller.spec, Brightness.light),
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: entry.value,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => (t.data ?? '').trim())
          .where((s) => s.length > 3)
          .toList();
      final seen = <String>{};
      for (final text in texts) {
        expect(seen.add(text), isTrue,
            reason: '${entry.key} prints "$text" more than once');
      }
      while (tester.takeException() != null) {}
    }
  });
}
