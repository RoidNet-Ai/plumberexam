import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../quiz/session.dart';

/// Exam simulator: timed sessions with no feedback until the end.
class ExamPage extends ConsumerWidget {
  const ExamPage({super.key});

  List<Question> _pick(List<Question> pool, int n) {
    final copy = List<Question>.of(pool)..shuffle();
    return copy.take(n).toList();
  }

  int _timeFor(int n) => n * AppConfig.examTimePerQuestionSec;

  /// Full mock exam: questions drawn per domain in proportion to the PTCE
  /// content weights, up to the real exam length.
  Future<List<Question>> _mock(WidgetRef ref, List<QuizCategory> cats) async {
    final repo = ref.read(questionRepositoryProvider);
    final totalWeight = cats.fold<double>(0, (a, c) => a + c.weight);
    final out = <Question>[];
    for (final c in cats) {
      final share = (AppConfig.examQuestionCount * c.weight / totalWeight).round();
      out.addAll(_pick(await repo.questionsFor(c.id), share));
    }
    return out..shuffle();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('examTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.tr('examSubtitle', {
              'n': '${AppConfig.examQuestionCount}',
              'min': '${AppConfig.examMinutes}'
            }),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (cats.isNotEmpty)
            _ExamTile(
              title: context.tr('examFull'),
              count: AppConfig.examQuestionCount,
              timeSec: AppConfig.examMinutes * 60,
              icon: Icons.assignment_turned_in_outlined,
              onTap: () async {
                final qs = await _mock(ref, cats);
                if (!context.mounted) return;
                context.push('/quiz',
                    extra: QuizConfig(
                      title: context.tr('examFull'),
                      questions: qs,
                      mode: QuizMode.exam,
                      categoryId: 'mixed',
                      timeLimitSec: AppConfig.examMinutes * 60,
                    ));
              },
            ),
          for (final c in cats)
            _CategoryExamTile(category: c, pick: _pick, timeFor: _timeFor),
        ],
      ),
    );
  }
}

class _CategoryExamTile extends ConsumerWidget {
  const _CategoryExamTile(
      {required this.category, required this.pick, required this.timeFor});
  final QuizCategory category;
  final List<Question> Function(List<Question>, int) pick;
  final int Function(int) timeFor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    if (questions.isEmpty) return const SizedBox.shrink();
    final n = questions.length < 20 ? questions.length : 20;
    return _ExamTile(
      title: context.cat(category.id, category.title),
      count: n,
      timeSec: timeFor(n),
      icon: Icons.assignment_outlined,
      onTap: () => context.push('/quiz',
          extra: QuizConfig(
            title: '${context.cat(category.id, context.cat(category.id, category.title))} ${context.tr('examSuffix')}',
            questions: pick(questions, n),
            mode: QuizMode.exam,
            categoryId: category.id,
            timeLimitSec: timeFor(n),
          )),
    );
  }
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({
    required this.title,
    required this.count,
    required this.timeSec,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final int count;
  final int timeSec;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final countStr = context.tr('examQuestions', {'n': '$count'});
    final minStr =
        context.tr('examMinutes', {'n': '${(timeSec / 60).round()}'});
    return Card(
      child: ListTile(
        leading:
            Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text('$countStr  ·  $minStr'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
