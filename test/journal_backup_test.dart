import 'dart:convert';
import 'dart:io';

import 'package:cafe_manager/data/backup.dart';
import 'package:cafe_manager/data/journal_store.dart';
import 'package:cafe_manager/domain/book.dart';
import 'package:cafe_manager/domain/ids.dart';
import 'package:cafe_manager/domain/models.dart';
import 'package:cafe_manager/domain/reports.dart';
import 'package:cafe_manager/domain/store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Future<Fixture> busyFixture() async {
  final f = await newFixture();
  final ali = await f.book.addEmployee(name: 'علي');
  final hassan = await f.book.addParty(kind: PartyKind.customer, name: 'حسن');
  final mahmoud = await f.book.addParty(kind: PartyKind.supplier, name: 'محمود');
  await f.book.addShortage(name: 'بن', quantity: 2.5, unit: 'كجم', supplierId: mahmoud.id);
  final day = await f.book.openDay(openingCash: egp(1000), custodianId: ali.id);
  final s = await f.book.openShift(defId: 'd1', openingCash: egp(1000));
  await f.book.markAttendance(employeeId: ali.id, status: AttendanceStatus.present, shiftId: s.id);
  await f.book.recordTx(type: TxType.cashSale, amount: egp(800), shiftId: s.id);
  await f.book.recordTx(type: TxType.creditSale, amount: egp(300), partyId: hassan.id, shiftId: s.id);
  await f.book.recordTx(type: TxType.supplierDelivery, amount: egp(2000), partyId: mahmoud.id, shiftId: s.id, note: 'بضاعة');
  await f.book.recordTx(type: TxType.advanceGiven, amount: egp(100), employeeId: ali.id);
  await f.book.closeShift(s.id, countedCash: egp(1800));
  await f.book.closeDay(day.id, countedCash: egp(1700));
  return f;
}

void main() {
  group('journal: write first, apply after', () {
    test('a failed write changes nothing and the app can continue', () async {
      final f = await newFixture();
      await f.book.openDay(openingCash: 0);
      final before = f.book.data.txs.length;
      f.journal.failNextAppend = true;
      var failed = false;
      try {
        await f.book.recordTx(type: TxType.cashSale, amount: 100);
      } catch (_) {
        failed = true;
      }
      expect(failed, isTrue);
      expect(f.book.data.txs.length, equals(before));
      final ok = await f.book.recordTx(type: TxType.cashSale, amount: 100);
      expect(f.book.data.txs.containsKey(ok.id), isTrue);
    });

    test('reopening the app (replaying the journal) gives exactly the same book', () async {
      final f = await busyFixture();
      final again = await CafeBook.open(f.journal, ids: SequentialIdGenerator());
      expect(canonicalJson(again.data.snapshot()), equals(canonicalJson(f.book.data.snapshot())));
      expect(Totals.of(again.data.activeTxs).cash.netCash, equals(Totals.of(f.book.data.activeTxs).cash.netCash));
    });

    test('numbers can be rebuilt from the records alone', () async {
      final f = await busyFixture();
      final summary = ClosingSummary.fromJson(f.book.data.closings.values.firstWhere((c) => c.kind == ClosingKind.day).summary);
      final rebuilt = Totals.of(f.book.data.txs.values.where((t) => t.dayId == summary.refId));
      expect(rebuilt.cash.netCash, equals(summary.totals.cash.netCash));
      expect(rebuilt.salesTotal, equals(summary.totals.salesTotal));
    });

    test('a half-written LAST line (power cut) is ignored, everything before it survives', () async {
      final f = await busyFixture();
      final lines = await f.journal.readLines();
      final torn = [...lines, lines.last.substring(0, lines.last.length ~/ 2)];
      final loaded = CafeData.fromJournal(torn);
      expect(loaded.droppedTornTail, isTrue);
      expect(loaded.txs.length, equals(f.book.data.txs.length));
    });

    test('a damaged line in the MIDDLE is reported, not silently skipped', () async {
      final f = await busyFixture();
      final lines = await f.journal.readLines();
      final bad = [...lines];
      bad[2] = '{not json';
      var corrupt = false;
      try {
        CafeData.fromJournal(bad);
      } on CorruptJournal {
        corrupt = true;
      }
      expect(corrupt, isTrue);
    });

    test('FileJournalStore appends lines and replaces atomically', () async {
      final dir = await Directory.systemTemp.createTemp('cafe_journal_');
      try {
        final store = FileJournalStore('${dir.path}/book.jsonl');
        expect((await store.readLines()).isEmpty, isTrue);
        await store.appendLine('{"a":1}');
        await store.appendLine('{"a":2}');
        expectSame(await store.readLines(), ['{"a":1}', '{"a":2}']);
        await store.replaceAll(['{"b":1}']);
        expectSame(await store.readLines(), ['{"b":1}']);
        expect(File('${dir.path}/book.jsonl.tmp').existsSync(), isFalse);
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('a fresh store has no records at all: the app never invents demo data', () async {
      final book = await CafeBook.open(MemoryJournalStore(), ids: SequentialIdGenerator());
      expect(book.data.recordCount, equals(0));
      expect(book.data.profile, isNull);
    });
  });

  group('backup and restore', () {
    test('export then restore on ANOTHER device gives identical balances and record counts', () async {
      final f = await busyFixture();
      final text = exportBackup(f.book.data, createdAt: f.clock.t);

      final other = await CafeBook.open(MemoryJournalStore(), ids: SequentialIdGenerator('x'), clock: f.clock.call);
      final result = await restoreBackup(other, text);
      expect(result.autoBackupText, isNull); // nothing was replaced
      expectSame(other.data.counts(), f.book.data.counts());
      expect(canonicalJson(other.data.snapshot()), equals(canonicalJson(f.book.data.snapshot())));
      final a = Balances.of(f.book.data.activeTxs), b = Balances.of(other.data.activeTxs);
      expect(b.customersTotal, equals(a.customersTotal));
      expect(b.suppliersTotal, equals(a.suppliersTotal));
      expect(b.advancesTotal, equals(a.advancesTotal));
      expect(other.data.profile!.businessId, equals(f.book.data.profile!.businessId));

      // and the restored device keeps working and keeps its history after a restart
      final reopened = await CafeBook.open(other.journal, ids: SequentialIdGenerator('y'));
      expectSame(reopened.data.counts(), f.book.data.counts());
    });

    test('the backup carries schema version, creation date, identity and all kinds of records', () async {
      final f = await busyFixture();
      final parsed = parseBackup(exportBackup(f.book.data, createdAt: f.clock.t));
      expect(parsed.info.schemaVersion, equals(kSchemaVersion));
      expect(parsed.info.createdAt, equals(f.clock.t));
      expect(parsed.info.businessName, equals('كافيه الاختبار'));
      for (final c in [Col.profile, Col.employee, Col.party, Col.shortage, Col.tx, Col.attendance, Col.day, Col.shift, Col.closing]) {
        expect(parsed.info.counts[c]!, greaterThan(0));
      }
    });

    test('a damaged or edited file is refused and the current data stays untouched', () async {
      final f = await busyFixture();
      final text = exportBackup(f.book.data, createdAt: f.clock.t);
      final target = await busyFixture();
      final before = canonicalJson(target.book.data.snapshot());

      Future<String> codeOf(String t) async {
        try {
          await restoreBackup(target.book, t, saveAutoBackup: (n, c) async {});
        } on BackupException catch (e) {
          return e.code;
        }
        return 'accepted';
      }

      expect(await codeOf('not a backup'), equals('notJson'));
      expect(await codeOf('{"a":1}'), equals('notBackup'));
      expect(await codeOf(text.substring(0, text.length ~/ 2)), equals('notJson'));
      // change one amount inside the file: the checksum no longer matches
      final tampered = text.replaceFirst('"amount":80000', '"amount":90000');
      expect(tampered == text, isFalse);
      expect(await codeOf(tampered), equals('checksum'));
      // a newer schema version
      final newer = jsonEncode({...(jsonDecode(text) as Map), 'schemaVersion': kSchemaVersion + 1});
      expect(await codeOf(newer), equals('incompatible'));
      expect(canonicalJson(target.book.data.snapshot()), equals(before));
    });

    test('a file with a consistent checksum but a broken link between records is refused', () async {
      final f = await busyFixture();
      final snap = f.book.data.snapshot();
      final txId = snap[Col.tx]!.keys.first;
      snap[Col.tx]![txId] = {...snap[Col.tx]![txId]!, 'dayId': 'day-that-does-not-exist'};
      final text = jsonEncode({
        'format': kBackupFormat,
        'schemaVersion': kSchemaVersion,
        'createdAt': f.clock.t.toIso8601String(),
        'appVersion': '1',
        'businessId': f.book.data.profile!.businessId,
        'businessName': 'x',
        'counts': {for (final e in snap.entries) e.key: e.value.length},
        'data': snap,
        'checksum': sha256ForTest(snap),
      });
      var code = '';
      try {
        parseBackup(text);
      } on BackupException catch (e) {
        code = e.code;
      }
      expect(code, equals('corrupt'));
    });

    test('restoring over existing data first saves an automatic backup of it, then replaces', () async {
      final source = await busyFixture();
      final text = exportBackup(source.book.data, createdAt: source.clock.t);

      final target = await newFixture(tag: 'z'); // a different generator -> a different businessId
      await target.book.addEmployee(name: 'موظف قديم');
      final saved = <String, String>{};
      // a different business needs an explicit confirmation
      var code = '';
      try {
        await restoreBackup(target.book, text, saveAutoBackup: (n, c) async => saved[n] = c);
      } on BackupException catch (e) {
        code = e.code;
      }
      expect(code, equals('differentBusiness'));
      expect(saved.isEmpty, isTrue);
      expect(target.book.data.employees.length, equals(1));

      final r = await restoreBackup(target.book, text,
          allowDifferentBusiness: true, saveAutoBackup: (n, c) async => saved[n] = c);
      expect(saved.length, equals(1));
      expect(saved.keys.first.startsWith('cafe-manager-backup-'), isTrue);
      expect(r.autoBackupText, equals(saved.values.first));
      // the automatic backup is itself a valid backup of the OLD data
      expect(parseBackup(saved.values.first).data.employees.values.first.name, equals('موظف قديم'));
      // and the book now equals the source: nothing of the old business remains mixed in
      expect(canonicalJson(target.book.data.snapshot()), equals(canonicalJson(source.book.data.snapshot())));
    });

    test('if the automatic backup cannot be saved, nothing is replaced', () async {
      final source = await busyFixture();
      final text = exportBackup(source.book.data, createdAt: source.clock.t);
      final target = await busyFixture();
      final before = canonicalJson(target.book.data.snapshot());
      var code = '';
      try {
        await restoreBackup(target.book, text, saveAutoBackup: (n, c) async => throw 'disk full');
      } on BackupException catch (e) {
        code = e.code;
      }
      expect(code, equals('autoBackupFailed'));
      expect(canonicalJson(target.book.data.snapshot()), equals(before));
      var code2 = '';
      try {
        await restoreBackup(target.book, text); // no way to back up the current data
      } on BackupException catch (e) {
        code2 = e.code;
      }
      expect(code2, equals('noAutoBackup'));
    });

    test('same business: restore replaces (never merges) so no record is duplicated', () async {
      final f = await busyFixture();
      final text = exportBackup(f.book.data, createdAt: f.clock.t);
      // more work after the backup
      await f.book.openDay(openingCash: 0);
      await f.book.recordTx(type: TxType.cashSale, amount: egp(5));
      final txBefore = f.book.data.txs.length;
      await restoreBackup(f.book, text, saveAutoBackup: (n, c) async {});
      expect(f.book.data.txs.length, equals(txBefore - 1));
      expect(f.book.data.openDay, isNull);
    });

    test('export refuses when there is no business yet', () {
      var code = '';
      try {
        exportBackup(CafeData(), createdAt: DateTime.utc(2026));
      } on BackupException catch (e) {
        code = e.code;
      }
      expect(code, equals('noProfile'));
    });
  });
}
