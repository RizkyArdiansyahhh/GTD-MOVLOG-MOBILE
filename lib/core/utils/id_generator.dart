import 'dart:math';

/// Pure Dart offline ID generator for Crockford Base32 ULIDs and RFC-4122 UUIDv4.
class IdGenerator {
  static final _random = Random.secure();

  /// Generates a standard RFC-4122 UUIDv4 string.
  static String generateUuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // Version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // Variant 10
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  /// Generates a standard 26-character Crockford Base32 ULID string.
  static String generateUlid() {
    const encoding = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
    var time = DateTime.now().millisecondsSinceEpoch;
    final timeChars = List<String>.filled(10, '');
    for (var i = 9; i >= 0; i--) {
      timeChars[i] = encoding[time % 32];
      time = time ~/ 32;
    }
    final randChars = List<String>.generate(
      16,
      (_) => encoding[_random.nextInt(32)],
    );
    return timeChars.join() + randChars.join();
  }
}
