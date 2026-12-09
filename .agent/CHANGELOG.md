# Changelog (completed work only — never plans)

## 2026-12-09
- PR #2 merged into `agent/init-cafe-manager` (9a20bed) and PR #1 merged into `main`: the six pure-Dart test files are back in `test/`; the attendance chips wrap instead of overflowing on a 320px phone; the weekly-report switch paints its ink where the owner can see it; the widget tests wait for a frame after scrolling (run 47123749710 green).
- `README.md` rewritten: it described manager-assistant-ready (its package, its chat/voice engine, Flutter 3.47.7, GitHub Releases) — it now describes Café Manager: the real screens, the real rules, the real limitations, the real build pipeline.
- `.agent/` updated: the README question is closed in `DECISIONS.md`, the inventory and the changelog record the merges and the phone check, and two lessons were added.
- The owner installed the release APK by hand and confirmed the app works (device level, 2026-12-09).
- Red builds: none in this session.

## 2026-12-03
- Branch `agent/fix-widget-tests` (from the throw-away `agent/debug-widget-tests`) — the six pure-Dart test files moved back from `test_off/` to `test/` (analyze was failing with 200+ errors and no test ran: run 47105343529); the attendance chips wrap instead of overflowing on a 320px phone; the weekly-report switch paints its ink where the owner can see it; the widget tests wait for a frame after scrolling before tapping a quick action (run 47104814473: 6 widget tests failed) · CI green on 6fce5c1 (run 47122608253): analyze, tests, APK (app-release.apk, 53 MB) · not device-tested.
- Red builds: run 47104583219 (analyze), run 47104814473 (6 widget tests), run 47105343529 (analyze, 200+ errors after the throw-away move).

## 2026-12-02
- Branch `agent/init-cafe-manager` — renamed app_template → cafe_manager, launcher label "Café Manager", applicationId com.moamen.cafe_manager (unchanged org); new README (identity + copy of manager-assistant-ready README); `.agent/` bootstrapped and filled · `pubspec.lock` committed by the Lockfile workflow (5409faa). CI: green on 5409faa (Build APK + memory audit) · not device-tested.
- Red builds: none.
