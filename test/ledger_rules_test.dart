import 'package:cafe_manager/domain/models.dart';
import 'package:cafe_manager/domain/money.dart';
import 'package:cafe_manager/domain/reports.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late Fixture f;
  late Party customer;
  late Party supplier;
  late Employee worker;

  Future<void> setUpBook() async {
    f = await newFixture();
    customer = await f.book.addParty(kind: PartyKind.customer, name: 'حسن');
    supplier = await f.book.addParty(kind: PartyKind.supplier, name: 'محمود');
    worker = await f.book.addEmployee(name: 'علي', role: 'ويتر');
    await f.book.openDay(openingCash: egp(1000));
  }

  Totals totals() => Totals.of(f.book.data.activeTxs);
  Balances balances() => Balances.of(f.book.data.activeTxs);

  group('the eight mandatory examples of the brief', () {
    test('cash sale 500 -> cash up by 500, counted as a sale', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.cashSale, amount: egp(500));
      expect(totals().cash.netCash, equals(egp(500)));
      expect(totals().salesTotal, equals(egp(500)));
    });

    test('credit sale 500 -> customer owes 500, no cash moves, counted as a sale', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.creditSale, amount: egp(500), partyId: customer.id);
      expect(totals().cash.netCash, equals(0));
      expect(totals().salesTotal, equals(egp(500)));
      expect(balances().customers[customer.id], equals(egp(500)));
    });

    test('collecting an old debt 200 -> cash up, customer balance down, NOT a new sale', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.creditSale, amount: egp(500), partyId: customer.id);
      await f.book.recordTx(type: TxType.customerCollection, amount: egp(200), partyId: customer.id);
      expect(totals().cash.netCash, equals(egp(200)));
      expect(balances().customers[customer.id], equals(egp(300)));
      expect(totals().salesTotal, equals(egp(500))); // still only the credit sale
    });

    test('goods from a supplier on credit 1000 -> we owe 1000, no cash, NOT an expense', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.supplierDelivery, amount: egp(1000), partyId: supplier.id);
      expect(balances().suppliers[supplier.id], equals(egp(1000)));
      expect(totals().cash.netCash, equals(0));
      expect(totals().cash.expenses, equals(0));
      expect(totals().supplierDeliveries, equals(egp(1000)));
    });

    test('paying the supplier 500 -> cash down, balance down, NOT a new delivery', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.supplierDelivery, amount: egp(1000), partyId: supplier.id);
      await f.book.recordTx(type: TxType.supplierPayment, amount: egp(500), partyId: supplier.id);
      expect(totals().cash.netCash, equals(-egp(500)));
      expect(balances().suppliers[supplier.id], equals(egp(500)));
      expect(totals().supplierDeliveries, equals(egp(1000)));
    });

    test('advance to a worker 100 -> cash out, advance balance up, NOT a salary and NOT an expense', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.advanceGiven, amount: egp(100), employeeId: worker.id);
      expect(totals().cash.netCash, equals(-egp(100)));
      expect(balances().advances[worker.id], equals(egp(100)));
      expect(totals().cash.salariesPaid, equals(0));
      expect(totals().cash.expenses, equals(0));
    });

    test('worker repays 50 -> cash in, advance balance down', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.advanceGiven, amount: egp(100), employeeId: worker.id);
      await f.book.recordTx(type: TxType.advanceRepaid, amount: egp(50), employeeId: worker.id);
      expect(totals().cash.netCash, equals(-egp(50)));
      expect(balances().advances[worker.id], equals(egp(50)));
    });

    test('gas expense 100 -> cash out and an expense is recorded', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.expense, amount: egp(100), category: 'غاز');
      expect(totals().cash.netCash, equals(-egp(100)));
      expect(totals().cash.expenses, equals(egp(100)));
    });
  });

  group('separation rules', () {
    test('salary is cash out but touches no advance and no expense', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.salaryPaid, amount: egp(3000), employeeId: worker.id);
      expect(totals().cash.salariesPaid, equals(egp(3000)));
      expect(totals().cash.expenses, equals(0));
      expect(balances().advances[worker.id], isNull);
    });

    test('other cash in is not a sale', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.otherCashIn, amount: egp(75));
      expect(totals().cash.otherCashIn, equals(egp(75)));
      expect(totals().salesTotal, equals(0));
    });

    test('the net of cash is called recorded cash movement and equals in minus out', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.cashSale, amount: egp(900));
      await f.book.recordTx(type: TxType.expense, amount: egp(250));
      expect(totals().cash.cashIn, equals(egp(900)));
      expect(totals().cash.cashOut, equals(egp(250)));
      expect(totals().cash.netCash, equals(egp(650)));
    });
  });

  group('input rules', () {
    test('amount must be positive; customer, supplier and employee are required where needed', () async {
      await setUpBook();
      expect((await violation(() => f.book.recordTx(type: TxType.cashSale, amount: 0))).code, equals('badAmount'));
      expect((await violation(() => f.book.recordTx(type: TxType.creditSale, amount: 100))).code, equals('customerRequired'));
      expect((await violation(() => f.book.recordTx(type: TxType.supplierPayment, amount: 100))).code, equals('supplierRequired'));
      expect((await violation(() => f.book.recordTx(type: TxType.advanceGiven, amount: 100))).code, equals('employeeRequired'));
      // a supplier cannot be used as a customer
      expect(
        (await violation(() => f.book.recordTx(type: TxType.creditSale, amount: 100, partyId: supplier.id))).code,
        equals('customerRequired'),
      );
      expect(f.book.data.txs.isEmpty, isTrue);
    });

    test('a worker cannot repay more than the advance they still owe', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.advanceGiven, amount: egp(100), employeeId: worker.id);
      final v = await violation(() => f.book.recordTx(type: TxType.advanceRepaid, amount: egp(150), employeeId: worker.id));
      expect(v.code, equals('repayExceedsAdvance'));
    });

    test('no transaction without an open day', () async {
      f = await newFixture();
      final v = await violation(() => f.book.recordTx(type: TxType.cashSale, amount: 100));
      expect(v.code, equals('noOpenDay'));
    });
  });

  group('corrections: nothing is deleted silently', () {
    test('void keeps the record, removes its effect and needs a reason', () async {
      await setUpBook();
      final t = await f.book.recordTx(type: TxType.cashSale, amount: egp(500));
      expect((await violation(() => f.book.voidTx(t.id, reason: '  '))).code, equals('reasonRequired'));
      await f.book.voidTx(t.id, reason: 'تم تسجيلها بالغلط');
      expect(f.book.data.txs.containsKey(t.id), isTrue);
      expect(f.book.data.txs[t.id]!.status, equals(TxStatus.voided));
      expect(f.book.data.txs[t.id]!.statusReason, equals('تم تسجيلها بالغلط'));
      expect(totals().cash.netCash, equals(0));
    });

    test('amend keeps the original as superseded and counts only the new amount (no double count)', () async {
      await setUpBook();
      final t = await f.book.recordTx(type: TxType.cashSale, amount: egp(500));
      final fresh = await f.book.amendTx(t.id, type: TxType.cashSale, amount: egp(450), reason: 'الرقم كان غلط');
      expect(f.book.data.txs[t.id]!.status, equals(TxStatus.superseded));
      expect(fresh.replacesId, equals(t.id));
      expect(totals().cash.cashSales, equals(egp(450)));
      expect(f.book.data.txs.length, equals(2));
      // a superseded record cannot be changed again
      expect((await violation(() => f.book.voidTx(t.id, reason: 'x'))).code, equals('notActive'));
    });

    test('every change leaves an audit entry', () async {
      await setUpBook();
      final t = await f.book.recordTx(type: TxType.cashSale, amount: egp(500));
      await f.book.voidTx(t.id, reason: 'خطأ');
      final actions = f.book.data.audit.values.map((a) => a.action).toList();
      expect(actions, contains('tx.create'));
      expect(actions, contains('tx.void'));
    });

    test('an advance that was partly repaid cannot be voided before the repayment', () async {
      await setUpBook();
      final given = await f.book.recordTx(type: TxType.advanceGiven, amount: egp(100), employeeId: worker.id);
      await f.book.recordTx(type: TxType.advanceRepaid, amount: egp(50), employeeId: worker.id);
      expect((await violation(() => f.book.voidTx(given.id, reason: 'خطأ'))).code, equals('voidBreaksRepayment'));
    });
  });

  group('statements', () {
    test('supplier statement says the direction of the money correctly', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.supplierDelivery, amount: egp(2000), partyId: supplier.id);
      await f.book.recordTx(type: TxType.supplierPayment, amount: egp(500), partyId: supplier.id);
      final st = Statement.build(
        f.book.data,
        subject: StatementSubject.supplier,
        id: supplier.id,
        from: DateTime.utc(2026, 1, 1),
        to: DateTime.utc(2027, 1, 1),
        issuedAt: f.clock.t,
      );
      expect(st.increases, equals(egp(2000)));
      expect(st.decreases, equals(egp(500)));
      expect(st.closing, equals(egp(1500)));
      expect(st.sentence(), equals('استلمنا من محمود بضاعة بقيمة 2,000 جنيه، دفعنا 500 جنيه، والمتبقي علينا 1,500 جنيه.'));
    });

    test('customer statement and opening balance before the period', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.creditSale, amount: egp(300), partyId: customer.id);
      f.clock.advance(const Duration(days: 10));
      await f.book.recordTx(type: TxType.customerCollection, amount: egp(100), partyId: customer.id);
      final st = Statement.build(
        f.book.data,
        subject: StatementSubject.customer,
        id: customer.id,
        from: DateTime.utc(2026, 12, 5),
        to: DateTime.utc(2027, 1, 1),
        issuedAt: f.clock.t,
      );
      expect(st.opening, equals(egp(300)));
      expect(st.lines.length, equals(1));
      expect(st.closing, equals(egp(200)));
    });

    test('employee statement lists advances and repayments; salary line does not move the balance', () async {
      await setUpBook();
      await f.book.recordTx(type: TxType.advanceGiven, amount: egp(100), employeeId: worker.id);
      await f.book.recordTx(type: TxType.advanceRepaid, amount: egp(40), employeeId: worker.id);
      await f.book.recordTx(type: TxType.salaryPaid, amount: egp(2000), employeeId: worker.id);
      final st = Statement.build(
        f.book.data,
        subject: StatementSubject.employee,
        id: worker.id,
        from: DateTime.utc(2026, 1, 1),
        to: DateTime.utc(2027, 1, 1),
        issuedAt: f.clock.t,
      );
      expect(st.closing, equals(egp(60)));
      expect(st.lines.length, equals(3));
      expect(st.lines.last.delta, equals(0));
    });

    test('voided records do not appear in a statement', () async {
      await setUpBook();
      final t = await f.book.recordTx(type: TxType.supplierDelivery, amount: egp(2000), partyId: supplier.id);
      await f.book.voidTx(t.id, reason: 'خطأ');
      final st = Statement.build(
        f.book.data,
        subject: StatementSubject.supplier,
        id: supplier.id,
        from: DateTime.utc(2026, 1, 1),
        to: DateTime.utc(2027, 1, 1),
        issuedAt: f.clock.t,
      );
      expect(st.lines.isEmpty, isTrue);
      expect(st.closing, equals(0));
    });
  });

  group('masters', () {
    test('names are required, duplicates refused, people are deactivated not deleted', () async {
      await setUpBook();
      expect((await violation(() => f.book.addEmployee(name: ' '))).code, equals('nameRequired'));
      expect((await violation(() => f.book.addEmployee(name: 'علي'))).code, equals('duplicateName'));
      await f.book.updateEmployee(worker.id, active: false);
      expect(f.book.data.employees[worker.id]!.active, isFalse);
    });

    test('shortage list: add, move through statuses, remove; it never touches money', () async {
      await setUpBook();
      final item = await f.book.addShortage(name: 'بن', quantity: 5, unit: 'كجم', supplierId: supplier.id);
      expect(item.status, equals(ShortageStatus.notDone));
      await f.book.updateShortage(item.id, status: ShortageStatus.ordered);
      await f.book.updateShortage(item.id, status: ShortageStatus.bought);
      expect(f.book.data.shortages[item.id]!.status, equals(ShortageStatus.bought));
      expect((await violation(() => f.book.addShortage(name: 'لبن', quantity: 0, unit: 'لتر'))).code, equals('badQuantity'));
      expect(totals().cash.netCash, equals(0));
      await f.book.removeShortage(item.id);
      expect(f.book.data.shortages.isEmpty, isTrue);
    });

    test('attendance: one mark per employee per day, marking again replaces it', () async {
      await setUpBook();
      await f.book.markAttendance(employeeId: worker.id, status: AttendanceStatus.absent);
      await f.book.markAttendance(employeeId: worker.id, status: AttendanceStatus.present);
      expect(f.book.data.attendance.length, equals(1));
      expect(f.book.data.attendance.values.first.status, equals(AttendanceStatus.present));
    });
  });

  test('formatting of totals uses the money helpers', () async {
    await setUpBook();
    await f.book.recordTx(type: TxType.cashSale, amount: 150050);
    expect(formatMoney(totals().cash.netCash), equals('1,500.50'));
  });
}
