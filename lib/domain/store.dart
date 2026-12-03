/// The in-memory book (rebuilt from the journal) and the change records the journal is made of.
library;

import 'dart:convert';

import 'models.dart';

/// One upsert (json != null) or removal (json == null) of a record.
class Change {
  const Change(this.collection, this.id, this.json);
  final String collection;
  final String id;
  final Map<String, dynamic>? json;

  Map<String, dynamic> toJson() => {'c': collection, 'id': id, 'v': json};
  factory Change.fromJson(Map<String, dynamic> j) => Change(
        j['c'] as String,
        j['id'] as String,
        j['v'] == null ? null : Map<String, dynamic>.from(j['v'] as Map),
      );
}

class CorruptJournal implements Exception {
  CorruptJournal(this.lineNumber, this.reason);
  final int lineNumber;
  final String reason;
  @override
  String toString() => 'corrupt journal at line $lineNumber: $reason';
}

String encodeBatch(List<Change> changes, DateTime at) =>
    jsonEncode({'t': at.toUtc().toIso8601String(), 'b': changes.map((c) => c.toJson()).toList()});

class CafeData {
  CafeData();

  Profile? profile;
  final Map<String, Employee> employees = {};
  final Map<String, Party> parties = {};
  final Map<String, ShortageItem> shortages = {};
  final Map<String, FinTx> txs = {};
  final Map<String, Attendance> attendance = {};
  final Map<String, OperatingDay> days = {};
  final Map<String, ShiftSession> shifts = {};
  final Map<String, ClosingRecord> closings = {};
  final Map<String, AuditEntry> audit = {};

  /// Set when loading dropped a torn last journal line (a write that did not finish).
  bool droppedTornTail = false;

  void apply(Change c) {
    final j = c.json;
    switch (c.collection) {
      case Col.profile:
        profile = j == null ? null : Profile.fromJson(j);
      case Col.employee:
        _put(employees, c.id, j, Employee.fromJson);
      case Col.party:
        _put(parties, c.id, j, Party.fromJson);
      case Col.shortage:
        _put(shortages, c.id, j, ShortageItem.fromJson);
      case Col.tx:
        _put(txs, c.id, j, FinTx.fromJson);
      case Col.attendance:
        _put(attendance, c.id, j, Attendance.fromJson);
      case Col.day:
        _put(days, c.id, j, OperatingDay.fromJson);
      case Col.shift:
        _put(shifts, c.id, j, ShiftSession.fromJson);
      case Col.closing:
        _put(closings, c.id, j, ClosingRecord.fromJson);
      case Col.audit:
        _put(audit, c.id, j, AuditEntry.fromJson);
      default:
        throw FormatException('unknown collection ${c.collection}');
    }
  }

  static void _put<T>(Map<String, T> m, String id, Map<String, dynamic>? j, T Function(Map<String, dynamic>) parse) {
    if (j == null) {
      m.remove(id);
    } else {
      m[id] = parse(j);
    }
  }

  /// Rebuilds the book by replaying the journal. A broken LAST line is dropped (an unfinished write);
  /// a broken line anywhere else means real corruption and throws [CorruptJournal] (nothing is deleted).
  static CafeData fromJournal(List<String> lines) {
    final data = CafeData();
    for (var i = 0; i < lines.length; i++) {
      try {
        final obj = jsonDecode(lines[i]) as Map<String, dynamic>;
        final batch = (obj['b'] as List).map((e) => Change.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        final probe = CafeData();
        for (final c in batch) {
          probe.apply(c);
        }
        for (final c in batch) {
          data.apply(c);
        }
      } catch (e) {
        if (i == lines.length - 1) {
          data.droppedTornTail = true;
        } else {
          throw CorruptJournal(i + 1, e.toString());
        }
      }
    }
    return data;
  }

  /// Every record as json, grouped by collection (the backup body and the base of a compacted journal).
  Map<String, Map<String, Map<String, dynamic>>> snapshot() => {
        Col.profile: {if (profile != null) profile!.id: profile!.toJson()},
        Col.employee: {for (final e in employees.values) e.id: e.toJson()},
        Col.party: {for (final e in parties.values) e.id: e.toJson()},
        Col.shortage: {for (final e in shortages.values) e.id: e.toJson()},
        Col.tx: {for (final e in txs.values) e.id: e.toJson()},
        Col.attendance: {for (final e in attendance.values) e.id: e.toJson()},
        Col.day: {for (final e in days.values) e.id: e.toJson()},
        Col.shift: {for (final e in shifts.values) e.id: e.toJson()},
        Col.closing: {for (final e in closings.values) e.id: e.toJson()},
        Col.audit: {for (final e in audit.values) e.id: e.toJson()},
      };

  static CafeData fromSnapshot(Map<String, Map<String, Map<String, dynamic>>> snap) {
    final data = CafeData();
    for (final col in Col.all) {
      final records = snap[col] ?? const {};
      for (final e in records.entries) {
        data.apply(Change(col, e.key, e.value));
      }
    }
    return data;
  }

  Map<String, int> counts() => {for (final e in snapshot().entries) e.key: e.value.length};

  /// True when the book holds real business content (not only the profile and its audit trail).
  bool get hasBusinessRecords =>
      employees.isNotEmpty ||
      parties.isNotEmpty ||
      shortages.isNotEmpty ||
      txs.isNotEmpty ||
      days.isNotEmpty ||
      shifts.isNotEmpty ||
      attendance.isNotEmpty;

  int get recordCount => counts().values.fold(0, (a, b) => a + b);

  /// The single open operating day, or null.
  OperatingDay? get openDay {
    for (final d in days.values) {
      if (d.isOpen) return d;
    }
    return null;
  }

  List<ShiftSession> shiftsOfDay(String dayId) {
    final l = shifts.values.where((s) => s.dayId == dayId).toList()..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return l;
  }

  List<FinTx> txsOfDay(String dayId, {bool onlyActive = true}) =>
      txs.values.where((t) => t.dayId == dayId && (!onlyActive || t.isActive)).toList();

  List<FinTx> get activeTxs => txs.values.where((t) => t.isActive).toList();

  /// The latest closing that is still in force for a shift or a day.
  ClosingRecord? activeClosing(ClosingKind kind, String refId) {
    ClosingRecord? best;
    for (final c in closings.values) {
      if (c.kind == kind && c.refId == refId && !c.superseded) {
        if (best == null || c.createdAt.isAfter(best.createdAt)) best = c;
      }
    }
    return best;
  }
}
