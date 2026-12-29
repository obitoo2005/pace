# Pace

A calm, minimal, **offline-first** Android budget manager built with Flutter and native Kotlin.

Zero ads, zero cloud accounts, zero bank-login clutter, zero telemetry. Everything stays on your phone.

> **Current builds**
> - **`feat/v2-ui-redesign`** *(this branch)* — **Pace v2.0 UI Preview** (`v2.0.0-preview.12`): Daylight White & True OLED Black redesign, today-first safe-to-spend hero, 3-tab floating pill dock (`Home`, `Plan`, `Stats`), detached floating Quick Add, plus full QA fixes & 39 tests.
> - **`main`** — Stable **v1.6.10** release.
> - Download APKs (`arm64-v8a` & `armeabi-v7a`) from **[GitHub Releases](https://github.com/obitoo2005/pace/releases)**.

---

## Features

### Design & Navigation *(v2.0 Preview)*
- **Daylight & True OLED Dark** — Pure white light theme and `#000000` OLED dark theme with restrained Royal/Cornflower Indigo accents and optional **Android 12+ Material You** wallpaper harmonization.
- **Today-First Home** — Daily safe-to-spend hero, horizontal capsule balance bar with dashed ideal-pace tick, **Time-Machine day scrubber** to replay the month day by day, horizontal month swipe, month picker, and **long-press month title** to switch household ledgers.
- **3-Tab Floating Pill Dock** — Centered `Home · Plan · Stats` pill dock with a rounded-square `+` FAB (tap for Add Expense, hold for Quick Add).
- **Custom 5-Icon Launcher Switcher** — Pick between 5 vector adaptive icons (including Android 13+ monochrome Material You layers) inside Settings, with launcher shortcuts preserved across every alias.
- **Predictive Back & Tactile Haptics** — Native Android Predictive Back transitions plus optional dial detent haptics and sound ticks.

### Zero-Friction Entry & Automation
- **Quick Add Sheet** — Detached floating sheet with `Expense · Income` toggle, learned one-tap presets, **inline math keypad** (`+`, `-`, `×`, `÷`, `=`), pastel category chips, date picker, receipt attachment, and split/pending toggle.
- **Natural-Language & Voice Quick-Add** — Type or speak `"14.50 uber yesterday #pending"` or `"salary +2400"` for instant 0ms offline parsing (no LLM or cloud API).
- **Offline ML Kit Receipt OCR** — Bundled `com.google.mlkit:text-recognition` extracts total, merchant, date, and likely category strictly on-device — plus **Receipt Line-Item Splitter** to assign individual lines between `Me` and `Friend`.
- **Share-to-Pace** — Share payment screenshots or receipt text from any Android app directly into Pace (`ACTION_SEND`).
- **Zero-Tap Payment Auto-Capture** — Optional `NotificationListenerService` restricted strictly to the wallet/banking apps you whitelist, posting one-tap `[Log] / [Dismiss]` notifications with smart regex parsing.
- **Smart Auto-Rules** — Offline pattern-to-category rules (`UBER * → Transport`) and ignore thresholds (`< $0.50` card-auth tests).
- **NFC Tag Instant Logger** — Write `pace://log?...` URIs onto blank NFC tags; tap a tag anytime to log instantly with an **Undo** snackbar.

### Planning, Budgeting & Intelligence
- **Plan (Budgets & Envelopes)** — Tactile category cards with 85% amber near-limit nudges, color/icon pickers, custom monthly cap override, payday cycle reset day (`1–28`), optional unused-balance **rollover**, and idempotent monthly **recurring bills/income**.
- **Zero-Decision Auto-Budget** — Analyzes the last 90 days of spending and proposes balanced category limits from an interactive savings-rate slider.
- **Should I Buy? & Cooling-Off Vault** — Simulate how a purchase affects daily allowance, month-end balance, work hours, and active goal dates — then pause impulses for 48 hours behind countdown rings and track total saved by skipping.
- **No-Buy Challenge Arena** — 7/14/30-day custom spending pledges with capsule progress bars, slip tracking, and live savings totals.
- **Subscription Radar** — Auto-detects repeating charges from history, tracks yearly bleed, flags price hikes, and highlights unused subscriptions.
- **Stats, Flow & Insights** — `Month · Year · Cal · Flow` views featuring a **scrubbable cumulative Pace Curve**, 12-month trend bars, **53-week spending heatmap**, no-spend streaks, **Money Flow Sankey** diagram, **Merchant Memory**, **Personal CPI** price-drift tracker, and shareable **Month / Year Wrapped PNG** recap cards.
- **Log & Search** — Full-text search, filter pills (`All`, `Income`, `Receipts`, `Pending`, categories), live filtered totals bar, tap-to-edit, and swipe-to-delete with Undo.
- **Splits, IOUs & Wallets** — Split bills evenly with names, track owed totals, copy WhatsApp/SMS reminders, and settle shares. Manage multi-account **Wallets** with per-currency totals and **atomic transfers** (including explicit received amounts for cross-currency transfers).
- **Multi-Currency Travel Mode** — Log expenses in a trip currency using an offline snapshot rate while preserving both original and converted amounts.

### Android Integration
- **Home-Screen Widgets** — Adaptive budget widget with a live **Canvas-rendered burn-rate sparkline** + top 2 one-tap preset log pills, plus a compact **2×1 Mini Dot Ring widget** and **Watch complication preview**.
- **Lockscreen Live Pulse** — Optional silent ongoing notification showing remaining daily pace with instant `+ Log` and `Scan` actions.
- **Quick Settings Tile & App Shortcut** — Pull down the shade (*Log expense*) or long-press the launcher icon to log from anywhere.
- **Budget Alerts & Daily Reminder** — Native local 85%/100% category alerts and configurable evening reminder.
- **Offline Geofenced Smart Places** — Uses Android's built-in `LocationManager` strictly on-device to surface a quick-log chip when near a saved café or store.

### Privacy, Ledgers & Backups
- **Multi-Profile Household Ledgers** — Separate isolated SQLite databases (`Personal`, `Shared House`, etc.).
- **App Lock & Privacy Blur** — Optional biometric/device-PIN lock plus tap or **shake-to-hide** masking across Home, Plan, Log, widgets, and Live Pulse.
- **Backups & Portability** — 11 currencies (`$`, `€`, `£`, `Rs`, `₹`, `AED`, `SAR`, `CAD`, `AUD`, `¥`, `CHF`), **CSV export & import**, JSON backup & restore, silent local **auto-backup**, and **AES-256-GCM encrypted `.pace` backups** (`PBKDF2WithHmacSHA256`).
- **Zero-Knowledge Local Wi-Fi Sync** — Direct peer-to-peer LAN sync using an ephemeral QR-paired 256-bit key (no cloud, no accounts, no external servers).

---

## Permissions Note

Pace never connects to cloud services or sends telemetry. Android permissions are strictly optional and used only for on-device features:

| Permission | Purpose |
| --- | --- |
| `USE_BIOMETRIC` | Optional fingerprint/face/PIN app lock |
| `POST_NOTIFICATIONS` | Optional budget alerts, daily reminder, and Live Pulse |
| `NFC` *(optional hardware)* | Optional NFC tag instant logging & writer |
| `INTERNET` | Strictly for optional peer-to-peer local Wi-Fi LAN sync |

Notification Listener access and Location (`LocationManager` for Smart Places) are opt-in and processed entirely on-device.

---

## Build & Test

Requires **Flutter 3.50.1** (stable) and **JDK 21** (for Android Lint compatibility with `image_picker_android`).

```bash
flutter pub get
dart analyze lib test
flutter test
flutter build apk --release --split-per-abi
```

Every push to `main` or `feat/v2-ui-redesign` runs **GitHub Actions** ([`.github/workflows/build.yml`](.github/workflows/build.yml)):

`flutter analyze` → `flutter test` → split-per-ABI release APKs (`arm64-v8a` and `armeabi-v7a`) → artifact upload → GitHub Release publish *(pre-release on `feat/v2-ui-redesign`)*.

### Signing (Optional)

By default, CI signs release APKs with Android's debug key so updates install smoothly over prior CI builds. To sign with your own release keystore, add these GitHub repository secrets:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `KEY_PASSWORD`
