/// Entities of the café book. Pure Dart. Every entity has an id and a JSON form (the journal and the backup use it).
library;

DateTime _dt(Object? v) => DateTime.parse(v as String).toUtc();
DateTime? _dtn(Object? v) => v == null ? null : _dt(v);
String _s(DateTime d) => d.toUtc().toIso8601String();
String? _sn(DateTime? d) => d == null ? null : _s(d);

/// Collection names used by the journal, the snapshot and the backup.
class Col {
  const Col._();
  static const profile = 'profile';
  static const employee = 'employee';
  static const party = 'party';
  static const shortage = 'shortage';
  static const tx = 'tx';
  static const attendance = 'attendance';
  static const day = 'day';
  static const shift = 'shift';
  static const closing = 'closing';
  static const audit = 'audit';

  static const all = [profile, employee, party, shortage, tx, attendance, day, shift, closing, audit];
}

enum TxType {
  cashSale,
  creditSale,
  customerCollection,
  supplierDelivery,
  supplierPayment,
  advanceGiven,
  advanceRepaid,
  salaryPaid,
  expense,
  otherCashIn,
  otherCashOut,
}

/// Who a transaction must be linked to.
enum Counterparty { none, customer, supplier, employee }

extension TxTypeRules on TxType {
  /// +1 cash comes into the drawer, -1 goes out, 0 no cash moves (credit sale, delivery on credit).
  int get cashSign {
    switch (this) {
      case TxType.cashSale:
      case TxType.customerCollection:
      case TxType.advanceRepaid:
      case TxType.otherCashIn:
        return 1;
      case TxType.supplierPayment:
      case TxType.advanceGiven:
      case TxType.salaryPaid:
      case TxType.expense:
      case TxType.otherCashOut:
        return -1;
      case TxType.creditSale:
      case TxType.supplierDelivery:
        return 0;
    }
  }

  Counterparty get counterparty {
    switch (this) {
      case TxType.creditSale:
      case TxType.customerCollection:
        return Counterparty.customer;
      case TxType.supplierDelivery:
      case TxType.supplierPayment:
        return Counterparty.supplier;
      case TxType.advanceGiven:
      case TxType.advanceRepaid:
      case TxType.salaryPaid:
        return Counterparty.employee;
      default:
        return Counterparty.none;
    }
  }

  bool get isSale => this == TxType.cashSale || this == TxType.creditSale;

  /// Effect on the balance a customer owes us (+ they owe more, - they paid).
  int get customerSign => this == TxType.creditSale ? 1 : (this == TxType.customerCollection ? -1 : 0);

  /// Effect on the balance we owe a supplier.
  int get supplierSign => this == TxType.supplierDelivery ? 1 : (this == TxType.supplierPayment ? -1 : 0);

  /// Effect on the advance an employee still owes us.
  int get advanceSign => this == TxType.advanceGiven ? 1 : (this == TxType.advanceRepaid ? -1 : 0);
}

enum TxStatus { active, voided, superseded }

enum PartyKind { customer, supplier }

enum AttendanceStatus { present, absent }

enum ShortageStatus { notDone, ordered, bought }

enum OpenState { open, closed }

enum ClosingKind { shift, day }

T _enum<T extends Enum>(List<T> values, Object? name) => values.firstWhere((e) => e.name == name);

class ShiftDef {
  const ShiftDef({required this.id, required this.name, required this.startMinutes, required this.endMinutes});
  final String id;
  final String name;

  /// Minutes after midnight. A shift may end "before" it starts (it crosses midnight).
  final int startMinutes;
  final int endMinutes;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'start': startMinutes, 'end': endMinutes};
  factory ShiftDef.fromJson(Map<String, dynamic> j) => ShiftDef(
        id: j['id'] as String,
        name: j['name'] as String,
        startMinutes: j['start'] as int,
        endMinutes: j['end'] as int,
      );
}

/// The business identity and settings. One per book. `businessId` never changes, it is what keeps two cafés apart.
class Profile {
  const Profile({
    required this.businessId,
    required this.name,
    required this.createdAt,
    this.logoBase64,
    this.accentColor,
    this.currencyLabel = 'جنيه',
    this.shiftDefs = const [],
    this.weeklyReport = true,
  });
  final String businessId;
  final String name;
  final DateTime createdAt;
  final String? logoBase64;

  /// ARGB colour value chosen by the owner, or null for the product colour.
  final int? accentColor;
  final String currencyLabel;
  final List<ShiftDef> shiftDefs;

  /// Friday 10:00 local reminder "your weekly summary is ready".
  final bool weeklyReport;

  String get id => 'main';

  Profile copyWith({
    String? name,
    String? logoBase64,
    bool clearLogo = false,
    int? accentColor,
    bool clearAccent = false,
    String? currencyLabel,
    List<ShiftDef>? shiftDefs,
    bool? weeklyReport,
  }) =>
      Profile(
        businessId: businessId,
        name: name ?? this.name,
        createdAt: createdAt,
        logoBase64: clearLogo ? null : (logoBase64 ?? this.logoBase64),
        accentColor: clearAccent ? null : (accentColor ?? this.accentColor),
        currencyLabel: currencyLabel ?? this.currencyLabel,
        shiftDefs: shiftDefs ?? this.shiftDefs,
        weeklyReport: weeklyReport ?? this.weeklyReport,
      );

  Map<String, dynamic> toJson() => {
        'businessId': businessId,
        'name': name,
        'createdAt': _s(createdAt),
        'logo': logoBase64,
        'accent': accentColor,
        'currency': currencyLabel,
        'shiftDefs': shiftDefs.map((e) => e.toJson()).toList(),
        'weeklyReport': weeklyReport,
      };
  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        businessId: j['businessId'] as String,
        name: j['name'] as String,
        createdAt: _dt(j['createdAt']),
        logoBase64: j['logo'] as String?,
        accentColor: j['accent'] as int?,
        currencyLabel: (j['currency'] as String?) ?? 'جنيه',
        shiftDefs: ((j['shiftDefs'] as List?) ?? const [])
            .map((e) => ShiftDef.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        weeklyReport: (j['weeklyReport'] as bool?) ?? true,
      );
}

class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.createdAt,
    this.role = '',
    this.phone,
    this.active = true,
  });
  final String id;
  final String name;
  final String role;
  final String? phone;
  final bool active;
  final DateTime createdAt;

  Employee copyWith({String? name, String? role, String? phone, bool? active}) => Employee(
        id: id,
        name: name ?? this.name,
        role: role ?? this.role,
        phone: phone ?? this.phone,
        active: active ?? this.active,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'role': role, 'phone': phone, 'active': active, 'createdAt': _s(createdAt)};
  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
        id: j['id'] as String,
        name: j['name'] as String,
        role: (j['role'] as String?) ?? '',
        phone: j['phone'] as String?,
        active: (j['active'] as bool?) ?? true,
        createdAt: _dt(j['createdAt']),
      );
}

class Party {
  const Party({
    required this.id,
    required this.name,
    required this.kind,
    required this.createdAt,
    this.phone,
    this.note,
    this.active = true,
  });
  final String id;
  final String name;
  final PartyKind kind;
  final String? phone;
  final String? note;
  final bool active;
  final DateTime createdAt;

  Party copyWith({String? name, String? phone, String? note, bool? active}) => Party(
        id: id,
        name: name ?? this.name,
        kind: kind,
        phone: phone ?? this.phone,
        note: note ?? this.note,
        active: active ?? this.active,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        'phone': phone,
        'note': note,
        'active': active,
        'createdAt': _s(createdAt),
      };
  factory Party.fromJson(Map<String, dynamic> j) => Party(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: _enum(PartyKind.values, j['kind']),
        phone: j['phone'] as String?,
        note: j['note'] as String?,
        active: (j['active'] as bool?) ?? true,
        createdAt: _dt(j['createdAt']),
      );
}

class ShortageItem {
  const ShortageItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.createdAt,
    required this.updatedAt,
    this.supplierId,
    this.status = ShortageStatus.notDone,
  });
  final String id;
  final String name;
  final double quantity;
  final String unit;
  final String? supplierId;
  final ShortageStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  ShortageItem copyWith({
    String? name,
    double? quantity,
    String? unit,
    String? supplierId,
    bool clearSupplier = false,
    ShortageStatus? status,
    required DateTime updatedAt,
  }) =>
      ShortageItem(
        id: id,
        name: name ?? this.name,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        supplierId: clearSupplier ? null : (supplierId ?? this.supplierId),
        status: status ?? this.status,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'supplierId': supplierId,
        'status': status.name,
        'createdAt': _s(createdAt),
        'updatedAt': _s(updatedAt),
      };
  factory ShortageItem.fromJson(Map<String, dynamic> j) => ShortageItem(
        id: j['id'] as String,
        name: j['name'] as String,
        quantity: (j['quantity'] as num).toDouble(),
        unit: j['unit'] as String,
        supplierId: j['supplierId'] as String?,
        status: _enum(ShortageStatus.values, j['status']),
        createdAt: _dt(j['createdAt']),
        updatedAt: _dt(j['updatedAt']),
      );
}

/// One financial transaction. Never deleted: it is voided or superseded with a reason, and the original stays.
class FinTx {
  const FinTx({
    required this.id,
    required this.type,
    required this.amount,
    required this.at,
    required this.dayId,
    required this.createdAt,
    this.partyId,
    this.employeeId,
    this.shiftId,
    this.category,
    this.note,
    this.status = TxStatus.active,
    this.replacesId,
    this.statusReason,
    this.statusAt,
  });
  final String id;
  final TxType type;

  /// Always positive piasters; the type decides the direction.
  final int amount;
  final DateTime at;
  final String dayId;
  final String? shiftId;
  final String? partyId;
  final String? employeeId;

  /// Expense label (gas, electricity...). Free text.
  final String? category;
  final String? note;
  final TxStatus status;

  /// When this record corrects an earlier one, the id of the earlier one.
  final String? replacesId;
  final String? statusReason;
  final DateTime? statusAt;
  final DateTime createdAt;

  bool get isActive => status == TxStatus.active;

  FinTx withStatus(TxStatus s, String reason, DateTime when) => FinTx(
        id: id,
        type: type,
        amount: amount,
        at: at,
        dayId: dayId,
        createdAt: createdAt,
        partyId: partyId,
        employeeId: employeeId,
        shiftId: shiftId,
        category: category,
        note: note,
        status: s,
        replacesId: replacesId,
        statusReason: reason,
        statusAt: when,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'at': _s(at),
        'dayId': dayId,
        'shiftId': shiftId,
        'partyId': partyId,
        'employeeId': employeeId,
        'category': category,
        'note': note,
        'status': status.name,
        'replacesId': replacesId,
        'statusReason': statusReason,
        'statusAt': _sn(statusAt),
        'createdAt': _s(createdAt),
      };
  factory FinTx.fromJson(Map<String, dynamic> j) => FinTx(
        id: j['id'] as String,
        type: _enum(TxType.values, j['type']),
        amount: j['amount'] as int,
        at: _dt(j['at']),
        dayId: j['dayId'] as String,
        shiftId: j['shiftId'] as String?,
        partyId: j['partyId'] as String?,
        employeeId: j['employeeId'] as String?,
        category: j['category'] as String?,
        note: j['note'] as String?,
        status: _enum(TxStatus.values, j['status']),
        replacesId: j['replacesId'] as String?,
        statusReason: j['statusReason'] as String?,
        statusAt: _dtn(j['statusAt']),
        createdAt: _dt(j['createdAt']),
      );
}

class Attendance {
  const Attendance({
    required this.id,
    required this.employeeId,
    required this.dayId,
    required this.status,
    required this.at,
    this.shiftId,
    this.note,
  });
  final String id;
  final String employeeId;
  final String dayId;
  final String? shiftId;
  final AttendanceStatus status;
  final DateTime at;
  final String? note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'dayId': dayId,
        'shiftId': shiftId,
        'status': status.name,
        'at': _s(at),
        'note': note,
      };
  factory Attendance.fromJson(Map<String, dynamic> j) => Attendance(
        id: j['id'] as String,
        employeeId: j['employeeId'] as String,
        dayId: j['dayId'] as String,
        shiftId: j['shiftId'] as String?,
        status: _enum(AttendanceStatus.values, j['status']),
        at: _dt(j['at']),
        note: j['note'] as String?,
      );
}

/// An operating day. It starts and ends when the owner says so (not at midnight).
class OperatingDay {
  const OperatingDay({
    required this.id,
    required this.openedAt,
    required this.openingCash,
    this.custodianId,
    this.state = OpenState.open,
    this.closedAt,
    this.countedCash,
  });
  final String id;
  final DateTime openedAt;
  final int openingCash;
  final String? custodianId;
  final OpenState state;
  final DateTime? closedAt;
  final int? countedCash;

  bool get isOpen => state == OpenState.open;

  OperatingDay copyWith({OpenState? state, DateTime? closedAt, int? countedCash, bool clearClose = false}) =>
      OperatingDay(
        id: id,
        openedAt: openedAt,
        openingCash: openingCash,
        custodianId: custodianId,
        state: state ?? this.state,
        closedAt: clearClose ? null : (closedAt ?? this.closedAt),
        countedCash: clearClose ? null : (countedCash ?? this.countedCash),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'openedAt': _s(openedAt),
        'openingCash': openingCash,
        'custodianId': custodianId,
        'state': state.name,
        'closedAt': _sn(closedAt),
        'countedCash': countedCash,
      };
  factory OperatingDay.fromJson(Map<String, dynamic> j) => OperatingDay(
        id: j['id'] as String,
        openedAt: _dt(j['openedAt']),
        openingCash: j['openingCash'] as int,
        custodianId: j['custodianId'] as String?,
        state: _enum(OpenState.values, j['state']),
        closedAt: _dtn(j['closedAt']),
        countedCash: j['countedCash'] as int?,
      );
}

class ShiftSession {
  const ShiftSession({
    required this.id,
    required this.dayId,
    required this.name,
    required this.startedAt,
    required this.openingCash,
    this.defId,
    this.custodianId,
    this.participantIds = const [],
    this.state = OpenState.open,
    this.endedAt,
    this.countedCash,
  });
  final String id;
  final String dayId;
  final String name;
  final String? defId;
  final DateTime startedAt;
  final int openingCash;
  final String? custodianId;
  final List<String> participantIds;
  final OpenState state;
  final DateTime? endedAt;
  final int? countedCash;

  bool get isOpen => state == OpenState.open;

  ShiftSession copyWith({OpenState? state, DateTime? endedAt, int? countedCash, bool clearClose = false}) => ShiftSession(
        id: id,
        dayId: dayId,
        name: name,
        defId: defId,
        startedAt: startedAt,
        openingCash: openingCash,
        custodianId: custodianId,
        participantIds: participantIds,
        state: state ?? this.state,
        endedAt: clearClose ? null : (endedAt ?? this.endedAt),
        countedCash: clearClose ? null : (countedCash ?? this.countedCash),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'dayId': dayId,
        'name': name,
        'defId': defId,
        'startedAt': _s(startedAt),
        'openingCash': openingCash,
        'custodianId': custodianId,
        'participantIds': participantIds,
        'state': state.name,
        'endedAt': _sn(endedAt),
        'countedCash': countedCash,
      };
  factory ShiftSession.fromJson(Map<String, dynamic> j) => ShiftSession(
        id: j['id'] as String,
        dayId: j['dayId'] as String,
        name: j['name'] as String,
        defId: j['defId'] as String?,
        startedAt: _dt(j['startedAt']),
        openingCash: j['openingCash'] as int,
        custodianId: j['custodianId'] as String?,
        participantIds: ((j['participantIds'] as List?) ?? const []).cast<String>(),
        state: _enum(OpenState.values, j['state']),
        endedAt: _dtn(j['endedAt']),
        countedCash: j['countedCash'] as int?,
      );
}

/// A saved closing of a shift or a day. `summary` is the numbers as they were when closed; `txIds` the records behind them.
class ClosingRecord {
  const ClosingRecord({
    required this.id,
    required this.kind,
    required this.refId,
    required this.createdAt,
    required this.summary,
    required this.txIds,
    this.superseded = false,
    this.reopenedAt,
    this.reopenReason,
  });
  final String id;
  final ClosingKind kind;
  final String refId;
  final DateTime createdAt;
  final Map<String, dynamic> summary;
  final List<String> txIds;
  final bool superseded;
  final DateTime? reopenedAt;
  final String? reopenReason;

  ClosingRecord asReopened(String reason, DateTime when) => ClosingRecord(
        id: id,
        kind: kind,
        refId: refId,
        createdAt: createdAt,
        summary: summary,
        txIds: txIds,
        superseded: true,
        reopenedAt: when,
        reopenReason: reason,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'refId': refId,
        'createdAt': _s(createdAt),
        'summary': summary,
        'txIds': txIds,
        'superseded': superseded,
        'reopenedAt': _sn(reopenedAt),
        'reopenReason': reopenReason,
      };
  factory ClosingRecord.fromJson(Map<String, dynamic> j) => ClosingRecord(
        id: j['id'] as String,
        kind: _enum(ClosingKind.values, j['kind']),
        refId: j['refId'] as String,
        createdAt: _dt(j['createdAt']),
        summary: Map<String, dynamic>.from(j['summary'] as Map),
        txIds: (j['txIds'] as List).cast<String>(),
        superseded: (j['superseded'] as bool?) ?? false,
        reopenedAt: _dtn(j['reopenedAt']),
        reopenReason: j['reopenReason'] as String?,
      );
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.action,
    required this.entityType,
    required this.entityId,
    this.detail,
  });
  final String id;
  final DateTime at;
  final String action;
  final String entityType;
  final String entityId;
  final String? detail;

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': _s(at),
        'action': action,
        'entityType': entityType,
        'entityId': entityId,
        'detail': detail,
      };
  factory AuditEntry.fromJson(Map<String, dynamic> j) => AuditEntry(
        id: j['id'] as String,
        at: _dt(j['at']),
        action: j['action'] as String,
        entityType: j['entityType'] as String,
        entityId: j['entityId'] as String,
        detail: j['detail'] as String?,
      );
}
