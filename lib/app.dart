import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/ads/ad_flow.dart';
import 'core/ads/banner_ad_bar.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'ui/home_page.dart';
import 'ui/intro.dart';
import 'ui/lessons_page.dart';
import 'ui/paywall.dart';
import 'ui/practice_page.dart';
import 'ui/settings_page.dart';
import 'ui/stats_page.dart';

/// The controller is reachable from every screen and rebuilds its subtree
/// when a setting, the progress or the Pro state changes.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }
}

class RoidApp extends StatefulWidget {
  const RoidApp({super.key, required this.controller, this.showIntro = false});

  final AppController controller;
  final bool showIntro;

  @override
  State<RoidApp> createState() => _RoidAppState();
}

class _RoidAppState extends State<RoidApp> with WidgetsBindingObserver {
  bool _resumed = true;
  bool _wasResumed = true;
  late bool _intro = widget.showIntro;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed != _resumed) setState(() => _resumed = resumed);
    // Coming back to the app is the one moment the app-open placement is
    // allowed. AdFlow caps it, so flipping between apps is not a stream of ads.
    if (resumed && !_wasResumed) unawaited(AdFlow.onResume());
    _wasResumed = resumed;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return AppScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final language = controller.language;
          final chosen = language == 'system' ? null : Locale(language);
          final arabic = controller.arabic;
          return TickerMode(
            enabled: _resumed,
            child: MaterialApp(
              title: controller.spec.nameEn,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(
                  controller.spec, Brightness.light, arabic: arabic),
              darkTheme: AppTheme.build(
                  controller.spec, Brightness.dark, arabic: arabic),
              locale: chosen,
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) {
                final c = AppScope.of(context);
                // The direction is set once, here, rather than left to the
                // locale: a page that inherits its direction and a page that
                // does not are two pages that disagree.
                return Directionality(
                  textDirection:
                      c.arabic ? TextDirection.rtl : TextDirection.ltr,
                  child: ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: child ?? const SizedBox.shrink(),
                  ),
                );
              },
              home: _intro
                  ? IntroPages(
                      onDone: () {
                        setState(() => _intro = false);
                        unawaited(_rememberIntroSeen());
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!mounted) return;
                          unawaited(_showPaywallAfterIntro(context));
                        });
                      },
                    )
                  : const RootShell(),
            ),
          );
        },
      ),
    );
  }
}

Future<void> _rememberIntroSeen() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('intro_seen', true);
}

/// The paywall once, right after the first-run pages. The flag is written
/// before the sheet opens, so killing the app on it does not bring it back.
Future<void> _showPaywallAfterIntro(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('paywall_after_intro') ?? false) return;
  await prefs.setBool('paywall_after_intro', true);
  if (!context.mounted) return;
  await showPaywall(context);
}

/// The home tab, reachable from anywhere. The discount screen closes onto home
/// rather than onto whatever tab the person happened to be on.
class ShellHome {
  ShellHome._();

  static void Function()? _go;

  static void request() => _go?.call();
}

/// Switching tabs from inside a page, used by the home cards.
class ShellTabs {
  ShellTabs._();

  static void Function(int)? _go;

  static void request(int index) => _go?.call(index);
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

/// The widest the app's content ever gets. Past this a tablet screen is
/// margin, not more app.
const double _contentMaxWidth = 720;

class _RootShellState extends State<RootShell> {
  int _index = 0;
  DateTime? _lastBack;

  static const Duration backWindow = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    ShellHome._go = _goHome;
    ShellTabs._go = _goTab;
  }

  @override
  void dispose() {
    if (ShellHome._go == _goHome) ShellHome._go = null;
    if (ShellTabs._go == _goTab) ShellTabs._go = null;
    super.dispose();
  }

  void _goHome() {
    if (!mounted) return;
    if (_index != 0) setState(() => _index = 0);
  }

  void _goTab(int index) {
    if (!mounted) return;
    if (index == _index) return;
    setState(() => _index = index);
  }

  /// The Android back button, in one place.
  ///
  /// On a tab that is not home, back returns to home and the app stays open.
  /// On home the first press says what a second press will do and the app
  /// stays open; a second press inside [backWindow] leaves. Pages pushed on
  /// top of the shell are their own routes, so back inside one pops one step
  /// and never reaches this handler.
  void _onBack(bool didPop, Object? result) {
    if (didPop) return;
    if (_index != 0) {
      _goHome();
      return;
    }
    final now = clock.now();
    final last = _lastBack;
    if (last != null && now.difference(last) < backWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    final c = AppScope.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(c.strings.t('backToExit')),
          duration: backWindow,
        ),
      );
  }

  static const List<Widget> _pages = [
    HomePage(),
    PracticePage(),
    LessonsPage(),
    StatsPage(),
    SettingsPage(),
  ];

  static const List<String> _keys = [
    'tabHome',
    'tabPractice',
    'tabLessons',
    'tabStats',
    'tabSettings',
  ];

  static const List<IconData> _icons = [
    Icons.home_outlined,
    Icons.handyman_outlined,
    Icons.menu_book_outlined,
    Icons.insights_outlined,
    Icons.tune,
  ];

  static const List<IconData> _iconsOn = [
    Icons.home,
    Icons.handyman,
    Icons.menu_book,
    Icons.insights,
    Icons.tune,
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    // Tab labels are the one place a raised text scale has nowhere to go:
    // five destinations share 320 dp. The bar keeps its own readable size and
    // the rest of the app follows the system scale untouched.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _onBack,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
              child: IndexedStack(index: _index, children: _pages),
            ),
          ),
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The banner lives above the bar, so it is one strip at the bottom
            // of every tab rather than a block that pushes content around per
            // page. It draws nothing at all when it has no fill.
            const BannerAdBar(),
            MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: scaler),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
                  child: NavigationBar(
                    selectedIndex: _index,
                    onDestinationSelected: (i) {
                      if (i == _index) return;
                      setState(() => _index = i);
                      // A tab change is the app's most natural break.
                      unawaited(AdFlow.atBreak());
                    },
                    destinations: [
                      for (var i = 0; i < _keys.length; i++)
                        NavigationDestination(
                          icon: Icon(_icons[i]),
                          selectedIcon: Icon(_iconsOn[i]),
                          label: s.t(_keys[i]),
                          tooltip: s.t(_keys[i]),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
