import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/ad_flow.dart';
import '../core/billing.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'parts.dart';
import 'widgets.dart';
import 'paywall.dart';

/// One practice session: ten questions, the explanation after each answer, and
/// the code reference under it. The score at the end is the count of questions
/// answered right in this session, not a claim about the real exam.
class QuizPage extends StatefulWidget {
  const QuizPage({
    super.key,
    required this.questions,
    required this.title,
    this.subtitle = '',
  });

  final List<Question> questions;
  final String title;
  final String subtitle;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _index = 0;
  int? _picked;
  bool _checked = false;
  int _correct = 0;
  bool _busy = false;

  AppController get _c => AppScope.of(context);
  Question get _question => widget.questions[_index];

  void _check() {
    final picked = _picked;
    if (picked == null || _checked) return;
    setState(() {
      _checked = true;
      if (picked == _question.answer) _correct++;
    });
    unawaited(_c.recordAnswer(_question.id, picked));
  }

  Future<void> _next() async {
    if (_index + 1 >= widget.questions.length) {
      await _finish();
      return;
    }
    setState(() {
      _index++;
      _picked = null;
      _checked = false;
    });
  }

  Future<void> _finish() async {
    final total = widget.questions.length;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => QuizResultPage(
          correct: _correct,
          total: total,
          title: widget.title,
        ),
      ),
    );
    // The end of a set is the app's most natural break.
    unawaited(AdFlow.atBreak());
  }

  Future<void> _unlockWithAd() async {
    setState(() => _busy = true);
    final earned = await AdFlow.rewarded();
    if (!mounted) return;
    setState(() => _busy = false);
    final s = _c.strings;
    if (earned) {
      await _c.grantQuestions(AppController.rewardQuestionCount);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.t('adRewardDone'))));
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.t('adRewardUnavailable'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final q = _question;
    final text = q.text(c.arabic);
    final total = widget.questions.length;
    final section = c.content.section(q.sectionId);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: c.isBookmarked(q.id) ? s.t('bookmarked') : s.t('bookmark'),
            icon: Icon(
              c.isBookmarked(q.id) ? Icons.bookmark : Icons.bookmark_border,
            ),
            onPressed: () => unawaited(c.toggleBookmark(q.id)),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.t('quizQuestion', {
                          'n': '${_index + 1}',
                          'total': '$total',
                        }),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: p.inkSoft,
                        ),
                      ),
                    ),
                    if (section != null)
                      Pill(text: section.label(c.arabic), tone: PillTone.quiet),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (_index + (_checked ? 1 : 0)) / total,
                    minHeight: 6,
                    backgroundColor: p.cardDeep,
                    valueColor: AlwaysStoppedAnimation<Color>(p.primary),
                  ),
                ),
                const SizedBox(height: 16),
                Text(text.stem, style: theme.textTheme.titleLarge),
                const SizedBox(height: 16),
                for (var i = 0; i < text.choices.length; i++)
                  ChoiceTile(
                    label: '${i + 1}',
                    text: text.choices[i],
                    state: _stateFor(i, q.answer),
                    onTap: _checked
                        ? null
                        : () => setState(() => _picked = i),
                  ),
                if (_checked) ...[
                  const SizedBox(height: 6),
                  _Feedback(
                    correct: _picked == q.answer,
                    why: text.why,
                    source: q.source,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _next,
                      child: Text(
                        _index + 1 >= total ? s.t('quizFinish') : s.t('quizNext'),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _picked == null ? null : _check,
                      child: Text(s.t('quizCheck')),
                    ),
                  ),
                  if (!Billing.isPro.value)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextButton(
                        onPressed: _busy ? null : _unlockWithAd,
                        child: Text(s.t('unlockWithAd')),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  ChoiceState _stateFor(int index, int answer) {
    if (!_checked) {
      return _picked == index ? ChoiceState.revealed : ChoiceState.idle;
    }
    if (index == answer) return ChoiceState.correct;
    if (index == _picked) return ChoiceState.wrong;
    return ChoiceState.idle;
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({
    required this.correct,
    required this.why,
    required this.source,
  });

  final bool correct;
  final String why;
  final String source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: correct ? p.accentSoft : p.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                correct ? Icons.check_circle : Icons.info_outline,
                size: 20,
                color: correct ? p.accent : p.primary,
              ),
              const SizedBox(width: 8),
              Text(
                correct ? c.strings.t('quizCorrect') : c.strings.t('quizWrong'),
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(why, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 10),
          Text(
            '${c.strings.t('sourceLabel')}: $source',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// The end of a practice set.
class QuizResultPage extends StatelessWidget {
  const QuizResultPage({
    super.key,
    required this.correct,
    required this.total,
    required this.title,
  });

  final int correct;
  final int total;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final percent = total == 0 ? 0 : ((correct / total) * 100).round();
    return Scaffold(
      appBar: AppBar(title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 10),
                Icon(
                  percent >= AppController.passMarkPercent
                      ? Icons.verified_outlined
                      : Icons.school_outlined,
                  size: 56,
                  color: p.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  s.t('examScore', {
                    'correct': '$correct',
                    'total': '$total',
                    'percent': '$percent',
                  }),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  s.t('statsMastery'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(s.t('tabPractice')),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => showPaywall(context),
                    child: Text(s.t('proTitle')),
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
