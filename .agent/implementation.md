# implementation.md — inventory of what exists (honest statuses)

Statuses (use ONLY these, never promote without evidence): **Verified complete** · **Implemented, not yet verified** · **Partially implemented** ·
**Not started** · **Blocked** · **Deferred by product decision**.
Evidence levels: *read* < *sanity* < *CI* < *artifact inspected* < *owner's device*. "Verified complete" needs the owner's device for anything user-facing.

## 1. Identity and project setup
| Item | Status | Notes (evidence, build, limits) |
|---|---|---|
| App identity (cafe_manager / com.moamen.cafe_manager / "Café Manager") | Implemented, not yet verified | rename script run, diff read; no build yet |
| README.md (identity table + copy of manager-assistant-ready README) | Implemented, not yet verified | read only; the copied part describes another app and its link README_AR.md does not exist here |
| `.agent/` memory | Implemented, not yet verified | audit pending |
| CI workflow (template's `build-apk.yml`, gateway v1.1.1) | Implemented, not yet verified | unchanged from the template |

## 2. App features
| Item | Status | Notes (evidence, build, limits) |
|---|---|---|
| Template baseline app (hello screen, Arabic/English strings, storage interface) | Implemented, not yet verified | inherited from the template; not run from this repo |
| Café features (employees, suppliers, receivables, reminders, daily follow-up as described in the copied README) | Not started | the owner has not yet asked for them here |

## Verification log
| Build | Commit | CI | Device |
|---|---|---|---|
