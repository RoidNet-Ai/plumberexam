/// The content model, read from assets/content.json.
///
/// Every question and lesson carries both languages in the file itself, so a
/// screen never has to decide what to do when a translation is missing: the
/// loader refuses to start with one missing, and the content test fails CI.
library;

/// One section of the exam, with its name in both languages.
class ExamSection {
  const ExamSection({
    required this.id,
    required this.en,
    required this.ar,
    required this.icon,
    required this.blurbEn,
    required this.blurbAr,
  });

  final String id;
  final String en;
  final String ar;
  final String icon;
  final String blurbEn;
  final String blurbAr;

  String label(bool arabic) => arabic ? ar : en;
  String blurb(bool arabic) => arabic ? blurbAr : blurbEn;

  factory ExamSection.from(Map<String, dynamic> m) => ExamSection(
        id: m['id'] as String,
        en: m['en'] as String,
        ar: m['ar'] as String,
        icon: (m['icon'] ?? 'build') as String,
        blurbEn: (m['blurbEn'] ?? '') as String,
        blurbAr: (m['blurbAr'] ?? '') as String,
      );
}

/// One language of one question: the stem, the four choices in the order the
/// answer index points into, and the explanation shown after answering.
class QuestionText {
  const QuestionText({
    required this.stem,
    required this.choices,
    required this.why,
  });

  final String stem;
  final List<String> choices;
  final String why;

  factory QuestionText.from(Map<String, dynamic> m) => QuestionText(
        stem: m['q'] as String,
        choices: (m['choices'] as List).cast<String>(),
        why: m['why'] as String,
      );
}

class Question {
  const Question({
    required this.id,
    required this.sectionId,
    required this.answer,
    required this.source,
    required this.en,
    required this.ar,
  });

  final String id;
  final String sectionId;
  final int answer;

  /// Where the rule comes from: the code edition, the table, or the safety
  /// standard. Shown under every explanation, so a claim can be checked.
  final String source;
  final QuestionText en;
  final QuestionText ar;

  QuestionText text(bool arabic) => arabic ? ar : en;

  factory Question.from(Map<String, dynamic> m) => Question(
        id: m['id'] as String,
        sectionId: m['section'] as String,
        answer: (m['answer'] as num).toInt(),
        source: m['source'] as String,
        en: QuestionText.from((m['en'] as Map).cast<String, dynamic>()),
        ar: QuestionText.from((m['ar'] as Map).cast<String, dynamic>()),
      );
}

class LessonText {
  const LessonText({
    required this.title,
    required this.body,
    required this.points,
  });

  final String title;
  final List<String> body;
  final List<String> points;

  factory LessonText.from(Map<String, dynamic> m) => LessonText(
        title: m['title'] as String,
        body: (m['body'] as List).cast<String>(),
        points: (m['points'] as List).cast<String>(),
      );
}

class Lesson {
  const Lesson({
    required this.id,
    required this.sectionId,
    required this.minutes,
    required this.source,
    required this.en,
    required this.ar,
  });

  final String id;
  final String sectionId;
  final int minutes;
  final String source;
  final LessonText en;
  final LessonText ar;

  LessonText text(bool arabic) => arabic ? ar : en;

  factory Lesson.from(Map<String, dynamic> m) => Lesson(
        id: m['id'] as String,
        sectionId: m['section'] as String,
        minutes: (m['minutes'] as num?)?.toInt() ?? 6,
        source: m['source'] as String,
        en: LessonText.from((m['en'] as Map).cast<String, dynamic>()),
        ar: LessonText.from((m['ar'] as Map).cast<String, dynamic>()),
      );
}

/// The whole content pack, already parsed and indexed.
class ContentPack {
  ContentPack({
    required this.sections,
    required this.questions,
    required this.lessons,
    required this.revision,
  }) {
    for (final q in questions) {
      _bySection.putIfAbsent(q.sectionId, () => []).add(q);
      _byId[q.id] = q;
    }
    for (final l in lessons) {
      _lessonsBySection.putIfAbsent(l.sectionId, () => []).add(l);
      _lessonById[l.id] = l;
    }
  }

  final List<ExamSection> sections;
  final List<Question> questions;
  final List<Lesson> lessons;
  final String revision;

  final Map<String, List<Question>> _bySection = {};
  final Map<String, Question> _byId = {};
  final Map<String, List<Lesson>> _lessonsBySection = {};
  final Map<String, Lesson> _lessonById = {};

  ExamSection? section(String id) {
    for (final s in sections) {
      if (s.id == id) return s;
    }
    return null;
  }

  Question? question(String id) => _byId[id];
  Lesson? lesson(String id) => _lessonById[id];

  List<Question> questionsFor(String sectionId) =>
      _bySection[sectionId] ?? const [];
  List<Lesson> lessonsFor(String sectionId) =>
      _lessonsBySection[sectionId] ?? const [];

  factory ContentPack.from(Map<String, dynamic> m) => ContentPack(
        revision: (m['revision'] ?? '') as String,
        sections: (m['sections'] as List)
            .map((e) => ExamSection.from((e as Map).cast<String, dynamic>()))
            .toList(growable: false),
        questions: (m['questions'] as List)
            .map((e) => Question.from((e as Map).cast<String, dynamic>()))
            .toList(growable: false),
        lessons: (m['lessons'] as List)
            .map((e) => Lesson.from((e as Map).cast<String, dynamic>()))
            .toList(growable: false),
      );
}
