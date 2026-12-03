/// All numbers of the app are computed here from the transaction records (nothing is stored twice).
/// Only ACTIVE transactions count; voided and superseded ones stay visible in the book but add nothing.
library;

import 'models.dart';
import 'money.dart';
import 'store.dart';

class CashBreakdown {
  const CashBreakdown({
    this.cashSales = 0,
    this.customerCollections = 0,
    this.otherCashIn = 0,
    this.advancesRepaid = 0,
    this.supplierPayments = 0,
    this.advancesGiven = 0,
    this.salariesPaid = 0,
    this.expenses = 0,
    this.otherCashOut = 0,
  });
  final int cashSales;
  final int customerCollections;
  final int otherCashIn;
  final int advancesRepaid;
  final int supplierPayments;
  final int advancesGiven;
  final int salariesPaid;
  final int expenses;
  final int otherCashOut;

  int get cashIn => cashSales + customerCollections + otherCashIn + advancesRepaid;
  int get cashOut => supplierPayments + advancesGiven + salariesPaid + expenses + otherCashOut;

  /// "صافي حركة النقدية المسجلة": recorded cash in minus recorded cash out. It is NOT profit.
  int get netCash => cashIn - cashOut;

  Map<String, dynamic> toJson() => {
        'cashSales': cashSales,
        'customerCollections': customerCollections,
        'otherCashIn': otherCashIn,
        'advancesRepaid': advancesRepaid,
        'supplierPayments': supplierPayments,
        'advancesGiven': advancesGiven,
        'salariesPaid': salariesPaid,
        'expenses': expenses,
        'otherCashOut': otherCashOut,
      };
  factory CashBreakdown.fromJson(Map<String, dynamic> j) => CashBreakdown(
        cashSales: j['cashSales'] as int,
        customerCollections: j['customerCollections'] as int,
        otherCashIn: j['otherCashIn'] as int,
        advancesRepaid: j['advancesRepaid'] as int,
        supplierPayments: j['supplierPayments'] as int,
        advancesGiven: j['advancesGiven'] as int,
        salariesPaid: j['salariesPaid'] as int,
        expenses: j['expenses'] as int,
        otherCashOut: j['otherCashOut'] as int,
      );
}

class Totals {
  const Totals({required this.cash, this.creditSales = 0, this.supplierDeliveries = 0, this.txCount = 0});
  final CashBreakdown cash;

  /// Sales sold on credit (no cash moved).
  final int creditSales;

  /// Goods received from suppliers on credit (no cash moved).
  final int supplierDeliveries;
  final int txCount;

  /// Cash sales + credit sales. Collecting an old debt is never counted here.
  int get salesTotal => cash.cashSales + creditSales;

  factory Totals.of(Iterable<FinTx> txs) {
    var cashSales = 0, collections = 0, otherIn = 0, repaid = 0;
    var supplierPay = 0, given = 0, salaries = 0, expenses = 0, otherOut = 0;
    var credit = 0, deliveries = 0, n = 0;
    for (final t in txs) {
      if (!t.isActive) continue;
      n++;
      switch (t.type) {
        case TxType.cashSale:
          cashSales += t.amount;
        case TxType.creditSale:
          credit += t.amount;
        case TxType.customerCollection:
          collections += t.amount;
        case TxType.supplierDelivery:
          deliveries += t.amount;
        case TxType.supplierPayment:
          supplierPay += t.amount;
        case TxType.advanceGiven:
          given += t.amount;
        case TxType.advanceRepaid:
          repaid += t.amount;
        case TxType.salaryPaid:
          salaries += t.amount;
        case TxType.expense:
          expenses += t.amount;
        case TxType.otherCashIn:
          otherIn += t.amount;
        case TxType.otherCashOut:
          otherOut += t.amount;
      }
    }
    return Totals(
      cash: CashBreakdown(
        cashSales: cashSales,
        customerCollections: collections,
        otherCashIn: otherIn,
        advancesRepaid: repaid,
        supplierPayments: supplierPay,
        advancesGiven: given,
        salariesPaid: salaries,
        expenses: expenses,
        otherCashOut: otherOut,
      ),
      creditSales: credit,
      supplierDeliveries: deliveries,
      txCount: n,
    );
  }

  Map<String, dynamic> toJson() =>
      {'cash': cash.toJson(), 'creditSales': creditSales, 'supplierDeliveries': supplierDeliveries, 'txCount': txCount};
  factory Totals.fromJson(Map<String, dynamic> j) => Totals(
        cash: CashBreakdown.fromJson(Map<String, dynamic>.from(j['cash'] as Map)),
        creditSales: j['creditSales'] as int,
        supplierDeliveries: j['supplierDeliveries'] as int,
        txCount: j['txCount'] as int,
      );
}

/// What customers owe us, what we owe suppliers, what employees still owe from advances (per person).
class Balances {
  const Balances({required this.customers, required this.suppliers, required this.advances});
  final Map<String, int> customers;
  final Map<String, int> suppliers;
  final Map<String, int> advances;

  int get customersTotal => customers.values.fold(0, (a, b) => a + b);
  int get suppliersTotal => suppliers.values.fold(0, (a, b) => a + b);
  int get advancesTotal => advances.values.fold(0, (a, b) => a + b);

  factory Balances.of(Iterable<FinTx> txs, {String? excludeTxId}) {
    final c = <String, int>{}, s = <String, int>{}, a = <String, int>{};
    for (final t in txs) {
      if (!t.isActive || t.id == excludeTxId) continue;
      final p = t.partyId, e = t.employeeId;
      if (p != null && t.type.customerSign != 0) c[p] = (c[p] ?? 0) + t.type.customerSign * t.amount;
      if (p != null && t.type.supplierSign != 0) s[p] = (s[p] ?? 0) + t.type.supplierSign * t.amount;
      if (e != null && t.type.advanceSign != 0) a[e] = (a[e] ?? 0) + t.type.advanceSign * t.amount;
    }
    return Balances(customers: c, suppliers: s, advances: a);
  }
}

class ShiftLine {
  const ShiftLine({
    required this.shiftId,
    required this.name,
    required this.openingCash,
    required this.netCash,
    required this.expectedCash,
    required this.countedCash,
  });
  final String shiftId;
  final String name;
  final int openingCash;
  final int netCash;
  final int expectedCash;
  final int? countedCash;
  int? get difference => countedCash == null ? null : countedCash! - expectedCash;

  Map<String, dynamic> toJson() => {
        'shiftId': shiftId,
        'name': name,
        'openingCash': openingCash,
        'netCash': netCash,
        'expectedCash': expectedCash,
        'countedCash': countedCash,
      };
  factory ShiftLine.fromJson(Map<String, dynamic> j) => ShiftLine(
        shiftId: j['shiftId'] as String,
        name: j['name'] as String,
        openingCash: j['openingCash'] as int,
        netCash: j['netCash'] as int,
        expectedCash: j['expectedCash'] as int,
        countedCash: j['countedCash'] as int?,
      );
}

/// A closed shift or day, as a set of numbers. Built from the records; stored with the closing.
class ClosingSummary {
  const ClosingSummary({
    required this.kind,
    required this.refId,
    required this.title,
    required this.openedAt,
    required this.closedAt,
    required this.openingCash,
    required this.totals,
    required this.expectedCash,
    required this.countedCash,
    required this.customersBalance,
    required this.suppliersBalance,
    required this.advancesBalance,
    this.shiftLines = const [],
    this.unassignedNetCash = 0,
    this.handoffGaps = const [],
  });
  final ClosingKind kind;
  final String refId;
  final String title;
  final DateTime openedAt;
  final DateTime closedAt;
  final int openingCash;
  final Totals totals;
  final int expectedCash;
  final int countedCash;

  /// Account balances of the whole book at closing time (not only of this period).
  final int customersBalance;
  final int suppliersBalance;
  final int advancesBalance;

  /// Day closing only: one line per shift of the day.
  final List<ShiftLine> shiftLines;

  /// Day closing only: net cash of the day's transactions that are not linked to any shift.
  final int unassignedNetCash;

  /// Day closing only: differences between the cash one shift ended with and the next one started with.
  final List<int> handoffGaps;

  int get difference => countedCash - expectedCash;

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'refId': refId,
        'title': title,
        'openedAt': openedAt.toUtc().toIso8601String(),
        'closedAt': closedAt.toUtc().toIso8601String(),
        'openingCash': openingCash,
        'totals': totals.toJson(),
        'expectedCash': expectedCash,
        'countedCash': countedCash,
        'customersBalance': customersBalance,
        'suppliersBalance': suppliersBalance,
        'advancesBalance': advancesBalance,
        'shiftLines': shiftLines.map((e) => e.toJson()).toList(),
        'unassignedNetCash': unassignedNetCash,
        'handoffGaps': handoffGaps,
      };
  factory ClosingSummary.fromJson(Map<String, dynamic> j) => ClosingSummary(
        kind: ClosingKind.values.firstWhere((e) => e.name == j['kind']),
        refId: j['refId'] as String,
        title: j['title'] as String,
        openedAt: DateTime.parse(j['openedAt'] as String).toUtc(),
        closedAt: DateTime.parse(j['closedAt'] as String).toUtc(),
        openingCash: j['openingCash'] as int,
        totals: Totals.fromJson(Map<String, dynamic>.from(j['totals'] as Map)),
        expectedCash: j['expectedCash'] as int,
        countedCash: j['countedCash'] as int,
        customersBalance: j['customersBalance'] as int,
        suppliersBalance: j['suppliersBalance'] as int,
        advancesBalance: j['advancesBalance'] as int,
        shiftLines: ((j['shiftLines'] as List?) ?? const [])
            .map((e) => ShiftLine.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        unassignedNetCash: (j['unassignedNetCash'] as int?) ?? 0,
        handoffGaps: ((j['handoffGaps'] as List?) ?? const []).cast<int>(),
      );
}

class Reports {
  const Reports._();

  /// Summary of a shift as it stands now. [countedCash] is what the person counted in the drawer.
  static ClosingSummary shiftSummary(CafeData data, ShiftSession shift, int countedCash, DateTime closedAt) {
    final txs = data.txs.values.where((t) => t.shiftId == shift.id).toList();
    final totals = Totals.of(txs);
    final bal = Balances.of(data.activeTxs);
    return ClosingSummary(
      kind: ClosingKind.shift,
      refId: shift.id,
      title: shift.name,
      openedAt: shift.startedAt,
      closedAt: closedAt,
      openingCash: shift.openingCash,
      totals: totals,
      expectedCash: shift.openingCash + totals.cash.netCash,
      countedCash: countedCash,
      customersBalance: bal.customersTotal,
      suppliersBalance: bal.suppliersTotal,
      advancesBalance: bal.advancesTotal,
    );
  }

  /// Summary of a day: every active transaction of the day is counted exactly once, whether or not it belongs to a shift.
  static ClosingSummary daySummary(CafeData data, OperatingDay day, int countedCash, DateTime closedAt) {
    final dayTxs = data.txs.values.where((t) => t.dayId == day.id).toList();
    final totals = Totals.of(dayTxs);
    final bal = Balances.of(data.activeTxs);
    final shifts = data.shiftsOfDay(day.id);
    final lines = <ShiftLine>[];
    var assignedNet = 0;
    for (final s in shifts) {
      final net = Totals.of(dayTxs.where((t) => t.shiftId == s.id)).cash.netCash;
      assignedNet += net;
      lines.add(ShiftLine(
        shiftId: s.id,
        name: s.name,
        openingCash: s.openingCash,
        netCash: net,
        expectedCash: s.openingCash + net,
        countedCash: s.countedCash,
      ));
    }
    final gaps = <int>[];
    var previousEnd = day.openingCash;
    for (final s in shifts) {
      gaps.add(s.openingCash - previousEnd);
      previousEnd = s.countedCash ?? previousEnd;
    }
    return ClosingSummary(
      kind: ClosingKind.day,
      refId: day.id,
      title: 'day',
      openedAt: day.openedAt,
      closedAt: closedAt,
      openingCash: day.openingCash,
      totals: totals,
      expectedCash: day.openingCash + totals.cash.netCash,
      countedCash: countedCash,
      customersBalance: bal.customersTotal,
      suppliersBalance: bal.suppliersTotal,
      advancesBalance: bal.advancesTotal,
      shiftLines: lines,
      unassignedNetCash: totals.cash.netCash - assignedNet,
      handoffGaps: gaps,
    );
  }

  /// The day book: every record of the day (including voided ones, so nothing disappears), oldest first.
  static List<FinTx> dayBook(CafeData data, String dayId) {
    final l = data.txs.values.where((t) => t.dayId == dayId).toList()
      ..sort((a, b) {
        final c = a.at.compareTo(b.at);
        return c != 0 ? c : a.createdAt.compareTo(b.createdAt);
      });
    return l;
  }
}

class DayLine {
  const DayLine({required this.dayId, required this.openedAt, required this.totals});
  final String dayId;
  final DateTime openedAt;
  final Totals totals;
}

/// Report for any period (the Friday weekly report uses it). Transactions are picked by their own date.
class PeriodReport {
  const PeriodReport({
    required this.from,
    required this.to,
    required this.totals,
    required this.days,
    required this.absences,
    required this.balances,
    required this.openShortages,
  });
  final DateTime from;
  final DateTime to;
  final Totals totals;
  final List<DayLine> days;

  /// employeeId -> number of absence marks in the period.
  final Map<String, int> absences;
  final Balances balances;
  final int openShortages;

  /// [from] inclusive, [to] exclusive.
  factory PeriodReport.build(CafeData data, DateTime from, DateTime to) {
    bool inRange(DateTime d) => !d.isBefore(from) && d.isBefore(to);
    final txs = data.txs.values.where((t) => inRange(t.at)).toList();
    final dayIds = txs.map((t) => t.dayId).toSet();
    final lines = <DayLine>[];
    for (final id in dayIds) {
      final day = data.days[id];
      if (day == null) continue;
      lines.add(DayLine(dayId: id, openedAt: day.openedAt, totals: Totals.of(txs.where((t) => t.dayId == id))));
    }
    lines.sort((a, b) => a.openedAt.compareTo(b.openedAt));
    final absences = <String, int>{};
    for (final a in data.attendance.values) {
      if (a.status == AttendanceStatus.absent && inRange(a.at)) {
        absences[a.employeeId] = (absences[a.employeeId] ?? 0) + 1;
      }
    }
    return PeriodReport(
      from: from,
      to: to,
      totals: Totals.of(txs),
      days: lines,
      absences: absences,
      balances: Balances.of(data.activeTxs),
      openShortages: data.shortages.values.where((s) => s.status != ShortageStatus.bought).length,
    );
  }
}

enum StatementSubject { customer, supplier, employee }

class StatementLine {
  const StatementLine({
    required this.txId,
    required this.at,
    required this.type,
    required this.amount,
    required this.delta,
    required this.balanceAfter,
    this.note,
  });
  final String txId;
  final DateTime at;
  final TxType type;
  final int amount;

  /// Effect on the balance (+ increases what is owed, - decreases it, 0 does not touch it).
  final int delta;
  final int balanceAfter;
  final String? note;
}

/// Statement of one customer, supplier or employee over a period.
class Statement {
  const Statement({
    required this.subject,
    required this.name,
    required this.from,
    required this.to,
    required this.issuedAt,
    required this.opening,
    required this.lines,
    required this.increases,
    required this.decreases,
    required this.closing,
  });
  final StatementSubject subject;
  final String name;
  final DateTime from;
  final DateTime to;
  final DateTime issuedAt;
  final int opening;
  final List<StatementLine> lines;

  /// Total of movements that increase the balance in the period (credit sales / goods received / advances given).
  final int increases;

  /// Total of movements that decrease it (collections / payments / repayments).
  final int decreases;
  final int closing;

  int get totalMovements => lines.length;

  /// [from] inclusive, [to] exclusive. Opening balance = everything before [from].
  factory Statement.build(
    CafeData data, {
    required StatementSubject subject,
    required String id,
    required DateTime from,
    required DateTime to,
    required DateTime issuedAt,
  }) {
    final isEmployee = subject == StatementSubject.employee;
    final name = isEmployee ? (data.employees[id]?.name ?? '') : (data.parties[id]?.name ?? '');
    int sign(TxType t) => subject == StatementSubject.customer
        ? t.customerSign
        : subject == StatementSubject.supplier
            ? t.supplierSign
            : t.advanceSign;
    bool mine(FinTx t) => isEmployee ? t.employeeId == id : t.partyId == id;
    final all = data.txs.values.where((t) => t.isActive && mine(t)).toList()
      ..sort((a, b) {
        final c = a.at.compareTo(b.at);
        return c != 0 ? c : a.createdAt.compareTo(b.createdAt);
      });
    var opening = 0;
    var running = 0;
    var inc = 0, dec = 0;
    final lines = <StatementLine>[];
    for (final t in all) {
      final s = sign(t.type);
      final isSalary = isEmployee && t.type == TxType.salaryPaid;
      if (s == 0 && !isSalary) continue;
      if (t.at.isBefore(from)) {
        opening += s * t.amount;
        running = opening;
        continue;
      }
      if (!t.at.isBefore(to)) continue;
      running += s * t.amount;
      if (s > 0) inc += t.amount;
      if (s < 0) dec += t.amount;
      lines.add(StatementLine(
        txId: t.id,
        at: t.at,
        type: t.type,
        amount: t.amount,
        delta: s * t.amount,
        balanceAfter: running,
        note: t.note ?? t.category,
      ));
    }
    return Statement(
      subject: subject,
      name: name,
      from: from,
      to: to,
      issuedAt: issuedAt,
      opening: opening,
      lines: lines,
      increases: inc,
      decreases: dec,
      closing: opening + inc - dec,
    );
  }

  /// A plain-Arabic sentence whose direction of the money is unmistakable.
  String sentence({String currency = 'جنيه'}) {
    String m(int v) => '${formatMoney(v)} $currency';
    final prev = opening != 0 ? ' (يوجد رصيد سابق ${m(opening.abs())})' : '';
    switch (subject) {
      case StatementSubject.supplier:
        final tail = closing >= 0
            ? 'والمتبقي علينا ${m(closing)}'
            : 'وليس علينا شيء، ولنا عند $name ${m(-closing)} زيادة';
        return 'استلمنا من $name بضاعة بقيمة ${m(increases)}، دفعنا ${m(decreases)}، $tail.$prev';
      case StatementSubject.customer:
        final tail = closing >= 0
            ? 'والمتبقي لنا عند $name ${m(closing)}'
            : 'وليس لنا شيء، وعلينا لـ$name ${m(-closing)} زيادة';
        return 'بعنا لـ$name بالأجل بقيمة ${m(increases)}، حصّلنا منه ${m(decreases)}، $tail.$prev';
      case StatementSubject.employee:
        final tail = closing >= 0 ? 'والمتبقي على $name ${m(closing)}' : 'وقد رد $name أكثر من السلف بـ${m(-closing)}';
        return 'أخذ $name سلفًا بقيمة ${m(increases)}، ورد ${m(decreases)}، $tail.$prev';
    }
  }
}
