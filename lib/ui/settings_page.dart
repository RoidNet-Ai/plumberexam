import 'dart:async';

import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app.dart';
import '../core/billing.dart';
import '../core/config/app_config.dart';
import '../core/theme.dart';
import 'paywall.dart';
import 'widgets.dart';

/// Settings: language, the purchase, the progress reset, and the details the
/// stores require to be reachable.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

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
          kicker: s.t('kickerApp'),
          title: s.t('settingsTitle'),
          subtitle: s.t('settingsSub'),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('settingsLanguage'),
          child: Column(
            children: [
              for (final entry in [
                ('system', s.t('languageSystem')),
                ('en', 'English'),
                ('ar', 'العربية'),
              ])
                RadioListTile<String>(
                  value: entry.$1,
                  groupValue: c.language,
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.$2),
                  onChanged: (value) {
                    if (value != null) unawaited(c.setLanguage(value));
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('settingsPro'),
          trailing: Billing.isPro.value
              ? Pill(text: s.t('proBadge'), tone: PillTone.accent)
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                Billing.isPro.value ? s.t('proActive') : s.t('proBody'),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              if (!Billing.isPro.value)
                FilledButton(
                  onPressed: () => showPaywall(context),
                  child: Text(s.t('proTitle')),
                ),
              TextButton(
                onPressed: () async {
                  final ok = await Billing.restore();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok ? s.t('proThanks') : s.t('proUnavailable'),
                      ),
                    ),
                  );
                },
                child: Text(s.t('proRestore')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('settingsProgress'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.t('progressLabel', {
                  'done': '${c.answeredCount}',
                  'total': '${c.totalQuestions}',
                }),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _reset(context),
                icon: const Icon(Icons.restart_alt),
                label: Text(s.t('settingsReset')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('contactTitle'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (c.arabic)
                FilledButton(
                  onPressed: () => _open(
                    context,
                    'https://wa.me/${AppConfig.whatsappNumber}?text=${Uri.encodeComponent(AppConfig.whatsappMessageAr)}',
                  ),
                  child: Text(s.t('whatsappButton')),
                )
              else
                FilledButton(
                  onPressed: () => _open(
                    context,
                    'mailto:${AppConfig.supportEmail}?subject=${Uri.encodeComponent('${AppConfig.nameEn} support')}',
                  ),
                  child: Text(s.t('emailButton')),
                ),
              TextButton(
                onPressed: () => _rate(context),
                child: Text(s.t('rateApp')),
              ),
              TextButton(
                onPressed: () => _share(context),
                child: Text(s.t('shareApp')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('aboutTitle'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('aboutBody'), style: theme.textTheme.bodyMedium),
              const SizedBox(height: 10),
              Text(s.t('disclaimerBody'), style: theme.textTheme.bodySmall),
              const SizedBox(height: 10),
              FactRow(label: s.t('version'), value: AppConfig.versionName),
              FactRow(label: s.t('packageLabel'), value: AppConfig.packageName),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: () => _open(context, AppConfig.tagged(AppConfig.privacyUrl)),
              child: Text(s.t('privacy')),
            ),
            TextButton(
              onPressed: () => _open(context, AppConfig.tagged(AppConfig.termsUrl)),
              child: Text(s.t('terms')),
            ),
          ],
        ),
        Text(
          '© 2027 RoidNet',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
        ),
      ],
    );
  }

  Future<void> _open(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// The manual rate button always responds: the in-app sheet once with a
  /// short timeout, then the store page itself.
  Future<void> _rate(BuildContext context) async {
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable().timeout(const Duration(seconds: 3))) {
        await review.requestReview().timeout(const Duration(seconds: 3));
        return;
      }
    } catch (_) {
      // Fall through to the store page.
    }
    if (!context.mounted) return;
    await _open(context, AppConfig.storeUrlAndroid);
  }

  Future<void> _share(BuildContext context) async {
    final c = AppScope.of(context);
    final box = context.findRenderObject() as RenderBox?;
    await Share.share(
      '${c.spec.name(c.arabic)} · ${AppConfig.storeUrlAndroid}',
      subject: c.spec.name(c.arabic),
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    );
  }

  Future<void> _reset(BuildContext context) async {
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
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.t('statsResetDone'))));
  }
}
