/// The business rules. Every operation: validate -> build changes -> write ONE journal line -> only then apply in memory.
/// So "saved" is always true when an operation returns, and a failed write leaves the book exactly as it was.
library;

import '../data/journal_store.dart';
import 'ids.dart';
import 'models.dart';
import 'reports.dart';
import 'store.dart';

/// A rule of the product was not respected. [message] is Arabic and safe to show to the owner.
class RuleViolation implements Exception {
  const RuleViolation(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => 'RuleViolation($code): $message';
}

class CafeBook {
  CafeBook(this.data, this.journal, {IdGenerator? ids, DateTime Function()? clock})
      : ids = ids ?? RandomIdGenerator(),
        _clock = clock ?? DateTime.now;

  CafeData data;
  final JournalStore journal;
  final IdGenerator ids;
  final DateTime Function() _clock;
  final List<void Function()> _listeners = [];

  static Future<CafeBook> open(JournalStore journal, {IdGenerator? ids, DateTime Function()? clock}) async {
    final lines = await journal.readLines();
    return CafeBook(CafeData.fromJournal(lines), journal, ids: ids, clock: clock);
  }

  void addListener(void Function() l) => _listeners.add(l);
  void removeListener(void Function() l) => _listeners.remove(l);
  void _notify() {
    for (final l in List<void Function()>.from(_listeners)) {
      l();
    }
  }

  DateTime get now => _clock().toUtc();

  Future<void> _commit(List<Change> changes) async {
    if (changes.isEmpty) return;
    // Check the batch can be applied before anything is written.
    final probe = CafeData();
    for (final c in changes) {
      probe.apply(c);
    }
    await journal.appendLine(encodeBatch(changes, now)); // throws -> nothing applied
    for (final c in changes) {
      data.apply(c);
    }
    _notify();
  }

  Change _audit(String action, String type, String id, [String? detail]) {
    final e = AuditEntry(id: ids.next('aud'), at: now, action: action, entityType: type, entityId: id, detail: detail);
    return Change(Col.audit, e.id, e.toJson());
  }

  String _need(String? v, String code, String msg) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) throw RuleViolation(code, msg);
    return t;
  }

  // ---------------------------------------------------------------- profile

  Future<Profile> createProfile({required String name, List<ShiftDef>? shiftDefs}) async {
    if (data.profile != null) throw const RuleViolation('profileExists', 'بيانات النشاط موجودة بالفعل');
    final p = Profile(
      businessId: ids.next('biz'),
      name: _need(name, 'nameRequired', 'اكتب اسم الكافيه'),
      createdAt: now,
      shiftDefs: shiftDefs ?? const [],
    );
    await _commit([Change(Col.profile, p.id, p.toJson()), _audit('profile.create', Col.profile, p.id)]);
    return p;
  }

  Future<Profile> updateProfile({
    String? name,
    String? logoBase64,
    bool clearLogo = false,
    int? accentColor,
    bool clearAccent = false,
    String? currencyLabel,
    List<ShiftDef>? shiftDefs,
    bool? weeklyReport,
  }) async {
    final cur = data.profile;
    if (cur == null) throw const RuleViolation('noProfile', 'لم يتم إعداد بيانات النشاط بعد');
    if (name != null) _need(name, 'nameRequired', 'اكتب اسم الكافيه');
    if (shiftDefs != null) {
      final seen = <String>{};
      for (final d in shiftDefs) {
        _need(d.name, 'shiftNameRequired', 'اكتب اسم الشيفت');
        if (!seen.add(d.name.trim())) throw const RuleViolation('duplicateShift', 'اسم الشيفت مكرر');
      }
    }
    final p = cur.copyWith(
      name: name?.trim(),
      logoBase64: logoBase64,
      clearLogo: clearLogo,
      accentColor: accentColor,
      clearAccent: clearAccent,
      currencyLabel: currencyLabel,
      shiftDefs: shiftDefs,
      weeklyReport: weeklyReport,
    );
    await _commit([Change(Col.profile, p.id, p.toJson()), _audit('profile.update', Col.profile, p.id)]);
    return p;
  }

  // ---------------------------------------------------------------- employees and parties

  Future<Employee> addEmployee({required String name, String role = '', String? phone}) async {
    final n = _need(name, 'nameRequired', 'اكتب الاسم');
    if (data.employees.values.any((e) => e.active && e.name == n)) {
      throw const RuleViolation('duplicateName', 'يوجد موظف بنفس الاسم');
    }
    final e = Employee(id: ids.next('emp'), name: n, role: role.trim(), phone: _blankToNull(phone), createdAt: now);
    await _commit([Change(Col.employee, e.id, e.toJson()), _audit('employee.add', Col.employee, e.id)]);
    return e;
  }

  Future<Employee> updateEmployee(String id, {String? name, String? role, String? phone, bool? active}) async {
    final cur = data.employees[id];
    if (cur == null) throw const RuleViolation('notFound', 'الموظف غير موجود');
    if (name != null) _need(name, 'nameRequired', 'اكتب الاسم');
    final e = cur.copyWith(name: name?.trim(), role: role?.trim(), phone: phone, active: active);
    await _commit([Change(Col.employee, id, e.toJson()), _audit('employee.update', Col.employee, id)]);
    return e;
  }

  Future<Party> addParty({required PartyKind kind, required String name, String? phone, String? note}) async {
    final n = _need(name, 'nameRequired', 'اكتب الاسم');
    if (data.parties.values.any((p) => p.active && p.kind == kind && p.name == n)) {
      throw const RuleViolation('duplicateName', 'يوجد اسم مطابق بالفعل');
    }
    final p = Party(
      id: ids.next(kind == PartyKind.customer ? 'cus' : 'sup'),
      name: n,
      kind: kind,
      phone: _blankToNull(phone),
      note: _blankToNull(note),
      createdAt: now,
    );
    await _commit([Change(Col.party, p.id, p.toJson()), _audit('party.add', Col.party, p.id, kind.name)]);
    return p;
  }

  Future<Party> updateParty(String id, {String? name, String? phone, String? note, bool? active}) async {
    final cur = data.parties[id];
    if (cur == null) throw const RuleViolation('notFound', 'غير موجود');
    if (name != null) _need(name, 'nameRequired', 'اكتب الاسم');
    final p = cur.copyWith(name: name?.trim(), phone: phone, note: note, active: active);
    await _commit([Change(Col.party, id, p.toJson()), _audit('party.update', Col.party, id)]);
    return p;
  }

  static String? _blankToNull(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

  // ---------------------------------------------------------------- day and shifts

  Future<OperatingDay> openDay({required int openingCash, String? custodianId, DateTime? at}) async {
    if (data.openDay != null) throw const RuleViolation('dayAlreadyOpen', 'يوجد يوم مفتوح بالفعل، اقفله أولًا');
    if (openingCash < 0) throw const RuleViolation('badAmount', 'رصيد البداية لا يمكن أن يكون سالبًا');
    if (custodianId != null && !data.employees.containsKey(custodianId)) {
      throw const RuleViolation('notFound', 'مسؤول العهدة غير موجود');
    }
    final d = OperatingDay(
      id: ids.next('day'),
      openedAt: (at ?? now).toUtc(),
      openingCash: openingCash,
      custodianId: custodianId,
    );
    await _commit([Change(Col.day, d.id, d.toJson()), _audit('day.open', Col.day, d.id)]);
    return d;
  }

  Future<ShiftSession> openShift({
    required int openingCash,
    String? defId,
    String? name,
    String? custodianId,
    List<String> participantIds = const [],
    DateTime? at,
  }) async {
    final day = data.openDay;
    if (day == null) throw const RuleViolation('noOpenDay', 'افتح اليوم أولًا');
    if (openingCash < 0) throw const RuleViolation('badAmount', 'رصيد البداية لا يمكن أن يكون سالبًا');
    String shiftName = (name ?? '').trim();
    if (defId != null) {
      final def = data.profile?.shiftDefs.where((d) => d.id == defId);
      if (def == null || def.isEmpty) throw const RuleViolation('notFound', 'تعريف الشيفت غير موجود');
      if (shiftName.isEmpty) shiftName = def.first.name;
    }
    if (shiftName.isEmpty) throw const RuleViolation('nameRequired', 'اكتب اسم الشيفت');
    if (data.shiftsOfDay(day.id).any((s) => s.isOpen && s.name == shiftName)) {
      throw const RuleViolation('shiftAlreadyOpen', 'هذا الشيفت مفتوح بالفعل');
    }
    for (final id in [if (custodianId != null) custodianId, ...participantIds]) {
      if (!data.employees.containsKey(id)) throw const RuleViolation('notFound', 'موظف غير موجود');
    }
    final s = ShiftSession(
      id: ids.next('shf'),
      dayId: day.id,
      name: shiftName,
      defId: defId,
      startedAt: (at ?? now).toUtc(),
      openingCash: openingCash,
      custodianId: custodianId,
      participantIds: participantIds,
    );
    await _commit([Change(Col.shift, s.id, s.toJson()), _audit('shift.open', Col.shift, s.id)]);
    return s;
  }

  // ---------------------------------------------------------------- transactions

  /// Records one transaction in the open day (and optionally in an open shift of that day).
  Future<FinTx> recordTx({
    required TxType type,
    required int amount,
    DateTime? at,
    String? partyId,
    String? employeeId,
    String? shiftId,
    String? category,
    String? note,
  }) async {
    final day = data.openDay;
    if (day == null) throw const RuleViolation('noOpenDay', 'افتح اليوم أولًا قبل تسجيل العملية');
    _validateTx(type, amount, partyId, employeeId, shiftId, day, excludeTxId: null);
    final t = FinTx(
      id: ids.next('tx'),
      type: type,
      amount: amount,
      at: (at ?? now).toUtc(),
      dayId: day.id,
      shiftId: shiftId,
      partyId: type.counterparty == Counterparty.customer || type.counterparty == Counterparty.supplier ? partyId : null,
      employeeId: type.counterparty == Counterparty.employee ? employeeId : null,
      category: _blankToNull(category),
      note: _blankToNull(note),
      createdAt: now,
    );
    await _commit([Change(Col.tx, t.id, t.toJson()), _audit('tx.create', Col.tx, t.id, type.name)]);
    return t;
  }

  void _validateTx(
    TxType type,
    int amount,
    String? partyId,
    String? employeeId,
    String? shiftId,
    OperatingDay day, {
    required String? excludeTxId,
  }) {
    if (amount <= 0) throw const RuleViolation('badAmount', 'المبلغ لازم يكون أكبر من صفر');
    switch (type.counterparty) {
      case Counterparty.customer:
        final cp = partyId == null ? null : data.parties[partyId];
        if (cp == null || cp.kind != PartyKind.customer) throw const RuleViolation('customerRequired', 'اختر العميل');
      case Counterparty.supplier:
        final sp = partyId == null ? null : data.parties[partyId];
        if (sp == null || sp.kind != PartyKind.supplier) throw const RuleViolation('supplierRequired', 'اختر المورد');
      case Counterparty.employee:
        if (employeeId == null || !data.employees.containsKey(employeeId)) {
          throw const RuleViolation('employeeRequired', 'اختر الموظف');
        }
      case Counterparty.none:
        break;
    }
    if (shiftId != null) {
      final s = data.shifts[shiftId];
      if (s == null || s.dayId != day.id) throw const RuleViolation('badShift', 'الشيفت لا يتبع اليوم المفتوح');
      if (!s.isOpen) throw const RuleViolation('shiftClosed', 'الشيفت مقفول، افتحه من جديد لتعديله');
    }
    if (type == TxType.advanceRepaid) {
      final owed = Balances.of(data.activeTxs, excludeTxId: excludeTxId).advances[employeeId] ?? 0;
      if (amount > owed) {
        throw const RuleViolation('repayExceedsAdvance', 'المبلغ المردود أكبر من السلفة المتبقية على الموظف');
      }
    }
  }

  void _assertEditable(FinTx t) {
    if (!t.isActive) throw const RuleViolation('notActive', 'هذه العملية ملغاة أو معدّلة بالفعل');
    final day = data.days[t.dayId];
    if (day == null || !day.isOpen) throw const RuleViolation('dayClosed', 'اليوم مقفول، أعد فتحه أولًا لتعديل العملية');
    final sid = t.shiftId;
    if (sid != null && !(data.shifts[sid]?.isOpen ?? false)) {
      throw const RuleViolation('shiftClosed', 'الشيفت مقفول، أعد فتحه أولًا لتعديل العملية');
    }
  }

  /// Corrects a transaction: the original stays (marked superseded) and a new record points back to it.
  Future<FinTx> amendTx(
    String id, {
    required TxType type,
    required int amount,
    required String reason,
    String? partyId,
    String? employeeId,
    String? shiftId,
    String? category,
    String? note,
  }) async {
    final r = _need(reason, 'reasonRequired', 'اكتب سبب التعديل');
    final old = data.txs[id];
    if (old == null) throw const RuleViolation('notFound', 'العملية غير موجودة');
    _assertEditable(old);
    final day = data.days[old.dayId]!;
    _validateTx(type, amount, partyId, employeeId, shiftId, day, excludeTxId: old.id);
    final replaced = old.withStatus(TxStatus.superseded, r, now);
    final fresh = FinTx(
      id: ids.next('tx'),
      type: type,
      amount: amount,
      at: old.at,
      dayId: old.dayId,
      shiftId: shiftId,
      partyId: type.counterparty == Counterparty.customer || type.counterparty == Counterparty.supplier ? partyId : null,
      employeeId: type.counterparty == Counterparty.employee ? employeeId : null,
      category: _blankToNull(category),
      note: _blankToNull(note),
      replacesId: old.id,
      createdAt: now,
    );
    await _commit([
      Change(Col.tx, old.id, replaced.toJson()),
      Change(Col.tx, fresh.id, fresh.toJson()),
      _audit('tx.amend', Col.tx, old.id, '$r -> ${fresh.id}'),
    ]);
    return fresh;
  }

  /// Cancels a transaction with a reason. The record stays in the book.
  Future<void> voidTx(String id, {required String reason}) async {
    final r = _need(reason, 'reasonRequired', 'اكتب سبب الإلغاء');
    final t = data.txs[id];
    if (t == null) throw const RuleViolation('notFound', 'العملية غير موجودة');
    _assertEditable(t);
    // Cancelling a supply/credit-sale/advance must not make a later repayment exceed what is owed.
    if (t.type == TxType.advanceGiven && t.employeeId != null) {
      final without = Balances.of(data.activeTxs, excludeTxId: t.id).advances[t.employeeId] ?? 0;
      if (without < 0) {
        throw const RuleViolation('voidBreaksRepayment', 'لا يمكن إلغاء السلفة لأنه تم رد جزء منها، ألغِ الرد أولًا');
      }
    }
    final v = t.withStatus(TxStatus.voided, r, now);
    await _commit([Change(Col.tx, id, v.toJson()), _audit('tx.void', Col.tx, id, r)]);
  }

  // ---------------------------------------------------------------- attendance

  /// One mark per employee per day (and shift). Marking again replaces the previous mark.
  Future<Attendance> markAttendance({
    required String employeeId,
    required AttendanceStatus status,
    String? shiftId,
    String? note,
  }) async {
    final day = data.openDay;
    if (day == null) throw const RuleViolation('noOpenDay', 'افتح اليوم أولًا');
    if (!data.employees.containsKey(employeeId)) throw const RuleViolation('notFound', 'الموظف غير موجود');
    if (shiftId != null) {
      final s = data.shifts[shiftId];
      if (s == null || s.dayId != day.id) throw const RuleViolation('badShift', 'الشيفت لا يتبع اليوم المفتوح');
    }
    final a = Attendance(
      id: 'att-${day.id}-$employeeId-${shiftId ?? 'day'}',
      employeeId: employeeId,
      dayId: day.id,
      shiftId: shiftId,
      status: status,
      at: now,
      note: _blankToNull(note),
    );
    await _commit([Change(Col.attendance, a.id, a.toJson()), _audit('attendance.mark', Col.attendance, a.id, status.name)]);
    return a;
  }

  // ---------------------------------------------------------------- shortages

  Future<ShortageItem> addShortage({
    required String name,
    required double quantity,
    required String unit,
    String? supplierId,
  }) async {
    final n = _need(name, 'nameRequired', 'اكتب اسم الصنف');
    if (quantity <= 0) throw const RuleViolation('badQuantity', 'الكمية لازم تكون أكبر من صفر');
    if (supplierId != null && data.parties[supplierId]?.kind != PartyKind.supplier) {
      throw const RuleViolation('supplierRequired', 'المورد غير صحيح');
    }
    final s = ShortageItem(
      id: ids.next('sht'),
      name: n,
      quantity: quantity,
      unit: unit.trim(),
      supplierId: supplierId,
      createdAt: now,
      updatedAt: now,
    );
    await _commit([Change(Col.shortage, s.id, s.toJson()), _audit('shortage.add', Col.shortage, s.id)]);
    return s;
  }

  Future<ShortageItem> updateShortage(
    String id, {
    String? name,
    double? quantity,
    String? unit,
    String? supplierId,
    bool clearSupplier = false,
    ShortageStatus? status,
  }) async {
    final cur = data.shortages[id];
    if (cur == null) throw const RuleViolation('notFound', 'الصنف غير موجود');
    if (name != null) _need(name, 'nameRequired', 'اكتب اسم الصنف');
    if (quantity != null && quantity <= 0) throw const RuleViolation('badQuantity', 'الكمية لازم تكون أكبر من صفر');
    final s = cur.copyWith(
      name: name?.trim(),
      quantity: quantity,
      unit: unit?.trim(),
      supplierId: supplierId,
      clearSupplier: clearSupplier,
      status: status,
      updatedAt: now,
    );
    await _commit([Change(Col.shortage, id, s.toJson()), _audit('shortage.update', Col.shortage, id, status?.name)]);
    return s;
  }

  Future<void> removeShortage(String id) async {
    if (!data.shortages.containsKey(id)) throw const RuleViolation('notFound', 'الصنف غير موجود');
    await _commit([Change(Col.shortage, id, null), _audit('shortage.remove', Col.shortage, id)]);
  }

  // ---------------------------------------------------------------- closing

  Future<ClosingSummary> closeShift(String shiftId, {required int countedCash}) async {
    final s = data.shifts[shiftId];
    if (s == null) throw const RuleViolation('notFound', 'الشيفت غير موجود');
    if (!s.isOpen) throw const RuleViolation('shiftClosed', 'الشيفت مقفول بالفعل');
    if (countedCash < 0) throw const RuleViolation('badAmount', 'النقدية الفعلية لا يمكن أن تكون سالبة');
    final t = now;
    final summary = Reports.shiftSummary(data, s, countedCash, t);
    final txIds = data.txs.values.where((x) => x.shiftId == s.id && x.isActive).map((x) => x.id).toList()..sort();
    final rec = ClosingRecord(
      id: ids.next('cls'),
      kind: ClosingKind.shift,
      refId: s.id,
      createdAt: t,
      summary: summary.toJson(),
      txIds: txIds,
    );
    final closed = s.copyWith(state: OpenState.closed, endedAt: t, countedCash: countedCash);
    await _commit([
      Change(Col.shift, s.id, closed.toJson()),
      Change(Col.closing, rec.id, rec.toJson()),
      _audit('shift.close', Col.shift, s.id, 'counted=$countedCash expected=${summary.expectedCash}'),
    ]);
    return summary;
  }

  /// Closes the day. Every shift of the day must already be closed. Each transaction of the day is counted once.
  Future<ClosingSummary> closeDay(String dayId, {required int countedCash}) async {
    final d = data.days[dayId];
    if (d == null) throw const RuleViolation('notFound', 'اليوم غير موجود');
    if (!d.isOpen) throw const RuleViolation('dayClosed', 'اليوم مقفول بالفعل');
    if (countedCash < 0) throw const RuleViolation('badAmount', 'النقدية الفعلية لا يمكن أن تكون سالبة');
    if (data.shiftsOfDay(dayId).any((s) => s.isOpen)) {
      throw const RuleViolation('shiftStillOpen', 'يوجد شيفت مفتوح، اقفله قبل قفل اليوم');
    }
    final t = now;
    final summary = Reports.daySummary(data, d, countedCash, t);
    final txIds = data.txs.values.where((x) => x.dayId == d.id && x.isActive).map((x) => x.id).toList()..sort();
    final rec = ClosingRecord(
      id: ids.next('cls'),
      kind: ClosingKind.day,
      refId: d.id,
      createdAt: t,
      summary: summary.toJson(),
      txIds: txIds,
    );
    final closed = d.copyWith(state: OpenState.closed, closedAt: t, countedCash: countedCash);
    await _commit([
      Change(Col.day, d.id, closed.toJson()),
      Change(Col.closing, rec.id, rec.toJson()),
      _audit('day.close', Col.day, d.id, 'counted=$countedCash expected=${summary.expectedCash}'),
    ]);
    return summary;
  }

  /// Re-opens a closed day. Needs a reason; only when no other day is open. The old closing is kept, marked as superseded.
  Future<void> reopenDay(String dayId, {required String reason}) async {
    final r = _need(reason, 'reasonRequired', 'اكتب سبب إعادة الفتح');
    final d = data.days[dayId];
    if (d == null) throw const RuleViolation('notFound', 'اليوم غير موجود');
    if (d.isOpen) throw const RuleViolation('dayNotClosed', 'اليوم مفتوح بالفعل');
    if (data.openDay != null) throw const RuleViolation('dayAlreadyOpen', 'يوجد يوم آخر مفتوح، اقفله أولًا');
    final c = data.activeClosing(ClosingKind.day, dayId);
    await _commit([
      Change(Col.day, d.id, d.copyWith(state: OpenState.open, clearClose: true).toJson()),
      if (c != null) Change(Col.closing, c.id, c.asReopened(r, now).toJson()),
      _audit('day.reopen', Col.day, d.id, r),
    ]);
  }

  /// Re-opens a closed shift of an OPEN day. Needs a reason. The old closing is kept, marked as superseded.
  Future<void> reopenShift(String shiftId, {required String reason}) async {
    final r = _need(reason, 'reasonRequired', 'اكتب سبب إعادة الفتح');
    final s = data.shifts[shiftId];
    if (s == null) throw const RuleViolation('notFound', 'الشيفت غير موجود');
    if (s.isOpen) throw const RuleViolation('shiftNotClosed', 'الشيفت مفتوح بالفعل');
    final d = data.days[s.dayId];
    if (d == null || !d.isOpen) throw const RuleViolation('dayClosed', 'اليوم مقفول، أعد فتح اليوم أولًا');
    final c = data.activeClosing(ClosingKind.shift, shiftId);
    await _commit([
      Change(Col.shift, s.id, s.copyWith(state: OpenState.open, clearClose: true).toJson()),
      if (c != null) Change(Col.closing, c.id, c.asReopened(r, now).toJson()),
      _audit('shift.reopen', Col.shift, s.id, r),
    ]);
  }

  // ---------------------------------------------------------------- restore support

  /// Replaces the whole book by [newData]: one atomic journal replacement (compacted), then memory.
  Future<void> replaceWith(CafeData newData) async {
    final snap = newData.snapshot();
    final changes = <Change>[
      for (final col in Col.all)
        for (final e in snap[col]!.entries) Change(col, e.key, e.value),
    ];
    final lines = changes.isEmpty ? <String>[] : [encodeBatch(changes, now)];
    await journal.replaceAll(lines);
    data = newData;
    _notify();
  }
}
