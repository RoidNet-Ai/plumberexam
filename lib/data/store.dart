import 'dart:convert';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/billing.dart';
import '../core/config/app_config.dart';
import '../core/l10n.dart';
import 'models.dart';
import 'spec.dart';

/// One answered question: what was picked, whether it was right, and when.
class AnswerRecord {
  AnswerRecord(this.picked, this.correct, this.at);

  final int picked;
  final bool correct;
  final DateTime at;

  Map<String, dynamic> toJson() => {
        'p': picked,
        'c': correct,
        'at': at.toIso8601String(),
      };

  static AnswerRecord fromJson(Map<String, dynamic> m) => AnswerRecord(
        (m['p'] as num?)?.toInt() ?? -1,
        (m['c'] ?? false) as bool,
        DateTime.tryParse((m['at'] ?? '') as String) ?? DateTime(2026),
      );
}

/// One finished mock exam.
class ExamRun {
  ExamRun({
    required this.at,
    required this.total,
    required this.correct,
    required this.seconds,
  });

  final DateTime at;
  final int total;
  final int correct;
  final int seconds;

  bool get passed => total > 0 && correct / total >= AppController.passMark;
  int get percent => total == 0 ? 0 : ((correct / total) * 100).round();

  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'n': total,
        'c': correct,
        's': seconds,
      };

  static ExamRun fromJson(Map<String, dynamic> m) => ExamRun(
        at: DateTime.tryParse((m['at'] ?? '') as String) ?? DateTime(2026),
        total: (m['n'] as num?)?.toInt() ?? 0,
        correct: (m['c'] as num?)?.toInt() ?? 0,
        seconds: (m['s'] as num?)?.toInt() ?? 0,
      );
}

/// What a rewarded ad buys.
enum Reward { questions, lesson }

/// Everything the screens read and change, in one place.
///
/// The free share is a rule, not a number typed per section: 35 percent of each
/// section, capped at 100 questions and 100 lessons overall, so no section is
/// entirely locked and the cap holds however large the bank grows. Pro opens
/// everything; a rewarded ad buys either ten more questions or one more lesson.
class AppController extends ChangeNotifier {
  AppController._(this.content, this._prefs) {
    _stringsEn = L('en');
    _stringsAr = L('ar');
  }

  static const int passMarkPercent = 70;
  static const double passMark = passMarkPercent / 100;
  static const int examQuestions = 40;
  static const int examMinutes = 60;
  static const int rewardQuestionCount = 10;

  final AppSpec spec = const AppSpec();
  final ContentPack content;
  final SharedPreferences _prefs;

  late final L _stringsEn;
  late final L _stringsAr;

  static const String _languageKey = 'language';
  static const String _answersKey = 'answers';
  static const String _bookmarksKey = 'bookmarks';
  static const String _lessonsKey = 'lessons_read';
  static const String _examsKey = 'exams';
  static const String _rewardQuestionsKey = 'reward_questions';
  static const String _rewardLessonsKey = 'reward_lessons';
  static const String _streakDayKey = 'streak_day';
  static const String _streakCountKey = 'streak_count';

  String language = 'system';
  Map<String, AnswerRecord> answers = {};
  Set<String> bookmarks = {};
  Set<String> lessonsRead = {};
  List<ExamRun> exams = [];
  Set<String> rewardQuestions = {};
  Set<String> rewardLessons = {};
  String streakDay = '';
  int streakCount = 0;

  L get strings => arabic ? _stringsAr : _stringsEn;
  bool get arabic => language == 'ar';

  static Future<AppController> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = await rootBundle.loadString('assets/content.json');
    final pack = ContentPack.from(jsonDecode(raw) as Map<String, dynamic>);
    final controller = AppController._(pack, prefs);
    controller._restore();
    Billing.isPro.addListener(controller._onPro);
    return controller;
  }

  @visibleForTesting
  static AppController forTest(ContentPack content, SharedPreferences prefs) {
    final controller = AppController._(content, prefs);
    controller._restore();
    return controller;
  }

  void _onPro() => notifyListeners();

  void _restore() {
    final forced = AppConfig.forcedLanguage;
    language = forced.isNotEmpty
        ? forced
        : (_prefs.getString(_languageKey) ?? 'system');
    answers = {
      for (final entry in _decode(_prefs.getString(_answersKey)).entries)
        entry.key: AnswerRecord.fromJson(entry.value),
    };
    bookmarks = (_prefs.getStringList(_bookmarksKey) ?? const []).toSet();
    lessonsRead = (_prefs.getStringList(_lessonsKey) ?? const []).toSet();
    exams = _decodeList(_prefs.getString(_examsKey)).map(ExamRun.fromJson).toList();
    rewardQuestions =
        (_prefs.getStringList(_rewardQuestionsKey) ?? const []).toSet();
    rewardLessons = (_prefs.getStringList(_rewardLessonsKey) ?? const []).toSet();
    streakDay = _prefs.getString(_streakDayKey) ?? '';
    streakCount = _prefs.getInt(_streakCountKey) ?? 0;
  }

  static Map<String, Map<String, dynamic>> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {
          for (final e in decoded.entries)
            '${e.key}': (e.value as Map).cast<String, dynamic>(),
        };
      }
    } catch (_) {
      // A corrupted preference is not a reason to refuse to start: the app
      // opens with empty progress and the next write repairs it.
    }
    return const {};
  }

  static List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      }
    } catch (_) {
      // Same rule as above.
    }
    return const [];
  }

  Future<void> setLanguage(String value) async {
    language = value;
    await _prefs.setString(_languageKey, value);
    notifyListeners();
  }

  // ---------------------------------------------------------------- free share

  /// How many questions the free tier opens: 35 percent of the bank, never
  /// more than 100 however large the bank grows.
  int get freeQuestionCap {
    final share = (content.questions.length * 0.35).ceil();
    return math.min(share, 100);
  }

  int get freeLessonCap {
    final share = (content.lessons.length * 0.35).ceil();
    return math.min(share, 100);
  }

  /// The free questions are spread across the sections, so every section shows
  /// something usable instead of the first section being free and the rest
  /// locked.
  late final Set<String> _freeQuestions =
      _buildFree(content.questions, (q) => q.sectionId, (q) => q.id, freeQuestionCap);

  late final Set<String> _freeLessons =
      _buildFree(content.lessons, (l) => l.sectionId, (l) => l.id, freeLessonCap);

  /// The free set: a share of every section, trimmed to the cap without ever
  /// emptying a section.
  ///
  /// Trimming a per-section set by id is how the last sections in alphabetical
  /// order end up entirely locked, which is the one thing the promise says
  /// cannot happen. So the share is a budget: every section takes its floor
  /// share, then the remainder is handed out one per section in turn.
  Set<String> _buildFree<T>(
    List<T> items,
    String Function(T) sectionOf,
    String Function(T) idOf,
    int cap,
  ) {
    if (items.isEmpty) return {};
    final bySection = <String, List<T>>{};
    for (final item in items) {
      bySection.putIfAbsent(sectionOf(item), () => []).add(item);
    }
    final share = cap / items.length;
    final out = <String>{};
    final counts = <String, int>{};
    for (final entry in bySection.entries) {
      final take = (entry.value.length * share).floor().clamp(1, entry.value.length);
      counts[entry.key] = take;
      for (var i = 0; i < take; i++) {
        out.add(idOf(entry.value[i]));
      }
    }
    // Hand the remainder out one per section, in order, until the budget is
    // spent or every section is fully open.
    final order = bySection.keys.toList();
    while (out.length < cap) {
      var added = false;
      for (final id in order) {
        if (out.length >= cap) break;
        final list = bySection[id]!;
        final taken = counts[id] ?? 0;
        if (taken >= list.length) continue;
        out.add(idOf(list[taken]));
        counts[id] = taken + 1;
        added = true;
      }
      if (!added) break;
    }
    return out;
  }

  bool isPro() => Billing.isPro.value;

  bool isQuestionUnlocked(String id) =>
      isPro() || _freeQuestions.contains(id) || rewardQuestions.contains(id);

  bool isLessonUnlocked(String id) =>
      isPro() || _freeLessons.contains(id) || rewardLessons.contains(id);

  int get unlockedQuestions => content.questions
      .where((q) => isQuestionUnlocked(q.id))
      .length;

  int get unlockedLessons =>
      content.lessons.where((l) => isLessonUnlocked(l.id)).length;

  /// The number the paywall quotes: what the free tier shows before any
  /// rewarded unlock, so the sentence stays true when the app is installed.
  int get freeShown => freeQuestionCap;

  List<Question> get freeSample =>
      content.questions.where((q) => _freeQuestions.contains(q.id)).toList();

  // ---------------------------------------------------------------- rewards

  /// Grants the next locked questions, in section order, so a reward always
  /// opens something new rather than a question already free.
  Future<int> grantQuestions(int count) async {
    var added = 0;
    for (final q in content.questions) {
      if (added >= count) break;
      if (isQuestionUnlocked(q.id)) continue;
      rewardQuestions.add(q.id);
      added++;
    }
    if (added > 0) {
      await _prefs.setStringList(
          _rewardQuestionsKey, rewardQuestions.toList());
      notifyListeners();
    }
    return added;
  }

  /// The next locked lesson, or null when nothing is left to open.
  Future<Lesson?> grantLesson() async {
    for (final l in content.lessons) {
      if (isLessonUnlocked(l.id)) continue;
      rewardLessons.add(l.id);
      await _prefs.setStringList(_rewardLessonsKey, rewardLessons.toList());
      notifyListeners();
      return l;
    }
    return null;
  }

  Lesson? get nextLockedLesson {
    for (final l in content.lessons) {
      if (!isLessonUnlocked(l.id)) return l;
    }
    return null;
  }

  // ---------------------------------------------------------------- progress

  AnswerRecord? answerFor(String questionId) => answers[questionId];

  bool isBookmarked(String questionId) => bookmarks.contains(questionId);

  Future<void> toggleBookmark(String questionId) async {
    if (!bookmarks.remove(questionId)) bookmarks.add(questionId);
    await _prefs.setStringList(_bookmarksKey, bookmarks.toList());
    notifyListeners();
  }

  Future<void> recordAnswer(String questionId, int picked) async {
    final question = content.question(questionId);
    if (question == null) return;
    final correct = picked == question.answer;
    answers[questionId] = AnswerRecord(picked, correct, clock.now());
    await _prefs.setString(
      _answersKey,
      jsonEncode({
        for (final e in answers.entries) e.key: e.value.toJson(),
      }),
    );
    await _touchStreak();
    notifyListeners();
  }

  Future<void> _touchStreak() async {
    final today = _dayKey(clock.now());
    if (streakDay == today) return;
    final yesterday = _dayKey(clock.now().subtract(const Duration(days: 1)));
    streakCount = streakDay == yesterday ? streakCount + 1 : 1;
    streakDay = today;
    await _prefs.setString(_streakDayKey, streakDay);
    await _prefs.setInt(_streakCountKey, streakCount);
  }

  static String _dayKey(DateTime at) =>
      '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}';

  Future<void> markLessonRead(String lessonId) async {
    if (!lessonsRead.add(lessonId)) return;
    await _prefs.setStringList(_lessonsKey, lessonsRead.toList());
    notifyListeners();
  }

  bool isLessonRead(String lessonId) => lessonsRead.contains(lessonId);

  Future<void> addExamRun(ExamRun run) async {
    exams = [run, ...exams].take(20).toList();
    await _prefs.setString(
      _examsKey,
      jsonEncode([for (final e in exams) e.toJson()]),
    );
    await _touchStreak();
    notifyListeners();
  }

  int get answeredCount => answers.length;

  int get correctCount => answers.values.where((a) => a.correct).length;

  int get accuracyPercent =>
      answeredCount == 0 ? 0 : ((correctCount / answeredCount) * 100).round();

  int get totalQuestions => content.questions.length;

  /// How much of the whole bank has been answered correctly at least once.
  int get masteryPercent => totalQuestions == 0
      ? 0
      : ((answers.values.where((a) => a.correct).length / totalQuestions) * 100)
          .round();

  int answeredIn(String sectionId) =>
      content.questionsFor(sectionId).where((q) => answers.containsKey(q.id)).length;

  int correctIn(String sectionId) => content
      .questionsFor(sectionId)
      .where((q) => answers[q.id]?.correct ?? false)
      .length;

  double sectionProgress(String sectionId) {
    final list = content.questionsFor(sectionId);
    if (list.isEmpty) return 0;
    return list.where((q) => answers.containsKey(q.id)).length / list.length;
  }

  /// The question the home screen offers: deterministic per day, so it does not
  /// change when the app is reopened, and never one already answered.
  Question? get questionOfTheDay {
    final pool = content.questions
        .where((q) => isQuestionUnlocked(q.id) && !answers.containsKey(q.id))
        .toList();
    if (pool.isEmpty) return null;
    final day = _dayKey(clock.now());
    var hash = 0;
    for (final unit in day.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return pool[hash % pool.length];
  }

  /// Where "continue" goes: the section with the most unanswered unlocked
  /// questions, or the first section when everything is answered.
  ExamSection? get continueSection {
    ExamSection? best;
    var bestLeft = 0;
    for (final s in content.sections) {
      final left = content
          .questionsFor(s.id)
          .where((q) => isQuestionUnlocked(q.id) && !answers.containsKey(q.id))
          .length;
      if (left > bestLeft) {
        best = s;
        bestLeft = left;
      }
    }
    return best ?? (content.sections.isEmpty ? null : content.sections.first);
  }

  Future<void> resetProgress() async {
    answers = {};
    exams = [];
    lessonsRead = {};
    bookmarks = {};
    rewardQuestions = {};
    rewardLessons = {};
    streakDay = '';
    streakCount = 0;
    await _prefs.remove(_answersKey);
    await _prefs.remove(_examsKey);
    await _prefs.remove(_lessonsKey);
    await _prefs.remove(_bookmarksKey);
    await _prefs.remove(_rewardQuestionsKey);
    await _prefs.remove(_rewardLessonsKey);
    await _prefs.remove(_streakDayKey);
    await _prefs.remove(_streakCountKey);
    notifyListeners();
  }
}
