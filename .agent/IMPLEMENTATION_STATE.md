# IMPLEMENTATION_STATE.md — current checkpoint (2026-12-02)

Older detail lives in `archive/`. Rules: `ENGINEERING_RULES.md`. Per-feature statuses: `implementation.md`.

## Baselines and branches
- Default branch `main`: a2df85c "Initial commit" (the template copied as-is, gateway workflows pinned at v1.1.1) — never built or installed from this repository, so not device-confirmed.
- Working branch: `agent/init-cafe-manager` (identity + README + `.agent/`). Latest CI-green build: none yet (CI pending at the time of this entry). Not merged; not device-tested.
- Rollback tags: none.

## This session (2026-12-02)
- Changed (and why): ran `tool/rename_app.sh cafe_manager "Café Manager" --org com.moamen` (pubspec name, package imports in tests, launcher label; org stays com.moamen) so the repo has the identity the owner chose before any APK exists; replaced README.md (identity table + status note + the manager-assistant-ready README copied unchanged); bootstrapped `.agent/` with `init_agent.py`.
- Verified — and HOW: read the template files and the rename diff (read). Not run yet: pure-Dart tests, CI.
- NOT verified: that the renamed project builds; the launcher label "Café Manager" (non-ASCII, goes through `tool/ci_android.sh`) on a device; anything on a phone.
- Corrections of earlier wrong claims: none.

## Needs owner device test (not verifiable in CI)
1. Install the APK of the reported commit: launcher label shows "Café Manager", app opens and shows the template's hello screen.

## Open items / next (priority order)
1. Green CI on the renamed baseline, then the owner's install check.
2. Owner to say what Café Manager should do first (the copied README describes manager-assistant-ready, not this app).
3. Decide with the owner whether to translate/adapt the README sections that still describe the other app.

## Build log
(none yet)
