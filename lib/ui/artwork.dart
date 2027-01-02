import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';

/// The one illustration the app draws for itself: the trade's own symbols in
/// the app's colours. It is decoration inside a screen, never the launcher
/// icon, which comes from the image model and lives in the native folders.
class HeroArt extends StatelessWidget {
  const HeroArt({super.key, required this.motif, this.height = 110});

  final String motif;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    final icons = switch (motif) {
      'pipe' => const [
          Icons.plumbing,
          Icons.water_drop_outlined,
          Icons.straighten,
        ],
      _ => const [Icons.plumbing, Icons.build_outlined, Icons.square_foot],
    };
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final icon in icons)
            Container(
              width: height * 0.52,
              height: height * 0.52,
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.line),
              ),
              child: Icon(icon, size: height * 0.3, color: p.primary),
            ),
        ],
      ),
    );
  }
}
