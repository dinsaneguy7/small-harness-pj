import 'package:flutter/foundation.dart';

enum AgentType { system, agent }

enum AgentMemoryMode { workspaceBacked, askEveryTime }

@immutable
class Agent {
  const Agent({
    required this.id,
    required this.name,
    required this.art,
    this.portrait,
    required this.theme,
    required this.role,
    required this.time,
    this.unread = 0,
    required this.type,
    this.memoryCount = 0,
    this.memoryMode = AgentMemoryMode.workspaceBacked,
    this.tone = 'Direct — never flattering',
    this.allowedFiles = const [],
    this.tools = const [],
    this.systemPrompt = '',
  });

  final String id;
  final String name;
  final String art;
  final String? portrait;
  final String theme;
  final String role;
  final String time;
  final int unread;
  final AgentType type;
  final int memoryCount;
  final AgentMemoryMode memoryMode;
  final String tone;
  final List<String> allowedFiles;
  final List<String> tools;
  final String systemPrompt;

  Agent copyWith({
    String? id,
    String? name,
    String? art,
    String? portrait,
    String? theme,
    String? role,
    String? time,
    int? unread,
    AgentType? type,
    int? memoryCount,
    AgentMemoryMode? memoryMode,
    String? tone,
    List<String>? allowedFiles,
    List<String>? tools,
    String? systemPrompt,
  }) {
    return Agent(
      id: id ?? this.id,
      name: name ?? this.name,
      art: art ?? this.art,
      portrait: portrait ?? this.portrait,
      theme: theme ?? this.theme,
      role: role ?? this.role,
      time: time ?? this.time,
      unread: unread ?? this.unread,
      type: type ?? this.type,
      memoryCount: memoryCount ?? this.memoryCount,
      memoryMode: memoryMode ?? this.memoryMode,
      tone: tone ?? this.tone,
      allowedFiles: allowedFiles ?? this.allowedFiles,
      tools: tools ?? this.tools,
      systemPrompt: systemPrompt ?? this.systemPrompt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'art': art,
        'portrait': portrait,
        'theme': theme,
        'role': role,
        'time': time,
        'unread': unread,
        'type': type.name,
        'memoryCount': memoryCount,
        'memoryMode': memoryMode.name,
        'tone': tone,
        'allowedFiles': allowedFiles,
        'tools': tools,
        'systemPrompt': systemPrompt,
      };

  factory Agent.fromJson(Map<String, dynamic> json) {
    return Agent(
      id: json['id'] as String,
      name: json['name'] as String,
      art: (json['art'] as String?) ?? 'builder',
      portrait: json['portrait'] as String?,
      theme: (json['theme'] as String?) ?? 'slate',
      role: (json['role'] as String?) ?? '',
      time: (json['time'] as String?) ?? 'Now',
      unread: (json['unread'] as int?) ?? 0,
      type: AgentType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => AgentType.agent,
      ),
      memoryCount: (json['memoryCount'] as int?) ?? 0,
      memoryMode: AgentMemoryMode.values.firstWhere(
        (e) => e.name == json['memoryMode'],
        orElse: () => AgentMemoryMode.workspaceBacked,
      ),
      tone: (json['tone'] as String?) ?? 'Direct — never flattering',
      allowedFiles: (json['allowedFiles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      tools: (json['tools'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      systemPrompt: (json['systemPrompt'] as String?) ?? '',
    );
  }
}

@immutable
class AgentTemplate {
  const AgentTemplate({
    required this.id,
    required this.name,
    required this.art,
    this.portrait,
    required this.theme,
    required this.agentId,
    required this.note,
    this.tools = const ['Workspace lookup', 'Markdown notes'],
    this.tone = 'Direct and practical',
  });

  final String id;
  final String name;
  final String art;
  final String? portrait;
  final String theme;
  final String agentId;
  final String note;
  final List<String> tools;
  final String tone;
}
