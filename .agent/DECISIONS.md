# DECISIONS.md — owner decisions, frozen items, open questions

One source of truth for "what must not change without the owner". Date every line; quote the owner when possible.

## Decided
- 2026-12-02 — App name "Café Manager"; Flutter project name `cafe_manager`; Android Application ID `com.moamen.cafe_manager` (owner's words).
- 2026-12-02 — The repository is a full copy of Flutter-App-Template; keep the template's workflow files and gateway link ("ستحافظ ع ملف الورك فلو بتاع القالب او الجيتواي").
- 2026-12-02 — README.md is taken as a copy of manager-assistant-ready's README (superseded on 2026-12-09, see below).
- 2026-12-09 — The README describes Café Manager itself (owner's words: "تغيير الريدمي، ليصف كافيه مانجير حتي لو بسطرين"). The manager-assistant-ready text was removed on 2026-12-09; this closes the open question of 2026-12-02.
- 2026-12-09 — Merging into `main` is authorised after the owner's phone check (owner's words: "نزلت (apk) مانيوال وكله فل", plus "والدمج ع الفرع الرئييسي").

## Frozen / out of scope until the owner says so
- The applicationId (fixed after the first install on a phone).
- Release signing, store publishing (debug signing for now).

## Open decisions (need the owner; give evidence + the 1-2 smallest options)
- The launcher icon is still the default Flutter icon (`android/` is generated in CI; only the label and the notification permissions are injected). Options: keep it for now / the owner supplies the artwork and the agent injects it in CI (needs a new feature in `tool/ci_android.sh`).
- Release signing with a private key before any store release (the shared debug key is fine for testing).
- Optional, later: the chat/voice entry of the other app is **not** in this one — only if the owner asks for it.
