# implementation.md — inventory of what exists (honest statuses)

Statuses (use ONLY these, never promote without evidence): **Verified complete** · **Implemented, not yet verified** · **Partially implemented** ·
**Not started** · **Blocked** · **Deferred by product decision**.
Evidence levels: *read* < *sanity* < *CI* < *artifact inspected* < *owner's device*. "Verified complete" needs the owner's device for anything user-facing.

## 1. Identity and project setup
| Item | Status | Notes (evidence, build, limits) |
|---|---|---|
| App identity (cafe_manager / com.moamen.cafe_manager / "Café Manager") | Verified complete | rename script run, diff read; CI green on 5409faa, annotation shows package=com.moamen.cafe_manager; the owner installed the APK and saw the app (2026-12-09) |
| README.md (describes Café Manager) | Implemented, not yet verified | rewritten 2026-12-09: the real screens, rules, limitations and build pipeline; the copied manager-assistant-ready text is gone (read + CI green; the owner has not read it yet) |
| `.agent/` memory | Implemented, not yet verified | audit script 0 errors locally; CI "Agent memory audit" success on 5409faa and on every build since |
| CI workflow (template's `build-apk.yml`, gateway v1.1.1) | Verified complete | unchanged from the template; builds green since b5e99c1 (run 47122608253, 47123749710) and on `main` after the merge |

## 2. App features
| Item | Status | Notes (evidence, build, limits) |
|---|---|---|
| Domain model (money, shifts, day closing, journal, reports, backup) | Verified complete | built in 1309b18; pure-Dart tests green in CI; the owner installed the app and confirmed it (2026-12-09) |
| Café Manager screens (today, accounts, team, shortages, reports, backup, identity) | Verified complete | built in e571cff + e6075e6; the 6 widget-test failures fixed in `agent/fix-widget-tests` (CI green on 6fce5c1); confirmed by the owner on his phone (2026-12-09) |
| Attendance chips on a small phone | Verified complete | `Wrap` instead of `Row`; the 1.7px overflow on 320x640 was real (run 47104814473) and is gone |
| Weekly-report switch (المزيد) | Verified complete | own transparent Material so the ink is visible; Flutter's "ink may be invisible" error (run 47104814473) is gone |
| Quick actions (بيع نقدي / مصروف …) on the today screen | Verified complete | the widget test could not reach the button before the scroll fix; a human scrolls, the test now waits for the frame |
| Launcher icon | Not started | still the default Flutter icon (`android/` is generated in CI; only the label and the notification permissions are injected) |
| Release signing with a private key | Deferred by product decision | the shared debug key is fine for testing; needed before any store release |

## Verification log
| Build | Commit | CI | Device |
|---|---|---|---|
| 1 | 5409faa | green (Build APK + memory audit) | not tested |
| 2 | e571cff | red (analyze) | not tested |
| 3 | e6075e6 | red (6 widget tests failed) | not tested |
| 4 | 1c8599b | red (analyze: tests moved out of `test/`) | not tested |
| 5 | 6fce5c1 / b5e99c4 | green (run 47122608253 / 47123749710) | installed and confirmed by the owner, 2026-12-09 |
| 6 | 9a20bed + README, then `main` | green | same APK (same signer fingerprint) |
