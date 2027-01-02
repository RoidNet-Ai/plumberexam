import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/ad_flow.dart';
import '../core/billing.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'lesson_page.dart';
import 'parts.dart';
import 'paywall.dart';
import 'quiz_page.dart';
import 'widgets.dart';

/// One topic: the ten-question practice, the lessons that explain it, and an
/// honest count of what is still locked.
class SectionPage extends StatefulWidget {
  const SectionPage({super.key, required this.section});

  final ExamSection section;

  @override
  State<SectionPage> createState() => _SectionPageState();
}

class _SectionPageState extends State<SectionPage> {
  bool _busy = false;

  AppController get _c => AppScope.of(context);

  /// Ten questions, the ones not answered yet first, so practice always moves
  /// the person forward instead of re-running the same easy ten.
  List<Question> _session() {
    final c = _c;
    final all = c.content
        .questionsFor(widget.section.id)
        .where((q) => c.isQuestionUnlocked(q.id))
        .toList();
    final fresh = all.where((q) => c.answerFor(q.id) == null).toList();
    final seen = all.where((q) => c.answerFor(q.id) != null).toList();
    fresh.shuffle(math.Random(clock.now().millisecondsSinceEpoch));
    seen.shuffle(math.Random(clock.now().millisecondsSinceEpoch + 7));
    return [...fresh, ...seen].take(10).toList();
  }

  Future<void> _practice() async {
    final list = _session();
    if (list.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizPage(
          questions: list,
          title: widget.section.label(_c.arabic),
          subtitle: widget.section.blurb(_c.arabic),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _unlockWithAd() async {
    setState(() => _busy = true);
    final earned = await AdFlow.rewarded();
    if (!mounted) return;
    setState(() => _busy = false);
    final s = _c.strings;
    if (earned) {
      final added = await _c.grantQuestions(AppController.rewardQuestionCount);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(added == 0 ? s.t('adRewardNothing') : s.t('adRewardDone')),
      ));
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.t('adRewardUnavailable'))));
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final questions = c.content.questionsFor(widget.section.id);
    final lessons = c.content.lessonsFor(widget.section.id);
    final unlocked = questions.where((q) => c.isQuestionUnlocked(q.id)).length;
    final locked = questions.length - unlocked;

    return Scaffold(
      appBar: AppBar(title: Text(widget.section.label(c.arabic), maxLines: 1)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                Text(widget.section.blurb(c.arabic),
                    style: theme.textTheme.bodyLarge),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Pill(text: s.t('questionsCount', {'n': '${questions.length}'})),
                    const SizedBox(width: 8),
                    Pill(
                      text: s.t('lessonsCount', {'n': '${lessons.length}'}),
                      tone: PillTone.quiet,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ProgressLine(value: c.sectionProgress(widget.section.id)),
                const SizedBox(height: 6),
                Text(
                  s.t('progressLabel', {
                    'done': '${c.answeredIn(widget.section.id)}',
                    'total': '${questions.length}',
                  }),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: unlocked == 0 ? null : _practice,
                    child: Text(s.t('startPractice')),
                  ),
                ),
                if (locked > 0) ...[
                  const SizedBox(height: 12),
                  UnlockCard(
                    title: s.t('quizLocked'),
                    body: s.t('quizLockedBody', {'free': '${c.freeQuestionCap}'}),
                    adLabel: s.t('unlockWithAd'),
                    busy: _busy,
                    onPro: () => showPaywall(context),
                    onAd: _unlockWithAd,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.t('lockedNotice', {'n': '$locked'}),
                    style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
                  ),
                ],
                const SizedBox(height: 18),
                if (lessons.isNotEmpty) ...[
                  Text(s.t('lessonsTitle'), style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final lesson in lessons)
                    _LessonRow(
                      lesson: lesson,
                      locked: !c.isLessonUnlocked(lesson.id),
                      read: c.isLessonRead(lesson.id),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LessonPage(lesson: lesson),
                        ),
                      ),
                    ),
                ],
                if (!Billing.isPro.value) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => unawaited(showPaywall(context)),
                    child: Text(s.t('proTitle')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({
    required this.lesson,
    required this.locked,
    required this.read,
    required this.onTap,
  });

  final Lesson lesson;
  final bool locked;
  final bool read;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final text = lesson.text(c.arabic);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Icon(
                  locked
                      ? Icons.lock_outline
                      : (read ? Icons.task_alt : Icons.menu_book_outlined),
                  color: locked ? p.inkSoft : p.primary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(text.title, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        s.t('lessonMinutes', {'n': '${lesson.minutes}'}),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (read && !locked)
                  Pill(text: s.t('lessonRead'), tone: PillTone.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
