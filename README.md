# Pace

A serene, ultra-clean, offline-first Android budget manager built with Flutter.

Strictly focused on managing a personal monthly budget—no ads, no bank sync clutter, no accounts, no bloat.

## Features

- **Android 12+ Liquid Glass Chrome** — Real-time GPU-frosted floating capsule bottom bar with a draggable, spring-sliding glass lens pill, translucent `+` button, safe-to-spend pill, and frosted Add Expense sheet. Automatically gated on Android 12+ (`API 31+`) with clean matte fallback and an `Auto / On / Off` toggle in Settings.
- **Home** — Delicate circular progress ring showing remaining budget, daily safe-to-spend pill, horizontal month swipe, month picker, top 3 categories with hairline pastel bars, optional rollover caption, and recent entries.
- **Quick Add / Edit Expense & Income** — Rounded bottom sheet with `Expense · Income` toggle, custom borderless numeric keypad, haptics, pastel category chips, inline note, and date picker.
- **Budgets & Recurring Bills** — Spacious category cards with 85% amber near-limit nudges, color/icon pickers, custom monthly cap override, and idempotent monthly recurring bills/income.
- **Payday Cycle & Rollover** — Set your budget reset day (`1–28`) and optionally roll over unused balance from the previous cycle.
- **Log & Summary** — Live search, category filter pills, day-grouped timeline with swipe-to-delete + undo, plus clean Month & Year bar charts.
- **Home-Screen Widget & App Shortcut** — Native Android widget (light & dark adaptive) showing remaining balance, progress bar, daily allowance, and a quick `+` button. Long-press the launcher icon to jump straight to *Add expense*.
- **Privacy & Backups** — 100% offline SQLite storage, optional biometric/PIN app lock, multi-currency support (`$`, `€`, `£`, `Rs`, `₹`, `AED`, `SAR`, `CAD`, `AUD`, `¥`, `CHF`), CSV export, JSON backup, and **JSON restore**.

## Build

Every push to `main` runs **GitHub Actions** (`.github/workflows/build.yml`): `flutter analyze` → `flutter test` → split-per-ABI release APKs (`arm64-v8a` and `armeabi-v7a`) → GitHub Release publish.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

## Signing (Optional)

By default, CI signs release APKs with Android's debug key so installs and updates work seamlessly. To sign with your own release keystore, add these GitHub repository secrets:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `KEY_PASSWORD`
