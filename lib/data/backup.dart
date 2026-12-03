/// Backup & restore. One JSON file holds the whole business. It is checked completely BEFORE anything is replaced.
library;

import 'dart:convert';

import '../domain/book.dart';
import '../domain/models.dart';
import '../domain/sha256.dart';
import '../domain/store.dart';

const String kBackupFormat = 'cafe-manager-backup';

/// Bump when the stored shape changes. Older files must keep loading (additive changes only).
const int kSchemaVersion = 1;

class BackupException implements Exception {
  const BackupException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => 'BackupException($code): $message';
}

/// JSON with object keys sorted at every level, so the same data always gives the same text (and checksum).
String canonicalJson(Object? v) => jsonEncode(_sorted(v));

Object? _sorted(Object? v) {
  if (v is Map) {
    final keys = v.keys.map((k) => k.toString()).toList()..sort();
    return {for (final k in keys) k: _sorted(v[k])};
  }
  if (v is List) return v.map(_sorted).toList();
  return v;
}

class BackupInfo {
  const BackupInfo({
    required this.schemaVersion,
    required this.createdAt,
    required this.businessId,
    required this.businessName,
    required this.counts,
    required this.appVersion,
  });
  final int schemaVersion;
  final DateTime createdAt;
  final String businessId;
  final String businessName;
  final Map<String, int> counts;
  final String appVersion;

  int get recordCount => counts.values.fold(0, (a, b) => a + b);
}

class ParsedBackup {
  const ParsedBackup(this.info, this.data);
  final BackupInfo info;
  final CafeData data;
}

String backupFileName(DateTime createdAt) {
  final d = createdAt.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return 'cafe-manager-backup-${d.year}${two(d.month)}${two(d.day)}-${two(d.hour)}${two(d.minute)}${two(d.second)}.json';
}

/// Builds the backup text for [data]. Throws when there is no business profile yet.
String exportBackup(CafeData data, {required DateTime createdAt, String appVersion = '1.0.0'}) {
  final profile = data.profile;
  if (profile == null) throw const BackupException('noProfile', 'لا توجد بيانات نشاط لعمل نسخة احتياطية');
  final snap = data.snapshot();
  final counts = {for (final e in snap.entries) e.key: e.value.length};
  return jsonEncode({
    'format': kBackupFormat,
    'schemaVersion': kSchemaVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'appVersion': appVersion,
    'businessId': profile.businessId,
    'businessName': profile.name,
    'counts': counts,
    'data': snap,
    'checksum': sha256Hex(canonicalJson(snap)),
  });
}

/// Checks a backup file completely and returns its content. Never touches the current book.
ParsedBackup parseBackup(String text) {
  final Object? root;
  try {
    root = jsonDecode(text);
  } catch (_) {
    throw const BackupException('notJson', 'الملف تالف أو ليس نسخة احتياطية');
  }
  if (root is! Map || root['format'] != kBackupFormat) {
    throw const BackupException('notBackup', 'هذا الملف ليس نسخة احتياطية من مدير الكافيه');
  }
  final version = root['schemaVersion'];
  if (version is! int) throw const BackupException('corrupt', 'رقم إصدار النسخة غير موجود');
  if (version > kSchemaVersion) {
    throw const BackupException('incompatible', 'النسخة من إصدار أحدث من التطبيق، حدّث التطبيق أولًا');
  }
  final rawData = root['data'];
  if (rawData is! Map) throw const BackupException('corrupt', 'بيانات النسخة غير موجودة');
  if (sha256Hex(canonicalJson(rawData)) != root['checksum']) {
    throw const BackupException('checksum', 'الملف تالف أو تم تعديله (فشل فحص السلامة)');
  }
  final CafeData data;
  try {
    final snap = <String, Map<String, Map<String, dynamic>>>{};
    for (final col in Col.all) {
      final records = rawData[col];
      if (records == null) continue;
      snap[col] = {
        for (final e in (records as Map).entries) e.key as String: Map<String, dynamic>.from(e.value as Map),
      };
    }
    data = CafeData.fromSnapshot(snap);
  } catch (_) {
    throw const BackupException('corrupt', 'سجلات داخل النسخة غير صالحة');
  }
  final declared = root['counts'];
  final actual = data.counts();
  if (declared is! Map) throw const BackupException('corrupt', 'عدد السجلات غير موجود');
  for (final col in Col.all) {
    if ((declared[col] ?? 0) != actual[col]) {
      throw const BackupException('corrupt', 'عدد السجلات لا يطابق محتوى الملف');
    }
  }
  final profile = data.profile;
  if (profile == null || profile.businessId != root['businessId']) {
    throw const BackupException('corrupt', 'هوية النشاط داخل الملف غير مطابقة');
  }
  _checkReferences(data);
  final DateTime createdAt;
  try {
    createdAt = DateTime.parse(root['createdAt'] as String).toUtc();
  } catch (_) {
    throw const BackupException('corrupt', 'تاريخ النسخة غير صالح');
  }
  return ParsedBackup(
    BackupInfo(
      schemaVersion: version,
      createdAt: createdAt,
      businessId: profile.businessId,
      businessName: profile.name,
      counts: actual,
      appVersion: (root['appVersion'] as String?) ?? '',
    ),
    data,
  );
}

void _checkReferences(CafeData d) {
  void bad(String what) => throw BackupException('corrupt', 'ارتباط مفقود داخل النسخة: $what');
  if (d.days.values.where((x) => x.isOpen).length > 1) bad('أكثر من يوم مفتوح');
  for (final t in d.txs.values) {
    if (!d.days.containsKey(t.dayId)) bad('عملية بدون يوم');
    if (t.shiftId != null && !d.shifts.containsKey(t.shiftId)) bad('عملية بدون شيفت');
    if (t.partyId != null && !d.parties.containsKey(t.partyId)) bad('عملية بدون طرف');
    if (t.employeeId != null && !d.employees.containsKey(t.employeeId)) bad('عملية بدون موظف');
  }
  for (final s in d.shifts.values) {
    if (!d.days.containsKey(s.dayId)) bad('شيفت بدون يوم');
  }
  for (final a in d.attendance.values) {
    if (!d.days.containsKey(a.dayId) || !d.employees.containsKey(a.employeeId)) bad('حضور بدون يوم أو موظف');
  }
  for (final c in d.closings.values) {
    final ok = c.kind == ClosingKind.day ? d.days.containsKey(c.refId) : d.shifts.containsKey(c.refId);
    if (!ok) bad('إقفال بدون مرجع');
  }
}

class RestoreResult {
  const RestoreResult({required this.restored, required this.autoBackupText});
  final BackupInfo restored;

  /// The automatic backup of the data that was replaced (null when the book was empty).
  final String? autoBackupText;
}

/// Restores [text] into [book]. Order of safety:
/// 1) the file is fully checked, 2) a different business is refused unless [allowDifferentBusiness],
/// 3) the current data is backed up through [saveAutoBackup] (if that fails nothing is replaced), 4) one atomic replace.
Future<RestoreResult> restoreBackup(
  CafeBook book,
  String text, {
  Future<void> Function(String fileName, String content)? saveAutoBackup,
  bool allowDifferentBusiness = false,
}) async {
  final parsed = parseBackup(text);
  final current = book.data;
  String? autoText;
  if (current.profile != null && current.hasBusinessRecords) {
    if (current.profile!.businessId != parsed.info.businessId && !allowDifferentBusiness) {
      throw const BackupException(
        'differentBusiness',
        'هذه النسخة تخص نشاطًا مختلفًا عن البيانات الموجودة. الاستعادة ستستبدل كل البيانات الحالية.',
      );
    }
    if (saveAutoBackup == null) {
      throw const BackupException('noAutoBackup', 'تعذر حفظ نسخة احتياطية من البيانات الحالية قبل الاستبدال');
    }
    final stamp = book.now;
    autoText = exportBackup(current, createdAt: stamp);
    try {
      await saveAutoBackup(backupFileName(stamp), autoText);
    } catch (_) {
      throw const BackupException('autoBackupFailed', 'تعذر حفظ نسخة من البيانات الحالية، لم يتم أي استبدال');
    }
  }
  await book.replaceWith(parsed.data);
  return RestoreResult(restored: parsed.info, autoBackupText: autoText);
}
