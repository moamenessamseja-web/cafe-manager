/// Plain-Arabic texts of the reports, for the preview screen and for sharing (WhatsApp). Numbers use English digits.
library;

import 'models.dart';
import 'money.dart';
import 'reports.dart';

String _date(DateTime d) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)}';
}

String _time(DateTime d) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.hour)}:${two(l.minute)}';
}

String _m(int v, String cur) => '${formatMoney(v)} $cur';

/// Text of a shift or day closing. [cafeName] is the business name shown at the top.
String closingText(ClosingSummary s, {required String cafeName, String currency = 'جنيه', Map<String, String> names = const {}}) {
  final b = StringBuffer();
  final c = s.totals.cash;
  b.writeln(cafeName);
  b.writeln(s.kind == ClosingKind.day ? 'تقفيل اليوم' : 'تقفيل شيفت ${s.title}');
  b.writeln('من ${_date(s.openedAt)} ${_time(s.openedAt)} إلى ${_date(s.closedAt)} ${_time(s.closedAt)}');
  b.writeln('');
  b.writeln('النقدية الداخلة: ${_m(c.cashIn, currency)}');
  b.writeln('- مبيعات نقدية: ${_m(c.cashSales, currency)}');
  b.writeln('- تحصيلات عملاء: ${_m(c.customerCollections, currency)}');
  b.writeln('- إيرادات نقدية أخرى: ${_m(c.otherCashIn, currency)}');
  b.writeln('- سلف مردودة: ${_m(c.advancesRepaid, currency)}');
  b.writeln('النقدية الخارجة: ${_m(c.cashOut, currency)}');
  b.writeln('- سداد موردين: ${_m(c.supplierPayments, currency)}');
  b.writeln('- سلف: ${_m(c.advancesGiven, currency)}');
  b.writeln('- رواتب: ${_m(c.salariesPaid, currency)}');
  b.writeln('- مصروفات: ${_m(c.expenses, currency)}');
  b.writeln('- مدفوعات أخرى: ${_m(c.otherCashOut, currency)}');
  b.writeln('صافي حركة النقدية المسجلة: ${_m(c.netCash, currency)}');
  b.writeln('');
  b.writeln('مبيعات آجلة: ${_m(s.totals.creditSales, currency)}');
  b.writeln('بضاعة مستلمة بالأجل: ${_m(s.totals.supplierDeliveries, currency)}');
  b.writeln('إجمالي المبيعات المسجلة: ${_m(s.totals.salesTotal, currency)}');
  b.writeln('');
  b.writeln('رصيد بداية الدرج: ${_m(s.openingCash, currency)}');
  b.writeln('الرصيد المتوقع: ${_m(s.expectedCash, currency)}');
  b.writeln('الرصيد الفعلي بعد العد: ${_m(s.countedCash, currency)}');
  b.writeln(_differenceLine(s.difference, currency));
  b.writeln('');
  b.writeln('فلوس لنا عند العملاء: ${_m(s.customersBalance, currency)}');
  b.writeln('فلوس علينا للموردين: ${_m(s.suppliersBalance, currency)}');
  b.writeln('سلف متبقية على العاملين: ${_m(s.advancesBalance, currency)}');
  if (s.shiftLines.isNotEmpty) {
    b.writeln('');
    b.writeln('الشيفتات:');
    for (final l in s.shiftLines) {
      final d = l.difference;
      b.writeln('- ${l.name}: متوقع ${_m(l.expectedCash, currency)}'
          '${d == null ? '' : '، فعلي ${_m(l.countedCash!, currency)}، ${_differenceLine(d, currency)}'}');
    }
  }
  return b.toString().trimRight();
}

String _differenceLine(int diff, String cur) {
  if (diff == 0) return 'الفرق: لا يوجد فرق';
  return diff > 0 ? 'الفرق: زيادة ${_m(diff, cur)}' : 'الفرق: عجز ${_m(-diff, cur)}';
}

String weeklyText(PeriodReport r, {required String cafeName, Map<String, String> employeeNames = const {}, String currency = 'جنيه'}) {
  final b = StringBuffer();
  final c = r.totals.cash;
  b.writeln(cafeName);
  b.writeln('ملخص الأسبوع من ${_date(r.from)} إلى ${_date(r.to.subtract(const Duration(days: 1)))}');
  b.writeln('');
  b.writeln('أيام العمل المسجلة: ${r.days.length}');
  b.writeln('المبيعات المسجلة: ${_m(r.totals.salesTotal, currency)} (نقدي ${_m(c.cashSales, currency)}، آجل ${_m(r.totals.creditSales, currency)})');
  b.writeln('النقدية الداخلة: ${_m(c.cashIn, currency)}');
  b.writeln('النقدية الخارجة: ${_m(c.cashOut, currency)}');
  b.writeln('صافي حركة النقدية المسجلة: ${_m(c.netCash, currency)}');
  b.writeln('مصروفات: ${_m(c.expenses, currency)}، رواتب: ${_m(c.salariesPaid, currency)}، سلف: ${_m(c.advancesGiven, currency)}');
  b.writeln('');
  b.writeln('فلوس لنا عند العملاء: ${_m(r.balances.customersTotal, currency)}');
  b.writeln('فلوس علينا للموردين: ${_m(r.balances.suppliersTotal, currency)}');
  b.writeln('سلف متبقية على العاملين: ${_m(r.balances.advancesTotal, currency)}');
  if (r.absences.isNotEmpty) {
    b.writeln('');
    b.writeln('الغياب:');
    r.absences.forEach((id, n) => b.writeln('- ${employeeNames[id] ?? id}: $n'));
  }
  b.writeln('');
  b.writeln('نواقص لم تُشترَ بعد: ${r.openShortages}');
  return b.toString().trimRight();
}

/// Text of an account statement (customer, supplier or employee): header, the movements, totals, final balance and the
/// plain sentence that states the direction of the money.
String statementText(Statement st, {required String cafeName, String currency = 'جنيه', String Function(TxType)? typeLabel}) {
  final label = typeLabel ?? (TxType t) => t.name;
  final b = StringBuffer();
  final title = st.subject == StatementSubject.customer
      ? 'كشف حساب عميل'
      : st.subject == StatementSubject.supplier
          ? 'كشف حساب مورد'
          : 'كشف حساب موظف';
  b.writeln(cafeName);
  b.writeln('$title: ${st.name}');
  b.writeln('الفترة: من ${_date(st.from)} إلى ${_date(st.to.subtract(const Duration(days: 1)))}');
  b.writeln('تاريخ إصدار الكشف: ${_date(st.issuedAt)}');
  b.writeln('');
  if (st.opening != 0) b.writeln('رصيد سابق: ${_m(st.opening, currency)}');
  for (final l in st.lines) {
    final eff = l.delta == 0 ? '' : (l.delta > 0 ? ' (+)' : ' (-)');
    b.writeln('${_date(l.at)} - ${label(l.type)}: ${_m(l.amount, currency)}$eff - الرصيد ${_m(l.balanceAfter, currency)}');
  }
  b.writeln('');
  b.writeln('عدد الحركات: ${st.totalMovements}');
  b.writeln('إجمالي الزيادة: ${_m(st.increases, currency)}');
  b.writeln('إجمالي ما تم دفعه أو تحصيله: ${_m(st.decreases, currency)}');
  b.writeln('الرصيد النهائي: ${_m(st.closing, currency)}');
  b.writeln('');
  b.writeln(st.sentence(currency: currency));
  return b.toString().trimRight();
}
