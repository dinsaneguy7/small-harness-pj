import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/provider_config.dart';
import '../services/secure_key_service.dart';

class SettingsRepository extends ChangeNotifier {
  SettingsRepository({required SecureKeyService secureKeyService})
      : _secureKeyService = secureKeyService;

  static const _prefsKey = 'smar_settings_v1';

  final SecureKeyService _secureKeyService;

  AppSettings _settings = const AppSettings();
  Map<String, String> _apiKeys = {};
  bool _loaded = false;

  AppSettings get settings => _settings;
  Map<String, String> get apiKeys => Map.unmodifiable(_apiKeys);
  bool get isLoaded => _loaded;

  int get configuredKeyCount =>
      _apiKeys.values.where((v) => v.trim().isNotEmpty).length;

  String apiKeyFor(String providerId) => _apiKeys[providerId] ?? '';

  ThemeMode get themeMode => switch (_settings.themePreference) {
        AppThemePreference.system => ThemeMode.system,
        AppThemePreference.light => ThemeMode.light,
        AppThemePreference.dark => ThemeMode.dark,
      };

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        _settings =
            AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {
      // Keep default settings if prefs unavailable.
    }
    _apiKeys = await _secureKeyService.loadAllKeys();
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(_settings.toJson()));
    } catch (_) {
      // Ignore in unit tests if mock prefs not initialized.
    }
  }

  Future<void> setWritesEnabled(bool value) async {
    _settings = _settings.copyWith(writesEnabled: value);
    notifyListeners();
    await _persist();
  }

  Future<void> setConfirmBeforeSave(bool value) async {
    _settings = _settings.copyWith(confirmBeforeSave: value);
    notifyListeners();
    await _persist();
  }

  Future<void> setProvider(String providerId) async {
    final p = providerById(providerId);
    _settings = _settings.copyWith(
      providerId: p.id,
      model: p.models.first,
      temperature: 0.7,
      maxTokens: 2048,
      topP: 1.0,
    );
    notifyListeners();
    await _persist();
  }

  Future<void> setModel(String model) async {
    _settings = _settings.copyWith(model: model);
    notifyListeners();
    await _persist();
  }

  Future<void> setAgentModel(String agentId, String model) async {
    final next = Map<String, String>.from(_settings.agentModels);
    next[agentId] = model;
    _settings = _settings.copyWith(agentModels: next);
    notifyListeners();
    await _persist();
  }

  Future<void> stepParameter(String key, double delta) async {
    if (key == 'temperature') {
      final next = ((_settings.temperature + delta) * 10).round() / 10;
      _settings = _settings.copyWith(temperature: next.clamp(0.0, 2.0));
    } else if (key == 'topP') {
      final next = ((_settings.topP + delta) * 20).round() / 20;
      _settings = _settings.copyWith(topP: next.clamp(0.0, 1.0));
    } else if (key == 'maxTokens') {
      final next = (_settings.maxTokens + delta.round()).clamp(1, 100000);
      _settings = _settings.copyWith(maxTokens: next);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> setDefaultAgent(String agentId) async {
    _settings = _settings.copyWith(defaultAgentId: agentId);
    notifyListeners();
    await _persist();
  }

  Future<void> setResponseLength(ResponseLength length) async {
    _settings = _settings.copyWith(responseLength: length);
    notifyListeners();
    await _persist();
  }

  Future<void> setThemePreference(AppThemePreference pref) async {
    _settings = _settings.copyWith(themePreference: pref);
    notifyListeners();
    await _persist();
  }

  Future<void> setOllamaUrl(String url) async {
    _settings = _settings.copyWith(ollamaUrl: url.trim());
    notifyListeners();
    await _persist();
  }

  Future<void> setCustomEndpoint({
    required String url,
    required String modelName,
  }) async {
    _settings = _settings.copyWith(
      customEndpointUrl: url.trim(),
      customModelName: modelName.trim().isEmpty ? 'custom-model' : modelName.trim(),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> saveApiKey(String providerId, String key) async {
    await _secureKeyService.saveKey(providerId, key);
    if (key.trim().isEmpty) {
      _apiKeys.remove(providerId);
    } else {
      _apiKeys[providerId] = key.trim();
    }
    notifyListeners();
  }
}
