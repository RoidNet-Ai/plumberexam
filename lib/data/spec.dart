import '../core/config/app_config.dart';

/// The app's identity. Colours live here so the theme can be built from data
/// rather than from a hardcoded palette inside a widget.
///
/// The trade decides the palette: cold drawn steel for the surface, a deep
/// work-van blue for the primary, and copper for the accent, because copper
/// pipe is the one material every plumber recognises at a glance.
class AppSpec {
  const AppSpec();

  String get package => AppConfig.packageName;
  String get motif => 'pipe';
  final String nameEn = AppConfig.nameEn;
  final String nameAr = AppConfig.nameAr;

  String name(bool arabic) => arabic ? nameAr : nameEn;
  String tagline(bool arabic) =>
      arabic ? AppConfig.taglineAr : AppConfig.taglineEn;

  String get palettePaper => '#F3F5F7';
  String get paletteInk => '#101C25';
  String get palettePrimary => '#1D4E77';
  String get paletteAccent => '#B45309';
}
