/// Defensive payload extraction helpers matching `admin/src/lib/api/normalize.ts`
/// to handle undocumented response wrapper variants safely.
abstract final class ResponseNormalizer {
  static Map<String, dynamic>? asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  /// Unwraps `{ success, data }` envelope when present.
  static Object? unwrapEnvelope(Object? payload) {
    final map = asMap(payload);
    if (map != null && map.containsKey('data') && map['data'] != null) {
      return map['data'];
    }
    return payload;
  }

  /// Extracts a list from root arrays, `data` wrappers, or named collection keys.
  static List<Object?> extractList(
    Object? payload, [
    List<String> keys = const <String>['items'],
  ]) {
    if (payload is List) return List<Object?>.from(payload);
    final unwrapped = unwrapEnvelope(payload);
    if (unwrapped is List) return List<Object?>.from(unwrapped);
    final map = asMap(unwrapped);
    if (map == null) return const <Object?>[];

    for (final key in keys) {
      final candidate = map[key];
      if (candidate is List) {
        return List<Object?>.from(candidate);
      }
    }
    return const <Object?>[];
  }

  static String? readString(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final raw = map[key];
      if (raw is String && raw.trim().isNotEmpty) {
        return raw.trim();
      }
    }
    return null;
  }

  static num? readNum(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final raw = map[key];
      if (raw is num) return raw;
      if (raw is String) {
        final parsed = num.tryParse(raw.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static bool? readBool(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final raw = map[key];
      if (raw is bool) return raw;
      if (raw is String) {
        final lower = raw.trim().toLowerCase();
        if (lower == 'true') return true;
        if (lower == 'false') return false;
      }
    }
    return null;
  }
}
