# plumberexam

**تحضير امتحان السباكة 2027 · Plumber Exam Prep 2027**
`com.roidnet.plumberexam`

A study app for the journeyman and master plumbing exams: 360 original
practice questions across eight topics, a timed mock exam marked against a pass
mark, and eight lessons that explain the rule behind each answer. English and
Arabic, Latin digits in both, offline, no account.

## What is in it

| Part | Where |
|---|---|
| 360 questions and 8 lessons (EN + AR) | `assets/content.json`, sources in `content_src/` |
| Content model | `lib/data/models.dart` |
| State: language, answers, bookmarks, exams, streak, free share, rewards | `lib/data/store.dart` |
| Shell, double-press exit, banner above the bar | `lib/app.dart` |
| Practice session and the explanation panel | `lib/ui/quiz_page.dart` |
| Mock exam, timer, result and answer review | `lib/ui/exam_page.dart` |
| Topics, lessons, progress | `lib/ui/practice_page.dart`, `section_page.dart`, `lessons_page.dart`, `lesson_page.dart`, `stats_page.dart` |
| Ads (five placements), billing, paywall and discount | `lib/core/ads/`, `lib/core/billing.dart`, `lib/core/iap_config.dart`, `lib/ui/paywall.dart` |
| Every user-facing line, both languages | `lib/core/l10n.dart` |

## The free share

35 percent of every topic is free, capped at 100 questions, spread across all
eight topics so nothing is entirely locked. Eight lessons are free. Pro opens
the rest and removes every ad. A rewarded ad buys either ten more questions or
one more lesson, permanently. The rule lives in `AppController.freeQuestionCap`
and `_buildFreeQuestions`, and `test/content_test.dart` checks the arithmetic
against the real bank.

## Content

`content_src/` is the source: one JSON file per topic, plus
`make_drills.py`, which generates the 200 calculation drills with their answers
computed rather than typed. `python3 content_src/build.py` writes
`assets/content.json`.

## Products

**A documented proposal, not created records.** Musa's instruction on issue #73
(2 January 2027 12:41) is that no agent creates a product or a price in Google
Play, App Store Connect or RevenueCat; the matrix is documented and the paywall
reads the real price from the store. `store/products-proposal.md` holds the
matrix, the competitor evidence and the exact state of the RevenueCat project
that already existed before that instruction.

| Product (Play) | Product (App Store) | Offering | Intended price | Trial |
|---|---|---|---|---|
| `pro_weekly:weekly` | `...pro_weekly` | default | $6.99 / week | none |
| `pro_monthly:monthly` | `...pro_monthly` | default | $12.99 / month | 3 days |
| `pro_yearly:yearly` | `...pro_yearly` | default | $34.99 / year | 7 days |
| `pro_lifetime` | `...pro_lifetime` | default | $49.99 once | none |
| `pro_yrdisc:yearly-discount` | `...pro_yrdisc` | welcome | $24.99 first year | — |
| `pro_lifetime_discount` | `...pro_lifetime_discount` | welcome | $39.99 once | — |

The app shows the store's price whenever the store answers, and says the store
has not answered when it has not. A trial is only mentioned when the store
product itself carries one.

## Build and check

```
flutter pub get
flutter analyze --no-fatal-infos lib test
flutter test
flutter build apk --release
```

CI: `.github/workflows/check.yml` calls the shared check (analyze, the whole
suite, the store-compliance scan). `.github/workflows/emulator-proof.yml`
builds the release twice, once with `APP_LANG=en` and once with `APP_LANG=ar`,
installs each on an emulator, launches it and keeps the screenshots, the logcat
and the APK.

## Standards this repo follows

- `RoidNet-Ai/skills` (flutter, ads, iap, localization, store listing) and the
  rules mirror in `rules-mirror/flutter.md`.
- Owner rules enforced by tests: `test/owner_rules_guard_test.dart` (Latin
  digits only, contact rules, no phone number as text, privacy manifest),
  `test/label_doubling_test.dart`, `test/glyph_coverage_test.dart`,
  `test/back_guard_test.dart` and `test/content_test.dart`.
- `store/competitor-study.md`: the products this app is measured against, their
  prices, and the review complaints each feature answers, with sources.

## Honest limits

- Codes and licences differ by jurisdiction. The app says so in the settings,
  in the lessons and on both store listings, and every question names the code
  section it comes from.
- The AdMob app record for this package does not exist yet, so the ads are
  unconfigured and the app runs with them off rather than shipping another
  app's unit ids. `tools/admob_units.py` creates the five units the moment the
  record exists.
- No store upload happens from this repository before Mohammed's review.
