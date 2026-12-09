/// Where the journal lives. One line of text = one atomic batch of changes.
/// A line is either fully written or it is not there: a torn last line is detected and ignored on load.
library;

import 'dart:io';

abstract class JournalStore {
  Future<List<String>> readLines();

  /// Appends one line and returns only after it is durably handed to the file system. Throws on failure.
  Future<void> appendLine(String line);

  /// Replaces the whole journal atomically (write a temp file, then rename). Used by restore.
  Future<void> replaceAll(List<String> lines);
}

class MemoryJournalStore implements JournalStore {
  MemoryJournalStore([List<String>? initial]) : lines = List<String>.from(initial ?? const []);
  final List<String> lines;

  /// Tests set this to simulate a disk failure on the next append.
  bool failNextAppend = false;

  @override
  Future<List<String>> readLines() async => List<String>.from(lines);

  @override
  Future<void> appendLine(String line) async {
    if (failNextAppend) {
      failNextAppend = false;
      throw const FileSystemException('simulated write failure');
    }
    lines.add(line);
  }

  @override
  Future<void> replaceAll(List<String> newLines) async {
    lines
      ..clear()
      ..addAll(newLines);
  }
}

class FileJournalStore implements JournalStore {
  FileJournalStore(this.path);
  final String path;

  File get _file => File(path);

  @override
  Future<List<String>> readLines() async {
    if (!await _file.exists()) return [];
    final text = await _file.readAsString();
    return text.split('\n').where((l) => l.trim().isNotEmpty).toList();
  }

  @override
  Future<void> appendLine(String line) async {
    assert(!line.contains('\n'));
    final raf = await _file.open(mode: FileMode.append);
    try {
      await raf.writeString('$line\n');
      await raf.flush();
    } finally {
      await raf.close();
    }
  }

  @override
  Future<void> replaceAll(List<String> lines) async {
    final tmp = File('$path.tmp');
    final raf = await tmp.open(mode: FileMode.write);
    try {
      await raf.writeString(lines.map((l) => '$l\n').join());
      await raf.flush();
    } finally {
      await raf.close();
    }
    await tmp.rename(path);
  }
}
