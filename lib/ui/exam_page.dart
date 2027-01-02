import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/ad_flow.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'parts.dart';
import 'widgets.dart';

/// The exam, in three steps: what it is, the paper itself, then the result.
class ExamIntroPage extends StatelessWidget {
  const ExamIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final unlocked = c.content.questions.where((q) => c.isQuestionUnlocked(q.id)).length;
    final count = math.min(AppController.examQuestions, unlocked);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('examTitle'))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(s.t('kickerExam').toUpperCase(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: p.primary,
                      letterSpacing: 1,
                    )),
                const SizedBox(height: 6),
                Text(s.t('examTitle'), style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(s.t('examSub'), style: theme.textTheme.bodyLarge),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.t('examRules'), style: theme.textTheme.titleMedium),
                      const SizedBox(height: 10),
                      _Rule(text: s.t('examRule1', {'n': '$count'})),
                      _Rule(text: s.t('examRule2', {'min': '${AppController.examMinutes}'})),
                      _Rule(
                          text: s.t('examRule3',
                              {'pass': '${AppController.passMarkPercent}'})),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: count == 0
                        ? null
                        : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ExamPage(questionCount: count),
                              ),
                            ),
                    child: Text(s.t('examStart')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 8, left: 2),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
            ),
          ),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// The paper. One question at a time, with a jump strip, a countdown and a
/// submit that says how many are still blank.
class ExamPage extends StatefulWidget {
  const ExamPage({super.key, required this.questionCount});

  final int questionCount;

  @override
  State<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> {
  late final List<Question> _questions;
  final Map<String, int> _picked = {};
  int _index = 0;
  late int _remaining;
  Timer? _timer;
  bool _submitted = false;
  late final DateTime _started;

  @override
  void initState() {
    super.initState();
    final c = AppScope.of(context);
    final pool = c.content.questions.where((q) => c.isQuestionUnlocked(q.id)).toList();
    pool.shuffle(math.Random(clock.now().millisecondsSinceEpoch));
    _questions = pool.take(widget.questionCount).toList();
    _remaining = AppController.examMinutes * 60;
    _started = clock.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) _submit();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _correct =>
      _questions.where((q) => _picked[q.id] == q.answer).length;

  Future<void> _submit() async {
    if (_submitted) return;
    _submitted = true;
    _timer?.cancel();
    final c = AppScope.of(context);
    final seconds = clock.now().difference(_started).inSeconds;
    await c.addExamRun(
      ExamRun(
        at: clock.now(),
        total: _questions.length,
        correct: _correct,
        seconds: seconds,
      ),
    );
    // Every answered question also counts towards the bank, so the paper is
    // not a separate silo of progress.
    for (final q in _questions) {
      final picked = _picked[q.id];
      if (picked != null) await c.recordAnswer(q.id, picked);
    }
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ExamResultPage(
          questions: _questions,
          picked: Map<String, int>.from(_picked),
          seconds: seconds,
        ),
      ),
    );
    unawaited(AdFlow.atBreak());
  }

  Future<void> _confirmSubmit() async {
    final c = AppScope.of(context);
    final s = c.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('examConfirmTitle')),
        content: Text(s.t('examConfirmBody', {
          'done': '${_picked.length}',
          'total': '${_questions.length}',
        })),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.t('examSubmit')),
          ),
        ],
      ),
    );
    if (ok == true) await _submit();
  }

  String get _clock {
    final m = (_remaining ~/ 60).toString().padLeft(2, '0');
    final s = (_remaining % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final q = _questions[_index];
    final text = q.text(c.arabic);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(s.t('examTimeLeft', {
          'mm': _clock.split(':')[0],
          'ss': _clock.split(':')[1],
        })),
        actions: [
          TextButton(
            onPressed: _confirmSubmit,
            child: Text(s.t('examSubmit')),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              children: [
                Text(
                  s.t('quizQuestion', {
                    'n': '${_index + 1}',
                    'total': '${_questions.length}',
                  }),
                  style: theme.textTheme.labelLarge?.copyWith(color: p.inkSoft),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < _questions.length; i++)
                      GestureDetector(
                        onTap: () => setState(() => _index = i),
                        child: Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == _index
                                ? p.primary
                                : (_picked.containsKey(_questions[i].id)
                                    ? p.accentSoft
                                    : p.cardDeep),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: p.line),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: i == _index ? Colors.white : p.ink,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(text.stem, style: theme.textTheme.titleLarge),
                const SizedBox(height: 14),
                for (var i = 0; i < text.choices.length; i++)
                  ChoiceTile(
                    label: '${i + 1}',
                    text: text.choices[i],
                    state: _picked[q.id] == i
                        ? ChoiceState.revealed
                        : ChoiceState.idle,
                    onTap: () => setState(() => _picked[q.id] = i),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _index == 0
                            ? null
                            : () => setState(() => _index--),
                        child: Text(s.t('back')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _index + 1 >= _questions.length
                            ? _confirmSubmit
                            : () => setState(() => _index++),
                        child: Text(
                          _index + 1 >= _questions.length
                              ? s.t('examSubmit')
                              : s.t('next'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  s.t('examUnanswered', {
                    'n': '${_questions.length - _picked.length}',
                  }),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ExamResultPage extends StatelessWidget {
  const ExamResultPage({
    super.key,
    required this.questions,
    required this.picked,
    required this.seconds,
  });

  final List<Question> questions;
  final Map<String, int> picked;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final correct = questions.where((q) => picked[q.id] == q.answer).length;
    final percent = questions.isEmpty ? 0 : ((correct / questions.length) * 100).round();
    final passed = percent >= AppController.passMarkPercent;
    final bySection = <String, List<Question>>{};
    for (final q in questions) {
      bySection.putIfAbsent(q.sectionId, () => []).add(q);
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.t('examResultTitle'))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: passed ? p.accentSoft : p.primarySoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        passed ? Icons.verified : Icons.pending_outlined,
                        size: 44,
                        color: passed ? p.accent : p.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        passed ? s.t('examPassed') : s.t('examFailed'),
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.t('examScore', {
                          'correct': '$correct',
                          'total': '${questions.length}',
                          'percent': '$percent',
                        }),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.t('examPassMark', {
                          'pass': '${AppController.passMarkPercent}',
                        }),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(s.t('statsBySection'), style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final entry in bySection.entries)
                  Builder(builder: (context) {
                    final list = entry.value;
                    final right =
                        list.where((q) => picked[q.id] == q.answer).length;
                    final section = c.content.section(entry.key);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FactRow(
                        label: section?.label(c.arabic) ?? entry.key,
                        value: '$right / ${list.length}',
                      ),
                    );
                  }),
                const SizedBox(height: 10),
                Text(s.t('examReview'), style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                for (var i = 0; i < questions.length; i++)
                  _ReviewTile(
                    index: i,
                    question: questions[i],
                    picked: picked[questions[i].id],
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(s.t('tabHome')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({
    required this.index,
    required this.question,
    required this.picked,
  });

  final int index;
  final Question question;
  final int? picked;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final text = question.text(c.arabic);
    final right = picked == question.answer;
    final skipped = picked == null;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(
          skipped
              ? Icons.radio_button_unchecked
              : (right ? Icons.check_circle : Icons.cancel),
          color: skipped ? p.inkSoft : (right ? p.accent : p.primary),
          size: 20,
        ),
        title: Text(
          '${index + 1}. ${text.stem}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              text.choices[question.answer],
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(text.why, style: theme.textTheme.bodyMedium),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text('${c.strings.t('sourceLabel')}: ${question.source}',
                style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
