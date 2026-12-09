import 'package:flutter/material.dart';

import 'package:smar/data/repositories/agent_repository.dart';
import 'package:smar/data/repositories/settings_repository.dart';
import 'package:smar/data/repositories/workspace_repository.dart';
import 'package:smar/data/services/media_picker_service.dart';
import 'package:smar/domain/models/agent.dart';
import 'package:smar/ui/features/build/build_screen.dart';
import 'package:smar/ui/features/chat/chat_screen.dart';
import 'package:smar/ui/features/chats/chats_screen.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';
import 'package:smar/ui/core/widgets/smar_common.dart';
import 'package:smar/ui/features/settings/settings_screen.dart';
import 'package:smar/ui/features/workspace/file_screen.dart';
import 'package:smar/ui/features/workspace/workspace_screen.dart';

enum AppTab { chats, build, workspace, settings }

class HomeShell extends StatefulWidget {
  const HomeShell({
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
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  AppTab _tab = AppTab.chats;
  String? _activeChatAgentId;
  String? _activeFileId;
  bool _fileOpenedFromChat = false;

  void _openChat(String agentId) {
    setState(() {
      _activeChatAgentId = agentId;
      _activeFileId = null;
      _fileOpenedFromChat = false;
    });
  }

  void _openFile(String fileId, {bool fromChat = false}) {
    setState(() {
      _activeFileId = fileId;
      _fileOpenedFromChat = fromChat;
    });
  }

  Future<void> _createFromTemplate(AgentTemplate tpl) async {
    final created = await widget.agentRepository.createFromTemplate(tpl);
    if (!mounted) return;
    setState(() {
      _tab = AppTab.chats;
      _activeChatAgentId = null;
      _activeFileId = null;
    });
    showSmarToast(context, '${created.name} created — it is in your chats');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.smar;

    // Immersive File viewer
    if (_activeFileId != null) {
      return Scaffold(
        backgroundColor: c.canvas,
        body: SafeArea(
          child: FileScreen(
            fileId: _activeFileId!,
            workspaceRepository: widget.workspaceRepository,
            agentRepository: widget.agentRepository,
            onBack: () {
              setState(() {
                _activeFileId = null;
                if (!_fileOpenedFromChat) {
                  _tab = AppTab.workspace;
                }
              });
            },
          ),
        ),
      );
    }

    // Immersive Chat screen
    if (_activeChatAgentId != null) {
      return Scaffold(
        backgroundColor: c.canvas,
        body: SafeArea(
          child: ChatScreen(
            key: ValueKey(_activeChatAgentId),
            agentId: _activeChatAgentId!,
            agentRepository: widget.agentRepository,
            settingsRepository: widget.settingsRepository,
            mediaPickerService: widget.mediaPickerService,
            onBack: () => setState(() => _activeChatAgentId = null),
            onSwitchChat: _openChat,
            onOpenFile: (fid) => _openFile(fid, fromChat: true),
          ),
        ),
      );
    }

    // Primary 4-tab shell
    final body = switch (_tab) {
      AppTab.chats => ChatsScreen(
          agentRepository: widget.agentRepository,
          onOpenChat: _openChat,
          onGoBuild: () => setState(() => _tab = AppTab.build),
          onCreateTemplate: _createFromTemplate,
        ),
      AppTab.build => BuildScreen(
          agentRepository: widget.agentRepository,
          onOpenBuilder: () => _openChat('builder'),
          onOpenChat: _openChat,
          onCreateTemplate: _createFromTemplate,
        ),
      AppTab.workspace => WorkspaceScreen(
          workspaceRepository: widget.workspaceRepository,
          onOpenFile: (fid) => _openFile(fid, fromChat: false),
          onGoSettings: () => setState(() => _tab = AppTab.settings),
        ),
      AppTab.settings => SettingsScreen(
          settingsRepository: widget.settingsRepository,
          workspaceRepository: widget.workspaceRepository,
          agentRepository: widget.agentRepository,
          onGoWorkspace: () => setState(() => _tab = AppTab.workspace),
        ),
    };

    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(bottom: false, child: body),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.canvas,
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                _NavTabItem(
                  label: 'Chats',
                  icon: Icons.chat_bubble_outline,
                  selected: _tab == AppTab.chats,
                  onTap: () => setState(() => _tab = AppTab.chats),
                ),
                _NavTabItem(
                  label: 'Build',
                  icon: Icons.auto_awesome_outlined,
                  selected: _tab == AppTab.build,
                  onTap: () => setState(() => _tab = AppTab.build),
                ),
                _NavTabItem(
                  label: 'Workspace',
                  icon: Icons.folder_outlined,
                  selected: _tab == AppTab.workspace,
                  onTap: () => setState(() => _tab = AppTab.workspace),
                ),
                _NavTabItem(
                  label: 'Settings',
                  icon: Icons.tune,
                  selected: _tab == AppTab.settings,
                  onTap: () => setState(() => _tab = AppTab.settings),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Expanded(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: selected,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: selected ? c.accent : c.muted,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: selected ? c.text : c.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
