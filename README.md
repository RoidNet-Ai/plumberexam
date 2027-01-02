# airfryerrecipes

**وصفات القلاية الهوائية · Air Fryer Recipes & Times**
`com.roidnet.airfryerrecipes`

An air fryer companion for Android and iOS: the times and temperatures chart
people actually open the app for, 64 written recipes with a step-by-step
cooking mode, an oven-to-air-fryer converter, a shopping list and guides that
answer the mistakes. English and Arabic, Latin digits in both, offline, no
account.

## What is in it

| Part | Where |
|---|---|
| 64 recipes, 60-food chart, 13 guides (EN + AR) | `assets/content.json` (sources in `content_src/`) |
| Content model | `lib/data/models.dart` |
| State: language, units, favourites, shopping list, cooking log, free share | `lib/data/store.dart` |
| Shell, double-press exit, banner above the bar | `lib/app.dart` |
| Cooking mode with a per-step timer | `lib/ui/cook_page.dart` |
| Times and temperatures chart | `lib/ui/times_page.dart` |
| Oven converter, C/F, shopping list | `lib/ui/tools_page.dart` |
| Guides, including the food-safety source and disclaimer | `lib/ui/guides_page.dart` |
| Ads (five placements), billing, paywall and discount | `lib/core/ads/`, `lib/core/billing.dart`, `lib/core/iap_config.dart`, `lib/ui/paywall.dart` |
| Every user-facing line, both languages | `lib/core/l10n.dart` |

## The free share

35 percent of the library is free, capped at 100 recipes however large the
library grows, spread across the categories so no category is entirely locked.
The chart, the converter, the guides and the shopping list are free. Pro opens
the rest and removes every ad. The rule lives in `AppController.freeCount` and
is checked against the real library in `test/content_test.dart`.

## Products

RevenueCat project `airfryerrecipes` (id `proj7b849fcb`), one `pro` entitlement,
two offerings:

| Product (Play) | Product (App Store) | Offering | Intended price |
|---|---|---|---|
| `pro_monthly:monthly` | `com.roidnet.airfryerrecipes.pro_monthly` | default | $3.49 / month |
| `pro_yearly:yearly` | `com.roidnet.airfryerrecipes.pro_yearly` | default | $12.99 / year |
| `pro_lifetime` | `com.roidnet.airfryerrecipes.pro_lifetime` | default | $19.99 once |
| `pro_yearly_discount:yearly-discount` | `com.roidnet.airfryerrecipes.pro_yearly_discount` | welcome | $8.99 first year |
| `pro_lifetime_discount` | `com.roidnet.airfryerrecipes.pro_lifetime_discount` | welcome | $14.99 once |

The `welcome` offering is what the discount sheet reads when the first paywall
is closed. Prices are the intended ones until the store products exist; the app
shows the store's price whenever the store answers, and says the store has not
answered when it has not.

## Build and check

```
flutter pub get
flutter analyze --no-fatal-infos lib test
flutter test
flutter build apk --release            # signed when android/key.properties exists
flutter test --dart-define=CAPTURE_MODE=true test/store_shots_test.dart
python3 store/render_frames.py         # frames from the captures
```

CI: `.github/workflows/check.yml` calls the shared check (analyze, the whole
suite, the store-compliance scan) on pushes to `main` and on pull requests.
`.github/workflows/emulator-proof.yml` builds the release twice, once with
`APP_LANG=en` and once with `APP_LANG=ar`, installs each on an emulator,
launches it and keeps the screenshots, the logcat and the APK.
`.github/workflows/store-capture.yml` draws every screen at store size.

## Standards this repo follows

- `RoidNet-Ai/skills` (flutter, ads, iap, localization, store listing) and the
  rules mirror in `rules-mirror/flutter.md`.
- Owner rules that are enforced by tests, not by memory:
  `test/owner_rules_guard_test.dart` (Latin digits only, contact rules, no
  phone number as text, privacy manifest), `test/label_doubling_test.dart`
  (a label may not repeat the title under it), `test/glyph_coverage_test.dart`
  (every shipped character exists in the shipped fonts), and
  `test/content_test.dart` (both languages, real steps, sane numbers).
- `store/competitor-study.md`: the store reviews this app answers, with the
  source of every complaint.

## Honest limits

- Every temperature is a starting point for a one-layer basket. The app says
  so in the guides and on the store listing.
- The AdMob app record for this package does not exist yet, so the ads are
  unconfigured and the app runs with them off rather than shipping another
  app's unit ids. `tools/admob_units.py` creates the five units the moment the
  record exists.
- No store upload happens from this repository before Mohammed's review.
