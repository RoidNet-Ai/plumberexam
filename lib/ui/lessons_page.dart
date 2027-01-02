import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'lesson_page.dart';
import 'widgets.dart';

/// Every lesson, grouped by the topic it belongs to, with the ones already read
/// marked and the locked ones counted honestly.
class LessonsPage extends StatelessWidget {
  const LessonsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final read = c.lessonsRead.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        PageHeader(
          kicker: s.t('kickerLibrary'),
          title: s.t('lessonsTitle'),
          subtitle: s.t('lessonsSub'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Pill(
              text: s.t('homeLessonsBody', {
                'read': '$read',
                'total': '${c.content.lessons.length}',
              }),
              tone: PillTone.quiet,
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final section in c.content.sections)
          if (c.content.lessonsFor(section.id).isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 8),
              child: Text(
                section.label(c.arabic),
                style: theme.textTheme.titleSmall?.copyWith(color: p.primary),
              ),
            ),
            for (final lesson in c.content.lessonsFor(section.id))
              _LessonCard(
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
      ],
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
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
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: locked ? p.cardDeep : p.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    locked ? Icons.lock_outline : Icons.menu_book_outlined,
                    size: 20,
                    color: locked ? p.inkSoft : p.primary,
                  ),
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
