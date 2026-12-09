import 'package:flutter/material.dart';

import 'data/repositories/agent_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/workspace_repository.dart';
import 'data/services/llm_service.dart';
import 'data/services/media_picker_service.dart';
import 'data/services/secure_key_service.dart';
import 'data/services/workspace_storage_service.dart';
import 'ui/core/theme/smar_theme.dart';
import 'ui/features/home/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final workspaceRepo = WorkspaceRepository(
    storageService: WorkspaceStorageService(),
  );
  final settingsRepo = SettingsRepository(
    secureKeyService: SecureKeyService(),
  );
  final agentRepo = AgentRepository(
    workspaceRepository: workspaceRepo,
    settingsRepository: settingsRepo,
    llmService: LlmService(),
  );
  final mediaPicker = MediaPickerService();

  await Future.wait([
    workspaceRepo.load(),
    settingsRepo.load(),
    agentRepo.load(),
  ]);

  runApp(
    SmarApp(
      agentRepository: agentRepo,
      workspaceRepository: workspaceRepo,
      settingsRepository: settingsRepo,
      mediaPickerService: mediaPicker,
    ),
  );
}

class SmarApp extends StatelessWidget {
  const SmarApp({
    super.key,
    required this.agentRepository,
    required this.workspaceRepository,
    required this.settingsRepository,
    required this.mediaPickerService,
  });

  final AgentRepository agentRepository;
  final WorkspaceRepository workspaceRepository;
  final SettingsRepository settingsRepository;
  final MediaPickerService mediaPickerService;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settingsRepository,
      builder: (context, _) {
        return MaterialApp(
          title: 'SMAR · Small Harness',
          debugShowCheckedModeBanner: false,
          theme: SmarTheme.light(),
          darkTheme: SmarTheme.dark(),
          themeMode: settingsRepository.themeMode,
          home: HomeShell(
            agentRepository: agentRepository,
            workspaceRepository: workspaceRepository,
            settingsRepository: settingsRepository,
            mediaPickerService: mediaPickerService,
          ),
        );
      },
    );
  }
}
