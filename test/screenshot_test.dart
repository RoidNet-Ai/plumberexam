// Screenshot generator. Run with:
//   STORE_SHOTS=1 flutter test test/screenshot_test.dart --update-goldens
// Goldens land in test/screenshots/<lang>/*.png. Skipped in normal test runs.

import 'dart:convert';
import 'dart:io';

import 'package:plumberexam/features/exam/exam_page.dart';
import 'package:plumberexam/features/home/home_page.dart';
import 'package:plumberexam/features/quiz/quiz_page.dart';
import 'package:plumberexam/features/quiz/session.dart';
import 'package:plumberexam/features/stats/stats_page.dart';
import 'package:plumberexam/features/practice/practice_page.dart';
import 'package:plumberexam/features/search/search_page.dart';
import 'package:plumberexam/features/settings/settings_page.dart';
import 'package:plumberexam/core/models/question.dart';
import 'package:plumberexam/core/data/question_repository.dart';
import 'package:plumberexam/core/state/app_state.dart';
import 'package:plumberexam/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
  Future<ByteData> b(String path) =>
      Future.value(File(path).readAsBytesSync().buffer.asByteData());
  final roboto = FontLoader('Roboto')
    ..addFont(b('test/fonts/Roboto-Regular.ttf'))
    ..addFont(b('test/fonts/Roboto-Medium.ttf'))
    ..addFont(b('test/fonts/Roboto-Bold.ttf'));
  await roboto.load();
  final naskh = FontLoader('NotoNaskh')
    ..addFont(b('test/fonts/NotoNaskhArabic-Regular.ttf'))
    ..addFont(b('test/fonts/NotoNaskhArabic-Bold.ttf'));
  await naskh.load();
  final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons')
      ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
    await l.load();
  }
}

ThemeData _withArabic(ThemeData t) => t.copyWith(
    textTheme: t.textTheme.apply(fontFamilyFallback: const ['NotoNaskh']));

String _lang = 'en';
Brightness _bright = Brightness.light;

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child,
  SharedPreferences prefs,
) async {
  // Phone logical size (390x844 dp) at 3x so store-frame text reads
  // like a real phone, not a tablet.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _withArabic(AppTheme.build(_bright)),
        locale: Locale(_lang),
        supportedLocales: const [Locale('en'), Locale('ar'), Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: child,
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generate store screenshots', (tester) async {
    if (Platform.environment['STORE_SHOTS'] != '1') return;
    await _loadFonts();

    final manifest = jsonDecode(
        File('assets/questions/manifest.json').readAsStringSync());
    final cats = (manifest['categories'] as List).cast<Map<String, dynamic>>();
    final firstCat = cats.first['id'] as String;
    const catTitles = <String, String>{'en': 'IPC essentials', 'ar': 'أساسيات IPC', 'es': 'Esenciales del IPC'};
    final firstTitle = catTitles[_lang] ?? catTitles['en']!;
    final bank = jsonDecode(File('assets/questions/$firstCat.json')
        .readAsStringSync())['questions'] as List;
    final ids = bank.map((q) => q['id'] as String).toList();

    // Seed realistic progress so the home screenshot shows a live app.
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final demoAttempts = <String, int>{
      for (final id in ids.take(22)) id: 1,
    };
    final demoCorrect = <String, int>{
      for (final id in ids.take(18)) id: 1,
    };
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'attempts': demoAttempts,
        'correct': demoCorrect,
        'missedStreak': <String, int>{},
        'bookmarks': <String>[],
        'exams': <dynamic>[
          {
            'categoryId': 'mixed',
            'correct': (50 * 0.8).round(),
            'total': 50,
            'passed': true,
            'secondsUsed': 120 * 30,
            'dateIso': today,
          },
        ],
        'daily': {today: 14},
        'themeCode': 'system',
        'dailyGoal': 20,
        'onboarded': true,
        'disclaimerAccepted': true,
      }),
    });
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;

    final repo = QuestionRepository(debugShuffleSeed: 42);
    final main = (await tester.runAsync(() => repo.questionsFor(firstCat)))!;
    final second = cats.length > 1
        ? (await tester.runAsync(() => repo.questionsFor(cats[1]['id'] as String)))!
        : main;

    Future<void> shot(String name) => expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('screenshots/$_lang/$name.png'),
        );

    Future<void> answered(List<Question> qs, bool right) async {
      final q = qs.first;
      final pick = right ? q.answerIndex : (q.answerIndex + 1) % q.choices.length;
      await tester.tap(find.text(q.choices[pick]));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
    }

    // Warm the question cache so the first screen renders loaded data.
    await _pumpScreen(tester, const HomePage(), prefs);
    await _pumpScreen(tester, const HomePage(), prefs);

    for (final lang in ['en', 'ar', 'es']) {
      _lang = lang;
      _bright = Brightness.light;
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('01_home');
      await _pumpScreen(tester, const PracticePage(), prefs);
      await shot('02_practice');

      final qs = main.take(5).toList();
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: firstTitle,
                  questions: qs,
                  mode: QuizMode.practice,
                  categoryId: firstCat)),
          prefs);
      await answered(qs, false);
      await shot('03_quiz');
      await _pumpScreen(tester, const ExamPage(), prefs);
      await shot('04_exam');
      await _pumpScreen(tester, const StatsPage(), prefs);
      await shot('05_stats');
      await _pumpScreen(tester, const SettingsPage(), prefs);
      await shot('06_settings');
      await _pumpScreen(tester, const SearchPage(), prefs);
      await tester.enterText(find.byType(TextField), 'trap');
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pumpAndSettle();
      await shot('07_search');

      _bright = Brightness.dark;
      final hq = second.take(5).toList();
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: firstTitle,
                  questions: hq,
                  mode: QuizMode.practice,
                  categoryId: cats.length > 1 ? cats[1]['id'] as String : firstCat)),
          prefs);
      await answered(hq, true);
      await shot('08_dark_quiz');
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('09_dark_home');
      _bright = Brightness.light;
    }
  });
}
