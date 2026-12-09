/// Unique ids for records. Injected so tests are deterministic.
library;

import 'dart:math';

abstract class IdGenerator {
  String next(String prefix);
}

/// Random ids: prefix + microseconds in base 36 + 6 random base-36 characters.
class RandomIdGenerator implements IdGenerator {
  RandomIdGenerator([Random? random]) : _random = random ?? Random.secure();
  final Random _random;
  static const _chars = '0123456789abcdefghijklmnopqrstuvwxyz';

  @override
  String next(String prefix) {
    final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final r = List.generate(6, (_) => _chars[_random.nextInt(_chars.length)]).join();
    return '$prefix-$t$r';
  }
}

/// Predictable ids for tests: `tx-1`, `tx-2`, ...
class SequentialIdGenerator implements IdGenerator {
  SequentialIdGenerator([this.tag = '']);

  /// Lets two generators in one test produce different ids.
  final String tag;
  int _n = 0;

  @override
  String next(String prefix) => '$prefix-$tag${++_n}';
}
