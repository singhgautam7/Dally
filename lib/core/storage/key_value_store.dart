import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Defensive wrapper over [SharedPreferences] with an in-memory decoded-JSON
/// cache so hot `build()` callers (`HomeScreen`, `StatsScreen`, `ActivityScreen`)
/// avoid re-running `jsonDecode` on every rebuild.
class KeyValueStore {
  KeyValueStore(this._prefs);

  final SharedPreferences _prefs;
  final Map<String, ({String raw, Map<String, Object?>? map})> _jsonCache = {};

  static Future<KeyValueStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    return KeyValueStore(prefs);
  }

  bool getBool(String key, {required bool fallback}) {
    try {
      return _prefs.getBool(key) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  int getInt(String key, {required int fallback}) {
    try {
      return _prefs.getInt(key) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  String? getString(String key) {
    try {
      return _prefs.getString(key);
    } catch (_) {
      return null;
    }
  }

  /// Decodes a stored JSON object (cached in memory per [key]), returning null
  /// on absence or corruption. Returns a defensive copy so caller mutations
  /// cannot alias the in-memory cache prior to [setJson].
  Map<String, Object?>? getJson(String key) {
    try {
      final raw = _prefs.getString(key);
      if (raw == null) {
        _jsonCache.remove(key);
        return null;
      }
      final cached = _jsonCache[key];
      if (cached != null && (identical(cached.raw, raw) || cached.raw == raw)) {
        final map = cached.map;
        return map == null ? null : _cloneMap(map);
      }
      final decoded = jsonDecode(raw);
      final map = decoded is Map<String, Object?> ? decoded : null;
      _jsonCache[key] = (raw: raw, map: map);
      return map == null ? null : _cloneMap(map);
    } catch (e) {
      _jsonCache.remove(key);
      debugPrint('KeyValueStore: discarding corrupt JSON at "$key": $e');
      return null;
    }
  }

  Future<void> setBool(String key, bool value) =>
      _guard(() => _prefs.setBool(key, value));

  Future<void> setInt(String key, int value) =>
      _guard(() => _prefs.setInt(key, value));

  Future<void> setString(String key, String value) {
    _jsonCache.remove(key);
    return _guard(() => _prefs.setString(key, value));
  }

  Future<void> setJson(String key, Map<String, Object?> value) {
    final snapshot = _cloneMap(value);
    final raw = jsonEncode(snapshot);
    _jsonCache[key] = (raw: raw, map: snapshot);
    return _guard(() => _prefs.setString(key, raw));
  }

  static Map<String, Object?> _cloneMap(Map<String, Object?> source) {
    final copy = <String, Object?>{};
    for (final entry in source.entries) {
      copy[entry.key] = _cloneValue(entry.value);
    }
    return copy;
  }

  static Object? _cloneValue(Object? value) {
    if (value is Map<String, Object?>) return _cloneMap(value);
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _cloneValue(entry.value),
      };
    }
    if (value is List) {
      return [for (final item in value) _cloneValue(item)];
    }
    return value;
  }

  Future<void> remove(String key) {
    _jsonCache.remove(key);
    return _guard(() => _prefs.remove(key));
  }

  Future<void> _guard(Future<bool> Function() op) async {
    try {
      await op();
    } catch (e) {
      debugPrint('KeyValueStore: write failed: $e');
    }
  }
}
