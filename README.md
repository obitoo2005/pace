# Pace

A serene, ultra-clean, offline-first Android budget manager built with Flutter.

Strictly focused on managing a personal monthly budget—no ads, no bank sync clutter, no accounts, no bloat.

## Features

- **Home** — Calm circular progress ring showing remaining monthly budget, daily safe-to-spend pill, top categories overview, and recent entries.
- **Quick Add Expense / Income** — Tall rounded bottom sheet with custom numeric keypad, haptics, pastel category chips, optional note, and date picker.
- **Budgets** — Spacious category cards with hairline pastel progress bars; add, edit, customize colors/icons, or delete categories anytime.
- **Log** — Searchable, filterable timeline grouped by day with daily totals, tap-to-edit, and swipe-to-delete with undo.
- **Summary** — Clean Month & Year views with pastel category bars, 12-month trend spark bars, average daily spend, and top category.
- **Light & Dark Mode** — Full warm alabaster light theme and calm obsidian dark theme (or follow system).
- **Offline & Private** — Local SQLite storage, multi-currency support (`$`, `€`, `£`, `Rs`, `₹`, `AED`, `SAR`, `CAD`, `AUD`, `¥`, `CHF`), plus CSV export and JSON backup via Android Share.

## Build

Builds are automated via **GitHub Actions** (`.github/workflows/build.yml`). Every push to `main` runs `flutter analyze`, `flutter test`, builds the release APK, uploads it as an artifact, and publishes a GitHub Release with the installable APK.

To build locally:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Signing (Optional)

By default, CI signs the release APK with Android's debug key so it installs and updates seamlessly. To sign with your own release keystore, add these GitHub repository secrets:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`
