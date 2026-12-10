import 'dart:convert';
import 'dart:typed_data';

/// Encoding and decoding of the product ID stored on NFC tags and QR codes.
class TagPayload {
  TagPayload._();

  /// Optional prefix, so a QR code can also be a link in the future.
  static const String uriPrefix = 'poda://verify/';

  /// Turns raw tag, QR or typed text into a product ID, or null if it cannot
  /// be one. IDs are Firestore document IDs, so they must not contain "/".
  static String? normalizeId(String raw) {
    var value = raw.trim();
    if (value.toLowerCase().startsWith(uriPrefix)) {
      value = value.substring(uriPrefix.length).trim();
    }
    if (value.isEmpty || value.length > 128) return null;
    if (value.contains('/') || value == '.' || value == '..') return null;
    if (value.startsWith('__') && value.endsWith('__')) return null;
    if (value.contains(RegExp(r'[\x00-\x1F]'))) return null;
    return value;
  }

  /// Decodes the payload of an NFC Forum "Text" record (type "T").
  ///
  /// Byte 0 is a status byte: bit 7 = UTF-16 flag, bits 0-5 = length of the
  /// language code that follows. The text comes after the language code.
  static String? decodeTextRecord(Uint8List payload) {
    if (payload.isEmpty) return null;
    final status = payload[0];
    final languageLength = status & 0x3F;
    final start = 1 + languageLength;
    if (start > payload.length) return null;
    final body = payload.sublist(start);
    final isUtf16 = (status & 0x80) != 0;
    return isUtf16 ? _decodeUtf16(body) : utf8.decode(body, allowMalformed: true);
  }

  static String _decodeUtf16(Uint8List bytes) {
    var bigEndian = true;
    var offset = 0;
    if (bytes.length >= 2) {
      if (bytes[0] == 0xFF && bytes[1] == 0xFE) {
        bigEndian = false;
        offset = 2;
      } else if (bytes[0] == 0xFE && bytes[1] == 0xFF) {
        offset = 2;
      }
    }
    final units = <int>[];
    for (var i = offset; i + 1 < bytes.length; i += 2) {
      units.add(bigEndian
          ? (bytes[i] << 8) | bytes[i + 1]
          : (bytes[i + 1] << 8) | bytes[i]);
    }
    return String.fromCharCodes(units);
  }
}
