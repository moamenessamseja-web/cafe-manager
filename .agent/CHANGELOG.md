# Changelog (completed work only — never plans)

## 2026-12-03
- Branch `agent/fix-widget-tests` (from the throw-away `agent/debug-widget-tests`) — the six pure-Dart test files moved back from `test_off/` to `test/` (analyze was failing with 200+ errors and no test ran: run 47105343529); the attendance chips wrap instead of overflowing on a 320px phone; the weekly-report switch paints its ink where the owner can see it; the widget tests wait for a frame after scrolling before tapping a quick action (run 47104814473: 6 widget tests failed) · CI green on 6fce5c1 (run 47122608253): analyze, tests, APK (app-release.apk, 53 MB) · not device-tested.
- Red builds: run 47104583219 (analyze), run 47104814473 (6 widget tests), run 47105343529 (analyze, 200+ errors after the throw-away move).

## 2026-12-02
- Branch `agent/init-cafe-manager` — renamed app_template → cafe_manager, launcher label "Café Manager", applicationId com.moamen.cafe_manager (unchanged org); new README (identity + copy of manager-assistant-ready README); `.agent/` bootstrapped and filled · `pubspec.lock` committed by the Lockfile workflow (5409faa). CI: green on 5409faa (Build APK + memory audit) · not device-tested.
- Red builds: none.
