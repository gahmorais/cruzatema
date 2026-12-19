/// 32-bit FNV-1a hash of the UTF-16 code units of [input].
///
/// Stable across platforms and Dart versions (unlike `String.hashCode`), so
/// it is safe for picking the daily puzzle. For ASCII input the result equals
/// FNV-1a over the UTF-8 bytes, which keeps it reproducible in other
/// languages.
int fnv1a32(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash;
}
