/// Thrown when puzzle content does not follow the JSON contract in
/// `schema/`.
final class ContentFormatException implements Exception {
  /// Creates the exception for the field at [path].
  const new(this.path, this.message);

  /// JSON path of the offending field, for example `entries[2].answer`.
  final String path;

  /// What is wrong with it.
  final String message;

  @override
  String toString() => 'ContentFormatException($path: $message)';
}

/// Thrown for a `schemaVersion` this app version cannot read.
final class UnsupportedSchemaVersionException extends ContentFormatException {
  /// Creates the exception for [version].
  new(this.version) : super(r'$.schemaVersion', 'unsupported version $version');

  /// The version found in the file.
  final Object? version;
}

/// Typed, path-aware access to a decoded JSON object.
final class JsonReader {
  /// Wraps [json], which must be a JSON object, found at [path].
  factory(Object? json, [String path = r'$']) {
    if (json is! Map<String, Object?>) {
      throw ContentFormatException(path, 'expected an object');
    }
    return JsonReader._(json, path);
  }

  new _(this._json, this.path);

  final Map<String, Object?> _json;

  /// JSON path of this object.
  final String path;

  static final _slug = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

  /// Rejects keys outside [allowed] (the contract has no optional extras:
  /// new fields mean a new `schemaVersion`).
  void onlyKeys(Set<String> allowed) {
    for (final key in _json.keys) {
      if (!allowed.contains(key)) {
        throw ContentFormatException('$path.$key', 'unknown property');
      }
    }
  }

  T _get<T>(String key, String expected) {
    if (!_json.containsKey(key)) {
      throw ContentFormatException('$path.$key', 'missing');
    }
    final value = _json[key];
    if (value is! T) {
      throw ContentFormatException('$path.$key', 'expected $expected');
    }
    return value;
  }

  /// The raw value of [key], which must be present.
  Object? raw(String key) => _get<Object?>(key, 'a value');

  /// A string.
  String string(String key) => _get<String>(key, 'a string');

  /// A string matching the slug pattern (`brasil-capitais-001`).
  String slug(String key) {
    final value = string(key);
    if (!_slug.hasMatch(value)) {
      throw ContentFormatException('$path.$key', 'not a valid id: "$value"');
    }
    return value;
  }

  /// An integer from [min] to [max], inclusive.
  int integer(String key, {int min = 0, int max = 1 << 31}) {
    final value = _get<int>(key, 'an integer');
    if (value < min || value > max) {
      throw ContentFormatException(
        '$path.$key',
        '$value out of range $min..$max',
      );
    }
    return value;
  }

  /// One of [values], matched by name.
  T enumValue<T extends Enum>(String key, List<T> values) {
    final name = string(key);
    for (final value in values) {
      if (value.name == name) return value;
    }
    throw ContentFormatException(
      '$path.$key',
      '"$name" is not one of ${values.map((v) => v.name).join(', ')}',
    );
  }

  /// A list with [min] to [max] items, each read by [item].
  List<T> list<T>(
    String key,
    T Function(Object? json, String path) item, {
    int min = 0,
    int max = 1 << 31,
  }) {
    final values = _get<List<Object?>>(key, 'an array');
    if (values.length < min || values.length > max) {
      throw ContentFormatException(
        '$path.$key',
        'expected $min..$max items, got ${values.length}',
      );
    }
    return [
      for (final (i, value) in values.indexed) item(value, '$path.$key[$i]'),
    ];
  }
}
