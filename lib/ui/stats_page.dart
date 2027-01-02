import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/ad_flow.dart';
import '../core/theme.dart';
import 'parts.dart';
import 'practice_page.dart';
import 'widgets.dart';

/// What the person has actually done, in numbers they can act on: the count,
/// the accuracy, the streak, and the topic that needs the next session.
class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        PageHeader(
          kicker: s.t('kickerProgress'),
          title: s.t('statsTitle'),
          subtitle: s.t('statsSub'),
        ),
        const SizedBox(height: 14),
        if (c.answeredCount == 0)
          EmptyState(title: s.t('statsTitle'), body: s.t('statsEmpty'))
        else ...[
          SectionCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StatTile(value: '${c.answeredCount}', label: s.t('statsAnswered')),
                StatTile(
                  value: '${c.correctCount}',
                  label: s.t('statsCorrect'),
                  tone: true,
                ),
                StatTile(
                  value: '${c.accuracyPercent}%',
                  label: s.t('statsAccuracy'),
                  tone: true,
                ),
                StatTile(value: '${c.streakCount}', label: s.t('statsStreak')),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.t('statsMastery'),
            trailing: Pill(
              text: '${c.masteryPercent}%',
              tone: PillTone.primary,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProgressLine(value: c.masteryPercent / 100),
                const SizedBox(height: 8),
                Text(
                  s.t('progressLabel', {
                    'done': '${c.correctCount}',
                    'total': '${c.totalQuestions}',
                  }),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.t('statsBySection'),
            child: Column(
              children: [
                for (final section in c.content.sections)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(iconFor(section.icon), size: 18, color: p.primary),
                            const SizedBox(width: 10),
                            // The topic name gets the whole line: a name cut to
                            // an ellipsis tells the reader nothing.
                            Expanded(
                              child: Text(
                                section.label(c.arabic),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${c.answeredIn(section.id)}/${c.content.questionsFor(section.id).length}',
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ProgressLine(value: c.sectionProgress(section.id), height: 6),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('examHistory'),
          child: c.exams.isEmpty
              ? Text(s.t('examHistoryEmpty'), style: theme.textTheme.bodyMedium)
              : Column(
                  children: [
                    for (final run in c.exams.take(6))
                      FactRow(
                        label: _date(run.at, c.arabic),
                        value:
                            '${run.correct}/${run.total} · ${run.percent}% · ${run.passed ? s.t('examPassed') : s.t('examFailed')}',
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _confirmReset(context),
            icon: const Icon(Icons.restart_alt),
            label: Text(s.t('statsReset')),
          ),
        ),
      ],
    );
  }

  static String _date(DateTime at, bool arabic) {
    final d = '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}';
    return d;
  }

  Future<void> _confirmReset(BuildContext context) async {
    final c = AppScope.of(context);
    final s = c.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('statsReset')),
        content: Text(s.t('statsResetConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.t('statsReset')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await c.resetProgress();
    unawaited(AdFlow.atBreak());
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.t('statsResetDone'))));
  }
}
