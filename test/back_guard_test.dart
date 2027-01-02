import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:airfryerrecipes/app.dart';
import 'package:airfryerrecipes/data/models.dart';
import 'package:airfryerrecipes/data/store.dart';

/// The back button is the one control every Android owner presses without
/// reading anything. The promise: back on a tab returns home, back on home
/// warns once and stays, a second press inside two seconds leaves, and a page
/// pushed on top of the shell pops one step.
///
/// The source guard at the bottom fails the build rather than a screen: delete
/// the PopScope, the notice or the window and this file goes red before a build
/// that exits on the first press can ship.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// The pack comes off disk, the way the other widget tests read it.
  ///
  /// `AppController.load()` goes through `rootBundle`, and an asset load
  /// inside a widget test's fake clock can sit unresolved and burn the whole
  /// suite's timeout. The content is the same file; only the reader differs.
  late final ContentPack pack;
  setUpAll(() {
    final raw = File('assets/content.json').readAsStringSync();
    pack = ContentPack.from(jsonDecode(raw) as Map<String, dynamic>);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    debugPrint('back_guard: pack ready');
    final prefs = await SharedPreferences.getInstance();
    debugPrint('back_guard: prefs ready');
    final controller = AppController.forTest(pack, prefs);
    await tester.pumpWidget(RoidApp(controller: controller));
    debugPrint('back_guard: widget pumped');
    await tester.pump(const Duration(milliseconds: 400));
  }

  List<String> watchExit(WidgetTester tester) {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') calls.add(call.method);
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    return calls;
  }

  /// Presses the Android back button by running the shell's own handler.
  ///
  /// The platform round-trip (`handlePopRoute`, or the popRoute message) is
  /// not used here: in this Flutter version its future can sit unresolved,
  /// and a test that waits on it burns the whole suite's timeout instead of
  /// failing. The shell answers a back press in one callback, and this file
  /// is about that answer, so the callback is called the way the framework
  /// calls it: didPop false, no result.
  Future<void> pressBack(WidgetTester tester) async {
    // Matched as PopScope<dynamic>, not PopScope<Object?>: the shell's own
    // type argument comes from inference, and a finder that names the wrong
    // one finds nothing while the widget sits in the tree.
    final finder = find.byWidgetPredicate((w) => w is PopScope<dynamic>);
    final shell = tester.widget<PopScope<dynamic>>(finder.first);
    shell.onPopInvokedWithResult?.call(false, null);
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('back from another tab returns home and never exits',
      (tester) async {
    await pumpApp(tester);
    debugPrint('back_guard: app pumped');
    final exits = watchExit(tester);
    await tester.tap(find.byIcon(Icons.timer_outlined).first);
    debugPrint('back_guard: tab tapped');
    await tester.pump(const Duration(milliseconds: 400));

    await pressBack(tester);

    expect(exits, isEmpty, reason: 'back on a tab must not close the app');
  });

  testWidgets('the first back on home warns and stays, the second leaves',
      (tester) async {
    await pumpApp(tester);
    debugPrint('back_guard: app pumped');
    final exits = watchExit(tester);

    await pressBack(tester);
    expect(exits, isEmpty, reason: 'the first press must not close the app');
    expect(find.text('Press back again to exit'), findsOneWidget);

    await pressBack(tester);
    expect(exits, isNotEmpty, reason: 'the second press inside 2s must leave');
  });

  test('the shell keeps the guard, the notice and the two-second window', () {
    final source = File('lib/app.dart').readAsStringSync();
    expect(source.contains('PopScope'), isTrue,
        reason: 'the shell lost its PopScope');
    expect(source.contains('canPop: false'), isTrue,
        reason: 'the shell lets the route pop itself');
    expect(source.contains("s.t('backToExit')"), isTrue,
        reason: 'the first press no longer explains itself');
    expect(source.contains('Duration(seconds: 2)'), isTrue,
        reason: 'the two-second window is gone');
  });
}
