# HANDOFF.md — 60-second start (2026-12-02)

1. Read `README.md` → `ENGINEERING_RULES.md` → `IMPLEMENTATION_STATE.md`. The gateway (`Flutter-Android-Build`) rules come first: see `AGENTS.md`.
2. **Test target now:** the head commit of PR from `agent/init-cafe-manager` (CI-green code commit: 5409faa; a later docs-only commit on the same branch may be the head, check the PR). Last owner-confirmed: none. Distrust: nothing yet.
3. Owner's task list: (1) rename to Café Manager / cafe_manager / com.moamen.cafe_manager — done on the branch, CI green; (2) README copied from manager-assistant-ready — done on the branch; (3) features — not started, waiting for the owner.
4. Do not: merge before the owner device-tested · change the applicationId after the first install · touch the template's workflow files or the gateway pin without a reason · claim unverified things · commit secrets (the owner pastes a GitHub token in chat; use it only as a transient header).
5. Environment: build runs only in GitHub Actions through the gateway (`build-apk.yml`, Flutter 3.47.9 pinned); no local Flutter SDK; pure-Dart tests via the gateway script.
