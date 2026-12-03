# DECISIONS.md — owner decisions, frozen items, open questions

One source of truth for "what must not change without the owner". Date every line; quote the owner when possible.

## Decided
- 2026-12-02 — App name "Café Manager"; Flutter project name `cafe_manager`; Android Application ID `com.moamen.cafe_manager` (owner's words).
- 2026-12-02 — The repository is a full copy of Flutter-App-Template; keep the template's workflow files and gateway link ("ستحافظ ع ملف الورك فلو بتاع القالب او الجيتواي").
- 2026-12-02 — README.md is taken as a copy of manager-assistant-ready's README.

## Frozen / out of scope until the owner says so
- The applicationId (fixed after the first install on a phone).
- Release signing, store publishing (debug signing for now).

## Open decisions (need the owner; give evidence + the 1-2 smallest options)
- Whether the README text copied from manager-assistant-ready should be adapted to Café Manager (it names that app, its package, Flutter 3.47.7 and GitHub Releases; none of that is true here). Options: keep as is with the status note (current) / rewrite the sections once the features are defined.
