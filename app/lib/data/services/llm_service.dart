import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../domain/models/agent.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/provider_config.dart';
import '../../domain/models/workspace_file.dart';

class LlmResponse {
  const LlmResponse({
    required this.text,
    this.draftSpec,
    this.writeProposal,
    this.usedFallback = false,
    this.errorNote,
  });

  final String text;
  final DraftSpecCard? draftSpec;
  final WriteProposalCard? writeProposal;
  final bool usedFallback;
  final String? errorNote;
}

class LlmService {
  LlmService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<LlmResponse> sendChat({
    required Agent agent,
    required List<ChatMessage> history,
    required List<WorkspaceFile> workspaceFiles,
    required AppSettings settings,
    required String apiKey,
    required String userText,
    List<ChatAttachment> attachments = const [],
  }) async {
    final provider = providerById(settings.providerId);
    final modelName = settings.modelForAgent(agent.id);

    // If provider requires an API key and none is set, use the local demo engine.
    if (provider.requiresApiKey && apiKey.trim().isEmpty) {
      return _localFallbackResponse(
        agent: agent,
        userText: userText,
        attachments: attachments,
        reason: 'Demo reply (add a ${provider.name} API key in Settings for live responses)',
      );
    }

    if (provider.id == 'custom' && settings.customEndpointUrl.trim().isEmpty) {
      return _localFallbackResponse(
        agent: agent,
        userText: userText,
        attachments: attachments,
        reason: 'Demo reply (configure a Custom Endpoint URL in Settings)',
      );
    }

    final systemPrompt = _buildSystemPrompt(
      agent: agent,
      workspaceFiles: workspaceFiles,
      settings: settings,
    );

    try {
      final rawText = switch (provider.id) {
        'openai' => await _callOpenAiCompatible(
            endpoint: provider.defaultEndpoint!,
            apiKey: apiKey,
            model: modelName,
            systemPrompt: systemPrompt,
            history: history,
            userText: userText,
            attachments: attachments,
            settings: settings,
          ),
        'custom' => await _callOpenAiCompatible(
            endpoint: settings.customEndpointUrl.trim(),
            apiKey: apiKey,
            model: modelName,
            systemPrompt: systemPrompt,
            history: history,
            userText: userText,
            attachments: attachments,
            settings: settings,
          ),
        'anthropic' => await _callAnthropic(
            apiKey: apiKey,
            model: modelName,
            systemPrompt: systemPrompt,
            history: history,
            userText: userText,
            attachments: attachments,
            settings: settings,
          ),
        'google' => await _callGoogleGemini(
            apiKey: apiKey,
            model: modelName,
            systemPrompt: systemPrompt,
            history: history,
            userText: userText,
            attachments: attachments,
            settings: settings,
          ),
        'local' => await _callOllama(
            endpoint: settings.ollamaUrl.trim(),
            model: modelName,
            systemPrompt: systemPrompt,
            history: history,
            userText: userText,
            attachments: attachments,
            settings: settings,
          ),
        _ => throw StateError('Unknown provider ${provider.id}'),
      };

      return _parseStructuredResponse(rawText, agent: agent);
    } catch (e) {
      return _localFallbackResponse(
        agent: agent,
        userText: userText,
        attachments: attachments,
        reason: 'Offline fallback (${e.toString()})',
      );
    }
  }

  String _buildSystemPrompt({
    required Agent agent,
    required List<WorkspaceFile> workspaceFiles,
    required AppSettings settings,
  }) {
    final lengthDirective = switch (settings.responseLength) {
      ResponseLength.short => 'Keep replies very concise (1-3 short sentences).',
      ResponseLength.balanced =>
        'Keep replies focused, clear, and concise (around 2-5 sentences).',
      ResponseLength.detailed =>
        'Provide thorough explanations with clear reasoning.',
    };

    final buf = StringBuffer()
      ..writeln('You are "${agent.name}" inside SMAR (Small Harness), a local-first mobile agent harness.')
      ..writeln('Role: ${agent.role}')
      ..writeln('Tone: ${agent.tone}')
      ..writeln(lengthDirective);

    if (agent.systemPrompt.isNotEmpty) {
      buf.writeln('Agent instructions: ${agent.systemPrompt}');
    }

    if (agent.id == 'builder') {
      buf.writeln('''
You are the Agent Builder. Help the user design a specialized local-first agent.
When you have enough information to propose a spec, include a fenced block:
```smar-spec
{
  "name": "Agent Name",
  "agentId": "slug_id",
  "role": "Short role description",
  "memory": "file-one.md, file-two.md",
  "tools": "Relevant tools",
  "access": "Reads workspace · writes on request",
  "tone": "Direct, practical",
  "art": "leaf",
  "theme": "moss"
}
```
Keep your message friendly and direct before or after the spec block.''');
      return buf.toString();
    }

    final relevantFiles = workspaceFiles.where((f) {
      if (f.agentId == null) return true;
      if (f.agentId == agent.id) return true;
      return agent.allowedFiles.contains(f.name) ||
          agent.allowedFiles.contains(f.id);
    }).toList();

    if (relevantFiles.isNotEmpty) {
      buf.writeln('\n--- LOCAL WORKSPACE FILES ---');
      for (final file in relevantFiles) {
        buf.writeln(file.toMarkdown());
      }
      buf.writeln('--- END WORKSPACE ---');
    }

    if (settings.writesEnabled) {
      buf.writeln('''
When the user shares new facts, measurements, preferences, or log updates worth remembering in their workspace, include a fenced block:
```smar-write
{
  "fileId": "target-file-id",
  "fileName": "target-file.md",
  "summary": "Short description of what changed",
  "rows": [["Key", "Value"]],
  "notes": "Updated agent note"
}
```''');
    } else {
      buf.writeln(
        'Workspace writes are currently disabled by the user. Do not propose workspace file writes.',
      );
    }

    return buf.toString();
  }

  Future<String> _buildUserMessageText(
    String userText,
    List<ChatAttachment> attachments,
  ) async {
    final buf = StringBuffer(userText.trim());
    for (final att in attachments) {
      if (!att.isImage && att.path.isNotEmpty) {
        try {
          final file = File(att.path);
          if (await file.exists() && await file.length() < 64 * 1024) {
            final content = await file.readAsString();
            buf.write('\n\n[Attached file: ${att.name}]\n$content');
          } else {
            buf.write('\n\n[Attached file: ${att.name} (${att.mimeType})]');
          }
        } catch (_) {
          buf.write('\n\n[Attached file: ${att.name}]');
        }
      }
    }
    return buf.toString().trim();
  }

  Future<String?> _encodeImageBase64(ChatAttachment att) async {
    if (!att.isImage || att.path.isEmpty) return null;
    try {
      final f = File(att.path);
      if (!await f.exists()) return null;
      final bytes = await f.readAsBytes();
      return base64Encode(bytes);
    } catch (_) {
      return null;
    }
  }

  Future<String> _callOpenAiCompatible({
    required String endpoint,
    required String apiKey,
    required String model,
    required String systemPrompt,
    required List<ChatMessage> history,
    required String userText,
    required List<ChatAttachment> attachments,
    required AppSettings settings,
  }) async {
    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemPrompt},
      ..._formatRecentHistory(history).map(
        (m) => {
          'role': m.from == ChatSender.me ? 'user' : 'assistant',
          'content': m.text,
        },
      ),
    ];

    final combinedText = await _buildUserMessageText(userText, attachments);
    final imageParts = <Map<String, dynamic>>[];
    for (final att in attachments.where((a) => a.isImage)) {
      final b64 = await _encodeImageBase64(att);
      if (b64 != null) {
        imageParts.add({
          'type': 'image_url',
          'image_url': {'url': 'data:${att.mimeType};base64,$b64'},
        });
      }
    }

    if (imageParts.isNotEmpty) {
      messages.add({
        'role': 'user',
        'content': [
          {'type': 'text', 'text': combinedText.isEmpty ? 'Check this photo.' : combinedText},
          ...imageParts,
        ],
      });
    } else {
      messages.add({'role': 'user', 'content': combinedText});
    }

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (apiKey.trim().isNotEmpty) 'Authorization': 'Bearer ${apiKey.trim()}',
    };

    final res = await _client
        .post(
          Uri.parse(endpoint),
          headers: headers,
          body: jsonEncode({
            'model': model,
            'messages': messages,
            'temperature': settings.temperature,
            'max_tokens': settings.maxTokens,
            'top_p': settings.topP,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>? ?? const [];
    if (choices.isEmpty) throw const FormatException('Empty choices');
    final msg = choices.first['message'] as Map<String, dynamic>;
    return (msg['content'] as String?) ?? '';
  }

  Future<String> _callAnthropic({
    required String apiKey,
    required String model,
    required String systemPrompt,
    required List<ChatMessage> history,
    required String userText,
    required List<ChatAttachment> attachments,
    required AppSettings settings,
  }) async {
    final messages = <Map<String, dynamic>>[
      ..._formatRecentHistory(history).map(
        (m) => {
          'role': m.from == ChatSender.me ? 'user' : 'assistant',
          'content': m.text,
        },
      ),
    ];

    final combinedText = await _buildUserMessageText(userText, attachments);
    final parts = <Map<String, dynamic>>[];
    for (final att in attachments.where((a) => a.isImage)) {
      final b64 = await _encodeImageBase64(att);
      if (b64 != null) {
        parts.add({
          'type': 'image',
          'source': {
            'type': 'base64',
            'media_type': att.mimeType,
            'data': b64,
          },
        });
      }
    }
    parts.add({
      'type': 'text',
      'text': combinedText.isEmpty ? 'Check this photo.' : combinedText,
    });
    messages.add({'role': 'user', 'content': parts});

    final res = await _client
        .post(
          Uri.parse('https://api.anthropic.com/v1/messages'),
          headers: {
            'Content-Type': 'application/json',
            'x-api-key': apiKey.trim(),
            'anthropic-version': '2023-06-01',
          },
          body: jsonEncode({
            'model': model,
            'system': systemPrompt,
            'messages': messages,
            'max_tokens': settings.maxTokens,
            'temperature': settings.temperature.clamp(0.0, 1.0),
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final content = decoded['content'] as List<dynamic>? ?? const [];
    return content
        .whereType<Map<String, dynamic>>()
        .where((c) => c['type'] == 'text')
        .map((c) => (c['text'] as String?) ?? '')
        .join('\n');
  }

  Future<String> _callGoogleGemini({
    required String apiKey,
    required String model,
    required String systemPrompt,
    required List<ChatMessage> history,
    required String userText,
    required List<ChatAttachment> attachments,
    required AppSettings settings,
  }) async {
    final contents = <Map<String, dynamic>>[
      ..._formatRecentHistory(history).map(
        (m) => {
          'role': m.from == ChatSender.me ? 'user' : 'model',
          'parts': [
            {'text': m.text},
          ],
        },
      ),
    ];

    final combinedText = await _buildUserMessageText(userText, attachments);
    final userParts = <Map<String, dynamic>>[
      {'text': combinedText.isEmpty ? 'Check this photo.' : combinedText},
    ];
    for (final att in attachments.where((a) => a.isImage)) {
      final b64 = await _encodeImageBase64(att);
      if (b64 != null) {
        userParts.add({
          'inline_data': {'mime_type': att.mimeType, 'data': b64},
        });
      }
    }
    contents.add({'role': 'user', 'parts': userParts});

    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(apiKey.trim())}';
    final res = await _client
        .post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': systemPrompt},
              ],
            },
            'contents': contents,
            'generationConfig': {
              'temperature': settings.temperature,
              'maxOutputTokens': settings.maxTokens,
              'topP': settings.topP,
            },
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) throw const FormatException('Empty candidates');
    final parts =
        candidates.first['content']?['parts'] as List<dynamic>? ?? const [];
    return parts
        .whereType<Map<String, dynamic>>()
        .map((p) => (p['text'] as String?) ?? '')
        .join('\n');
  }

  Future<String> _callOllama({
    required String endpoint,
    required String model,
    required String systemPrompt,
    required List<ChatMessage> history,
    required String userText,
    required List<ChatAttachment> attachments,
    required AppSettings settings,
  }) async {
    final combinedText = await _buildUserMessageText(userText, attachments);
    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemPrompt},
      ..._formatRecentHistory(history).map(
        (m) => {
          'role': m.from == ChatSender.me ? 'user' : 'assistant',
          'content': m.text,
        },
      ),
      {'role': 'user', 'content': combinedText},
    ];

    final res = await _client
        .post(
          Uri.parse(endpoint.isEmpty ? 'http://127.0.0.1:11434/api/chat' : endpoint),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'model': model,
            'stream': false,
            'messages': messages,
            'options': {
              'temperature': settings.temperature,
              'num_predict': settings.maxTokens,
              'top_p': settings.topP,
            },
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return (decoded['message']?['content'] as String?) ?? '';
  }

  List<ChatMessage> _formatRecentHistory(List<ChatMessage> history) {
    final textOnly = history.where((m) => m.text.trim().isNotEmpty).toList();
    if (textOnly.length <= 16) return textOnly;
    return textOnly.sublist(textOnly.length - 16);
  }

  LlmResponse _parseStructuredResponse(String raw, {required Agent agent}) {
    var cleanText = raw.trim();
    DraftSpecCard? draftSpec;
    WriteProposalCard? writeProposal;

    final specMatch =
        RegExp(r'```smar-spec\s*([\s\S]*?)\s*```').firstMatch(cleanText);
    if (specMatch != null) {
      cleanText = cleanText.replaceFirst(specMatch.group(0)!, '').trim();
      try {
        final json = jsonDecode(specMatch.group(1)!) as Map<String, dynamic>;
        final name = (json['name'] as String?)?.trim() ?? 'Custom Agent';
        final slug = ((json['agentId'] as String?) ??
                name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'))
            .replaceAll(RegExp(r'^_|_$'), '');
        draftSpec = DraftSpecCard(
          agentId: slug.isEmpty ? 'custom_agent' : slug,
          name: name,
          status: 'Draft',
          actionLabel: 'Approve & create',
          art: (json['art'] as String?) ?? 'builder',
          theme: (json['theme'] as String?) ?? 'ocean',
          tone: (json['tone'] as String?) ?? 'Direct — never flattering',
          rows: [
            SpecEntry(
              label: 'Role',
              value: (json['role'] as String?) ?? 'Workspace-backed assistant',
            ),
            SpecEntry(
              label: 'Memory',
              value: (json['memory'] as String?) ?? '$slug.md',
            ),
            SpecEntry(
              label: 'Tools',
              value: (json['tools'] as String?) ?? 'Workspace lookup, notes',
            ),
            SpecEntry(
              label: 'Access',
              value: (json['access'] as String?) ??
                  'Reads workspace · writes on request',
            ),
            SpecEntry(
              label: 'Tone',
              value: (json['tone'] as String?) ?? 'Direct — never flattering',
            ),
          ],
        );
      } catch (_) {
        // Leave text intact if malformed JSON.
      }
    }

    final writeMatch =
        RegExp(r'```smar-write\s*([\s\S]*?)\s*```').firstMatch(cleanText);
    if (writeMatch != null) {
      cleanText = cleanText.replaceFirst(writeMatch.group(0)!, '').trim();
      try {
        final json = jsonDecode(writeMatch.group(1)!) as Map<String, dynamic>;
        final fileName =
            (json['fileName'] as String?)?.trim() ?? '${agent.id}-notes.md';
        final fileId = (json['fileId'] as String?)?.trim() ??
            fileName.replaceAll(RegExp(r'\.md$'), '');
        final rawRows = json['rows'] as List<dynamic>? ?? const [];
        final rows = rawRows
            .whereType<List<dynamic>>()
            .where((r) => r.length >= 2)
            .map((r) => SpecEntry(label: r[0].toString(), value: r[1].toString()))
            .toList();
        writeProposal = WriteProposalCard(
          fileId: fileId,
          fileName: fileName,
          summary: (json['summary'] as String?) ?? 'Update workspace memory',
          rows: rows,
          notes: (json['notes'] as String?) ?? '',
        );
      } catch (_) {
        // Ignore malformed write block.
      }
    }

    return LlmResponse(
      text: cleanText.isEmpty ? 'Done.' : cleanText,
      draftSpec: draftSpec,
      writeProposal: writeProposal,
    );
  }

  LlmResponse _localFallbackResponse({
    required Agent agent,
    required String userText,
    required List<ChatAttachment> attachments,
    required String reason,
  }) {
    final t = userText.toLowerCase();
    final attachNote = attachments.isNotEmpty
        ? ' I received ${attachments.map((a) => a.name).join(', ')}.'
        : '';

    if (agent.id == 'builder') {
      if (t.contains('casual')) {
        return LlmResponse(
          text:
              'I will loosen the tone in the draft — shorter answers, less polish, same memory rules.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      if (t.contains('memory')) {
        return LlmResponse(
          text:
              'Memory rule added: this agent reads only the files you list, and writes only when you approve.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      if (t.contains('start over')) {
        return LlmResponse(
          text:
              'Ready for a fresh build. Describe what this agent should track and what workspace files it may read.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      if (t.length > 12 &&
          (t.contains('make') ||
              t.contains('build') ||
              t.contains('want') ||
              t.contains('create') ||
              t.contains('coach') ||
              t.contains('helper') ||
              t.contains('tracker'))) {
        final slug = _slugFromPrompt(userText);
        final prettyName = _titleFromSlug(slug);
        return LlmResponse(
          text: 'Here is a draft spec based on your request.$attachNote',
          draftSpec: DraftSpecCard(
            agentId: slug,
            name: prettyName,
            status: 'Draft',
            actionLabel: 'Approve & create',
            art: 'compass',
            theme: 'ocean',
            rows: [
              SpecEntry(label: 'Role', value: userText.trim()),
              SpecEntry(label: 'Memory', value: '$slug.md, profile.md'),
              const SpecEntry(label: 'Tools', value: 'Workspace lookup, notes'),
              const SpecEntry(
                label: 'Access',
                value: 'Reads workspace · writes on request',
              ),
              const SpecEntry(label: 'Tone', value: 'Direct — never flattering'),
            ],
          ),
          usedFallback: true,
          errorNote: reason,
        );
      }
      return LlmResponse(
        text:
            'Draft updated. Review it above, then approve when it reads right.$attachNote',
        usedFallback: true,
        errorNote: reason,
      );
    }

    if (agent.id == 'fashion') {
      if (t.contains('friday')) {
        return LlmResponse(
          text:
              'Friday is the mild one — 28°C and bright after noon. Keep it light: ecru tee, olive overshirt worn open, straight-leg chino. I will hold the brown derby.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      if (t.contains('saved') || t.contains('workspace')) {
        return LlmResponse(
          text:
              'Your workspace holds style-profile.md, measurements.md and wardrobe.md. I wrote the last one three days ago, so the indexes may have drifted.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      if (t.contains('photo') || t.contains('look')) {
        return LlmResponse(
          text:
              'Send the photo and I will read it against your measurements and palette — I will say plainly if it does not work.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      return LlmResponse(
        text:
            'Noted. I have that in your workspace now, so it holds for the next time you ask.$attachNote',
        usedFallback: true,
        errorNote: reason,
      );
    }

    if (agent.id == 'trip') {
      if (t.contains('pack')) {
        return LlmResponse(
          text:
              'Seven nights in Lisbon in May: light layers, one jacket for the cool evenings, comfortable shoes for the hills.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      return LlmResponse(
        text:
            'Nothing is blocked. The only open item is the airport transfer — I can pin it once you choose a time.$attachNote',
        usedFallback: true,
        errorNote: reason,
      );
    }

    if (agent.id == 'fitness') {
      if (t.contains('log')) {
        return LlmResponse(
          text:
              'Logged. 42 minutes, three sets of squats, two sets of rows at 32 kg.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      return LlmResponse(
        text:
            'Holding the same load this week and adding one set to rows.$attachNote',
        usedFallback: true,
        errorNote: reason,
      );
    }

    if (agent.id == 'meal' || agent.id == 'mealprep') {
      if (t.contains('pantry')) {
        return LlmResponse(
          text:
              'From pantry.md: rice, lentils, olive oil, paneer, peas. No shellfish, no coriander.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      if (t.contains('shopping')) {
        return LlmResponse(
          text:
              'Shopping list ready: paneer, peas, tomatoes, lemon, cumin — coriander left out per your avoid list.$attachNote',
          usedFallback: true,
          errorNote: reason,
        );
      }
      return LlmResponse(
        text:
            'Week plan drafted around your pantry and 30-minute limit. Say the word and I will write it to meal-plan.md.$attachNote',
        usedFallback: true,
        errorNote: reason,
      );
    }

    return LlmResponse(
      text: 'Understood — logged in your workspace.$attachNote',
      usedFallback: true,
      errorNote: reason,
    );
  }

  String _slugFromPrompt(String prompt) {
    final words = prompt
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) =>
            w.length > 2 &&
            !{
              'make',
              'build',
              'want',
              'need',
              'create',
              'agent',
              'that',
              'with',
              'for',
              'and',
              'the',
              'around',
              'my',
            }.contains(w))
        .take(2)
        .toList();
    if (words.isEmpty) return 'custom_agent';
    return words.join('_');
  }

  String _titleFromSlug(String slug) {
    return slug
        .split('_')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}
