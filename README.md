# Café Manager

| | |
|---|---|
| App name | Café Manager (مدير الكافيه) |
| Flutter project name | `cafe_manager` |
| Android application ID | `com.moamen.cafe_manager` |
| Flutter / Dart | 3.47.9 / 3.13.7 (pinned in CI) |
| Created from | [Flutter-App-Template](https://github.com/moamenessamseja-web/Flutter-App-Template) (build pipeline: [Flutter-Android-Build](https://github.com/moamenessamseja-web/Flutter-Android-Build)) |

> **Status (2026-12-09):** the screens below are implemented, the CI build is green (analyze + tests +
> release APK), and the owner installed the APK on an Android phone and checked it. The data lives only on
> the phone — keep a backup file if it matters.

## What it is

Café Manager is an Arabic-first, offline app for a café owner: the paper notebook and the scattered
WhatsApp notes, replaced by one place where the day is recorded and the money is followed up.
The first run asks only for the café name, then the app opens on the day.

## What it helps you manage

| Area | What you can do |
|---|---|
| **The day** | Open the day with the cash in the drawer, record every operation from the quick actions, close the shift with the counted cash (the app shows the difference), close the day, and re-open a closed day or shift with a reason |
| **Customers — فلوس لينا** | Credit sales and collections on one balance per customer, with the history and a shareable statement |
| **Suppliers — فلوس علينا** | Deliveries and payments, the outstanding balance per supplier, the statement |
| **Employees — الفريق** | Attendance (حاضر / غائب), advances and their repayments kept apart from wages, the remaining advance per employee |
| **Shortages — النواقص** | The items to buy and their status (to buy → ordered → bought), with the usual supplier; it never touches money |
| **Reports — المزيد** | The weekly report, the day book of every operation, the history of closings, and the statement of any customer, supplier or employee — previewed and shared as text |
| **Your data — المزيد** | The café identity (name, logo, colour), the shift definitions, a Friday-morning weekly report reminder, and a backup file you can share and restore (a damaged or foreign file is rejected before anything changes) |

### The rules the app follows

- **Every operation means exactly one thing.** A credit sale raises the customer's balance and does not
  touch the cash; a supplier payment is not a new delivery; an advance is neither a salary nor an expense.
- **Nothing is deleted silently.** A mistake is voided (with a reason) or amended; the original stays as
  superseded and the audit trail keeps both.
- **The cash is always checkable.** Expected cash in the drawer = opening cash + recorded cash in −
  recorded cash out. Closing a shift compares that with the counted cash and shows the difference.
- **Offline only.** No account, no server, no network calls; the reminder is a local notification.

## Limitations (please read before selling or deploying)

- **The data lives on this phone only.** There is no cloud sync and no multi-user account. If the phone
  is lost, reset, or the app is uninstalled, the data is gone — unless you kept a backup file.
- **No chat and no voice entry.** Entries are made from the screens (a quick action opens the form).
  This app has no Arabic command engine and no speech input.
- **Not a POS, not an inventory system, and not a legally certified accounting or payroll system.**
  The figures are operational records to help the owner follow up.
- **Android is the verified platform.** iOS is not configured for this app.
- **The launcher icon is still the default Flutter icon**, and the release APK is signed with the shared
  debug key (fine for testing, not for publishing). A real icon and a private release key are deliberate
  later steps before any store release.

## For developers

- Flutter 3.47.9 / Dart 3.13.7 (pinned in CI). Packages: `flutter_local_notifications` (the Friday
  reminder), `timezone`, `share_plus` (sharing reports and backups), `file_selector` + `path_provider`
  (the backup file), `url_launcher`.
- Layers: `lib/domain` (pure Dart — money, shifts, closing, journal, reports; no Flutter imports, unit
  tested without a device), `lib/data` (storage behind an interface: journal store, backup, platform
  seams), `lib/ui` (one Arabic/English strings table, screens and widgets).
- Tests: `flutter test` runs in CI (pure logic + widget tests: the first-run setup, RTL and English
  digits, the quick actions, a failed save, and layout on 320x640 / 360x780 / 412x915). The pure-Dart
  ones also run locally through the gateway script.
- The Android project is **not committed**: CI runs `flutter create --platforms=android --project-name
  cafe_manager --org com.moamen`, then `tool/ci_android.sh` injects the launcher label "Café Manager"
  and the notification permissions; the application id is **`com.moamen.cafe_manager`**.
- Builds: Actions → "Build APK" runs analyze + tests, then produces a release APK (`app-release.apk`)
  published as a **run artifact** (the run page → Artifacts → `android-apk`) for manual download —
  there are no GitHub Releases.
- Project memory and the verification evidence live in `.agent/`; the engineering method is shared in
  [Flutter-Android-Build](https://github.com/moamenessamseja-web/Flutter-Android-Build).
