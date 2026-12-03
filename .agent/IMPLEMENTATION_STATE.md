# IMPLEMENTATION_STATE.md — current checkpoint (2026-12-03)

Older detail lives in `archive/`. Rules: `ENGINEERING_RULES.md`. Per-feature statuses: `implementation.md`.

## Baselines and branches
- Default branch `main`: a2df85c "Initial commit" (the template copied as-is, gateway workflows pinned at v1.1.1) — never built or installed from this repository, so not device-confirmed.
- Main working branch: `agent/init-cafe-manager`, PR #1 (open, base `main`). Identity baseline 5409faa is CI-green (run 46873921481); the UI build on top of it (e571cff + e6075e6) is red — see the build log. Not merged; not device-tested.
- This branch: `agent/fix-widget-tests` (branched from the throw-away `agent/debug-widget-tests`), PR #2 (base `agent/init-cafe-manager`). It undoes the throw-away move and fixes the six failing widget tests.
- Rollback tags: none.

## This session (2026-12-03)
- Changed (and why):
  1. `test/` — the six pure-Dart test files are back from `test_off/`. The debug move left `import 'helpers.dart'` pointing at a file that does not exist in that folder, so `flutter analyze` failed with 200+ errors (egp / violation / Fixture undefined) and no test ran at all (run 47105343529, step "Analyze"). Back where `flutter test` looks for them: analyze is clean and CI runs the whole suite again.
  2. `lib/ui/team_screen.dart` — the three attendance chips use `Wrap` instead of `Row`: on a 320x640 phone the row overflowed by 1.7 pixels ("A RenderFlex overflowed by 1.7 pixels on the right", reason "overflow on الفريق", run 47104814473).
  3. `lib/ui/more_screen.dart` — the weekly-report switch gets its own transparent `Material`: inside the Panel's coloured box its ink was painted on the panel background and stayed invisible, and Flutter reported "ListTile background color or ink splashes may be invisible" (reason "overflow on المزيد", run 47104814473).
  4. `test/widget_test.dart` — after `scrollUntilVisible` the test now waits for a frame before tapping the quick action: the scroll was not rendered yet, so the tap used the old position, landed on the bottom navigation bar, and the test died with "Bad state: No element" on the amount field.
- Verified — and HOW: read the failing CI logs of run 47104814473 (`ci-logs/analyze.log`, `ci-logs/test.log`) and the sources of every failure; local bracket-balance sanity (`dart_sanity.py`) on the changed files; **CI green on 6fce5c1** (run 47122608253, PR #2): Analyze, Test, Build APK and the memory audit all succeeded; the APK is `app-release.apk` (53 MB, artifact `android-apk`), package `com.moamen.cafe_manager`, signer sha256 `136966…36233` (same as the earlier builds, so it installs over the old one).
- NOT verified: nothing was compiled or executed locally (no Flutter/Dart SDK in the sandbox — CI is the only compiler); the APK was neither downloaded nor inspected; nothing on a device.
- Corrections of earlier wrong claims: `implementation.md` said the café features were "Not started" — they were built in e571cff and e6075e6; the file was stale and is corrected now. The state file also still pointed at the identity baseline as the thing to test; the UI build has been red since e571cff.

## Needs owner device test (not verifiable in CI)
1. Install the APK of the reported commit: the launcher label shows "Café Manager", the app opens on the today screen.
2. The quick actions (بيع نقدي / مصروف …) save a transaction from the phone, and the attendance chips fit on a small phone.

## Open items / next (priority order)
1. Merge `agent/fix-widget-tests` into `agent/init-cafe-manager` (PR #2), then let PR #1 build again so the whole app is CI-green.
2. Owner to install the APK of that build and confirm the label and the screens.
3. Decide with the owner whether the README sections copied from manager-assistant-ready should be rewritten for Café Manager.

## Build log
1 renamed baseline + README + .agent + lockfile (5409faa) · green (run 46873921481)
2 UI build (e571cff, run 47104583219) · red — analyze
3 UI build + widget tests (e6075e6, run 47104814473) · red — 6 widget tests failed
4 debug: tests moved to test_off (1c8599b, run 47105343529) · red — analyze, 200+ errors
5 widget-test fixes (agent/fix-widget-tests, 6fce5c1) · green (run 47122608253)
