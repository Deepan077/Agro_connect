# AgroConnect — Consolidated Quick Reference

This single optimized document consolidates the important setup, fixes, and testing steps from the repository.

## 1) Critical Database Fixes
- Products table: run one of the SQL scripts in `database/` (recommended order):
  - `database/FIX_DATABASE_NOW.sql` (comprehensive)
  - `database/create_products_table_NOW.sql` (alternative)
  - `database/ULTRA_SIMPLE_products.sql` (minimal)

  Steps:
  1. Open Supabase Dashboard for your project (URL configured in code: `https://nptnisllrrylrfoboyuw.supabase.co`).
  2. Open SQL Editor → New Query, paste one of the scripts above, and `RUN`.
  3. Verify `products` exists in Table Editor and restart the app.

## 2) Reviews System — Database & RLS
- If review submissions fail (RLS or missing columns), run the SQL under `database/COMPREHENSIVE_REVIEW_FIX.sql` or the targeted fixes in `database/reviews_schema.sql`.

  Quick checklist after running SQL:
  - `reviews` and `user_ratings_summary` tables exist
  - Triggers for rating summary are present
  - RLS policies permit trigger/system operations

## 3) Offline & Network Behavior
- The app contains an offline-first fallback for product creation:
  - Primary: write to Supabase `products` table
  - Secondary: `users.products` JSON column fallback
  - Tertiary: local Hive storage (unsynced items)

  If you see network errors:
  - Verify emulator/device network connectivity
  - Use the in-app diagnostics (My Store → Run Diagnostics)
  - Run `flutter clean` then `flutter run` if needed

## 4) Integration Pointers (Reviews, Chat, Interactions)
- Reviews: import `package:agro_connect/features/reviews/reviews.dart` and use `ReviewIntegration` helpers:
  - `buildCompactRating()`, `buildFullRating()`, `buildReviewButton()`

- Interactions: the interactions table schema is in the docs; real-time features are optional. Configure `lib/core/config/supabase_config.dart` with your credentials.

## 5) Testing / Quick Commands
- Install dependencies and run:

```powershell
flutter pub get
flutter run
```

For emulator/network troubleshooting:

```powershell
# Restart emulator
flutter emulators --launch <emulator-name>
# Clean build
flutter clean
flutter run
```

## 6) Where to find SQL and code
- All SQL scripts live in `database/` — run them from Supabase SQL Editor.
- Key code areas:
  - `lib/core/services/supabase_service.dart` — Supabase integration
  - `lib/features/reviews/` — review system code
  - `lib/features/marketplace/` — product/store UI

## 7) Notes
- This repository previously had multiple instruction files; they have been consolidated here for clarity.
- If you need a particular original file restored, I can recover it from git history (if available) or keep a backup copy before deletion.

---
Last updated: Consolidated on request.
