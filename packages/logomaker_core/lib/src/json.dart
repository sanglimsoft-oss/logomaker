/// Strict readers that turn malformed input into [FormatException].
library;

Map<String, Object?> asObject(Object? value, String what) {
  if (value is Map<String, Object?>) return value;
  throw FormatException('$what must be an object');
}

List<Object?> asList(Object? value, String what) {
  if (value is List<Object?>) return value;
  throw FormatException('$what must be a list');
}

double asDouble(Object? value, String what) {
  if (value is num && value.isFinite) return value.toDouble();
  throw FormatException('$what must be a finite number');
}

String asString(Object? value, String what) {
  if (value is String) return value;
  throw FormatException('$what must be a string');
}

int? asColor(Object? value, String what) {
  if (value == null) return null;
  if (value is int && value >= 0 && value <= 0xFFFFFFFF) return value;
  throw FormatException('$what must be an ARGB integer');
}

/// Runs [build], reporting a rejected value as bad input.
T guarded<T>(T Function() build) {
  try {
    return build();
  } on ArgumentError catch (e) {
    throw FormatException('${e.name ?? 'value'}: ${e.message}');
  }
}
