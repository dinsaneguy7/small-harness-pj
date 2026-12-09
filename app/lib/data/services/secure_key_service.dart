import 'package:flutter/services.dart';

class SecureKeyService {
  SecureKeyService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.smar.smar/secure_storage');

  final MethodChannel _channel;
  final Map<String, String> _memoryFallback = {};

  Future<Map<String, String>> loadAllKeys() async {
    try {
      final result =
          await _channel.invokeMapMethod<String, String>('getAllKeys');
      if (result != null) {
        _memoryFallback
          ..clear()
          ..addAll(result);
        return Map<String, String>.from(result);
      }
    } on MissingPluginException {
      // Running in unit tests or unsupported platform.
    } on PlatformException {
      // Fallback gracefully without exposing secrets.
    }
    return Map<String, String>.from(_memoryFallback);
  }

  Future<void> saveKey(String providerId, String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await deleteKey(providerId);
      return;
    }
    _memoryFallback[providerId] = trimmed;
    try {
      await _channel.invokeMethod<void>('setKey', {
        'id': providerId,
        'value': trimmed,
      });
    } on MissingPluginException {
      // Test fallback kept in memory.
    }
  }

  Future<void> deleteKey(String providerId) async {
    _memoryFallback.remove(providerId);
    try {
      await _channel.invokeMethod<void>('deleteKey', {'id': providerId});
    } on MissingPluginException {
      // Test fallback kept in memory.
    }
  }
}
