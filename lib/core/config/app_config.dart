/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  // Identity
  static const String packageName = 'com.roidnet.plumberexam';
  static const String packageSuffix = 'plumberexam';
  static const String appName = 'Plumber Exam Prep';
  static const String storeTitle = 'Journeyman Plumber Exam Prep';
  static const String developerName = 'RoidNet';

  // Monetization: AdMob banner on Home and Practice, RevenueCat billing.
  /// Free tier: full mock exams per day. Applies only when billing is
  /// configured (RevenueCat keys passed at build time).
  static const int freeMocksPerDay = 1;
  static const bool adsEnabled = true; // banner only; IDs in core/ads/ad_config.dart

  // Links (all external links carry UTM tracking).
  static const String website =
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String whatsapp =
      'https://wa.me/963933025098?utm_source=$packageSuffix';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';

  // Exam format. Journeyman plumber exam formats are set by each state or testing agency (commonly 80-125 questions over 3-5 hours, open or closed book). This mock uses 50 questions in 120 minutes. Verify your jurisdiction's format before exam day.
  static const int examQuestionCount = 50;
  static const int examMinutes = 120;
  static const int examTimePerQuestionSec = examMinutes * 60 ~/ examQuestionCount;

  // Pass rule: the app estimates a scaled score on a 0-50
  // scale with 38 as the passing mark and labels it an estimate.
  static const int examScaledFloor = 0;
  static const int examScaledCeil = 50;
  static const int examPassingScaled = 38;

  /// Question ids that start with this prefix are generated on the fly.
  static const String generatedIdPrefix = 'gen:';

  // Daily goal options (questions/day)
  static const List<int> dailyGoalOptions = [10, 20, 30];
  static const int defaultDailyGoal = 20;

  // Brand color (seed for the Material 3 scheme).
  static const int seedColorValue = 0xFF3F6184;

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static const bool isReligiousApp = false;
  static const String feedbackCollection = 'feedback';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String whatsappNumber = '+963933025098';
  static const String contactPhone = '+963 933 025 098';
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appName : appName;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from ($appName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }
}
