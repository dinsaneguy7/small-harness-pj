import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smar/data/repositories/agent_repository.dart';
import 'package:smar/data/repositories/settings_repository.dart';
import 'package:smar/data/repositories/workspace_repository.dart';
import 'package:smar/data/services/llm_service.dart';
import 'package:smar/data/services/secure_key_service.dart';
import 'package:smar/data/services/workspace_storage_service.dart';
import 'package:smar/domain/models/agent.dart';
import 'package:smar/domain/models/chat_message.dart';
import 'package:smar/domain/models/provider_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('WorkspaceStorageService & WorkspaceRepository', () {
    test('seeds default markdown files and persists edits', () async {
      final tmp = await Directory.systemTemp.createTemp('smar_ws_test_');
      addTearDown(() => tmp.delete(recursive: true));

      final repo = WorkspaceRepository(
        storageService: WorkspaceStorageService(
          directoryProvider: () async => tmp,
        ),
      );

      await repo.load();
      expect(repo.files.length, 6);
      expect(repo.fileById('style-profile')?.name, 'style-profile.md');

      await repo.updateNotes('style-profile', 'Prefers linen shirts.');
      expect(repo.fileById('style-profile')?.notes, 'Prefers linen shirts.');

      // Re-load from disk to confirm persistence
      final repo2 = WorkspaceRepository(
        storageService: WorkspaceStorageService(
          directoryProvider: () async => tmp,
        ),
      );
      await repo2.load();
      expect(repo2.fileById('style-profile')?.notes, 'Prefers linen shirts.');
    });
  });

  group('LlmService', () {
    test('parses OpenAI spec draft and workspace write blocks', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), contains('api.openai.com'));
        expect(request.headers['Authorization'], 'Bearer test-key');
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': '''
Here is a draft for your reading coach.
```smar-spec
{
  "name": "Reading Coach",
  "agentId": "reading_coach",
  "role": "Tracks books and reading notes",
  "memory": "reading.md",
  "tools": "Summary, notes",
  "access": "Reads workspace · writes on request",
  "tone": "Direct",
  "art": "magnifier",
  "theme": "sand"
}
```
'''
                }
              }
            ]
          }),
          200,
        );
      });

      final service = LlmService(client: mockClient);
      const builder = Agent(
        id: 'builder',
        name: 'Agent Builder',
        art: 'builder',
        theme: 'slate',
        role: 'Builds agents with you',
        time: '09:12',
        type: AgentType.system,
      );

      final res = await service.sendChat(
        agent: builder,
        history: const [],
        workspaceFiles: const [],
        settings: const AppSettings(providerId: 'openai', model: 'gpt-4o-mini'),
        apiKey: 'test-key',
        userText: 'Build me a reading coach',
      );

      expect(res.usedFallback, isFalse);
      expect(res.text, 'Here is a draft for your reading coach.');
      expect(res.draftSpec, isNotNull);
      expect(res.draftSpec!.name, 'Reading Coach');
      expect(res.draftSpec!.agentId, 'reading_coach');
    });

    test('calls Anthropic and Google Gemini endpoints cleanly', () async {
      final anthropicClient = MockClient((request) async {
        expect(request.url.toString(), 'https://api.anthropic.com/v1/messages');
        expect(request.headers['x-api-key'], 'ant-key');
        return http.Response(
          jsonEncode({
            'content': [
              {'type': 'text', 'text': 'Anthropic reply OK'}
            ]
          }),
          200,
        );
      });

      const fashion = Agent(
        id: 'fashion',
        name: 'Fashion Helper',
        art: 'hanger',
        theme: 'dusk',
        role: 'Style advice',
        time: '08:47',
        type: AgentType.agent,
      );

      final antRes = await LlmService(client: anthropicClient).sendChat(
        agent: fashion,
        history: const [],
        workspaceFiles: const [],
        settings: const AppSettings(
          providerId: 'anthropic',
          model: 'claude-3-5-sonnet-latest',
        ),
        apiKey: 'ant-key',
        userText: 'Check olive shirt',
      );
      expect(antRes.text, 'Anthropic reply OK');

      final geminiClient = MockClient((request) async {
        expect(request.url.toString(), contains('generativelanguage.googleapis.com'));
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Gemini reply OK'}
                  ]
                }
              }
            ]
          }),
          200,
        );
      });

      final gemRes = await LlmService(client: geminiClient).sendChat(
        agent: fashion,
        history: const [],
        workspaceFiles: const [],
        settings: const AppSettings(
          providerId: 'google',
          model: 'gemini-2.0-flash',
        ),
        apiKey: 'gem-key',
        userText: 'Check olive shirt',
      );
      expect(gemRes.text, 'Gemini reply OK');
    });

    test('falls back gracefully when no API key is configured', () async {
      final service = LlmService(
        client: MockClient((_) async => throw StateError('Should not call network')),
      );
      const fashion = Agent(
        id: 'fashion',
        name: 'Fashion Helper',
        art: 'hanger',
        theme: 'dusk',
        role: 'Style advice',
        time: '08:47',
        type: AgentType.agent,
      );

      final res = await service.sendChat(
        agent: fashion,
        history: const [],
        workspaceFiles: const [],
        settings: const AppSettings(providerId: 'openai'),
        apiKey: '',
        userText: 'Outfit for Friday',
      );
      expect(res.usedFallback, isTrue);
      expect(res.text, contains('28°C'));
    });
  });

  group('AgentRepository write confirmation & approval', () {
    test('queues write proposal when confirmBeforeSave is enabled and writes on approve',
        () async {
      final tmp = await Directory.systemTemp.createTemp('smar_agent_test_');
      addTearDown(() => tmp.delete(recursive: true));

      final workspaceRepo = WorkspaceRepository(
        storageService: WorkspaceStorageService(
          directoryProvider: () async => tmp,
        ),
      );
      await workspaceRepo.load();

      final settingsRepo = SettingsRepository(
        secureKeyService: SecureKeyService(),
      );
      await settingsRepo.setConfirmBeforeSave(true);
      await settingsRepo.saveApiKey('openai', 'sk-test');

      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': '''
Got it, I can save your shoe size update.
```smar-write
{
  "fileId": "measurements",
  "fileName": "measurements.md",
  "summary": "Updated shoe size to 10 UK",
  "rows": [["Shoe", "10 UK"]],
  "notes": "Updated on request."
}
```
'''
                }
              }
            ]
          }),
          200,
        );
      });

      final agentRepo = AgentRepository(
        workspaceRepository: workspaceRepo,
        settingsRepository: settingsRepo,
        llmService: LlmService(client: mockClient),
      );

      await agentRepo.sendMessage(
        agentId: 'fashion',
        text: 'My shoe size is now 10 UK',
      );

      final msgs = agentRepo.messagesFor('fashion');
      final proposalMsg = msgs.last;
      expect(proposalMsg.card, isA<WriteProposalCard>());
      final prop = proposalMsg.card as WriteProposalCard;
      expect(prop.status, ProposalStatus.pending);

      await agentRepo.resolveWriteProposal(
        agentId: 'fashion',
        messageId: proposalMsg.id,
        approve: true,
      );

      final updatedFile = workspaceRepo.fileById('measurements')!;
      expect(
        updatedFile.rows.any((r) => r.label == 'Shoe' && r.value == '10 UK'),
        isTrue,
      );
    });
  });
}
