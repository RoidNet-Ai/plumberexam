import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';

/// The pieces the practice, exam and lesson screens share.

/// One answer choice. The state decides the colour: neutral before checking,
/// green when it is the right answer, red when the person picked this one and
/// it was wrong.
enum ChoiceState { idle, correct, wrong, revealed }

class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.label,
    required this.text,
    required this.state,
    this.onTap,
  });

  final String label;
  final String text;
  final ChoiceState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    final (border, fill, mark) = switch (state) {
      ChoiceState.correct => (p.accent, p.accentSoft, Icons.check_circle),
      ChoiceState.wrong => (p.primary, p.primarySoft, Icons.cancel),
      ChoiceState.revealed => (p.accent, p.card, Icons.check_circle_outline),
      ChoiceState.idle => (p.line, p.card, null),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border, width: state == ChoiceState.idle ? 1 : 1.6),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    label,
                    style: theme.textTheme.titleSmall?.copyWith(color: p.inkSoft),
                  ),
                ),
                Expanded(
                  child: Text(text, style: theme.textTheme.bodyLarge),
                ),
                if (mark != null) ...[
                  const SizedBox(width: 8),
                  Icon(mark, size: 20, color: border),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A number with a caption under it, used across the progress screens.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.tone = false,
  });

  final String value;
  final String label;
  final bool tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: tone ? p.primary : p.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// A topic row: name, one line about it, how far the person got.
class TopicRow extends StatelessWidget {
  const TopicRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.progress,
    required this.trailing,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final double progress;
  final String trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: p.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: p.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(trailing, style: theme.textTheme.labelMedium),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: p.cardDeep,
                    valueColor: AlwaysStoppedAnimation<Color>(p.primary),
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

/// The card that offers Pro on a locked question or lesson, with the rewarded
/// path next to it. Neither invents a price: the paywall reads the store.
class UnlockCard extends StatelessWidget {
  const UnlockCard({
    super.key,
    required this.title,
    required this.body,
    required this.adLabel,
    required this.onPro,
    required this.onAd,
    this.busy = false,
  });

  final String title;
  final String body;
  final String adLabel;
  final VoidCallback onPro;
  final VoidCallback onAd;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline, color: p.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
            ],
          ),
          const SizedBox(height: 8),
          Text(body, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: busy ? null : onPro,
              child: Text(AppScope.of(context).strings.t('proTitle')),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: busy ? null : onAd,
              child: Text(adLabel),
            ),
          ),
        ],
      ),
    );
  }
}
