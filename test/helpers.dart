import 'package:cafe_manager/data/journal_store.dart';
import 'package:cafe_manager/domain/book.dart';
import 'package:cafe_manager/domain/ids.dart';
import 'dart:convert';

import 'package:cafe_manager/data/backup.dart';
import 'package:cafe_manager/domain/models.dart';
import 'package:cafe_manager/domain/sha256.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pounds to piasters.
int egp(num pounds) => (pounds * 100).round();

/// A clock the test moves by hand.
class TestClock {
  TestClock([DateTime? start]) : t = start ?? DateTime.utc(2026, 12, 1, 18, 0);
  DateTime t;
  DateTime call() => t;
  void advance(Duration d) => t = t.add(d);
}

class Fixture {
  Fixture(this.book, this.journal, this.clock);
  final CafeBook book;
  final MemoryJournalStore journal;
  final TestClock clock;
}

/// A book with a profile (two shift definitions), nothing else.
Future<Fixture> newFixture({String tag = ''}) async {
  final journal = MemoryJournalStore();
  final clock = TestClock();
  final book = await CafeBook.open(journal, ids: SequentialIdGenerator(tag), clock: clock.call);
  await book.createProfile(
    name: 'كافيه الاختبار',
    shiftDefs: const [
      ShiftDef(id: 'd1', name: 'الصباحي', startMinutes: 6 * 60, endMinutes: 14 * 60),
      ShiftDef(id: 'd2', name: 'المسائي', startMinutes: 14 * 60, endMinutes: 2 * 60),
    ],
  );
  return Fixture(book, journal, clock);
}

/// Runs [body] and returns the RuleViolation it throws (fails the test if it does not throw one).
Future<RuleViolation> violation(Future<void> Function() body) async {
  try {
    await body();
  } on RuleViolation catch (e) {
    return e;
  }
  throw 'expected a RuleViolation but nothing was thrown';
}

/// Checksum exactly as a backup computes it (to build files with a valid checksum but a broken content).
String sha256ForTest(Object snapshot) => sha256Hex(canonicalJson(snapshot));

/// Deep comparison of lists and maps by their JSON text (works the same in every test runner).
void expectSame(Object? actual, Object? expected) {
  expect(jsonEncode(actual), equals(jsonEncode(expected)));
}
