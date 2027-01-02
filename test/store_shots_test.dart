// Store capture harness: draws the app's own screens at store size and writes
// PNGs. Run with:
//   flutter test --dart-define=CAPTURE_MODE=true test/store_shots_test.dart
// One file per screen per language, under store/captures/.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:plumberexam/app.dart';
import 'package:plumberexam/core/theme.dart';
import 'package:plumberexam/data/models.dart';
import 'package:plumberexam/data/store.dart';
import 'package:plumberexam/ui/exam_page.dart';
import 'package:plumberexam/ui/home_page.dart';
import 'package:plumberexam/ui/lesson_page.dart';
import 'package:plumberexam/ui/lessons_page.dart';
import 'package:plumberexam/ui/practice_page.dart';
import 'package:plumberexam/ui/quiz_page.dart';
import 'package:plumberexam/ui/section_page.dart';
import 'package:plumberexam/ui/settings_page.dart';
import 'package:plumberexam/ui/stats_page.dart';

const double _width = 1080;
const double _height = 1920;

/// The test runner ships one font, and it draws every character as a box. A
/// capture built without the app's own fonts is a page of rectangles, so the
/// real fonts are loaded first.
Future<void> _loadFonts() async {
  final fonts = <String, List<String>>{
    'Almarai': [
      'assets/fonts/almarai/Almarai-Regular.ttf',
      'assets/fonts/almarai/Almarai-Bold.ttf',
      'assets/fonts/almarai/Almarai-ExtraBold.ttf',
    ],
    'Noto Sans': [
      'assets/fonts/noto/NotoSans-Regular.ttf',
      'assets/fonts/noto/NotoSans-Bold.ttf',
    ],
  };
  for (final entry in fonts.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
  }
  // The material glyphs are not in the test bundle either, so every icon in a
  // capture drew as an empty box. They ship with the SDK the test runs on.
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _capture(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('capture')),
  );
  late final ui.Image image;
  late final ByteData? bytes;
  // toImage needs the real raster, and the fake clock of a widget test does
  // not run one. Without runAsync it never returns.
  await tester.runAsync(() async {
    image = await boundary.toImage(pixelRatio: 3);
    bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  });
  final dir = Directory('store/captures');
  if (!dir.existsSync()) dir.createSync(recursive: true);
  File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // This file writes files, so it only runs when a capture run asks for it:
  // the ordinary suite must not spend a minute drawing screens and leaving
  // them in the tree.
  if (!const bool.fromEnvironment('CAPTURE_MODE')) {
    test('store capture is skipped unless CAPTURE_MODE is set', () {}, skip: true);
    return;
  }

  final pack = ContentPack.from(
    jsonDecode(File('assets/content.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final section = pack.sections.first;
  final sectionQuestions = pack.questionsFor(section.id);
  final lesson = pack.lessons.first;

  for (final lang in const ['en', 'ar']) {
    testWidgets('capture $lang', (tester) async {
      await tester.runAsync(_loadFonts);
      tester.view.physicalSize = const Size(_width, _height);
      // A real phone, not a 1080 dp tablet: the logical size is 360x640 and the
      // pixels come from the ratio, so a capture is the same layout a person sees.
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      // A store shot of an empty screen is a shot of nothing: the captures run
      // with real progress on the device.
      final answered = {
        for (var i = 0; i < 24; i++)
          pack.questions[i].id: {
            'p': pack.questions[i].answer,
            'c': true,
            'at': '2026-12-30T19:00:00',
          },
        for (var i = 24; i < 30; i++)
          pack.questions[i].id: {
            'p': (pack.questions[i].answer + 1) % 4,
            'c': false,
            'at': '2026-12-30T19:05:00',
          },
      };
      SharedPreferences.setMockInitialValues({
        'language': lang,
        'answers': jsonEncode(answered),
        'lessons_read': [lesson.id],
        // The lesson on the frame is one a person can actually open: the free
        // tier's three lessons do not include the first one, so the capture
        // unlocks this one the way a rewarded ad would.
        'reward_lessons': [lesson.id],
        'bookmarks': [pack.questions[3].id],
        'streak_day': '2026-12-30',
        'streak_count': 6,
        'exams': jsonEncode([
          {'at': '2026-12-29T18:00:00', 'n': 40, 'c': 31, 's': 2740},
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final controller = AppController.forTest(pack, prefs);

      Future<void> shot(String name, Widget page, {bool ownScaffold = false}) async {
        await tester.pumpWidget(
          AppScope(
            controller: controller,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(controller.spec, Brightness.light,
                  arabic: lang == 'ar'),
              locale: Locale(lang),
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) => Directionality(
                textDirection:
                    lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                child: RepaintBoundary(
                  key: const ValueKey('capture'),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
              home: ownScaffold ? page : Scaffold(body: page),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        while (tester.takeException() != null) {}
        await _capture(tester, '${lang}_$name');
      }

      final problems = <String>[];
      Future<void> guarded(String name, Widget page,
          {bool ownScaffold = false}) async {
        await shot(name, page, ownScaffold: ownScaffold);
        final error = tester.takeException();
        if (error != null) problems.add('$lang $name: $error');
        while (tester.takeException() != null) {}
      }

      await guarded('home', const HomePage());
      await guarded('practice', const PracticePage());
      await guarded('section', SectionPage(section: section), ownScaffold: true);
      await guarded(
        'quiz',
        QuizPage(
          questions: sectionQuestions.take(10).toList(),
          title: section.label(lang == 'ar'),
        ),
        ownScaffold: true,
      );
      await guarded('lessons', const LessonsPage());
      await guarded('lesson', LessonPage(lesson: lesson), ownScaffold: true);
      await guarded('stats', const StatsPage());
      await guarded('exam', const ExamIntroPage(), ownScaffold: true);
      await guarded('settings', const SettingsPage());

      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
