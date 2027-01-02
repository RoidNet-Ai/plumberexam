/// Every constant the app needs, in one place. Nothing else in the code
/// hardcodes a package id, a link or a contact address.
class AppConfig {
  AppConfig._();

  static const String packageName = 'com.roidnet.plumberexam';

  /// A build-time language override, used by the proof lane: two release
  /// builds of the same code, one forced to English and one to Arabic, so the
  /// emulator proves both languages on the exact build that ships. Empty in a
  /// store build, where the person's own choice decides.
  static const String forcedLanguage = String.fromEnvironment('APP_LANG');

  /// The package without its org prefix. Used for UTM tags and for the
  /// RevenueCat project name, so the three stay spelled the same way.
  static const String suffix = 'plumberexam';

  static const String nameEn = 'Plumber Exam Prep 2027';
  static const String nameAr = 'تحضير امتحان السباكة 2027';

  /// The line under the name on the first-run pages.
  static const String taglineEn = 'Original questions, mock exams and lessons';
  static const String taglineAr = 'أسئلة أصلية وامتحانات تجريبية ودروس';

  static const String versionName = '1.0.0';

  static const String privacyUrl = 'https://roidnet.com/links/app-privacy.html';
  static const String termsUrl = 'https://roidnet.com/links/app-terms.html';
  static const String websiteUrl = 'https://roidnet.com';

  /// English UI contact is the support mailbox; Arabic UI contact is one
  /// WhatsApp button on the owner's number. The number itself never appears
  /// as text anywhere in the app.
  static const String supportEmail = 'info@roidnet.com';
  static const String whatsappNumber = '963933025098';

  /// The prefilled Arabic message, word for word as the owner wrote it.
  static const String whatsappMessageAr =
      'السلام عليكم، أنا قادم من تطبيق (تحضير امتحان السباكة) وأرغب في الاستفسار عن خدمات تطوير التطبيقات المخصصة.';

  static const String storeUrlAndroid =
      'https://play.google.com/store/apps/details?id=$packageName';
  static const String storeUrlIos = 'https://apps.apple.com/app/id0000000000';

  /// Every outbound link carries the app's own tag, so the owner can tell
  /// which app a visit came from.
  static String tagged(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    return uri
        .replace(queryParameters: {
          ...uri.queryParameters,
          'utm_source': suffix,
          'utm_medium': 'app',
        })
        .toString();
  }
}
