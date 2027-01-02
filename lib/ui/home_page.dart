import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/inline_ad_card.dart';
import '../core/billing.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'exam_page.dart';
import 'quiz_page.dart';
import 'section_page.dart';
import 'widgets.dart';

/// The one screen that answers "what do I do now": continue the topic you were
/// on, answer today's question, or sit a full paper.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final next = c.continueSection;
    final daily = c.questionOfTheDay;
    final left = next == null
        ? 0
        : c.content
            .questionsFor(next.id)
            .where((q) => c.isQuestionUnlocked(q.id) && c.answerFor(q.id) == null)
            .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        PageHeader(
          kicker: s.t('homeKicker'),
          title: c.spec.name(c.arabic),
          subtitle: s.t('homeSub'),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('homeMastery'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${c.masteryPercent}%',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      s.t('progressLabel', {
                        'done': '${c.correctCount}',
                        'total': '${c.totalQuestions}',
                      }),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: c.masteryPercent / 100,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                c.streakCount == 0
                    ? s.t('streakNone')
                    : s.t('streakDays', {'n': '${c.streakCount}'}),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (next != null)
          SectionCard(
            title: s.t('homeContinue'),
            trailing: Pill(
              text: s.t('questionsCount', {
                'n': '${c.content.questionsFor(next.id).length}',
              }),
              tone: PillTone.quiet,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('homeContinueBody', {
                    'section': next.label(c.arabic),
                    'left': '$left',
                  }),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SectionPage(section: next),
                      ),
                    ),
                    child: Text(s.t('homeOpenPractice')),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (daily != null)
          SectionCard(
            title: s.t('homeDaily'),
            trailing: Pill(text: s.t('freeBadge'), tone: PillTone.accent),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  daily.text(c.arabic).stem,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => QuizPage(
                          questions: [daily],
                          title: s.t('homeDaily'),
                        ),
                      ),
                    ),
                    child: Text(s.t('start')),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        _ActionCard(
          icon: Icons.timer_outlined,
          title: s.t('homeMock'),
          body: s.t('homeMockBody', {
            'n': '${AppController.examQuestions}',
            'min': '${AppController.examMinutes}',
            'pass': '${AppController.passMarkPercent}',
          }),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ExamIntroPage()),
          ),
        ),
        const SizedBox(height: 12),
        _ActionCard(
          icon: Icons.menu_book_outlined,
          title: s.t('homeLessons'),
          body: s.t('homeLessonsBody', {
            'read': '${c.lessonsRead.length}',
            'total': '${c.content.lessons.length}',
          }),
          onTap: () => ShellTabs.request(2),
        ),
        const SizedBox(height: 12),
        _ActionCard(
          icon: Icons.insights_outlined,
          title: s.t('homeStats'),
          body: s.t('homeStatsBody', {
            'answered': '${c.answeredCount}',
            'accuracy': '${c.accuracyPercent}',
          }),
          onTap: () => ShellTabs.request(3),
        ),
        const SizedBox(height: 14),
        if (!Billing.isPro.value) const InlineAdCard(),
        const SizedBox(height: 6),
        Text(
          s.t('homeFreeNote', {
            'free': '${c.freeQuestionCap}',
            'total': '${c.totalQuestions}',
          }),
          style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: p.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(body, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: p.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}
