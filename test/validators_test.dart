import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/validators.dart';

void main() {
  group('Validators.username', () {
    test('accepts lowercase letters, numbers and underscore', () {
      for (final ok in ['abc', 'joshua_l', 'j_2', 'a1b2c3', '___', 'abcdefghijklmnopqrst']) {
        expect(Validators.username(ok), isNull, reason: ok);
      }
    });

    test('rejects empty / null', () {
      expect(Validators.username(''), isNotNull);
      expect(Validators.username(null), isNotNull);
    });

    test('enforces 3–20 characters', () {
      expect(Validators.username('ab'), contains('At least'));
      expect(Validators.username('abcdefghijklmnopqrstu'), contains('At most')); // 21
    });

    test('rejects uppercase, spaces and symbols', () {
      for (final bad in ['Josh', 'josh lawson', 'josh.l', 'josh-l', 'jösh', 'josh!', '@josh']) {
        expect(Validators.username(bad), isNotNull, reason: bad);
      }
    });
  });

  group('Validators.displayName', () {
    test('requires non-blank, max 40', () {
      expect(Validators.displayName('J'), isNull);
      expect(Validators.displayName('   '), isNotNull);
      expect(Validators.displayName('x' * 41), isNotNull);
    });
  });

  group('Validators.email / password', () {
    test('email', () {
      expect(Validators.email('you@example.com'), isNull);
      expect(Validators.email(' you@example.com '), isNull);
      expect(Validators.email('you@example'), isNotNull);
      expect(Validators.email('not an email'), isNotNull);
    });

    test('password needs 8+ characters', () {
      expect(Validators.password('1234567'), isNotNull);
      expect(Validators.password('12345678'), isNull);
    });
  });
}
