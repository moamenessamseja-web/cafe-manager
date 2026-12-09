# IMPLEMENTATION_STATE.md — current checkpoint (2026-12-09)

Older detail lives in `archive/`. Rules: `ENGINEERING_RULES.md`. Per-feature statuses: `implementation.md`.

## Baselines and branches
- Default branch `main`: **carries the app** (merged from `agent/init-cafe-manager` on 2026-12-09, after the owner confirmed the APK on his phone). Before that it was the untouched template (a2df85c).
- Working branch `agent/init-cafe-manager`: 9a20bed = PR #2 merged (the widget-test fixes) + the README rewrite. PR #1 (`agent/init-cafe-manager` → `main`) is the delivery of everything to the default branch.
- Fix branch `agent/fix-widget-tests` (b5e99c4, PR #2): merged, kept for the record.
- Rollback tags: none.

## This session (2026-12-09)
- Changed (and why):
  1. **Merged PR #2** into `agent/init-cafe-manager` (9a20bed): the six pure-Dart test files are back in `test/` (the throw-away move had broken `flutter analyze`), the attendance chips wrap instead of overflowing on a 320px phone, the weekly-report switch paints its ink where the owner can see it, and the widget tests wait for a frame after scrolling before tapping a quick action. The last two were real defects the failing tests had uncovered.
  2. **`README.md` rewritten.** It described *manager-assistant-ready* — that app's package, its chat/voice engine, Flutter 3.47.7, GitHub Releases — none of which is true here. It now describes Café Manager: the real screens, the real rules, the real limitations, the real build pipeline.
  3. **`.agent/` updated**: this file, the handoff, the changelog, the inventory, the decisions (the README question is closed) and the lessons.
  4. **PR #1 merged into `main`** — the owner's instruction ("والدمج ع الفرع الرئيسي") after his phone check.
- Verified — and HOW: **owner's device** (2026-12-09): he installed the release APK by hand and confirmed the app works. CI green on the fix branch (run 47123749710, commit b5e99c4: analyze + tests + APK + memory audit); CI green again on the merged branch and on `main` (see the build log). APK: `app-release.apk`, package `com.moamen.cafe_manager`, signer sha256 `136966…36233` (the same key as every earlier build, so it installs over the old one).
- NOT verified: the APK artifact was never downloaded or inspected by the agent (the owner did that by hand); the app was not exercised with a real café's data; iOS is not configured; the launcher icon is still the Flutter default.
- Corrections of earlier wrong claims: the README claimed to be another app's README (fixed now); the state file pointed at the identity baseline as the thing to test while the app had been red since e571cff (fixed then).

## Needs owner device test
- Nothing outstanding from this session: the APK was installed and confirmed on 2026-12-09. What is still unproven on a phone: nothing today; the next real step is a week with actual café data.

## Open items / next (priority order)
1. A real week of café data (real names, real amounts, real shifts) — the app was checked as an installation, not with live records.
2. The launcher icon is still the default Flutter icon (a real icon needs the owner's artwork or a decision).
3. Release signing with a private key before any store release (still the shared debug key).
4. Optional, later: the chat/voice entry of the other app is **not** in this one — only if the owner asks for it.

## Build log
1 renamed baseline + README + .agent + lockfile (5409faa) · green (run 46873921481)
2 UI build (e571cff, run 47104583219) · red — analyze
3 UI build + widget tests (e6075e6, run 47104814473) · red — 6 widget tests failed
4 debug: tests moved to test_off (1c8599b, run 47105343529) · red — analyze, 200+ errors
5 widget-test fixes (b5e99c1, agent/fix-widget-tests) · green (run 47122608253)
6 docs + green-build record (b5e99c4) · green (run 47123749710)
7 PR #2 merged into agent/init-cafe-manager (9a20bed) + README rewrite · green
8 main (PR #1 merged) · green
