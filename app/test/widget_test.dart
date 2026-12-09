import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smar/data/repositories/agent_repository.dart';
import 'package:smar/data/repositories/settings_repository.dart';
import 'package:smar/data/repositories/workspace_repository.dart';
import 'package:smar/data/services/llm_service.dart';
import 'package:smar/data/services/media_picker_service.dart';
import 'package:smar/data/services/secure_key_service.dart';
import 'package:smar/data/services/workspace_storage_service.dart';
import 'package:smar/main.dart';

void main() {
  late Directory tmp;
  late SmarApp testApp;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('smar_widget_test_');
    final workspaceRepo = WorkspaceRepository(
      storageService: WorkspaceStorageService(directoryProvider: () async => tmp),
    );
    await workspaceRepo.load();

    final settingsRepo = SettingsRepository(
      secureKeyService: SecureKeyService(),
    );
    final agentRepo = AgentRepository(
      workspaceRepository: workspaceRepo,
      settingsRepository: settingsRepo,
      llmService: LlmService(
        client: MockClient((_) async => http.Response('{}', 500)),
      ),
    );

    testApp = SmarApp(
      agentRepository: agentRepo,
      workspaceRepository: workspaceRepo,
      settingsRepository: settingsRepo,
      mediaPickerService: MediaPickerService(),
    );
  });

  tearDown(() async {
    if (await tmp.exists()) {
      await tmp.delete(recursive: true);
    }
  });

  testWidgets('SMAR core flows and accessibility guidelines', (tester) async {
    await tester.pumpWidget(testApp);
    await tester.pumpAndSettle();

    // 1. Chats tab renders SMAR wordmark, Agent Builder hero, and Fashion Helper
    expect(find.text('SMAR'), findsOneWidget);
    expect(find.text('Agent Builder'), findsOneWidget);
    expect(find.text('Fashion Helper'), findsOneWidget);

    // Check accessibility guidelines on Chats screen
    final handle = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    // 2. Open Fashion Helper chat and send a quick reply
    await tester.tap(find.text('Fashion Helper'));
    await tester.pumpAndSettle();

    expect(find.text('Message Fashion Helper'), findsOneWidget);
    await tester.tap(find.text('Outfit for Friday'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('28°C'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('28°C'), findsOneWidget);

    // Back to Chats
    await tester.tap(find.byTooltip('Back to chats'));
    await tester.pumpAndSettle();

    // 3. Navigate to Build tab and check flow + templates
    await tester.tap(find.text('Build'));
    await tester.pumpAndSettle();
    expect(find.text('3 agents'), findsOneWidget);

    // 4. Navigate to Workspace tab and open a file
    await tester.tap(find.text('Workspace'));
    await tester.pumpAndSettle();
    expect(find.text('style-profile.md'), findsOneWidget);
    await tester.tap(find.text('style-profile.md'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Edit notes'), 200);
    expect(find.text('Edit notes'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to workspace'));
    await tester.pumpAndSettle();

    // 5. Navigate to Settings tab and toggle Dark mode
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('MODELS & PROVIDERS'), 200);
    expect(find.text('MODELS & PROVIDERS'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Dark'), 200);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
