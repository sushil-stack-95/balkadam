# BalKadam — Kids Learning & Sanskar (1–6 Saal)

Offline-first, ad-free Indian cultural & early learning monorepo implementing [Bharat_Sanskar_Kids_App_PRD_v2.md](./Bharat_Sanskar_Kids_App_PRD_v2.md).

## Architecture Summary

* **Server DB (Lean MySQL 8):** Parent registration & DPDP Act 2023 consent, minimal child profiles (max 3), Razorpay orders/payments/webhooks, entitlements & trial state, single-use gift codes, and default master catalog/manifests.
* **User Device Storage (Privacy & Offline-First):** Habit logs, custom habits, Golden Stars, game progress, weekly Parent Dashboard milestones, Dadi-Nani Voice Studio recordings (v1.5), downloaded WebP/Opus packs, and cached offline entitlement token.
* **Structured Pricing (Razorpay + UPI, incl. 18% GST):**
  * **Free Starter:** ₹0 (1 kid, core sample loop, zero ads)
  * **3-Month Trial Pass:** ₹149 (1 kid, One-Time UPI, no auto-debit)
  * **Annual Family Pass (Recommended):** ₹399/yr (*Launch: ₹299/yr*, up to 3 kids, Voice Studio + PDFs)
  * **Founding Lifetime Pass:** ₹999 (*7-Day Early-Bird: ₹799*, up to 3 kids, forever updates)

## Workspace Structure

```text
kids-app/
├── Bharat_Sanskar_Kids_App_PRD_v2.md   # Complete v2.0 Solution Document & PRD
├── content/                            # Single source of truth for JSON v2 content packs
│   ├── schema/content_item_v2.schema.json
│   ├── packs/mythology/mvp_mythology.json   # 3 Bal profiles + 3-question quizzes
│   ├── packs/nature/mvp_nature.json         # 25 pediatrician-reviewed Fruits & Animals
│   ├── packs/habits/default_habits.json     # 8 morning-to-night default Sanskar habits
│   ├── scripts/validate_and_build_manifest.mjs
│   └── dist/manifest.json                   # Auto-generated SHA-256 pack manifest
├── backend/                            # NestJS + TypeScript REST API + MySQL 8 SQL
│   ├── sql/001_schema.sql
│   ├── sql/002_seed_defaults.sql
│   ├── src/                            # Auth, DPDP consent, Profiles, Razorpay UPI, Gifts
│   └── test/api.test.mjs               # Built-in Node test suite
└── app/                                # Flutter app (Android Mobile/Tablet, iOS, Web)
    ├── assets/content/                 # Bundled offline JSON v2 starter packs
    ├── lib/                            # Adaptive UI, 5 mini-games, Parental Gate, Paywall
    └── test/widget_test.dart           # Flutter widget & controller tests
```

## Quick Commands

### 1. Validate Content Packs & Build Manifest
```powershell
node content/scripts/validate_and_build_manifest.mjs
```

### 2. Run Backend Tests & API Server
```powershell
cd backend
npm test
npm start   # http://localhost:3000/api/v1/health (in-memory store when DB_HOST is empty)
```
Copy `backend/.env.example` to `backend/.env` and apply `backend/sql/001_schema.sql` + `002_seed_defaults.sql` to MySQL 8 for production.

### 3. Run Flutter App & Checks
```powershell
cd app
flutter analyze
flutter test
flutter run
```

## Important Next Production Steps
1. Replace placeholder `.webp` & `.opus` paths with real pastel illustrations and warm human Hindi/English voice-overs (`-16 LUFS`, Opus 32–48 kbps mono).
2. Wire Flutter `ParentCornerScreen` checkout button to `POST /api/v1/orders/razorpay` + `razorpay_flutter` SDK, and enroll in **Google Play India Alternative Billing** before shipping Play Store digital Razorpay checkout.
3. Persist `AppController` local device state using **Drift (SQLite)** for full reboot persistence.
4. Before shipping v2.0 India Map Coloring, source an **official Survey of India–compliant SVG** (28 States + 8 UTs).
