# Products and prices — proposal only

**Status: a documented proposal. Nothing here is created by an agent.**

Musa's instruction on issue #73, 2 January 2027 12:41: no product or price is
created in Google Play, App Store Connect or RevenueCat by an agent; the
product and price matrix is documented here and the paywall reads the real
price from the store. This file is that matrix, with the evidence behind it.

## What already existed in RevenueCat before that instruction

Recorded plainly so it can be kept or removed by decision, not by accident.
Created on 2 January 2027 at about 12:30, before the 12:41 instruction, and
untouched since:

- Project `plumberexam`, id `proj930c4cf2`
- App `appa52d01fdff` (Play, package `com.roidnet.plumberexam`)
- App `app264b4b2177` (App Store, bundle `com.roidnet.plumberexam`)
- Entitlement `pro`, id `entl00fb3d3218`
- Offerings `default` (`ofrngb7419a7fcb`) and `welcome` (`ofrngc19539c127`)
- Twelve products, six on each app: `pro_weekly:weekly`, `pro_monthly:monthly`,
  `pro_yearly:yearly`, `pro_yrdisc:yearly-discount`, `pro_lifetime`,
  `pro_lifetime_discount`
- Six packages with the products attached and read back

A RevenueCat project holds no price and no store record. The app fails closed
without it: with no store products the paywall shows the intended prices
labelled as pending, and nothing is purchasable.

**Nothing was created in RevenueCat, Play or App Store Connect after the 12:41
instruction.**

## The proposal

| Product (Play) | Product (App Store) | Offering | Intended price | Trial | Why this shape |
|---|---|---|---|---|---|
| `pro_weekly:weekly` | `com.roidnet.plumberexam.pro_weekly` | default | $6.99 / week | none | the last week before a booked exam is the real buying moment |
| `pro_monthly:monthly` | `...pro_monthly` | default | $12.99 / month | 3 days | a month of study; Pocket Prep charges $10.99/month |
| `pro_yearly:yearly` | `...pro_yearly` | default | $34.99 / year | 7 days | undercuts Pocket Prep's $59.99 and VoltExam's $29.99 sits below it |
| `pro_lifetime` | `...pro_lifetime` | default | $49.99 once | none | matches VoltExam's lifetime, and answers the complaint about lifetime purchases that vanish |
| `pro_yrdisc:yearly-discount` | `...pro_yrdisc` | welcome | $24.99 first year | — | the offer shown when the first paywall is closed |
| `pro_lifetime_discount` | `...pro_lifetime_discount` | welcome | $39.99 once | — | the same moment, for the person who will not subscribe |

Prices are the intended ones, not created records. Trials live on the store
product: a 7 day trial on the yearly and 3 days on the monthly, and none on the
weekly or the lifetime. The app never mentions a trial unless the store product
carries one.

## Evidence behind the numbers

From `store/competitor-study.md`, read on 2 January 2027:

- Pocket Prep Skilled Trades: $10.99 for 1 month, $24.99 for 3 months, $59.99
  for 12 months (its product page, as summarised by
  voltexam.com/best-plumber-exam-prep-app, checked 2026-10-16).
- VoltExam: $9.99/month, $29.99/year, $49.99 lifetime on web; the native app is
  sold separately and is iOS only.
- CertifyIQ (Play, com.certifyiq.plumbing): in-app purchase, price not
  published on the listing; 1,500+ questions, 4.8 from 35 reviews, 1K+ installs.
- Prepia's Journeyman Plumber Exam 2027: free with ads, 550+ questions, 4.48
  from 27 reviews, 5,000+ installs.
- Review complaints used to shape the offer: a free tier that repeats a handful
  of questions behind upgrade prompts (appsupports.co page for Pocket Prep
  Skilled Trades), and a lifetime purchase lost after a reinstall
  (apps.apple.com/ca/app/canadian-plumbing-exam-prep/id1588837572).

## What the app does without products

`lib/core/iap_config.dart` keeps the identifiers and the intended prices so the
paywall can show what the store returns when it returns something. When the
store returns nothing, the paywall says the store has not answered, lists the
intended prices as pending, and offers no dead buttons. No price is typed into
any screen that a store could disagree with.
