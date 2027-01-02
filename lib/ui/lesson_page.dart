import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/ad_flow.dart';
import '../core/billing.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'parts.dart';
import 'paywall.dart';

/// One lesson: what the rule is, how it is worked out, and where it comes from.
class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.lesson});

  final Lesson lesson;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  bool _busy = false;

  AppController get _c => AppScope.of(context);

  Future<void> _unlockWithAd() async {
    setState(() => _busy = true);
    final earned = await AdFlow.rewarded();
    if (!mounted) return;
    setState(() => _busy = false);
    final s = _c.strings;
    if (earned) {
      await _c.grantLesson();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.t('adRewardLessonDone'))));
      setState(() {});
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
    final lesson = widget.lesson;
    final text = lesson.text(c.arabic);
    final section = c.content.section(lesson.sectionId);
    final unlocked = c.isLessonUnlocked(lesson.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(section?.label(c.arabic) ?? '', maxLines: 1),
        actions: [
          if (unlocked)
            IconButton(
              tooltip: s.t('lessonMarkRead'),
              icon: Icon(
                c.isLessonRead(lesson.id)
                    ? Icons.task_alt
                    : Icons.check_circle_outline,
              ),
              onPressed: () => unawaited(c.markLessonRead(lesson.id)),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                Text(
                  s.t('kickerLibrary').toUpperCase(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: p.primary,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(text.title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text(
                  s.t('lessonMinutes', {'n': '${lesson.minutes}'}),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                if (!unlocked) ...[
                  UnlockCard(
                    title: s.t('lessonLocked'),
                    body: s.t('lessonLockedBody', {'free': '${c.freeLessonCap}'}),
                    adLabel: s.t('unlockLessonWithAd'),
                    busy: _busy,
                    onPro: () => showPaywall(context),
                    onAd: _unlockWithAd,
                  ),
                ] else ...[
                  for (final paragraph in text.body)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(paragraph, style: theme.textTheme.bodyLarge),
                    ),
                  if (text.points.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.t('lessonPoints'),
                              style: theme.textTheme.titleSmall),
                          const SizedBox(height: 8),
                          for (final point in text.points)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 7, right: 8),
                                    child: Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: p.accent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(point,
                                        style: theme.textTheme.bodyMedium),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(s.t('lessonSource'), style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(lesson.source, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        await c.markLessonRead(lesson.id);
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                      },
                      child: Text(s.t('lessonMarkRead')),
                    ),
                  ),
                ],
                if (!Billing.isPro.value && unlocked) ...[
                  const SizedBox(height: 8),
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
