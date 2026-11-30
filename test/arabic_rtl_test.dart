// Arabic UI check: switching to Arabic re-renders the app and is right-to-left.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:plumberexam/app.dart';
import 'package:plumberexam/core/state/app_state.dart';

void main() {
  testWidgets('Arabic UI is right-to-left', (t) async {
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'onboarded': true,
        'disclaimerAccepted': true,
        'localeCode': 'en',
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const PlumberExamApp(),
    ));
    await t.pump(const Duration(seconds: 1));
    expect(Directionality.of(t.element(find.byType(Scaffold).first)), TextDirection.ltr);
    await container.read(progressProvider.notifier).setLocale('ar');
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(Directionality.of(t.element(find.byType(Scaffold).first)), TextDirection.rtl);
  });
}
