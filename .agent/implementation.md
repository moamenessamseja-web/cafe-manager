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
| Template baseline app (hello screen, Arabic/English strings, storage interface) | Implemented, not yet verified | inherited from the template; analyze + tests ran green in CI; not run on a device from this repo |
| Café features (employees, suppliers, receivables, reminders, daily follow-up as described in the copied README) | Not started | the owner has not yet asked for them here |

## Verification log
| Build | Commit | CI | Device |
|---|---|---|---|
| 1 | 5409faa | green (Build APK + memory audit) | not tested |
