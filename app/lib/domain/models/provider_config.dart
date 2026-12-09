import 'package:flutter/foundation.dart';

enum ResponseLength { short, balanced, detailed }

enum AppThemePreference { system, light, dark }

@immutable
class ModelProvider {
  const ModelProvider({
    required this.id,
    required this.name,
    required this.models,
    required this.requiresApiKey,
    this.defaultEndpoint,
  });

  final String id;
  final String name;
  final List<String> models;
  final bool requiresApiKey;
  final String? defaultEndpoint;
}

const List<ModelProvider> kModelProviders = [
  ModelProvider(
    id: 'openai',
    name: 'OpenAI',
    models: ['gpt-4o', 'gpt-4o-mini', 'gpt-4-turbo', 'gpt-3.5-turbo'],
    requiresApiKey: true,
    defaultEndpoint: 'https://api.openai.com/v1/chat/completions',
  ),
  ModelProvider(
    id: 'anthropic',
    name: 'Anthropic',
    models: [
      'claude-3-5-sonnet-latest',
      'claude-3-5-haiku-latest',
      'claude-3-opus-20240229',
      'claude-3-sonnet-20240229',
    ],
    requiresApiKey: true,
    defaultEndpoint: 'https://api.anthropic.com/v1/messages',
  ),
  ModelProvider(
    id: 'google',
    name: 'Google',
    models: ['gemini-2.0-flash', 'gemini-1.5-pro', 'gemini-1.5-flash'],
    requiresApiKey: true,
    defaultEndpoint: 'https://generativelanguage.googleapis.com/v1beta',
  ),
  ModelProvider(
    id: 'local',
    name: 'Local (Ollama)',
    models: ['llama3.1:8b', 'llama3.1:70b', 'mistral:7b', 'qwen2.5:7b'],
    requiresApiKey: false,
    defaultEndpoint: 'http://127.0.0.1:11434/api/chat',
  ),
  ModelProvider(
    id: 'custom',
    name: 'Custom Endpoint',
    models: ['custom-model'],
    requiresApiKey: false,
    defaultEndpoint: 'https://api.openai.com/v1/chat/completions',
  ),
];

ModelProvider providerById(String id) {
  return kModelProviders.firstWhere(
    (p) => p.id == id,
    orElse: () => kModelProviders.first,
  );
}

@immutable
class AppSettings {
  const AppSettings({
    this.writesEnabled = true,
    this.confirmBeforeSave = false,
    this.defaultAgentId = 'fashion',
    this.responseLength = ResponseLength.balanced,
    this.themePreference = AppThemePreference.light,
    this.providerId = 'openai',
    this.model = 'gpt-4o-mini',
    this.temperature = 0.7,
    this.maxTokens = 2048,
    this.topP = 1.0,
    this.ollamaUrl = 'http://127.0.0.1:11434/api/chat',
    this.customEndpointUrl = '',
    this.customModelName = 'custom-model',
    this.agentModels = const {},
  });

  final bool writesEnabled;
  final bool confirmBeforeSave;
  final String defaultAgentId;
  final ResponseLength responseLength;
  final AppThemePreference themePreference;
  final String providerId;
  final String model;
  final double temperature;
  final int maxTokens;
  final double topP;
  final String ollamaUrl;
  final String customEndpointUrl;
  final String customModelName;
  final Map<String, String> agentModels;

  String modelForAgent(String agentId) {
    final override = agentModels[agentId];
    if (override != null && override.isNotEmpty) return override;
    if (providerId == 'custom' && customModelName.trim().isNotEmpty) {
      return customModelName.trim();
    }
    return model;
  }

  AppSettings copyWith({
    bool? writesEnabled,
    bool? confirmBeforeSave,
    String? defaultAgentId,
    ResponseLength? responseLength,
    AppThemePreference? themePreference,
    String? providerId,
    String? model,
    double? temperature,
    int? maxTokens,
    double? topP,
    String? ollamaUrl,
    String? customEndpointUrl,
    String? customModelName,
    Map<String, String>? agentModels,
  }) {
    return AppSettings(
      writesEnabled: writesEnabled ?? this.writesEnabled,
      confirmBeforeSave: confirmBeforeSave ?? this.confirmBeforeSave,
      defaultAgentId: defaultAgentId ?? this.defaultAgentId,
      responseLength: responseLength ?? this.responseLength,
      themePreference: themePreference ?? this.themePreference,
      providerId: providerId ?? this.providerId,
      model: model ?? this.model,
      temperature: temperature ?? this.temperature,
      maxTokens: maxTokens ?? this.maxTokens,
      topP: topP ?? this.topP,
      ollamaUrl: ollamaUrl ?? this.ollamaUrl,
      customEndpointUrl: customEndpointUrl ?? this.customEndpointUrl,
      customModelName: customModelName ?? this.customModelName,
      agentModels: agentModels ?? this.agentModels,
    );
  }

  Map<String, dynamic> toJson() => {
        'writesEnabled': writesEnabled,
        'confirmBeforeSave': confirmBeforeSave,
        'defaultAgentId': defaultAgentId,
        'responseLength': responseLength.name,
        'themePreference': themePreference.name,
        'providerId': providerId,
        'model': model,
        'temperature': temperature,
        'maxTokens': maxTokens,
        'topP': topP,
        'ollamaUrl': ollamaUrl,
        'customEndpointUrl': customEndpointUrl,
        'customModelName': customModelName,
        'agentModels': agentModels,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      writesEnabled: (json['writesEnabled'] as bool?) ?? true,
      confirmBeforeSave: (json['confirmBeforeSave'] as bool?) ?? false,
      defaultAgentId: (json['defaultAgentId'] as String?) ?? 'fashion',
      responseLength: ResponseLength.values.firstWhere(
        (e) => e.name == json['responseLength'],
        orElse: () => ResponseLength.balanced,
      ),
      themePreference: AppThemePreference.values.firstWhere(
        (e) => e.name == json['themePreference'],
        orElse: () => AppThemePreference.light,
      ),
      providerId: (json['providerId'] as String?) ?? 'openai',
      model: (json['model'] as String?) ?? 'gpt-4o-mini',
      temperature: ((json['temperature'] as num?) ?? 0.7).toDouble(),
      maxTokens: (json['maxTokens'] as int?) ?? 2048,
      topP: ((json['topP'] as num?) ?? 1.0).toDouble(),
      ollamaUrl:
          (json['ollamaUrl'] as String?) ?? 'http://127.0.0.1:11434/api/chat',
      customEndpointUrl: (json['customEndpointUrl'] as String?) ?? '',
      customModelName:
          (json['customModelName'] as String?) ?? 'custom-model',
      agentModels: (json['agentModels'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v.toString()),
          ) ??
          const {},
    );
  }
}
