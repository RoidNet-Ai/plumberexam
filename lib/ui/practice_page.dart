import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/inline_ad_card.dart';
import '../core/billing.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'parts.dart';
import 'quiz_page.dart';
import 'section_page.dart';
import 'widgets.dart';

/// Every topic, what is in it, and how far the person got.
class PracticePage extends StatelessWidget {
  const PracticePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final bookmarked = c.bookmarks
        .map(c.content.question)
        .whereType<Question>()
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        PageHeader(
          kicker: s.t('kickerStudy'),
          title: s.t('practiceTitle'),
          subtitle: s.t('practiceSub'),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('bookmarksTitle'),
          trailing: Pill(text: '${bookmarked.length}', tone: PillTone.quiet),
          child: bookmarked.isEmpty
              ? Text(s.t('bookmarksEmpty'), style: theme.textTheme.bodyMedium)
              : Column(
                  children: [
                    for (final q in bookmarked.take(5))
                      FactRow(
                        label: c.content.section(q.sectionId)?.label(c.arabic) ??
                            q.sectionId,
                        value: q.text(c.arabic).stem,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => QuizPage(
                              questions: [q],
                              title: s.t('bookmarksTitle'),
                            ),
                          ),
                        ),
                      ),
                    if (bookmarked.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => QuizPage(
                                  questions: bookmarked.take(10).toList(),
                                  title: s.t('bookmarksTitle'),
                                ),
                              ),
                            ),
                            child: Text(s.t('startPractice')),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 14),
        if (!Billing.isPro.value) const InlineAdCard(),
        for (final section in c.content.sections)
          TopicRow(
            title: section.label(c.arabic),
            subtitle: section.blurb(c.arabic),
            icon: iconFor(section.icon),
            progress: c.sectionProgress(section.id),
            trailing: s.t('progressLabel', {
              'done': '${c.answeredIn(section.id)}',
              'total': '${c.content.questionsFor(section.id).length}',
            }),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => SectionPage(section: section)),
            ),
          ),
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

/// The section icon names in the content file map onto Material icons here, so
/// the content stays data and the icon set stays in the app.
IconData iconFor(String name) => switch (name) {
      'tools' => Icons.handyman_outlined,
      'pipes' => Icons.plumbing,
      'drain' => Icons.water_damage_outlined,
      'water' => Icons.water_drop_outlined,
      'gas' => Icons.local_fire_department_outlined,
      'safety' => Icons.health_and_safety_outlined,
      'math' => Icons.calculate_outlined,
      'prints' => Icons.architecture_outlined,
      _ => Icons.build_outlined,
    };
