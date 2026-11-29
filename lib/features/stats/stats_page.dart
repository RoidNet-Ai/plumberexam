import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../quiz/session.dart';

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
    final all = ref.watch(allQuestionsProvider).value ?? const <Question>[];

    String catTitle(String id) {
      for (final c in cats) {
        if (c.id == id) return context.cat(c.id, c.title);
      }
      return id;
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('statsTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: context.tr('statsAnswered'),
                  value: '${progress.answeredCount}/${all.length}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: context.tr('statsAccuracy'),
                  value: progress.totalAttempts == 0
                      ? '-'
                      : '${(progress.accuracy * 100).round()}%',
                ),
              ),
            ],
          ),
          _WeakestCard(cats: cats, progress: progress),
          const SizedBox(height: 16),
          Text(context.tr('statsByCategory'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final c in cats)
            _CategoryStatTile(category: c, progress: progress),
          const SizedBox(height: 16),
          Text(context.tr('statsExams'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (progress.exams.isEmpty)
            Text(context.tr('statsNoExams')),
          for (final e in progress.exams.reversed.take(20))
            Card(
              child: ListTile(
                leading: const Icon(Icons.assignment_outlined),
                title: Text(e.categoryId == 'mixed'
                    ? context.tr('examAllMixed')
                    : catTitle(e.categoryId)),
                subtitle: Text(e.dateIso.substring(0, 10)),
                trailing: Text(
                    '${e.correct}/${e.total}  ·  ${(e.correct / e.total * 100).round()}%'),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}

class _CategoryStatTile extends ConsumerWidget {
  const _CategoryStatTile({required this.category, required this.progress});
  final QuizCategory category;
  final ProgressData progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    if (questions.isEmpty) return const SizedBox.shrink();
    var attempts = 0;
    var correct = 0;
    for (final q in questions) {
      attempts += progress.attempts[q.id] ?? 0;
      correct += progress.correct[q.id] ?? 0;
    }
    final acc = attempts == 0 ? 0.0 : correct / attempts;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(context.cat(category.id, category.title))),
                Text(attempts == 0 ? '-' : '${(acc * 100).round()}%'),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: acc,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeakestCard extends ConsumerWidget {
  const _WeakestCard({required this.cats, required this.progress});
  final List<QuizCategory> cats;
  final ProgressData progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    QuizCategory? worst;
    List<Question> worstQs = const [];
    var worstAcc = 2.0;
    for (final c in cats) {
      final qs = ref.watch(categoryQuestionsProvider(c.id)).value ?? const [];
      var attempts = 0;
      var correct = 0;
      for (final q in qs) {
        attempts += progress.attempts[q.id] ?? 0;
        correct += progress.correct[q.id] ?? 0;
      }
      if (attempts == 0) continue;
      final acc = correct / attempts;
      if (acc < worstAcc) {
        worstAcc = acc;
        worst = c;
        worstQs = qs;
      }
    }
    final w = worst;
    if (w == null) return const SizedBox.shrink();
    final missed = worstQs.where((q) => progress.missed.contains(q.id)).toList();
    final pool = missed.isNotEmpty ? missed : worstQs;
    final title = context.cat(w.id, w.title);
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('statsWeakestTitle'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('${context.tr('statsWeakestBody')}$title (${(worstAcc * 100).round()}%)'),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.fitness_center),
              label: Text(context.tr('statsPracticeNow')),
              onPressed: () {
                ref.read(progressProvider.notifier).setLastCategory(w.id);
                context.push(
                  '/quiz',
                  extra: QuizConfig(
                    title: title,
                    questions: List.of(pool)..shuffle(),
                    mode: QuizMode.practice,
                    categoryId: w.id,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
