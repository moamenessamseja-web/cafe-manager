# implementation.md — inventory of what exists (honest statuses)

Statuses (use ONLY these, never promote without evidence): **Verified complete** · **Implemented, not yet verified** · **Partially implemented** ·
**Not started** · **Blocked** · **Deferred by product decision**.
Evidence levels: *read* < *sanity* < *CI* < *artifact inspected* < *owner's device*. "Verified complete" needs the owner's device for anything user-facing.

## 1. Identity and project setup
| Item | Status | Notes (evidence, build, limits) |
|---|---|---|
| App identity (cafe_manager / com.moamen.cafe_manager / "Café Manager") | Implemented, not yet verified | rename script run, diff read; CI green on 5409faa, annotation shows package=com.moamen.cafe_manager; not on a device |
| README.md (identity table + copy of manager-assistant-ready README) | Implemented, not yet verified | read only (CI memory audit green); the copied part describes another app and its link README_AR.md does not exist here |
| `.agent/` memory | Implemented, not yet verified | audit script 0 errors locally; CI "Agent memory audit" success on 5409faa |
| CI workflow (template's `build-apk.yml`, gateway v1.1.1) | Implemented, not yet verified | unchanged from the template; first green build of this repository: run 46873921481 |

## 2. App features
| Item | Status | Notes (evidence, build, limits) |
|---|---|---|
| Domain model (money, shifts, day closing, journal, reports, backup) | Implemented, not yet verified | built in 1309b18, pure-Dart tests green in CI (run 46874533703 and later); never run on a device |
| Café Manager screens (today, shifts, closing, accounts, team, shortages, reports, backup, identity) | Implemented, not yet verified | built in e571cff + e6075e6; 66 tests passed / 6 widget tests failed in run 47104814473; the six failures are fixed in `agent/fix-widget-tests` (CI green on 6fce5c1, run 47122608253) |
| Attendance chips on a small phone | Implemented, not yet verified | `Wrap` instead of `Row` (`agent/fix-widget-tests`); the 1.7px overflow on 320x640 was real (run 47104814473) |
| Weekly-report switch (المزيد) | Implemented, not yet verified | own transparent Material so the ink is visible (`agent/fix-widget-tests`); Flutter reported the invisible-ink error (run 47104814473) |
| Quick actions (بيع نقدي / مصروف …) on the today screen | Implemented, not yet verified | the widget test could not reach the button before the scroll fix (`agent/fix-widget-tests`); a human scrolls, the test did not |

## Verification log
| Build | Commit | CI | Device |
|---|---|---|---|
| 1 | 5409faa | green (Build APK + memory audit) | not tested |
| 2 | e571cff | red (analyze) | not tested |
| 3 | e6075e6 | red (6 widget tests failed) | not tested |
| 4 | 1c8599b | red (analyze: tests moved out of `test/`) | not tested |
| 5 | 6fce5c1 (agent/fix-widget-tests) | green (run 47122608253: analyze + tests + APK + memory audit) | not tested |
