# ARCHITECTURE.md — current architecture (2026-12-02)

State: the template baseline, renamed. Nothing app-specific has been added yet.

## Layers
- Entry/startup: `lib/main.dart` → `lib/app.dart` (MaterialApp, right-to-left, locale follows `AppLanguage.code`).
- Models/domain: `lib/domain/language.dart` (pure Dart, no Flutter imports).
- Services: `lib/data/storage.dart` (`KeyValueStorage` interface; device implementation recipe in `docs/RECIPES.md`).
- UI: `lib/ui/strings.dart` (one strings table, Arabic/English; strings are getters: `Text(S.hello)`, never `const Text(S.hello)`).
- Config/CI: `.github/workflows/build-apk.yml` calls the gateway's reusable workflow (Flutter 3.47.9 pinned, `--org com.moamen`); `android/` is NOT committed, it is generated in CI and customised by `tool/ci_android.sh` (label from `tool/android_label.txt`, features from `tool/android_features.txt`); `.github/workflows/lockfile.yml` generates `pubspec.lock` on a feature branch.

## Known limits (honest)
- No Android project in the repo, no `pubspec.lock` yet, no device-verified behaviour from this repository.
