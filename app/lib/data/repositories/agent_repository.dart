import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/agent.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/workspace_file.dart';
import '../services/llm_service.dart';
import 'settings_repository.dart';
import 'workspace_repository.dart';

class AgentRepository extends ChangeNotifier {
  AgentRepository({
    required WorkspaceRepository workspaceRepository,
    required SettingsRepository settingsRepository,
    required LlmService llmService,
  })  : _workspace = workspaceRepository,
        _settings = settingsRepository,
        _llm = llmService;

  static const _agentsKey = 'smar_agents_v1';
  static const _messagesKey = 'smar_messages_v1';

  final WorkspaceRepository _workspace;
  final SettingsRepository _settings;
  final LlmService _llm;

  List<Agent> _agents = _defaultAgents();
  Map<String, List<ChatMessage>> _messages = _defaultMessages();
  final Set<String> _sendingAgents = {};
  String? _lastNotice;

  List<Agent> get agents => List.unmodifiable(_agents);
  List<Agent> get userAgents =>
      _agents.where((a) => a.type == AgentType.agent).toList();
  List<AgentTemplate> get templates => _defaultTemplates;
  String? get lastNotice => _lastNotice;

  bool isSending(String agentId) => _sendingAgents.contains(agentId);

  Agent? agentById(String id) {
    for (final a in _agents) {
      if (a.id == id) return a;
    }
    return null;
  }

  List<ChatMessage> messagesFor(String agentId) {
    return List.unmodifiable(_messages[agentId] ?? const []);
  }

  String previewFor(String agentId) {
    final msgs = _messages[agentId];
    if (msgs == null || msgs.isEmpty) return 'No messages yet';
    final last = msgs.last;
    if (last.card != null) {
      if (last.card is DraftSpecCard) return 'Drafted a spec for you';
      if (last.card is MemorySavedCard) return 'Saved to workspace';
      if (last.card is WriteProposalCard) return 'Proposed a workspace update';
      if (last.card is VerdictCard) return (last.card as VerdictCard).text;
      if (last.card is OutfitCard) return 'Three adjustments';
    }
    return last.text.isEmpty ? 'Attachment' : last.text;
  }

  List<String> quickRepliesFor(String agentId) {
    return switch (agentId) {
      'fashion' => const [
          'Outfit for Friday',
          'What did you save?',
          'Check this photo',
        ],
      'builder' => const [
          'Make it more casual',
          'Add a memory rule',
          'Start over',
        ],
      'trip' => const [
          'What is pending?',
          'Pack the bag',
          'Change the dates',
        ],
      'fitness' => const [
          'Log a session',
          'Next week',
          'Show the plan',
        ],
      'meal' || 'mealprep' => const [
          'Plan the week',
          'What is in the pantry?',
          'Shopping list',
        ],
      _ => const [
          'Summarize workspace',
          'Save a note',
        ],
    };
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawAgents = prefs.getString(_agentsKey);
      if (rawAgents != null && rawAgents.isNotEmpty) {
        final list = jsonDecode(rawAgents) as List<dynamic>;
        final parsed = list
            .map((e) => Agent.fromJson(e as Map<String, dynamic>))
            .toList();
        if (parsed.isNotEmpty) {
          _agents = parsed;
        }
      }

      final rawMessages = prefs.getString(_messagesKey);
      if (rawMessages != null && rawMessages.isNotEmpty) {
        final map = jsonDecode(rawMessages) as Map<String, dynamic>;
        final decoded = <String, List<ChatMessage>>{};
        for (final entry in map.entries) {
          final msgs = (entry.value as List<dynamic>)
              .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
              .toList();
          decoded[entry.key] = msgs;
        }
        if (decoded.isNotEmpty) {
          _messages = decoded;
        }
      }
    } catch (_) {
      // Keep default seeded state if prefs unavailable.
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _agentsKey,
        jsonEncode(_agents.map((a) => a.toJson()).toList()),
      );
      await prefs.setString(
        _messagesKey,
        jsonEncode(
          _messages.map(
            (k, v) => MapEntry(k, v.map((m) => m.toJson()).toList()),
          ),
        ),
      );
    } catch (_) {
      // Ignore in unit tests without prefs.
    }
  }

  void markRead(String agentId) {
    final idx = _agents.indexWhere((a) => a.id == agentId);
    if (idx != -1 && _agents[idx].unread > 0) {
      _agents[idx] = _agents[idx].copyWith(unread: 0);
      notifyListeners();
      _persist();
    }
  }

  Future<void> setMemoryMode(String agentId, AgentMemoryMode mode) async {
    final idx = _agents.indexWhere((a) => a.id == agentId);
    if (idx == -1) return;
    _agents[idx] = _agents[idx].copyWith(memoryMode: mode);
    notifyListeners();
    await _persist();
  }

  Future<void> clearMemory(String agentId) async {
    await _workspace.clearFilesForAgent(agentId);
    final idx = _agents.indexWhere((a) => a.id == agentId);
    if (idx != -1) {
      _agents[idx] = _agents[idx].copyWith(memoryCount: 0);
    }
    notifyListeners();
    await _persist();
  }

  Future<LlmResponse> sendMessage({
    required String agentId,
    required String text,
    List<ChatAttachment> attachments = const [],
  }) async {
    final agent = agentById(agentId);
    if (agent == null) {
      return const LlmResponse(text: '');
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty && attachments.isEmpty) {
      return const LlmResponse(text: '');
    }

    final list = List<ChatMessage>.from(_messages[agentId] ?? const []);
    final userMsg = ChatMessage(
      id: 'm_${DateTime.now().microsecondsSinceEpoch}',
      from: ChatSender.me,
      text: trimmed,
      attachments: attachments,
    );
    list.add(userMsg);
    _messages[agentId] = list;
    _sendingAgents.add(agentId);
    _updateAgentTimestamp(agentId, 'Now');
    notifyListeners();

    final settings = _settings.settings;
    final apiKey = _settings.apiKeyFor(settings.providerId);
    final response = await _llm.sendChat(
      agent: agent,
      history: list,
      workspaceFiles: _workspace.files,
      settings: settings,
      apiKey: apiKey,
      userText: trimmed,
      attachments: attachments,
    );

    _sendingAgents.remove(agentId);
    final nextList = List<ChatMessage>.from(_messages[agentId] ?? const []);
    nextList.add(
      ChatMessage(
        id: 'm_${DateTime.now().microsecondsSinceEpoch}_a',
        from: ChatSender.agent,
        text: response.text,
      ),
    );

    if (response.draftSpec != null) {
      nextList.add(
        ChatMessage(
          id: 'm_${DateTime.now().microsecondsSinceEpoch}_spec',
          from: ChatSender.agent,
          card: response.draftSpec,
        ),
      );
    }

    if (response.writeProposal != null && settings.writesEnabled) {
      final prop = response.writeProposal!;
      final askFirst = settings.confirmBeforeSave ||
          agent.memoryMode == AgentMemoryMode.askEveryTime;
      if (askFirst) {
        nextList.add(
          ChatMessage(
            id: 'm_${DateTime.now().microsecondsSinceEpoch}_prop',
            from: ChatSender.agent,
            card: prop,
          ),
        );
      } else {
        final saved = await _applyWriteProposal(agent, prop);
        nextList.add(
          ChatMessage(
            id: 'm_${DateTime.now().microsecondsSinceEpoch}_mem',
            from: ChatSender.agent,
            card: MemorySavedCard(
              fileId: saved.id,
              fileName: saved.name,
              rows: prop.rows,
              chips: [prop.summary],
            ),
          ),
        );
      }
    }

    _messages[agentId] = nextList;
    _lastNotice = response.errorNote;
    notifyListeners();
    await _persist();
    return response;
  }

  Future<WorkspaceFile> _applyWriteProposal(
    Agent agent,
    WriteProposalCard prop,
  ) async {
    final saved = await _workspace.upsertFile(
      id: prop.fileId,
      name: prop.fileName,
      owner: agent.name,
      agentId: agent.id,
      cover: agent.art,
      rows: prop.rows
          .map((r) => WorkspaceRow(label: r.label, value: r.value))
          .toList(),
      notes: prop.notes,
    );
    final count = _workspace.countForAgent(agent.id);
    final idx = _agents.indexWhere((a) => a.id == agent.id);
    if (idx != -1) {
      _agents[idx] = _agents[idx].copyWith(memoryCount: count);
    }
    return saved;
  }

  Future<void> resolveWriteProposal({
    required String agentId,
    required String messageId,
    required bool approve,
  }) async {
    final list = List<ChatMessage>.from(_messages[agentId] ?? const []);
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    final card = list[idx].card;
    if (card is! WriteProposalCard) return;

    if (approve) {
      final agent = agentById(agentId);
      if (agent != null) {
        await _applyWriteProposal(agent, card);
      }
      list[idx] = list[idx].copyWith(
        card: card.copyWith(status: ProposalStatus.saved),
      );
    } else {
      list[idx] = list[idx].copyWith(
        card: card.copyWith(status: ProposalStatus.discarded),
      );
    }
    _messages[agentId] = list;
    notifyListeners();
    await _persist();
  }

  Future<void> updateDraftTone({
    required String messageId,
    required String tone,
  }) async {
    final list = List<ChatMessage>.from(_messages['builder'] ?? const []);
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    final card = list[idx].card;
    if (card is! DraftSpecCard) return;

    final nextRows = card.rows
        .map((r) => r.label == 'Tone' ? SpecEntry(label: 'Tone', value: tone) : r)
        .toList();
    list[idx] = list[idx].copyWith(
      card: card.copyWith(rows: nextRows, tone: tone),
    );
    _messages['builder'] = list;
    notifyListeners();
    await _persist();
  }

  Future<Agent?> approveDraftSpec({
    required String messageId,
    required DraftSpecCard spec,
  }) async {
    final existing = agentById(spec.agentId);
    if (existing != null) {
      return existing;
    }

    final roleRow = spec.rows.firstWhere(
      (r) => r.label.toLowerCase() == 'role',
      orElse: () => SpecEntry(label: 'Role', value: spec.name),
    );
    final memoryRow = spec.rows.firstWhere(
      (r) => r.label.toLowerCase() == 'memory',
      orElse: () => SpecEntry(label: 'Memory', value: '${spec.agentId}.md'),
    );

    final created = await createAgent(
      id: spec.agentId,
      name: spec.name,
      art: spec.art,
      theme: spec.theme,
      role: roleRow.value,
      tone: spec.tone,
      memoryCount: 1,
      greeting:
          '${spec.name} is live. It reads the files you approve (${memoryRow.value}) and writes only when you say so.',
    );

    // Seed an initial workspace markdown file for the new agent
    await _workspace.upsertFile(
      id: '${spec.agentId}-memory',
      name: '${spec.agentId}.md',
      owner: created.name,
      agentId: created.id,
      cover: spec.art,
      rows: [
        WorkspaceRow(label: 'Role', value: roleRow.value),
        WorkspaceRow(label: 'Tone', value: spec.tone),
      ],
      notes: 'Created by Agent Builder when ${created.name} went live.',
    );

    final list = List<ChatMessage>.from(_messages['builder'] ?? const []);
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx != -1 && list[idx].card is DraftSpecCard) {
      list[idx] = list[idx].copyWith(
        card: (list[idx].card as DraftSpecCard).copyWith(
          status: 'Approved · live',
          actionLabel: 'Open chat',
          approved: true,
        ),
      );
      _messages['builder'] = list;
    }

    notifyListeners();
    await _persist();
    return created;
  }

  Future<Agent> createFromTemplate(AgentTemplate tpl) async {
    final existing = agentById(tpl.agentId);
    if (existing != null) return existing;

    final agent = await createAgent(
      id: tpl.agentId,
      name: tpl.name,
      art: tpl.art,
      portrait: tpl.portrait,
      theme: tpl.theme,
      role: tpl.note,
      tone: tpl.tone,
      memoryCount: 1,
      greeting:
          '${tpl.name} is live. It works from your workspace and writes only when you approve.',
    );

    await _workspace.upsertFile(
      id: '${tpl.agentId}-notes',
      name: '${tpl.agentId}.md',
      owner: tpl.name,
      agentId: tpl.agentId,
      cover: tpl.art,
      rows: [
        WorkspaceRow(label: 'Role', value: tpl.note),
        const WorkspaceRow(label: 'Access', value: 'Reads workspace · writes on request'),
      ],
      notes: 'Workspace memory for ${tpl.name}.',
    );
    return agent;
  }

  Future<Agent> createAgent({
    required String id,
    required String name,
    required String art,
    String? portrait,
    required String theme,
    required String role,
    String tone = 'Direct — never flattering',
    int memoryCount = 0,
    String? greeting,
  }) async {
    final agent = Agent(
      id: id,
      name: name,
      art: art,
      portrait: portrait,
      theme: theme,
      role: role,
      time: 'Now',
      unread: 0,
      type: AgentType.agent,
      memoryCount: memoryCount,
      tone: tone,
    );
    _agents = [..._agents, agent];
    _messages[agent.id] = [
      ChatMessage(
        id: 'm_${DateTime.now().microsecondsSinceEpoch}_init',
        from: ChatSender.agent,
        text: greeting ??
            '${agent.name} is live. It reads the files you approve and writes only when you say so.',
      ),
    ];
    notifyListeners();
    await _persist();
    return agent;
  }

  void _updateAgentTimestamp(String agentId, String time) {
    final idx = _agents.indexWhere((a) => a.id == agentId);
    if (idx != -1) {
      _agents[idx] = _agents[idx].copyWith(time: time);
    }
  }

  static List<Agent> _defaultAgents() => [
        const Agent(
          id: 'builder',
          name: 'Agent Builder',
          art: 'builder',
          portrait: 'portrait-builder.png',
          theme: 'slate',
          role: 'Builds agents with you',
          time: '09:12',
          unread: 2,
          type: AgentType.system,
        ),
        const Agent(
          id: 'fashion',
          name: 'Fashion Helper',
          art: 'hanger',
          portrait: 'portrait-fashion.png',
          theme: 'dusk',
          role: 'Style advice from your workspace',
          time: '08:47',
          unread: 0,
          type: AgentType.agent,
          memoryCount: 3,
          allowedFiles: ['style-profile.md', 'measurements.md', 'wardrobe.md'],
        ),
        const Agent(
          id: 'trip',
          name: 'Trip Planner',
          art: 'compass',
          portrait: 'portrait-trip.png',
          theme: 'ocean',
          role: 'Itineraries, bookings, packing lists',
          time: 'Yesterday',
          unread: 0,
          type: AgentType.agent,
          memoryCount: 1,
          allowedFiles: ['trip-notes.md'],
        ),
        const Agent(
          id: 'fitness',
          name: 'Fitness Coach',
          art: 'bars',
          portrait: 'portrait-fitness.png',
          theme: 'flint',
          role: 'Training plans and log review',
          time: 'Mon',
          unread: 0,
          type: AgentType.agent,
          memoryCount: 2,
        ),
      ];

  static const List<AgentTemplate> _defaultTemplates = [
    AgentTemplate(
      id: 'tpl-meal',
      name: 'Meal Prep Coach',
      art: 'leaf',
      portrait: 'portrait-mealprep.png',
      theme: 'moss',
      agentId: 'mealprep',
      note: 'Plans meals from your pantry and goals',
    ),
    AgentTemplate(
      id: 'tpl-research',
      name: 'Research Scout',
      art: 'magnifier',
      portrait: 'portrait-research.png',
      theme: 'sand',
      agentId: 'research',
      note: 'Reads sources and returns a brief',
    ),
    AgentTemplate(
      id: 'tpl-finance',
      name: 'Ledger Reviewer',
      art: 'ledger',
      portrait: 'portrait-ledger.png',
      theme: 'ember',
      agentId: 'ledger',
      note: 'Reads statements and flags mismatches',
    ),
    AgentTemplate(
      id: 'tpl-notes',
      name: 'Voice Notes',
      art: 'mic',
      portrait: 'portrait-notes.png',
      theme: 'midnight',
      agentId: 'notes',
      note: 'Turns voice notes into action items',
    ),
  ];

  static Map<String, List<ChatMessage>> _defaultMessages() => {
        'builder': const [
          ChatMessage(
            id: 'b1',
            from: ChatSender.agent,
            text:
                'Describe the agent you need. I draft the spec — you approve it before it goes live.',
          ),
          ChatMessage(
            id: 'b2',
            from: ChatSender.me,
            text:
                'I want a fashion helper. I give it my info, it saves it in my workspace, and it tells me if clothes would look good on me.',
          ),
          ChatMessage(
            id: 'b3',
            from: ChatSender.agent,
            text:
                'Three questions, then a draft. Here is what I inferred — correct anything that is wrong.',
          ),
          ChatMessage(
            id: 'b4',
            from: ChatSender.agent,
            card: DraftSpecCard(
              agentId: 'fashion',
              name: 'Fashion Helper',
              status: 'Approved · live',
              actionLabel: 'Open chat',
              approved: true,
              art: 'hanger',
              theme: 'dusk',
              rows: [
                SpecEntry(label: 'Role', value: 'Personal style assistant'),
                SpecEntry(
                  label: 'Memory',
                  value: 'Your workspace files, only what you approve',
                ),
                SpecEntry(
                  label: 'Tools',
                  value: 'Photo check, wardrobe lookup, notes',
                ),
                SpecEntry(
                  label: 'Access',
                  value: 'Reads workspace · writes on request',
                ),
                SpecEntry(label: 'Tone', value: 'Direct — never flattering'),
              ],
            ),
          ),
          ChatMessage(
            id: 'b5',
            from: ChatSender.me,
            text:
                'Good. Now make one that watches my grocery list and plans meals around my goals.',
          ),
          ChatMessage(
            id: 'b6',
            from: ChatSender.agent,
            card: DraftSpecCard(
              agentId: 'meal',
              name: 'Meal Coach',
              status: 'Draft',
              actionLabel: 'Approve & create',
              approved: false,
              art: 'leaf',
              theme: 'moss',
              tone: 'Practical, short lists',
              rows: [
                SpecEntry(
                  label: 'Role',
                  value: 'Meal planning around your goals',
                ),
                SpecEntry(label: 'Memory', value: 'pantry.md, meal-plan.md'),
                SpecEntry(
                  label: 'Tools',
                  value: 'Pantry scan, weekly plan, shopping list',
                ),
                SpecEntry(
                  label: 'Access',
                  value: 'Reads workspace · writes the plan',
                ),
                SpecEntry(label: 'Tone', value: 'Practical, short lists'),
              ],
            ),
          ),
        ],
        'fashion': const [
          ChatMessage(
            id: 'f1',
            from: ChatSender.agent,
            text:
                'Send me your details once. I keep them in your workspace and work from them — no need to repeat yourself.',
          ),
          ChatMessage(
            id: 'f2',
            from: ChatSender.me,
            text:
                "I’m 5'6\", athletic build, warm skin tone. Mostly muted neutrals, no bright prints. Budget around ₹4,000 an item.",
          ),
          ChatMessage(
            id: 'f3',
            from: ChatSender.agent,
            text:
                'Saved. I will work from this and update it whenever you tell me something new.',
          ),
          ChatMessage(
            id: 'f4',
            from: ChatSender.agent,
            card: MemorySavedCard(
              fileId: 'style-profile',
              fileName: 'style-profile.md',
              rows: [
                SpecEntry(label: 'Height', value: '5 ft 6 in'),
                SpecEntry(label: 'Build', value: 'Athletic'),
                SpecEntry(label: 'Palette', value: 'Muted neutrals'),
              ],
              chips: ['warm skin tone', 'no bright prints', '₹4,000 budget'],
            ),
          ),
          ChatMessage(
            id: 'f5',
            from: ChatSender.me,
            text: 'Would this olive overshirt work with my navy chinos?',
          ),
          ChatMessage(
            id: 'f6',
            from: ChatSender.agent,
            text:
                'Yes — with one swap. The olive and navy sit in the same muted register, so the shape is doing the work, not the colour.',
          ),
          ChatMessage(
            id: 'f7',
            from: ChatSender.agent,
            card: VerdictCard(
              label: 'Verdict',
              text:
                  'Yes — with one swap. The olive and navy sit in the same muted register, so the shape is doing the work, not the colour.',
              chips: [
                'Tonal palette',
                'Swap shoes — brown, not black',
                'Leave the overshirt open',
              ],
              accentChipIndex: 0,
            ),
          ),
          ChatMessage(
            id: 'f8',
            from: ChatSender.agent,
            card: OutfitCard(
              title: 'Three adjustments',
              items: [
                OutfitAdjustmentItem(
                  garment: 'shirt',
                  name: 'Olive overshirt',
                  note: 'Keep — reads right over navy',
                ),
                OutfitAdjustmentItem(
                  garment: 'tee',
                  name: 'Ecru tee',
                  note: 'Swap in — lifts the neckline',
                ),
                OutfitAdjustmentItem(
                  garment: 'shoe',
                  name: 'Brown derby',
                  note: 'Swap in — grounds the olive',
                ),
              ],
            ),
          ),
          ChatMessage(
            id: 'f9',
            from: ChatSender.agent,
            text: 'Want me to save this as a look in wardrobe.md?',
          ),
        ],
        'trip': const [
          ChatMessage(
            id: 't1',
            from: ChatSender.agent,
            text:
                'Lisbon is confirmed for 12–19 May. Flights are booked; the taste tour on the 14th is still open.',
          ),
          ChatMessage(
            id: 't2',
            from: ChatSender.me,
            text: 'Keep the 14th for the tour. Anything else pending?',
          ),
          ChatMessage(
            id: 't3',
            from: ChatSender.agent,
            text:
                'Nothing is blocked. The only open item is the airport transfer — I can pin it once you choose a time.',
          ),
        ],
        'fitness': const [
          ChatMessage(
            id: 'ft1',
            from: ChatSender.agent,
            text:
                'Your log from Monday: 42 minutes, three sets of squats, two sets of rows. Holding at the same load this week.',
          ),
          ChatMessage(
            id: 'ft2',
            from: ChatSender.me,
            text: 'Push rows up a little.',
          ),
          ChatMessage(
            id: 'ft3',
            from: ChatSender.agent,
            text: 'Rows to 32 kg. Updated in the training log.',
          ),
        ],
      };
}
