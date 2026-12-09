import 'package:cafe_manager/domain/models.dart';
import 'package:cafe_manager/domain/reports.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late Fixture f;
  late Employee ali;
  late Employee sara;
  late Party hassan;
  late Party mahmoud;

  Future<void> setUpBook() async {
    f = await newFixture();
    ali = await f.book.addEmployee(name: 'علي', role: 'كاشير');
    sara = await f.book.addEmployee(name: 'سارة', role: 'ويتر');
    hassan = await f.book.addParty(kind: PartyKind.customer, name: 'حسن');
    mahmoud = await f.book.addParty(kind: PartyKind.supplier, name: 'محمود');
  }

  test('SCENARIO of the brief: open day, staff, advance, credit supply, payment, sales, collection, expense, '
      'close shift 1, run shift 2, close shift 2, close day, review: every number matches the records, no double counting',
      () async {
    await setUpBook();
    await f.book.openDay(openingCash: egp(1000), custodianId: ali.id);
    await f.book.markAttendance(employeeId: ali.id, status: AttendanceStatus.present);
    await f.book.markAttendance(employeeId: sara.id, status: AttendanceStatus.absent);

    final s1 = await f.book.openShift(defId: 'd1', openingCash: egp(1000), custodianId: ali.id, participantIds: [ali.id]);
    await f.book.recordTx(type: TxType.advanceGiven, amount: egp(100), employeeId: ali.id, shiftId: s1.id);
    await f.book.recordTx(type: TxType.supplierDelivery, amount: egp(2000), partyId: mahmoud.id, shiftId: s1.id);
    await f.book.recordTx(type: TxType.supplierPayment, amount: egp(500), partyId: mahmoud.id, shiftId: s1.id);
    await f.book.recordTx(type: TxType.cashSale, amount: egp(800), shiftId: s1.id);
    await f.book.recordTx(type: TxType.creditSale, amount: egp(300), partyId: hassan.id, shiftId: s1.id);
    await f.book.recordTx(type: TxType.customerCollection, amount: egp(200), partyId: hassan.id, shiftId: s1.id);
    await f.book.recordTx(type: TxType.expense, amount: egp(100), category: 'غاز', shiftId: s1.id);

    // shift 1: 1000 + 800 + 200 - 100 - 500 - 100 = 1300 expected; the drawer has 1290
    final c1 = await f.book.closeShift(s1.id, countedCash: egp(1290));
    expect(c1.expectedCash, equals(egp(1300)));
    expect(c1.difference, equals(-egp(10)));
    expect(f.book.data.shifts[s1.id]!.isOpen, isFalse);

    f.clock.advance(const Duration(hours: 6));
    final s2 = await f.book.openShift(defId: 'd2', openingCash: egp(1290), custodianId: sara.id);
    await f.book.recordTx(type: TxType.cashSale, amount: egp(400), shiftId: s2.id);
    await f.book.recordTx(type: TxType.advanceRepaid, amount: egp(50), employeeId: ali.id, shiftId: s2.id);
    // not linked to any shift
    await f.book.recordTx(type: TxType.otherCashIn, amount: egp(20));

    final c2 = await f.book.closeShift(s2.id, countedCash: egp(1740));
    expect(c2.expectedCash, equals(egp(1740)));
    expect(c2.difference, equals(0));

    final day = f.book.data.openDay!;
    final summary = await f.book.closeDay(day.id, countedCash: egp(1760));

    final t = summary.totals;
    expect(t.cash.cashSales, equals(egp(1200)));
    expect(t.creditSales, equals(egp(300)));
    expect(t.salesTotal, equals(egp(1500)));
    expect(t.cash.customerCollections, equals(egp(200)));
    expect(t.cash.otherCashIn, equals(egp(20)));
    expect(t.cash.advancesRepaid, equals(egp(50)));
    expect(t.cash.cashIn, equals(egp(1470)));
    expect(t.cash.supplierPayments, equals(egp(500)));
    expect(t.cash.advancesGiven, equals(egp(100)));
    expect(t.cash.expenses, equals(egp(100)));
    expect(t.cash.cashOut, equals(egp(700)));
    expect(t.cash.netCash, equals(egp(770)));
    expect(t.supplierDeliveries, equals(egp(2000)));

    expect(summary.openingCash, equals(egp(1000)));
    expect(summary.expectedCash, equals(egp(1770)));
    expect(summary.countedCash, equals(egp(1760)));
    expect(summary.difference, equals(-egp(10))); // exactly the shift 1 shortage

    // balances: supplier 2000-500, customer 300-200, advance 100-50
    expect(summary.suppliersBalance, equals(egp(1500)));
    expect(summary.customersBalance, equals(egp(100)));
    expect(summary.advancesBalance, equals(egp(50)));

    // shifts + unassigned = the day, each transaction counted once
    expect(summary.shiftLines.length, equals(2));
    final sumShifts = summary.shiftLines.fold<int>(0, (a, l) => a + l.netCash);
    expect(sumShifts + summary.unassignedNetCash, equals(t.cash.netCash));
    expect(summary.unassignedNetCash, equals(egp(20)));
    expectSame(summary.handoffGaps, [0, 0]);

    // the closing record keeps the ids of the transactions behind the numbers
    final rec = f.book.data.activeClosing(ClosingKind.day, day.id)!;
    expect(rec.txIds.length, equals(f.book.data.activeTxs.length));
    expect(rec.txIds.toSet().length, equals(rec.txIds.length));
    expect(ClosingSummary.fromJson(rec.summary).expectedCash, equals(egp(1770)));
    expect(f.book.data.openDay, isNull);
  });

  test('closing a shift does not close the day, and the day cannot close while a shift is open', () async {
    await setUpBook();
    final day = await f.book.openDay(openingCash: egp(500));
    final s = await f.book.openShift(name: 'شيفت خاص', openingCash: egp(500));
    expect((await violation(() => f.book.closeDay(day.id, countedCash: egp(500)))).code, equals('shiftStillOpen'));
    await f.book.closeShift(s.id, countedCash: egp(500));
    expect(f.book.data.days[day.id]!.isOpen, isTrue);
    await f.book.closeDay(day.id, countedCash: egp(500));
    expect(f.book.data.days[day.id]!.isOpen, isFalse);
  });

  test('a day with no shifts at all can still be closed (not every café uses shifts)', () async {
    await setUpBook();
    final day = await f.book.openDay(openingCash: egp(200));
    await f.book.recordTx(type: TxType.cashSale, amount: egp(300));
    final s = await f.book.closeDay(day.id, countedCash: egp(500));
    expect(s.expectedCash, equals(egp(500)));
    expect(s.difference, equals(0));
    expect(s.unassignedNetCash, equals(egp(300)));
  });

  test('the day can cross midnight: it ends when the owner closes it, not at 00:00', () async {
    await setUpBook();
    f.clock.t = DateTime.utc(2026, 12, 1, 20, 0);
    final day = await f.book.openDay(openingCash: egp(100));
    await f.book.recordTx(type: TxType.cashSale, amount: egp(50));
    f.clock.t = DateTime.utc(2026, 12, 2, 3, 0); // after midnight
    await f.book.recordTx(type: TxType.cashSale, amount: egp(70));
    final s = await f.book.closeDay(day.id, countedCash: egp(220));
    expect(s.totals.cash.cashSales, equals(egp(120)));
    expect(f.book.data.openDay, isNull);
  });

  test('only one day can be open at a time', () async {
    await setUpBook();
    await f.book.openDay(openingCash: 0);
    expect((await violation(() => f.book.openDay(openingCash: 0))).code, equals('dayAlreadyOpen'));
  });

  test('shift handoff gaps show when the next shift starts with other cash than the previous one ended with', () async {
    await setUpBook();
    final day = await f.book.openDay(openingCash: egp(1000));
    final s1 = await f.book.openShift(name: 'أ', openingCash: egp(1000));
    await f.book.closeShift(s1.id, countedCash: egp(1000));
    final s2 = await f.book.openShift(name: 'ب', openingCash: egp(1100));
    await f.book.closeShift(s2.id, countedCash: egp(1100));
    final s = await f.book.closeDay(day.id, countedCash: egp(1100));
    expectSame(s.handoffGaps, [0, egp(100)]);
  });

  group('locking and re-opening', () {
    test('a closed shift refuses new, amended and voided records until it is re-opened', () async {
      await setUpBook();
      await f.book.openDay(openingCash: egp(100));
      final s = await f.book.openShift(name: 'أ', openingCash: egp(100));
      final t = await f.book.recordTx(type: TxType.cashSale, amount: egp(100), shiftId: s.id);
      await f.book.closeShift(s.id, countedCash: egp(200));
      expect((await violation(() => f.book.recordTx(type: TxType.cashSale, amount: 1, shiftId: s.id))).code, equals('shiftClosed'));
      expect((await violation(() => f.book.voidTx(t.id, reason: 'x'))).code, equals('shiftClosed'));
      expect(
        (await violation(() => f.book.amendTx(t.id, type: TxType.cashSale, amount: 5, reason: 'x', shiftId: s.id))).code,
        equals('shiftClosed'),
      );
    });

    test('a closed day locks its records; re-opening needs a reason, keeps the old closing and re-closing does not double count',
        () async {
      await setUpBook();
      final day = await f.book.openDay(openingCash: egp(100));
      final t = await f.book.recordTx(type: TxType.cashSale, amount: egp(100));
      final first = await f.book.closeDay(day.id, countedCash: egp(200));
      expect(first.totals.cash.cashSales, equals(egp(100)));
      expect((await violation(() => f.book.voidTx(t.id, reason: 'x'))).code, equals('dayClosed'));

      expect((await violation(() => f.book.reopenDay(day.id, reason: ''))).code, equals('reasonRequired'));
      await f.book.reopenDay(day.id, reason: 'نسينا مصروف');
      expect(f.book.data.days[day.id]!.isOpen, isTrue);
      expect(f.book.data.days[day.id]!.countedCash, isNull);
      final old = f.book.data.closings.values.first;
      expect(old.superseded, isTrue);
      expect(old.reopenReason, equals('نسينا مصروف'));

      await f.book.recordTx(type: TxType.expense, amount: egp(30), category: 'مياه');
      final second = await f.book.closeDay(day.id, countedCash: egp(170));
      expect(second.totals.cash.cashSales, equals(egp(100))); // the sale is still counted once
      expect(second.totals.cash.expenses, equals(egp(30)));
      expect(second.expectedCash, equals(egp(170)));
      expect(f.book.data.closings.length, equals(2));
      expect(f.book.data.activeClosing(ClosingKind.day, day.id)!.id != old.id, isTrue);
      final actions = f.book.data.audit.values.map((a) => a.action).toList();
      expect(actions, contains('day.reopen'));
    });

    test('a shift cannot be re-opened while its day is closed; a day cannot be re-opened while another is open', () async {
      await setUpBook();
      final day = await f.book.openDay(openingCash: 0);
      final s = await f.book.openShift(name: 'أ', openingCash: 0);
      await f.book.closeShift(s.id, countedCash: 0);
      await f.book.closeDay(day.id, countedCash: 0);
      expect((await violation(() => f.book.reopenShift(s.id, reason: 'x'))).code, equals('dayClosed'));
      await f.book.openDay(openingCash: 0);
      expect((await violation(() => f.book.reopenDay(day.id, reason: 'x'))).code, equals('dayAlreadyOpen'));
    });

    test('re-opening a shift and closing it again does not duplicate its records', () async {
      await setUpBook();
      await f.book.openDay(openingCash: egp(100));
      final s = await f.book.openShift(name: 'أ', openingCash: egp(100));
      await f.book.recordTx(type: TxType.cashSale, amount: egp(100), shiftId: s.id);
      await f.book.closeShift(s.id, countedCash: egp(200));
      await f.book.reopenShift(s.id, reason: 'تصحيح');
      final again = await f.book.closeShift(s.id, countedCash: egp(200));
      expect(again.totals.cash.cashSales, equals(egp(100)));
      expect(again.totals.txCount, equals(1));
    });
  });

  test('period report (weekly) adds what happened across several days without repeating anything', () async {
    await setUpBook();
    for (var i = 0; i < 3; i++) {
      f.clock.t = DateTime.utc(2026, 12, 1 + i, 18, 0);
      final d = await f.book.openDay(openingCash: 0);
      await f.book.recordTx(type: TxType.cashSale, amount: egp(100));
      await f.book.recordTx(type: TxType.expense, amount: egp(10));
      await f.book.markAttendance(employeeId: sara.id, status: AttendanceStatus.absent);
      await f.book.closeDay(d.id, countedCash: egp(90));
    }
    final r = PeriodReport.build(f.book.data, DateTime.utc(2026, 12, 1), DateTime.utc(2026, 12, 8));
    expect(r.days.length, equals(3));
    expect(r.totals.cash.cashSales, equals(egp(300)));
    expect(r.totals.cash.expenses, equals(egp(30)));
    expect(r.totals.cash.netCash, equals(egp(270)));
    expect(r.absences[sara.id], equals(3));
    final narrow = PeriodReport.build(f.book.data, DateTime.utc(2026, 12, 2), DateTime.utc(2026, 12, 3));
    expect(narrow.totals.cash.cashSales, equals(egp(100)));
  });

  test('the day book keeps voided records visible and in order', () async {
    await setUpBook();
    final day = await f.book.openDay(openingCash: 0);
    final a = await f.book.recordTx(type: TxType.cashSale, amount: egp(10));
    f.clock.advance(const Duration(minutes: 5));
    await f.book.recordTx(type: TxType.expense, amount: egp(5));
    await f.book.voidTx(a.id, reason: 'خطأ');
    final book = Reports.dayBook(f.book.data, day.id);
    expect(book.length, equals(2));
    expect(book.first.status, equals(TxStatus.voided));
  });
}
