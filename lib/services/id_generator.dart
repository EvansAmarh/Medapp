import 'dart:math';

/// Generates random IDs that cannot be guessed.
///
/// The alphabet leaves out 0/O and 1/I so printed codes are easy to type.
class IdGenerator {
  IdGenerator({Random? random}) : _random = random ?? Random.secure();

  static const String alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

  final Random _random;

  /// A product ID such as "PD-7KQ4-M2XH-9TRA" (12 random characters, 60 bits).
  String productId() {
    final chars = randomString(12);
    return 'PD-${chars.substring(0, 4)}-${chars.substring(4, 8)}-${chars.substring(8)}';
  }

  String randomString(int length) {
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      buffer.write(alphabet[_random.nextInt(alphabet.length)]);
    }
    return buffer.toString();
  }

  static final RegExp productIdPattern =
      RegExp(r'^PD-[2-9A-HJ-NP-Z]{4}-[2-9A-HJ-NP-Z]{4}-[2-9A-HJ-NP-Z]{4}$');
}
