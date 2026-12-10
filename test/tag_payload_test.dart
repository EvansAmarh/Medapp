import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:poda/services/id_generator.dart';
import 'package:poda/services/tag_payload.dart';

/// Builds an NFC Forum text record payload the way tag writers do.
Uint8List textPayload(String text, {String lang = 'en'}) {
  final langBytes = ascii.encode(lang);
  return Uint8List.fromList([langBytes.length, ...langBytes, ...utf8.encode(text)]);
}

void main() {
  group('decodeTextRecord', () {
    test('reads text after a 2-letter language code', () {
      expect(TagPayload.decodeTextRecord(textPayload('PD-ABCD-EFGH-JKLM')),
          'PD-ABCD-EFGH-JKLM');
    });

    test('reads text after a longer language code (old app cut this wrongly)', () {
      expect(TagPayload.decodeTextRecord(textPayload('12345', lang: 'en-US')), '12345');
    });

    test('decodes UTF-8 text', () {
      expect(TagPayload.decodeTextRecord(textPayload('Paracétamol')), 'Paracétamol');
    });

    test('decodes UTF-16 text when the flag is set', () {
      final body = <int>[];
      for (final unit in 'AB1'.codeUnits) {
        body..add(unit >> 8)..add(unit & 0xFF);
      }
      final payload = Uint8List.fromList([0x80 | 2, ...ascii.encode('en'), ...body]);
      expect(TagPayload.decodeTextRecord(payload), 'AB1');
    });

    test('rejects empty or truncated payloads', () {
      expect(TagPayload.decodeTextRecord(Uint8List(0)), isNull);
      expect(TagPayload.decodeTextRecord(Uint8List.fromList([5, 0x65])), isNull);
    });
  });

  group('normalizeId', () {
    test('trims whitespace', () {
      expect(TagPayload.normalizeId('  PD-1234  '), 'PD-1234');
    });

    test('strips the poda:// prefix', () {
      expect(TagPayload.normalizeId('poda://verify/PD-ABCD'), 'PD-ABCD');
    });

    test('accepts legacy IDs typed by admins', () {
      expect(TagPayload.normalizeId('12345'), '12345');
    });

    test('rejects values that cannot be Firestore document IDs', () {
      expect(TagPayload.normalizeId(''), isNull);
      expect(TagPayload.normalizeId('   '), isNull);
      expect(TagPayload.normalizeId('https://example.com/x'), isNull);
      expect(TagPayload.normalizeId('..'), isNull);
      expect(TagPayload.normalizeId('__name__'), isNull);
      expect(TagPayload.normalizeId('a' * 129), isNull);
    });
  });

  group('IdGenerator', () {
    test('product IDs have the expected shape', () {
      final gen = IdGenerator();
      for (var i = 0; i < 200; i++) {
        expect(IdGenerator.productIdPattern.hasMatch(gen.productId()), isTrue);
      }
    });

    test('product IDs do not repeat', () {
      final gen = IdGenerator();
      final ids = {for (var i = 0; i < 5000; i++) gen.productId()};
      expect(ids.length, 5000);
    });

    test('product IDs survive normalizeId unchanged', () {
      final id = IdGenerator().productId();
      expect(TagPayload.normalizeId(id), id);
    });
  });
}
