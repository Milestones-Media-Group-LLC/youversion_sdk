/// Defensive JSON decoding helpers enforcing strict Dart types.
library;

/// Converts a dynamic JSON object into a `Map<String, Object?>`.
Map<String, Object?> asJsonMap(Object? raw, {String context = 'JSON object'}) {
  if (raw is Map<String, Object?>) {
    return raw;
  }
  if (raw is Map<Object?, Object?>) {
    return <String, Object?>{
      for (final entry in raw.entries)
        if (entry.key != null) entry.key.toString(): entry.value,
    };
  }
  throw FormatException(
    'Expected object for $context, got ${raw.runtimeType}.',
  );
}

/// Converts a nullable dynamic JSON object into a `Map<String, Object?>?`.
Map<String, Object?>? asNullableJsonMap(
  Object? raw, {
  String context = 'JSON object',
}) {
  if (raw == null) return null;
  return asJsonMap(raw, context: context);
}

/// Converts a dynamic JSON array into a `List<Object?>`.
List<Object?> asJsonList(Object? raw, {String context = 'JSON array'}) {
  if (raw is List<Object?>) {
    return raw;
  }
  if (raw is List<dynamic>) {
    return List<Object?>.from(raw);
  }
  throw FormatException('Expected array for $context, got ${raw.runtimeType}.');
}

/// Reads a required [String] field from [json].
String readString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException(
    'Missing or invalid string for "$key" (got ${value.runtimeType}).',
  );
}

/// Reads an optional/nullable [String] field from [json].
String? readNullableString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is String) return value;
  return value.toString();
}

/// Reads a required [int] field from [json].
int readInt(Map<String, Object?> json, String key) {
  final value = readNullableInt(json, key);
  if (value != null) return value;
  throw FormatException(
    'Missing or invalid integer for "$key" (got ${json[key].runtimeType}).',
  );
}

/// Reads an optional/nullable [int] field from [json].
int? readNullableInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  throw FormatException(
    'Invalid integer for "$key" (got ${value.runtimeType}).',
  );
}

/// Reads a required [double] field from [json].
double readDouble(Map<String, Object?> json, String key) {
  final value = readNullableDouble(json, key);
  if (value != null) return value;
  throw FormatException(
    'Missing or invalid number for "$key" (got ${json[key].runtimeType}).',
  );
}

/// Reads an optional/nullable [double] field from [json].
double? readNullableDouble(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  throw FormatException(
    'Invalid number for "$key" (got ${value.runtimeType}).',
  );
}

/// Reads a required [bool] field from [json].
bool readBool(Map<String, Object?> json, String key) {
  final value = readNullableBool(json, key);
  if (value != null) return value;
  throw FormatException(
    'Missing or invalid boolean for "$key" (got ${json[key].runtimeType}).',
  );
}

/// Reads an optional/nullable [bool] field from [json].
bool? readNullableBool(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is bool) return value;
  if (value is String) {
    if (value == 'true') return true;
    if (value == 'false') return false;
  }
  throw FormatException(
    'Invalid boolean for "$key" (got ${value.runtimeType}).',
  );
}

/// Reads an unmodifiable `List<String>` from [json], defaulting to empty when
/// missing or null.
List<String> readStringList(Map<String, Object?> json, String key) {
  return readNullableStringList(json, key) ?? const <String>[];
}

/// Reads a nullable unmodifiable `List<String>?` from [json].
List<String>? readNullableStringList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  final rawList = asJsonList(value, context: key);
  return List<String>.unmodifiable(<String>[
    for (final item in rawList)
      if (item != null) item.toString(),
  ]);
}

/// Reads an unmodifiable `List<int>` from [json], defaulting to empty when
/// missing or null.
List<int> readIntList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return const <int>[];
  final rawList = asJsonList(value, context: key);
  return List<int>.unmodifiable(<int>[
    for (final item in rawList)
      if (item is int)
        item
      else if (item is num)
        item.toInt()
      else if (item is String && int.tryParse(item) != null)
        int.parse(item)
      else
        throw FormatException('Invalid integer element in "$key": $item'),
  ]);
}

/// Reads a nullable unmodifiable `List<int>?` from [json].
List<int>? readNullableIntList(Map<String, Object?> json, String key) {
  if (!json.containsKey(key) || json[key] == null) return null;
  return readIntList(json, key);
}

/// Reads a `Map<String, String>?` from [json].
Map<String, String>? readNullableStringMap(
  Map<String, Object?> json,
  String key,
) {
  final value = json[key];
  if (value == null) return null;
  final map = asJsonMap(value, context: key);
  return Map<String, String>.unmodifiable(<String, String>{
    for (final entry in map.entries)
      if (entry.value != null) entry.key: entry.value.toString(),
  });
}

/// Reads a `Map<String, int>?` from [json].
Map<String, int>? readNullableIntMap(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  final map = asJsonMap(value, context: key);
  return Map<String, int>.unmodifiable(<String, int>{
    for (final entry in map.entries)
      if (entry.value is int)
        entry.key: entry.value as int
      else if (entry.value is num)
        entry.key: (entry.value as num).toInt()
      else if (entry.value is String &&
          int.tryParse(entry.value as String) != null)
        entry.key: int.parse(entry.value as String),
  });
}

/// Reads an optional ISO-8601 [DateTime] field from [json].
DateTime? readNullableDateTime(Map<String, Object?> json, String key) {
  final raw = readNullableString(json, key);
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

/// Maps a JSON array field into an unmodifiable typed list.
List<T> readModelList<T>(
  Map<String, Object?> json,
  String key,
  T Function(Map<String, Object?> item) fromJson,
) {
  final value = json[key];
  if (value == null) return const <Never>[];
  final rawList = asJsonList(value, context: key);
  return List<T>.unmodifiable(<T>[
    for (final item in rawList) fromJson(asJsonMap(item, context: '$key[]')),
  ]);
}

/// Maps an optional JSON array field into a nullable unmodifiable typed list.
List<T>? readNullableModelList<T>(
  Map<String, Object?> json,
  String key,
  T Function(Map<String, Object?> item) fromJson,
) {
  if (!json.containsKey(key) || json[key] == null) return null;
  return readModelList<T>(json, key, fromJson);
}

/// Structural equality for ordered lists.
bool listEquals<T>(List<T>? a, List<T>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null || a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Structural equality for maps.
bool mapEquals<K, V>(Map<K, V>? a, Map<K, V>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null || a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key) || b[key] != a[key]) return false;
  }
  return true;
}

/// Structural hash combining a sequence of elements.
int hashList(Iterable<Object?>? items) {
  if (items == null) return 0;
  return Object.hashAll(items);
}

/// Structural hash combining map entries deterministically.
int hashMap(Map<Object?, Object?>? map) {
  if (map == null) return 0;
  return Object.hashAllUnordered(<Object?>[
    for (final entry in map.entries) Object.hash(entry.key, entry.value),
  ]);
}
