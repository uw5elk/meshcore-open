import 'dart:convert';

import '../utils/app_logger.dart';
import 'prefs_manager.dart';

/// Local custom names ("aliases") for contacts, like the official app's
/// "Custom name". They live only on this phone, scoped to the connected
/// radio like the other per-contact settings, and are never sent to the
/// radio or over the air: the contact's advertised name stays as it is for
/// routing, mentions and channel-sender matching.
///
/// Stored as one JSON map (contact public key hex -> alias) under
/// `contact_alias_<radio key prefix>`, so backups pick it up with the other
/// per-contact settings.
class ContactAliasStore {
  ContactAliasStore._();

  static const String keyPrefix = 'contact_alias_';

  /// Same limit as the official app's rename field.
  static const int maxLength = 31;

  static String _scope = '';
  static String? _cachedRaw;
  static Map<String, String> _cache = const {};

  /// Points the store at the radio with public key [radioKeyHex].
  static set scopeKeyHex(String radioKeyHex) {
    _scope = radioKeyHex.length > 10 ? radioKeyHex.substring(0, 10) : '';
    _cachedRaw = null;
    _cache = const {};
  }

  static String get _key => '$keyPrefix$_scope';

  /// Reads through SharedPreferences' in-memory copy on each call, so a
  /// backup restore that rewrites the key is picked up without a rebind.
  static Map<String, String> get _aliases {
    if (_scope.isEmpty) return const {};
    String? raw;
    try {
      raw = PrefsManager.instance.getString(_key);
    } on StateError {
      return const {};
    }
    if (raw == _cachedRaw) return _cache;
    _cachedRaw = raw;
    _cache = _decode(raw);
    return _cache;
  }

  static Map<String, String> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is String && (entry.value as String).isNotEmpty)
            entry.key.toString().toLowerCase(): entry.value as String,
      };
    } catch (e) {
      appLogger.warn('Contact aliases unreadable: $e');
      return const {};
    }
  }

  /// The custom name for [contactKeyHex], or null when none is set.
  static String? aliasFor(String contactKeyHex) =>
      _aliases[contactKeyHex.toLowerCase()];

  /// Sets or, for a null or blank [alias], clears the custom name.
  static Future<void> setAlias(String contactKeyHex, String? alias) async {
    if (_scope.isEmpty) {
      appLogger.warn('Public key hex is not set. Cannot save contact alias.');
      return;
    }
    final key = contactKeyHex.toLowerCase();
    final trimmed = alias?.trim() ?? '';
    final updated = Map<String, String>.of(_aliases);
    if (trimmed.isEmpty) {
      if (updated.remove(key) == null) return;
    } else {
      updated[key] = trimmed.length > maxLength
          ? trimmed.substring(0, maxLength)
          : trimmed;
    }
    final prefs = PrefsManager.instance;
    if (updated.isEmpty) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, jsonEncode(updated));
    }
  }
}
