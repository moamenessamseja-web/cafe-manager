import 'package:cafe_manager/domain/money.dart';
import 'package:cafe_manager/domain/sha256.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('money', () {
    test('formats with English digits, thousands separators and optional piasters', () {
      expect(formatMoney(0), equals('0'));
      expect(formatMoney(150000), equals('1,500'));
      expect(formatMoney(150050), equals('1,500.50'));
      expect(formatMoney(5), equals('0.05'));
      expect(formatMoney(-2500), equals('-25'));
      expect(formatMoney(123456789), equals('1,234,567.89'));
    });

    test('parses English and Arabic-Indic digits', () {
      expect(parseMoney('1500'), equals(150000));
      expect(parseMoney('١٥٠٠'), equals(150000));
      expect(parseMoney('12.5'), equals(1250));
      expect(parseMoney('١٢٫٥٠'), equals(1250));
      expect(parseMoney('1,500.25'), equals(150025));
      expect(parseMoney(' 7 '), equals(700));
    });

    test('rejects garbage, negatives and more than two decimals', () {
      expect(parseMoney(''), isNull);
      expect(parseMoney('abc'), isNull);
      expect(parseMoney('-5'), isNull);
      expect(parseMoney('1.234'), isNull);
      expect(parseMoney('1..2'), isNull);
      expect(parseMoney('12ج'), isNull);
    });

    test('format then parse gives the same value', () {
      for (final v in [0, 1, 99, 100, 101, 99999, 100000, 123456]) {
        expect(parseMoney(formatMoney(v)), equals(v));
      }
    });

    test('quantity needs a positive number', () {
      expect(parseQuantity('2.5'), equals(2.5));
      expect(parseQuantity('0'), isNull);
      expect(parseQuantity('x'), isNull);
    });
  });

  group('sha256', () {
    test('matches the standard test vectors', () {
      expect(sha256Hex(''), equals('e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'));
      expect(sha256Hex('abc'), equals('ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'));
      expect(
        sha256Hex('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
        equals('248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1'),
      );
    });

    test('works on Arabic text and on long input (many blocks)', () {
      expect(sha256Hex('مدير الكافيه').length, equals(64));
      expect(sha256Hex('a' * 1000000), equals('cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0'));
    });
  });
}
