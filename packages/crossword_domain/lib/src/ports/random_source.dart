/// Source of randomness with an injectable seed, for reproducible tests.
abstract interface class RandomSource {
  /// A random integer from 0 (inclusive) to [max] (exclusive).
  int nextInt(int max);
}
