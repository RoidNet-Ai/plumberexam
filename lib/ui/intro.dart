import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';

/// The three first-run pages. They say what the app is, what the exam does and
/// that it works offline, then get out of the way: the paywall follows once,
/// and closing it lands on home.
class IntroPages extends StatefulWidget {
  const IntroPages({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroPages> createState() => _IntroPagesState();
}

class _IntroPagesState extends State<IntroPages> {
  final PageController _controller = PageController();
  int _page = 0;

  static const List<(String, String, IconData)> _pages = [
    ('intro1Title', 'intro1Body', Icons.handyman_outlined),
    ('intro2Title', 'intro2Body', Icons.timer_outlined),
    ('intro3Title', 'intro3Body', Icons.cloud_off_outlined),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final last = _page == _pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: widget.onDone,
                    child: Text(s.t('introSkip')),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (context, i) {
                      final (title, body, icon) = _pages[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 26),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: p.primarySoft,
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Icon(icon, size: 54, color: p.primary),
                            ),
                            const SizedBox(height: 26),
                            Text(
                              s.t(title),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              s.t(body),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      Container(
                        width: i == _page ? 22 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: i == _page ? p.primary : p.cardDeep,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(26, 20, 26, 26),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: last
                          ? widget.onDone
                          : () => _controller.nextPage(
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOut,
                              ),
                      child: Text(last ? s.t('introStart') : s.t('introNext')),
                    ),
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
