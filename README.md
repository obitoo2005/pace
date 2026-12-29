# Pace

A calm, ultra-clean, **100% offline-first** Android budget manager built with Flutter and native Kotlin.

Zero ads. Zero accounts. Zero cloud servers. Zero bank-login clutter. Zero telemetry. Every transaction, receipt, rule, and backup stays strictly on your device.

> **Branch & Release Status**
> - **`feat/v2-ui-redesign`** *(this branch)* — **Pace v2.0 UI Preview (`v2.0.0-preview.12`)**: Complete Daylight White & True OLED Black redesign, today-first hero, 3-tab floating pill dock, detached Quick Add sheet, full QA fix pass, and **39 passing tests**.
> - **`main`** — Stable **v1.6.10** release.
> - **Download APKs:** **[GitHub Releases](https://github.com/obitoo2005/pace/releases)** (`arm64-v8a` for modern phones & `armeabi-v7a` for older 32-bit phones).

---

## Visual Design System (v2.0 Preview)

Designed for effortless clarity and high-contrast legibility—inspired by clean modern wallets and editorial Swiss minimalism:

| Token | Daylight (Light) | True OLED (Dark) |
| --- | --- | --- |
| Background | `#FFFFFF` (Pure White) | `#000000` (True OLED Black) |
| Card / Surface | `#F5F6F8` | `#141519` |
| Subtle Surface | `#EEEEF1` | `#1C1E24` |
| Hairline Divider / Border | `#ECEEF1` / `#E4E6EB` | `#202229` / `#242730` |
| Primary Ink | `#0F1012` | `#F5F6F8` |
| Muted Secondary Text | `#737780` | `#838894` |
| Brand Accent | `#2B4EFF` (Royal Indigo) | `#7A96FF` (Cornflower Indigo) |
| Warning (85% Near Limit) | `#C9861F` on `#FCF2E2` | `#E5B454` on `#292114` |
| Over Budget / Danger | `#D94A3E` on `#FDECEA` | `#E67267` on `#2D1816` |

- **Typography:** Bundled offline **Plus Jakarta Sans** (`400`–`700`) with **tabular numerals** so numbers never jitter while typing or scrubbing.
- **Optional Material You (Android 12+):** Toggle **Settings → Wallpaper colors** to harmonize the accent color with your phone's wallpaper while keeping Pure White / True OLED Black surfaces intact.
- **Navigation Chrome:** Centered **3-tab floating pill dock** (`Home`, `Plan`, `Stats`) paired with a floating rounded-square **`+` FAB** (tap for Add Expense sheet, long-press for Natural-Language/Voice Quick Add).
- **Motion & Tactile Feel:** Smooth `AnimatedSwitcher` fades, spring/cubic progress bars, Android **Predictive Back** gesture support, plus optional **dial detent haptics** and **mechanical sound ticks**.

---

## Complete Feature Guide (Every Screen & Flow)

This section documents **every feature inside Pace v2.0**—including exact UI labels and navigation paths—so users, reviewers, or video creators can explore the entire app without missing a single capability.

### 1. First-Launch Onboarding
- **Where:** Shown automatically on first launch.
- **What it does:** Clean welcome screen lets you choose **Start fresh** (empty ledger with default categories) or **Preview with sample data** (pre-loaded realistic monthly budget, categories, and entries). Keyboard-safe scrolling layout.

### 2. Home Tab (`Home`)
- **Top Bar:**
  - **Month Pill (`DEC 2026`):** Tap to open the **Month Picker** sheet (grid of months + year `< >` switcher). **Long-press** to open the **Household Ledger Switcher** (switch between or create isolated SQLite ledgers like `Personal`, `Shared House`, etc.).
  - **Horizontal Swipe:** Swipe left/right anywhere on Home to switch months.
  - **Days Left Pill (`10 days left`):** Shown on current/future cycles.
  - **Privacy Eye Icon:** One-tap toggle to mask monetary amounts to `••••` across **Home, Plan, Log, home-screen widgets, and Lockscreen Live Pulse**.
  - **Settings Gear Icon:** Opens full Settings.
- **Today-First Hero:** Giant centered **`$82 safe to spend today`** display (or remaining/over amount on past months or replay mode). Automatically adjusts when recurring bills, rollover, or pending/reimbursable items exist.
- **Capsule Balance Bar + Dashed Ideal-Pace Tick:** Horizontal capsule meter showing total monthly spend progress against a single dashed vertical Indigo tick marking where you *should* be today. Sub-caption displays `$X spent` and `$Y left / over`.
- **Time-Machine Day Scrubber (`REPLAY`):** Whisper-quiet hairline slider directly under the balance bar. Drag backward to replay your month **day by day**—the hero amount, capsule bar, spending totals, and recent transactions update live with crisp dial haptic ticks. Tap `DAY X ↺` to snap back to today.
- **No-Buy & Vault Bento Pills:** Side-by-side quick-jump pills on Home showing your active **No-Buy challenge / no-spend streak** (`No-Buy · Xd`) and **Cooling-Off Vault** savings (`$X saved`).
- **Contextual Smart Chips (appear when relevant):**
  - **Nearby Smart Place chip** (when offline geofencing detects a saved café/store) for one-tap logging.
  - **Detected Payment chip** (when Notification Auto-Capture queued a payment to review).
  - **Owed to you / pending splits link** (jumps straight to **Splits & IOUs**).
  - **Recurring-aware Forecast line** (shows upcoming unpaid bills due later in the cycle, projected month-end surplus/overage, or estimated run-out date).
- **Quick Entry & Recent List:** Shows top categories / recent entries with category badges, Travel Mode original currency subtitles when present, and **`See all`** to open the full **Log**.
- **Should I Buy? Trigger:** Accessible directly from Home to simulate any purchase before spending (see §5).

### 3. Add / Edit Expense & Income Sheet (`+` FAB)
- **Where:** Tap the floating **`+`** button on any tab (or tap any transaction in Log/Calendar/Home to edit/delete).
- **Controls:**
  - **`Expense | Income` toggle** (plus **Delete** icon when editing, **Mic** icon to jump to voice/NLP Quick Add).
  - **Learned Quick-Add Presets:** Automatically surfaces your top 4 frequent expenses for one-tap auto-fill.
  - **Live Currency Amount + Blinking Cursor:** Supports **Travel Mode** toggle chip (e.g., log in `EUR` while showing live converted home-currency amount; editing preserves the exact original conversion rate even if Travel Mode is turned off later).
  - **Inline Math Keypad:** Operator strip (`+`, `-`, `×`, `÷`, `=`) right above the custom borderless numeric keypad. Type `18.50 + 6.20 × 2` with a live `= $30.90` preview—auto-evaluates on `=` or `Save`.
  - **Pastel Category Chips:** Horizontally scrollable category selector.
  - **Note · Date · Receipt · Split Row:**
    - Inline note input (auto-adjusts above keyboard).
    - Material date picker (`Today`, `Yesterday`, or any date).
    - **Receipt Photo & Offline ML Kit OCR:** Take a photo or pick from gallery. Bundled **on-device Google ML Kit** (`com.google.mlkit:text-recognition:16.0.1`) extracts **total amount, merchant name, date, and likely category** completely offline—attaches the photo with zoomable full-screen preview and re-scan button.
    - **Pending / Split Dialog:** Flag an expense as **Pending / Reimbursable** (excluded from safe-to-spend & budget totals) or **Split bill** evenly among 2–12 people with optional names.
  - **Wallet Selector:** Optionally link the entry to a specific wallet account.

### 4. Natural-Language & Voice Quick Add (`Hold +` FAB)
- **Where:** **Long-press** the floating **`+`** button, tap the mic icon inside Add Expense, or share payment text from another app into Pace.
- **What it does:** **0ms offline parser** (zero LLM, zero internet). Type or speak natural phrases like:
  - `"14.50 uber yesterday #pending"` → `$14.50` · `Uber` · `Transport` · `Yesterday` · `Pending`
  - `"spent 6.50 on blue bottle coffee"` → `$6.50` · `Blue bottle coffee` · `Dining Out`
  - `"salary +2400"` → `+$2,400` Income
  - `"45 dinner #split"` → `$45` · `Pending`
- **Live Preview Chips** update on every keystroke, with clickable example chips and a native Android **Speech Recognizer** mic button. Preserves exact decimals even for currencies like `PKR`/`INR`/`JPY` when entered (e.g., `Rs 14.50`).

### 5. Plan Tab (`Plan` — Budgets, Envelopes & Planning Tools)
- **Header:** `Plan` title with live total `$spent / $budget` (privacy-masked when hidden).
- **Category Envelope Cards:** Clean rounded cards for each category showing remaining/over balance, `$spent of $limit` (with amber **`Near limit`** indicator at **85%** and red border when over budget), and thin progress bar. Tap any card to edit name, monthly cap, icon (16 icons), pastel swatch (7 swatches), or delete.
- **Primary Pills Row:**
  - **`Recurring · $X/mo`:** Opens **Recurring Bills & Income** CRUD (auto-logs active rules idempotently once per cycle on their due day `1–28`).
  - **`Goals · N active`:** Opens **Savings Goals / Envelopes** CRUD with pastel cards, progress bars, target/remaining values, and quick **`+ Deposit` / `Withdraw`** actions.
- **Tools Strip (`Plan` chips):**
  - **`Add category`:** Create a new budget envelope.
  - **`Auto-tune` (Zero-Decision Auto-Budget):** Analyzes your last **90 days** of spending and proposes tailored category limits controlled by an interactive **savings-rate slider**.
  - **`Radar` (Subscription Radar):** Auto-detects repeating charges directly from raw transaction history (even ones not added as recurring rules), calculates **yearly bleed (`$1,284/yr`)**, flags **price hikes (`+$3.00`)**, highlights **unused/zombie subscriptions (45d+)**, and lets you start tracking any detected sub as a recurring rule.
  - **`Vault` (Cooling-Off Vault):** Holds impulse purchases paused via **Should I Buy?** behind thin circular countdown rings (`Xh left` → `Ready`). Skip a purchase to grow your **`$X saved`** counter, or log it if you still want it.
  - **`Wallets`:** Multi-account cash/bank/vault tracker (`Cash`, `Main Bank`, `Savings Vault`, `Travel EUR`, etc.) with **separate totals per currency**, add/edit/delete accounts, and **atomic transfers** (asking for exact received amount on cross-currency transfers—never inflating spending totals).
  - **`Challenges` (No-Buy Challenge Arena):** Create 7-, 14-, or 30-day custom spending pledges (or pick quick templates like *No takeout*), track capsule progress bars, log slips, complete pledges, and see live dollars saved.
  - **`All entries`:** Opens the full **Log** screen.
- **Inline Savings Goals Preview:** Top 2 active goals displayed right below with **`Manage`** link.
- **Should I Buy? Impulse Simulator** *(launched from Home)*: Enter any item price + optional label before buying. Instantly simulates:
  - **Hours of work** (based on configured hourly rate or inferred monthly income).
  - **Daily safe-to-spend delta** (`$82 → $54/day`).
  - **Projected month-end impact** (`+$420 → +$71`).
  - **Active Savings Goal delay** (`+24 days`).
  - Two actions: **`Log anyway`** or **`Wait 48h`** (sends straight to Cooling-Off Vault).

### 6. Stats Tab (`Stats` — Analytics, Flow, CPI, Calendar & Wrapped)
- **Header Mode Switcher:** Clean text switcher **`Month · Year · Cal`** with `< period >` navigation.
- **Utility Icon Strip:**
  - **Personal CPI (`show_chart` icon):** Tracks real inflation/price drift across your repeating purchases over time with mini sparklines and **`All | Higher | Lower`** filters.
  - **Receipt Line-Item Splitter (`receipt` icon):** Parses itemized receipt lines (ignoring Subtotal/Tax/Total), lets you tap each item to assign **`Me`** or **`Friend`** (auto-marks friend's total as pending/IOU), and saves in one tap.
  - **Subscription Radar (`radar` icon):** Shortcut straight to Radar.
  - **Wrapped Recap Card (`sparkle` icon):** Renders a high-DPI **Scandinavian minimalist PNG recap card** (`Month` or `Year` Wrapped: total saved/spent, entry count, no-spend days, best streak, top spot, biggest splurge, pastel category bar breakdown) and exports straight to the Android Share sheet!
- **Month View:**
  - Calm hero summary card (`$X left` / `$X over`, `% spent`).
  - **Scrubbable Cumulative Pace Curve:** Smooth bezier actual spending curve vs. dashed diagonal ideal-pace line—drag your finger across any day to inspect exact date, cumulative spend, and under/ahead-of-pace delta with dial ticks.
  - **By Category** breakdown bars + equal-height **`AVG / DAY`** and **`TOP CATEGORY`** tiles.
  - **Money Flow Sankey Diagram:** Smooth curved pastel ribbons showing how Income/Budget splits into top categories, `Other`, and `Left`, plus your exact **savings rate %**.
  - **Merchant Memory:** Top repeating spots showing this month's total, lifetime visits, average per trip, and price-hike indicators.
- **Year View:**
  - Total annual spend & monthly average hero card.
  - **12-Month Trend Bar Chart** (tap any bar to jump straight into that month).
  - **53-Week GitHub-Style Spending Heatmap** + current no-spend streak badge.
  - Annual category breakdown.
- **Calendar View (`Cal`):**
  - **No-Spend Days & Current Streak** cards.
  - Heat-tinted monthly grid (tap any day to inspect its entries, edit one, or tap `+` to log directly on that date).

### 7. Log & Search (`Log`)
- **Where:** `Home → See all` or `Plan → All entries`.
- **Features:**
  - Live search bar (matches title, note, and category name).
  - Filter pills: **`All`**, **`Expenses`**, **`Income`**, **`Receipts`**, **`Pending`**, plus every user **Category**.
  - Live **filtered summary bar** (`N entries · $X spent / +$X income`, privacy-masked when hidden).
  - Accurate empty state (distinguishes active filter/search mismatch from an empty month).
  - Day-grouped timeline (`TODAY`, `YESTERDAY`, date) with daily totals, `Pending` / `Split (N)` badges, receipt icons, and original travel-currency subtitles.
  - **Tap to edit** or **swipe to delete with Undo** snackbar.

### 8. Settings — Full Control Center
Grouped into 4 clean sections:
- **`BUDGET`:** Currency (11 currencies: `$`, `€`, `£`, `Rs`, `₹`, `AED`, `SAR`, `CAD`, `AUD`, `¥`, `CHF`), Monthly budget cap override, Payday reset day (`1–28`), Recurring bills, Savings goals, Wallets, Subscription radar, Cooling-Off Vault, Smart auto-rules, Splits & IOUs (with **Copy WhatsApp/SMS reminder** & **Mark settled**), Auto-capture payments, No-Buy challenges, Personal CPI, Zero-Decision Auto-Budget, Receipt line-item splitter, Smart places (offline geofences), Household ledger switcher, Travel mode (trip currency + snapshot exchange rate), and Roll over unused balance toggle.
- **`LOOK & SECURITY`:** Theme (`Auto | Light | Dark`), **App icon** (switch between all 5 adaptive vector icons: `Compass Dots`, `Obsidian Ring`, `Origami Pebble`, `Sculpted P`, `Moon Slice`), Dial haptics, Mechanical sound ticks, Wallpaper colors (Android 12+ Material You), App lock (biometric/PIN), Shake to hide amounts, Budget alerts (85%/100%), Daily reminder + time picker, and **Lockscreen Live Pulse**.
- **`HARDWARE & SYNC`:**
  - **Watch & mini dot widget:** Live obsidian dot-matrix watch complication preview synced with your budget + 2×1 Mini Dot Ring home-screen widget guide.
  - **NFC tag logger:** Write `pace://log?title=...&amount=...&cat=...` onto blank NFC tags; tapping a tag anytime silently logs the expense with an **Undo** snackbar.
  - **Local Wi-Fi sync:** Zero-knowledge peer-to-peer **QR-paired LAN sync** over direct local TCP socket encrypted with an ephemeral 256-bit AES-GCM key—zero cloud, zero account.
- **`DATA & BACKUP`:** Export CSV, Import CSV (Pace CSVs or generic bank CSVs, auto-creating missing categories), Backup JSON, Restore backup (`JSON` or encrypted `.pace`), **Encrypted backup (`.pace`, AES-256-GCM + PBKDF2)**, Local auto-backup (silent debounced JSON saves to app folder or chosen custom folder + one-tap Restore auto-backup), Load sample data, Clear all transactions, and dynamic installed app version footer.

### 9. Android OS Superpowers
- **Share-to-Pace (`ACTION_SEND`):** Share any payment screenshot or receipt text straight from another app into Pace.
- **2 Native Home-Screen Widgets:**
  - Full adaptive budget widget with live **Canvas-rendered burn-rate sparkline curve** + top 2 one-tap preset pills that log directly from your launcher.
  - Compact **2×1 Mini Dot Ring widget** matching the dot-matrix compass icon (`05`).
- **Quick Settings Tile (`Log expense`):** Pull down the notification shade from any app to jump straight into Add Expense.
- **App Shortcut:** Long-press the launcher icon → *Add expense* (works across all 5 selectable icon aliases).
- **Lockscreen Live Pulse:** Optional silent ongoing notification with daily remaining balance, thin progress bar, and instant **`+ Log`** / **`Scan`** action buttons.
- **Zero-Tap Payment Auto-Capture:** Opt-in `NotificationListenerService` scoped strictly to user-selected wallet/banking apps.

---

## Suggested 60–90s Demo Video Flow

If you're recording or generating a product video from this repo, this sequence shows Pace's strongest visual & functional beats:

1. **Hook (0–8s):** Open **Home** in True OLED Dark (`#000000`) → toggle to **Daylight White** (`#FFFFFF`) → show the `$82 safe to spend today` hero & capsule meter with dashed Indigo pace tick.
2. **Time-Machine Replay (8–15s):** Scrub the **`REPLAY`** slider under the balance bar to watch the month rewind day by day with totals and entries updating live.
3. **Zero-Friction Logging (15–30s):** Tap **`+`** → type an expression on the **inline math keypad** (`18.50 + 6.20 × 2`) → long-press **`+`** for **NLP/Voice Quick Add** (`"14.50 uber yesterday #pending"`) → scan a receipt with **offline ML Kit OCR** and show the **Receipt Line-Item Splitter**.
4. **Smarter Than a Tracker (30–48s):** Open **Should I Buy?** → enter `$349` → show work hours, goal delay, and **`Wait 48h`** → jump to **Cooling-Off Vault** → open **Plan** (`Auto-tune`, **Subscription Radar** price hikes, **Wallets** cross-currency transfer, **No-Buy Challenges**).
5. **Visual Analytics & Recap (48–65s):** Open **Stats** → scrub the **cumulative Pace Curve** → show **Money Flow Sankey** ribbons → switch to **Year** (`53-week heatmap`) & **Cal** (no-spend streak) → tap the **sparkle icon** to render the shareable **Wrapped PNG** card.
6. **Android OS Flex & Privacy (65–80s):** Shake phone to trigger **Privacy Blur** (`••••` everywhere including widget & Live Pulse) → flash **Lockscreen Live Pulse**, **Sparkline + Preset Widget**, **NFC tag tap**, **5-icon switcher**, and **QR Local Wi-Fi Sync** → close with *"100% offline. Zero cloud. Zero ads."*

---

## Permissions Note

Pace never connects to cloud services or sends telemetry. Permissions are strictly optional and used only for on-device features:

| Permission | Purpose |
| --- | --- |
| `USE_BIOMETRIC` | Optional fingerprint/face/PIN app lock |
| `POST_NOTIFICATIONS` | Optional budget alerts, daily reminder, auto-capture prompts, and Live Pulse |
| `NFC` *(optional hardware)* | Optional NFC tag instant logging & tag writer |
| `INTERNET` | Strictly for optional peer-to-peer local Wi-Fi LAN sync (zero cloud/servers) |

Notification Listener access (Auto-Capture) and `LocationManager` (offline Smart Places) are strictly opt-in and processed entirely on-device.

---

## Repository Structure

```text
lib/
├── data/pace_database.dart         # SQLite v7 schema, migrations, atomic transfers, CSV/JSON helpers, multi-profile DBs
├── models/models.dart              # Categories, transactions, splits, goals, wallets, rules, challenges, places, etc.
├── services/
│   ├── pace_backup_service.dart    # Local receipt persistence & silent auto-backup storage
│   ├── pace_haptics.dart           # Dial detent haptics & mechanical sound ticks
│   ├── pace_insights.dart          # Radar, Afford Simulator, Merchant Memory, Money Flow, CPI, Auto-Budget, Rules
│   ├── pace_parsers.dart           # Math evaluator, NLP parser, Receipt OCR & line-item parsers
│   └── pace_platform.dart          # Kotlin MethodChannel bridge (widgets, OCR, voice, crypto, NFC, LAN sync, location)
├── state/pace_controller.dart      # App state, cycle/rollover/forecast math, privacy mask, ledger switching
├── theme/pace_theme.dart           # Daylight White / True OLED Black + Material You harmonization
├── widgets/pace_widgets.dart       # PaceCard, CapsuleBalanceBar, 3-tab floating pill dock, toggles, badges
└── screens/                        # All 28 screens & modal sheets
android/app/src/main/kotlin/app/pace/pace/
├── MainActivity.kt                 # Platform bridge, share-sheet intake, shake detector, NFC, location, app version
├── PaceNotificationListenerService.kt / PaymentParser.kt / CaptureActionReceiver.kt
├── PaceBudgetWidgetProvider.kt     # Burn-rate sparkline widget + 2 one-tap preset pills
├── PaceMiniWidgetProvider.kt       # 2×1 dot-matrix compass ring widget
├── PaceLivePulseHelper.kt          # Silent ongoing Lockscreen Live Pulse notification
├── PaceQuickTileService.kt         # Android Quick Settings "Log expense" tile
├── PaceCryptoHelper.kt             # AES-256-GCM + PBKDF2WithHmacSHA256 (.pace backups)
├── PaceLanSyncServer.kt            # Zero-knowledge QR-paired LAN TCP sync
├── ReceiptOcrHelper.kt             # Bundled offline Google ML Kit OCR
└── PaceNotificationHelper.kt / DailyReminderReceiver.kt
```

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

`flutter analyze` → `flutter test` (**39/39 tests**) → split-per-ABI release APKs (`arm64-v8a` & `armeabi-v7a`) → artifact upload → GitHub Release publish *(pre-release on `feat/v2-ui-redesign`)*.

### Signing (Optional)

By default, CI signs release APKs with Android's debug key so updates install smoothly over prior CI builds. To sign with your own release keystore, add these GitHub repository secrets:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `KEY_PASSWORD`
