# HANDOFF.md — 60-second start (2026-12-03)

1. Read `README.md` → `ENGINEERING_RULES.md` → `IMPLEMENTATION_STATE.md`. The gateway (`Flutter-Android-Build`) rules come first: see `AGENTS.md`.
2. **Test target now:** commit `6fce5c1` on branch `agent/fix-widget-tests` (PR #2, base `agent/init-cafe-manager`) — green run 47122608253, the widget-test fixes on top of the UI build. Last owner-confirmed: none. Distrust: nothing green before it since the identity baseline 5409faa.
3. Owner's task list: (1) rename to Café Manager / cafe_manager / com.moamen.cafe_manager — done, CI green on 5409faa; (2) README copied from manager-assistant-ready — done; (3) the café screens themselves — built (e571cff + e6075e6), CI red until the widget-test fixes land; (4) device test of the APK — not done.
4. Do not: merge before the owner device-tested · change the applicationId after the first install · touch the template's workflow files or the gateway pin without a reason · claim unverified things · commit secrets (the owner pastes a GitHub token in chat; use it only as a transient header) · leave test files outside `test/` (CI only runs what is in `test/`).
5. Environment: build runs only in GitHub Actions through the gateway (`build-apk.yml`, Flutter 3.47.9 pinned); no local Flutter SDK; pure-Dart tests via the gateway script.
