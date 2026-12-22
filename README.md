# Sap Moni 🇸🇱

**Turn your WhatsApp Status into income — the Sierra Leone edition of WhatsPAY.**

Sap Moni connects Sierra Leonean advertisers with local publishers. Publishers post an advertiser's
picture + caption to their WhatsApp Status for 24 hours, submit a screenshot of the views, and earn
Leones per verified view (Le 0.015–0.03), withdrawable from Le 5 via **Orange Money** or **AfriMoney**.
Advertisers fund campaigns from their wallet and pay only for verified views. An ambassador program
pays ongoing referral commission, plus paid micro-tasks.

Built with Flutter + Riverpod in a clean-architecture layout, English only, in-memory mock backend
for the MVP (swap `lib/data/in_memory_store.dart` / `InMemorySapMoniRepository` for Supabase later —
domain and presentation layers do not change).

## Run it

```powershell
cd C:\Users\PC\Downloads\icons\sap_moni
C:\Users\PC\dev\flutter\bin\flutter.bat pub get
C:\Users\PC\dev\flutter\bin\flutter.bat run        # Android emulator/device, or:
C:\Users\PC\dev\flutter\bin\flutter.bat run -d chrome
C:\Users\PC\dev\flutter\bin\flutter.bat build apk --debug
```

On the welcome screen tap **Demo Publisher** (Fatima Kamara, Freetown, Le 48.60 balance, a mission
already posted with its proof timer running) or **Demo Advertiser** (Krio Bites Restaurant,
Le 412.50 wallet, two live campaigns) — or sign up fresh with a +232 number (publishers get a
Le 2 welcome bonus, advertisers a Le 100 launch credit).

## Flows implemented

- **Publisher:** sign up → browse/accept missions → open WhatsApp with caption → mark posted
  (24h countdown) → submit views + screenshot (gallery/camera) → simulated verification credits
  wallet → withdraw to mobile money. Referral link/code, paid tasks, notifications, audience stats.
- **Advertiser:** sign up → create campaign (business, title, caption, category, creative emoji/
  colour, budget, target views → derived rate-per-view, duration) → live stats dashboard with
  budget progress and submitted proofs.
- **Guardrails:** Sierra Leone phone validation (+232), proof window enforcement (24h deadline),
  minimum 10 verified views, minimum Le 5 withdrawal, balance/campaign budget checks.

## Trust & security (anti-fraud pipeline)

Every proof submission is scored before payment (`lib/domain/usecases.dart`):

| Check | What it catches | Risk |
|---|---|---|
| Mission code in OCR text | Re-used / someone else's screenshot | +40 |
| Views count in OCR text | Claimed views ≠ screenshot | +25 |
| Perceptual-hash duplicate (hamming ≤ 5) | Reposted image | +50 |
| Views > 3× registered audience (min 1,000) | Impossible reach | +25 |
| ≥ 3 proofs submitted in the last hour | Farming | +30 |
| No screenshot attached | Empty proof | +20 |

Risk ≥ 40 → the proof goes to **manual review** (`proofSubmitted`) instead of being paid; low-risk proofs auto-pay. Reviewers approve/reject from the Proof review queue (Profile tab) and the publisher is notified either way. Publishers also get a trust score (approved / decided proofs) shown on their profile, and advertisers can attach a **tracked link** whose clicks are counted in-app for reconciliation with claimed views.

OCR runs with Google ML Kit on Android/iOS (`lib/core/ocr/`); on web/desktop it degrades to manual confirmation and the proof is compared on the remaining signals. The perceptual hash is computed with the pure-Dart `image` package (`lib/core/image_hash.dart`).

To apply the new database columns on your live project, run `supabase/migration_trust.sql` once in the SQL Editor (fresh projects get it from `schema.sql`).

## Architecture

```
lib/
  main.dart, app.dart
  core/        theme (brand green/orange), router (go_router, auth redirect), formatters (Leones, SL phone)
  domain/      entities, repository contract, use cases (sign-up, missions, proof, withdraw, campaigns, tasks)
  data/        in-memory store + seed catalogue/demo accounts, in-memory repository
  presentation/ Riverpod controller (providers.dart), widgets, screens
```

Dependencies: `flutter_riverpod ^3.5.0`, `go_router ^18.2.1`, `intl`, `image_picker`, `url_launcher`.

## Verify

```powershell
C:\Users\PC\dev\flutter\bin\flutter.bat analyze
C:\Users\PC\dev\flutter\bin\flutter.bat test
```

## Release signing (Play Store ready)

Release builds are signed with the Sap Moni upload key (`android/upload-keystore.jks`,
alias `sapmoni_upload`, credentials in `android/key.properties` — both gitignored).
**Back up the keystore and passwords somewhere safe: losing them means you can never
update the Play Store listing.** Verify a build's signer with
`apksigner verify --print-certs app-release.apk` (DN should be `CN=Sap Moni, ...`, not Android Debug).

```powershell
flutter build appbundle --release   # -> build\app\outputs\bundle\release\app-release.aab (Play Store upload)
flutter build apk --release         # -> build\app\outputs\flutter-apk\app-release.apk (sideload)
```

## Supabase backend (wired)

The app talks to Supabase (`lib/data/supabase_repositories.dart`,
`SupabaseSapMoniRepository`) using anonymous auth + Postgres **Row Level
Security**; the in-memory repository remains as fallback (empty
`SUPABASE_URL` dart-define) and for tests. Project URL + publishable key are
baked as defaults in `lib/main.dart` (`kSupabaseUrl` / `kSupabaseAnonKey`),
overridable with `--dart-define`.

One-time dashboard setup (live-checked 20 Dec 2026 — both still pending):

1. **Enable anonymous sign-ins:** Dashboard → Authentication → Providers →
   Anonymous → Enable. (Without it the API returns
   `422 anonymous_provider_disabled`.)
2. **Run the schema:** Dashboard → SQL Editor → paste `supabase/schema.sql`
   (v2, drops/recreates tables, seeds paid tasks, creates `creatives`/
   `proofs` storage buckets) → Run. `supabase/seed.sql` is optional — the app
   self-seeds the demo catalogue on first launch when `campaigns` is empty.

Session model: each install signs in anonymously; its Sap Moni profile row is
keyed by `profiles.auth_id`. Upgrade path: phone-OTP auth (needs an SMS
provider in the dashboard) and server-side ledger writes via Edge Functions.

## Next steps to production

1. Supabase backend: auth (phone OTP), Postgres tables mirroring `lib/domain/entities.dart`,
   storage for creatives + proof screenshots, Row-Level Security per role.
2. Real verification: OCR on the views screenshot (or manual review queue for advertisers/admins).
3. Mobile-money payouts: Orange Money / AfriMoney disbursement APIs + webhook settlement
   (replace the mock "processing" withdrawal).
4. Push notifications (FCM) for mission/proof/payout events; advertiser top-up payments.
5. WhatsApp Status deep-link/share intent per platform, replacing the `wa.me` fallback.
