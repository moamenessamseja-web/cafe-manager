# ENGINEERING_RULES.md — how to work on Café Manager (read before coding)

Audience: any engineer or AI agent. The owner may not be a programmer: explain results in plain language, never claim what was not verified,
do not ask for routine technical decisions (decide, then report), do ask for product/identity/irreversible ones.

## 1. Definition of done — UI-only vs a real feature
A screen that looks right is NOT a feature. A feature is done only if ALL are true:
1. **Persisted** through the project's storage layer and survives restart (a test re-initialises storage and re-reads).
2. **Consumed**: something reads it (a list, a scheduler, a report). A record nobody reads is UI-only.
3. **Same pipeline for every entry point** (UI, chat, import…): they write the same records. No parallel store "for the UI".
4. **Visible** where the owner looks (lists/dashboards that should show it).
5. **Real effect** (notification really scheduled, request really sent) — assert on a fake of the platform seam, not on a status string.
6. **Honest errors**: failures are visible states; never "success" for something that did not happen.
7. **Tested**: pure-logic unit tests + a flow/widget test + a restart-persistence test; CI green.
8. **Verification level stated** (CI-green ≠ device-verified).

## 2. Reuse map — do not duplicate
| Need | Use (file) |
|---|---|
| Key-value persistence | `lib/data/storage.dart` (`KeyValueStorage`; device implementation recipe: `docs/RECIPES.md` §2) |
| Texts / Arabic-English | `lib/ui/strings.dart` (one table; getters, never `const Text(S.x)`) |
| Active language | `lib/domain/language.dart` (`AppLanguage.code`; set it BEFORE notifying listeners) |
| Native Android changes (label, permissions, notifications) | `tool/ci_android.sh` + `tool/android_label.txt` + `tool/android_features.txt` |
| Proven plugin versions, patterns, Flutter APIs to avoid | `docs/RECIPES.md` |
Before adding a model/service/screen: grep for an existing one. Extend before creating.

## 3. Stack facts (verified, with dates) — Flutter/Android
(from reading the repository files, 2026-12-02; nothing here was built from this repository yet)
- Flutter pinned to 3.47.9 in `.github/workflows/build-apk.yml`; the gateway workflow is pinned to tag v1.1.1. Change either only deliberately.
- `android/` is not committed: CI runs `flutter create --platforms=android --project-name cafe_manager --org com.moamen`, then `bash tool/ci_android.sh` (launcher label "Café Manager", optional features). applicationId = `com.moamen.cafe_manager`, fixed after the first install on the owner's phone.
- `pubspec.lock` does not exist yet; generate it with the Lockfile workflow on a feature branch (never main) and commit it.
- Debug signing key for now; release signing is a later, owner-approved step.

## 4. Data / storage rules
- No storage engine is wired yet: only the `KeyValueStorage` interface and its test double exist (template baseline).
- When added: write to storage first, notify listeners after; one JSON document with a version field; additive schema changes only (`docs/RECIPES.md` §2).
- Data lives on the device only; there is no backup yet (do not describe the app as having one).

## 5. Testing and regression
- How verification works here (local SDK? CI only? where do logs live?).
- Known test gotchas (write each as: symptom → cause → what to do). Add to `LESSONS.md` first, promote here when general.
- Every bug fixed gets a regression test. Never weaken or delete an old test to get green.
- Pre-push checklist: imports used · no name clashes · tests for the change · docs updated.

## 6. Process
- Start gate: read `README.md`, `IMPLEMENTATION_STATE.md`, `HANDOFF.md`; inspect git + latest CI; trust code over docs and fix the docs.
- Work on a branch; the default branch gets only what the owner has tested; never force-push; tag anchors before risky merges.
- After every green build update: STATE, `implementation.md`, CHANGELOG, HANDOFF. Archive, never delete.
- Final report: plain language · what changed · verified (level) · needs device test · deliberately not done · decisions needed.
- Secrets: use tokens only via transient headers; never write to files/remotes/logs; tell the owner to revoke.
- A README (or any doc) copied from another project is not a description of this one: rewrite the body to what exists here, or state plainly that it does not apply. The identity table at the top is not enough.

## 7. Owner-frozen / out of scope
(see `DECISIONS.md` — keep the list there, one source of truth)
