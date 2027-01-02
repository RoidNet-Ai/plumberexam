import 'package:flutter/foundation.dart';

/// What this app sells.
///
/// A plumbing exam is a deadline, not a hobby: people study for a few weeks
/// before a date they have already booked. The offer is shaped around that.
/// A weekly for the last week before the test, a monthly for a month of study,
/// a yearly for someone who is also chasing the master licence, and a lifetime
/// for the person who keeps the code reference for years. The two discounted
/// products behind the first paywall are real products in the welcome
/// offering, not painted numbers.
///
/// Trials (a proposal, not something this file can create): 7 days on the
/// yearly, 3 days on the monthly, none on the weekly or the lifetime. A trial
/// is only ever mentioned on screen when the store product itself carries one.
///
/// The RevenueCat SDK key comes from the build (RC_ANDROID_KEY / RC_IOS_KEY).
/// The public keys below are the project's own and are safe to ship: a public
/// SDK key can only read offerings and start a purchase.
class IapConfig {
  IapConfig._();

  static const String entitlementId = 'pro';
  static const String defaultOfferingId = 'default';

  /// The offer shown the moment the first paywall is closed. RevenueCat
  /// offerings are the only place a discounted product may live, so the
  /// discount screen reads this one and never invents a price.
  static const String discountOfferingId = 'welcome';

  /// Fleet naming: `pro_<period>` on Google Play (with the base plan after a
  /// colon), and the same id behind the bundle prefix on the App Store.
  static const String weekly = 'pro_weekly';
  static const String monthly = 'pro_monthly';
  static const String yearly = 'pro_yearly';
  static const String lifetime = 'pro_lifetime';

  /// The discount products, sold through the welcome offering only.
  static const String yearlyDiscount = 'pro_yrdisc';
  static const String lifetimeDiscount = 'pro_lifetime_discount';

  static const List<String> productIds = [yearly, monthly, weekly, lifetime];

  /// The prices this app is sold at, written down here as well as in the
  /// stores. A proof build with no store products shows these instead of an
  /// empty wall, and every one of them is labelled as the intended price until
  /// the store answers with the real one.
  static const Map<String, String> intendedPrices = {
    weekly: r'$6.99 / week',
    monthly: r'$12.99 / month',
    yearly: r'$34.99 / year',
    lifetime: r'$49.99 once',
    yearlyDiscount: r'$24.99 first year',
    lifetimeDiscount: r'$39.99 once',
  };

  static const String _androidDefine = String.fromEnvironment('RC_ANDROID_KEY');
  static const String _iosDefine = String.fromEnvironment('RC_IOS_KEY');

  /// The project's own Play public key. A RevenueCat public SDK key is meant to
  /// ship inside the app - it can only read offerings and start a purchase, and
  /// it is the identity the store receipts are checked against. It is here
  /// rather than in a secret so a release build cannot ship without it.
  static const String _androidPublicKey = 'goog_LzkTtrAbMtXzDlRnNCdmJNUhCRV';
  static const String _iosPublicKey = 'appl_zXgWJtlMzoDOqlUibfNBVzwyvYt';

  static String get revenueCatApiKeyAndroid =>
      _androidDefine.trim().isNotEmpty ? _androidDefine.trim() : _androidPublicKey;
  static String get revenueCatApiKeyIos =>
      _iosDefine.trim().isNotEmpty ? _iosDefine.trim() : _iosPublicKey;

  static String get revenueCatApiKey => defaultTargetPlatform == TargetPlatform.iOS
      ? revenueCatApiKeyIos
      : revenueCatApiKeyAndroid;
}
