// The Android back button, in one place: first press on home says what a
// second press does and stays, second press inside two seconds leaves, and
// back from another tab returns home first. Pages pushed on top are their own
// routes and are not this test's business.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plumberexam/app.dart';
import 'package:plumberexam/data/models.dart';
import 'package:plumberexam/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> systemCalls;

  setUp(() {
    systemCalls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      systemCalls.add(call.method);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<AppController> boot() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final content = ContentPack.from(fixtureContent());
    return AppController.forTest(content, prefs);
  }

  testWidgets('first back on home shows the notice and stays', (tester) async {
    final controller = await boot();
    await tester.pumpWidget(RoidApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(systemCalls.where((c) => c == 'SystemNavigator.pop'), isEmpty,
        reason: 'the app must not exit on one press');
    expect(find.text(controller.strings.t('backToExit')), findsOneWidget);
  });

  testWidgets('second back inside two seconds leaves', (tester) async {
    final controller = await boot();
    await tester.pumpWidget(RoidApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(systemCalls, contains('SystemNavigator.pop'));
  });

  testWidgets('back from another tab returns home first', (tester) async {
    final controller = await boot();
    await tester.pumpWidget(RoidApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text(controller.strings.t('tabSettings')));
    await tester.pumpAndSettle();
    expect(find.text(controller.strings.t('settingsTitle')), findsWidgets);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(systemCalls.where((c) => c == 'SystemNavigator.pop'), isEmpty,
        reason: 'a tab is not an exit');
    expect(find.text(controller.strings.t('backToExit')), findsNothing);
    expect(find.text(controller.strings.t('homeTitle')), findsWidgets);
  });
}
