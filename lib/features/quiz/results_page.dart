import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../paywall/paywall_page.dart';
import 'session.dart';

class ResultsPage extends ConsumerWidget {
  const ResultsPage({super.key, required this.outcome});
  final QuizOutcome outcome;

  String _fmt(int sec) => '${sec ~/ 60}m ${sec % 60}s';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = outcome.config.questions.length;
    final correct = outcome.correctCount;
    final pct = total == 0 ? 0 : (correct / total * 100).round();
    final isExam = outcome.config.mode == QuizMode.exam;
    final scaled = total == 0
        ? AppConfig.examScaledFloor
        : (AppConfig.examScaledFloor +
                (correct / total) *
                    (AppConfig.examScaledCeil - AppConfig.examScaledFloor))
            .round();
    final passed = scaled >= AppConfig.examPassingScaled;

    return Scaffold(
      appBar: AppBar(
        title: Text(outcome.config.title),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const FirstResultPaywallTrigger(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.assignment_turned_in_outlined,
                    size: 56,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('resultsPct', {'pct': '$pct'}),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('resultsScore',
                        {'correct': '$correct', 'total': '$total'}),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(context.tr('resultsTime', {'time': _fmt(outcome.secondsUsed)})),
                  if (isExam) ...[
                    const SizedBox(height: 10),
                    Chip(
                      label: Text(context.tr(
                          passed ? 'resultsPassChip' : 'resultsFailChip')),
                      backgroundColor: passed
                          ? AppColors.correct(context).withValues(alpha: 0.15)
                          : AppColors.wrong(context).withValues(alpha: 0.15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr('resultsScaledLine', {'scaled': '$scaled'}),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: total == 0 ? 0 : correct / total,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (outcome.missedIndexes.isNotEmpty) ...[
            Text(context.tr('resultsReview'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final i in outcome.missedIndexes)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(outcome.config.questions[i].question,
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Text(
                        '✗ ${outcome.config.questions[i].choices[outcome.answers[i] ?? 0]}',
                        style: TextStyle(color: AppColors.wrong(context)),
                      ),
                      Text(
                        '✓ ${outcome.config.questions[i].choices[outcome.config.questions[i].answerIndex]}',
                        style: TextStyle(color: AppColors.correct(context)),
                      ),
                      const SizedBox(height: 6),
                      Text(outcome.config.questions[i].explanation,
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        '${context.tr('sourceLabel')}: ${outcome.config.questions[i].source}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.replay),
              label: Text(context.tr('resultsRetryMissed')),
              onPressed: () {
                final missed = [
                  for (final i in outcome.missedIndexes)
                    outcome.config.questions[i]
                ];
                context.pushReplacement('/quiz',
                    extra: QuizConfig(
                      title: outcome.config.title,
                      questions: missed..shuffle(),
                      mode: QuizMode.practice,
                      categoryId: outcome.config.categoryId,
                    ));
              },
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.go('/home'),
            child: Text(context.tr('resultsBackHome')),
          ),
        ],
      ),
    );
  }
}
