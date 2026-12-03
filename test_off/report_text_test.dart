import 'package:cafe_manager/domain/labels.dart';
import 'package:cafe_manager/domain/models.dart';
import 'package:cafe_manager/domain/report_text.dart';
import 'package:cafe_manager/domain/reports.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  statementTextTests();
  test('day report text shows every number from the summary, calls the net "recorded cash movement", never "profit"', () async {
    final f = await newFixture();
    final day = await f.book.openDay(openingCash: egp(1000));
    await f.book.recordTx(type: TxType.cashSale, amount: egp(500));
    await f.book.recordTx(type: TxType.expense, amount: egp(120), category: 'غاز');
    final s = await f.book.closeDay(day.id, countedCash: egp(1370));
    final text = closingText(s, cafeName: 'كافيه الاختبار');
    expect(text, contains('كافيه الاختبار'));
    expect(text, contains('صافي حركة النقدية المسجلة: 380 جنيه'));
    expect(text, contains('الرصيد المتوقع: 1,380 جنيه'));
    expect(text, contains('عجز 10 جنيه'));
    expect(text.contains('ربح'), isFalse);
  });

  test('weekly text lists the totals and absences', () async {
    final f = await newFixture();
    final sara = await f.book.addEmployee(name: 'سارة');
    final d = await f.book.openDay(openingCash: 0);
    await f.book.recordTx(type: TxType.cashSale, amount: egp(200));
    await f.book.markAttendance(employeeId: sara.id, status: AttendanceStatus.absent);
    await f.book.closeDay(d.id, countedCash: egp(200));
    final r = PeriodReport.build(f.book.data, DateTime.utc(2026, 11, 28), DateTime.utc(2026, 12, 5));
    final text = weeklyText(r, cafeName: 'كافيه', employeeNames: {sara.id: 'سارة'});
    expect(text, contains('المبيعات المسجلة: 200 جنيه'));
    expect(text, contains('سارة: 1'));
  });
}

void statementTextTests() {
  test('statement text states the direction of the money and the final balance', () async {
    final f = await newFixture();
    final m = await f.book.addParty(kind: PartyKind.supplier, name: 'محمود');
    await f.book.openDay(openingCash: 0);
    await f.book.recordTx(type: TxType.supplierDelivery, amount: egp(2000), partyId: m.id);
    await f.book.recordTx(type: TxType.supplierPayment, amount: egp(500), partyId: m.id);
    final st = Statement.build(f.book.data,
        subject: StatementSubject.supplier, id: m.id, from: DateTime.utc(2026, 1, 1), to: DateTime.utc(2027, 1, 1), issuedAt: f.clock.t);
    final text = statementText(st, cafeName: 'كافيه', typeLabel: txTypeLabel);
    expect(text, contains('كشف حساب مورد: محمود'));
    expect(text, contains('الرصيد النهائي: 1,500 جنيه'));
    expect(text, contains('والمتبقي علينا 1,500 جنيه'));
  });
}
