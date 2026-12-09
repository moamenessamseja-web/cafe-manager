# LESSONS.md — symptom → real cause → what to do (evidence-based)

Add an entry after every red build, surprise, or owner correction. Promote general lessons to `ENGINEERING_RULES.md`.
If a lesson is useful beyond this project, tell the owner it should go into the shared skill.

## L1. "flutter analyze" failed with 200+ "egp/violation/Fixture isn't defined" errors after moving the test files to `test_off/`
- Cause found (and how it was proven; say "unknown" when it is): the test files import `helpers.dart` by relative path; moved to another folder that path no longer exists, so every helper became undefined (run 47105343529, `analyze.log` first line: "Target of URI doesn't exist: 'helpers.dart'").
- What to do next time: never move a test file out of `test/` to silence it — `flutter analyze` reads the whole package, `flutter test` only reads `test/`; hide nothing, fix the failure.
- Test/guard added: none yet; the rule is in `ENGINEERING_RULES.md` §5.

## L2. A widget test tapped the wrong thing after `scrollUntilVisible`: "Bad state: No element" on the amount field
- Cause found (and how it was proven; say "unknown" when it is): `scrollUntilVisible` returns as soon as the widget exists in the tree; the scroll it performed is not rendered yet, so `tap()` used the old position and hit the bottom navigation bar (the tap warning said the offset was outside the widget; the sheet never opened).
- What to do next time: after any scroll in a widget test, `await tester.pumpAndSettle()` before tapping, or use `tester.ensureVisible()`.
- Test/guard added: the three quick-action tests in `test/widget_test.dart` now wait for the frame.

## L3. "ListTile background color or ink splashes may be invisible." on the more screen
- Cause found (and how it was proven; say "unknown" when it is): a `ListTile`/`SwitchListTile` inside `Panel` (a coloured `Container`) paints its ink on the nearest `Material` — the Scaffold's — and the panel's background then hides it; Flutter reports it as an error in debug (run 47104814473).
- What to do next time: give a `ListTile` its own `Material` (transparent is enough) when it sits inside a coloured box.
- Test/guard added: the overflow test on three phone sizes covers it (`test/widget_test.dart`).

## L4. "A RenderFlex overflowed by 1.7 pixels on the right" on a 320px phone
- Cause found (and how it was proven; say "unknown" when it is): the three attendance chips sat in a `Row`; their labels do not fit one narrow line (run 47104814473, reason "overflow on الفريق").
- What to do next time: use `Wrap` for groups of chips (the app already does it elsewhere).
- Test/guard added: the overflow test now runs on 320x640, 360x780 and 412x915.

## L5. The README described another app
- Cause found (and how it was proven; say "unknown" when it is): the brief asked for the README to be copied from manager-assistant-ready, and the copy kept *that* app's package, chat/voice engine, Flutter version and release process — the identity table at the top was treated as if it made the file about this app. The owner had to ask for the rewrite (2026-12-09).
- What to do next time: a copied README is a starting point, not a description — rewrite the body to the app that exists, or say plainly that it does not apply. The owner's bar was "even two lines": a short honest description beats a long foreign one.
- Test/guard added: a rule in `ENGINEERING_RULES.md` §6 (process); no automatic check yet.
