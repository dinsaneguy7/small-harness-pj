import 'dart:io';

import 'package:flutter/material.dart';

import 'package:smar/data/repositories/agent_repository.dart';
import 'package:smar/data/repositories/settings_repository.dart';
import 'package:smar/data/services/media_picker_service.dart';
import 'package:smar/domain/models/agent.dart';
import 'package:smar/domain/models/chat_message.dart';
import 'package:smar/domain/models/provider_config.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';
import 'package:smar/ui/core/widgets/smar_common.dart';
import 'package:smar/ui/core/widgets/smar_illustrations.dart';
import 'chat_cards.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.agentId,
    required this.agentRepository,
    required this.settingsRepository,
    required this.mediaPickerService,
    required this.onBack,
    required this.onSwitchChat,
    required this.onOpenFile,
  });

  final String agentId;
  final AgentRepository agentRepository;
  final SettingsRepository settingsRepository;
  final MediaPickerService mediaPickerService;
  final VoidCallback onBack;
  final ValueChanged<String> onSwitchChat;
  final ValueChanged<String> onOpenFile;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final List<ChatAttachment> _stagedAttachments = [];

  @override
  void initState() {
    super.initState();
    widget.agentRepository.markRead(widget.agentId);
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? overrideText]) async {
    final text = overrideText ?? _inputController.text;
    if (text.trim().isEmpty && _stagedAttachments.isEmpty) return;
    final attachments = List<ChatAttachment>.from(_stagedAttachments);
    if (overrideText == null) {
      _inputController.clear();
    }
    setState(() {
      _stagedAttachments.clear();
    });
    _scrollToBottom();
    final res = await widget.agentRepository.sendMessage(
      agentId: widget.agentId,
      text: text,
      attachments: attachments,
    );
    _scrollToBottom();
    if (mounted && res.usedFallback && res.errorNote != null) {
      final note = res.errorNote!;
      if (note.startsWith('Offline fallback')) {
        showSmarToast(context, 'Provider unreachable — used local fallback');
      }
    }
  }

  Future<void> _takePhoto() async {
    final photo = await widget.mediaPickerService.takePhoto();
    if (!mounted) return;
    if (photo == null) {
      showSmarToast(context, 'No photo captured');
      return;
    }
    setState(() => _stagedAttachments.add(photo));
  }

  Future<void> _pickFiles() async {
    final picked = await widget.mediaPickerService.pickFiles();
    if (!mounted || picked.isEmpty) return;
    setState(() => _stagedAttachments.addAll(picked));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.agentRepository,
        widget.settingsRepository,
      ]),
      builder: (context, _) {
        final agent = widget.agentRepository.agentById(widget.agentId);
        if (agent == null) {
          return Center(
            child: SmarSecondaryButton(
              label: 'Back to chats',
              onPressed: widget.onBack,
            ),
          );
        }

        final chatStyle =
            SmarChatIdentityStyle.of(agent.theme, isDark: c.isDark);
        final messages = widget.agentRepository.messagesFor(agent.id);
        final quickReplies = widget.agentRepository.quickRepliesFor(agent.id);
        final isSending = widget.agentRepository.isSending(agent.id);
        final settings = widget.settingsRepository.settings;
        final activeModel = settings.modelForAgent(agent.id);
        final hasCloudKey = !providerById(settings.providerId).requiresApiKey ||
            widget.settingsRepository.apiKeyFor(settings.providerId).isNotEmpty;

        return Column(
          children: [
            // Chat App Bar
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              decoration: BoxDecoration(
                color: c.canvas,
                border: Border(
                  bottom: BorderSide(color: chatStyle.hue, width: 2),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: widget.onBack,
                    tooltip: 'Back to chats',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(Icons.chevron_left, color: c.artInk, size: 28),
                  ),
                  AgentAvatar(agent: agent, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          agent.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: c.text,
                          ),
                        ),
                        Text(
                          '${agent.role} · ${hasCloudKey ? activeModel : 'demo'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _openAgentSheet(context, agent),
                    tooltip: 'Agent details',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(Icons.info_outline, color: c.artInk),
                  ),
                ],
              ),
            ),

            // Message Thread
            Expanded(
              child: ListView.separated(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                itemCount: messages.length + 1 + (isSending ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.soft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Today',
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                      ),
                    );
                  }

                  if (isSending && index == messages.length + 1) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: c.soft,
                          borderRadius: BorderRadius.circular(SmarTheme.radius),
                          border: Border(
                            left: BorderSide(color: chatStyle.hue, width: 3),
                          ),
                        ),
                        child: Text(
                          'Thinking…',
                          style: TextStyle(
                            fontSize: 14,
                            color: c.muted,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    );
                  }

                  final msg = messages[index - 1];
                  if (msg.card != null) {
                    return ChatCardWidget(
                      card: msg.card!,
                      onEditSpec: (spec) =>
                          _openEditSpecSheet(context, msg.id, spec),
                      onApproveSpec: (spec) =>
                          _handleApproveSpec(context, msg.id, spec),
                      onOpenFile: widget.onOpenFile,
                      onResolveProposal: (approve) {
                        widget.agentRepository.resolveWriteProposal(
                          agentId: agent.id,
                          messageId: msg.id,
                          approve: approve,
                        );
                        showSmarToast(
                          context,
                          approve
                              ? 'Saved update to workspace'
                              : 'Update discarded',
                        );
                      },
                    );
                  }

                  return _MessageBubble(
                    message: msg,
                    chatHue: chatStyle.hue,
                  );
                },
              ),
            ),

            // Quick Replies
            if (quickReplies.isNotEmpty)
              Container(
                height: 52,
                decoration: BoxDecoration(
                  color: c.canvas,
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                  itemCount: quickReplies.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final label = quickReplies[index];
                    return ActionChip(
                      label: Text(label),
                      onPressed: isSending ? null : () => _send(label),
                      backgroundColor: c.soft,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      labelStyle: TextStyle(
                        fontSize: 14,
                        color: c.text2,
                      ),
                    );
                  },
                ),
              ),

            // Staged Attachment Tray
            if (_stagedAttachments.isNotEmpty)
              Container(
                height: 92,
                decoration: BoxDecoration(
                  color: c.soft2,
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(10),
                  itemCount: _stagedAttachments.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final att = _stagedAttachments[index];
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 120,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: c.canvas,
                            borderRadius: BorderRadius.circular(SmarTheme.radius),
                            border: Border.all(color: c.line),
                          ),
                          child: Row(
                            children: [
                              if (att.isImage && att.path.isNotEmpty)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: Image.file(
                                    File(att.path),
                                    width: 44,
                                    height: 54,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        Icon(Icons.image, color: c.muted),
                                  ),
                                )
                              else
                                Icon(
                                  Icons.insert_drive_file_outlined,
                                  color: c.muted,
                                ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  att.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12, color: c.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: -12,
                          right: -12,
                          child: Semantics(
                            button: true,
                            label: 'Remove ${att.name}',
                            child: InkWell(
                              onTap: () => setState(
                                () => _stagedAttachments.removeAt(index),
                              ),
                              borderRadius: BorderRadius.circular(24),
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Center(
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: SmarPalette.carbon,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

            // Composer
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
              decoration: BoxDecoration(
                color: c.canvas,
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _takePhoto,
                      tooltip: 'Take a photo',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Icon(Icons.photo_camera_outlined, color: c.muted),
                    ),
                    IconButton(
                      onPressed: _pickFiles,
                      tooltip: 'Attach a file',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Icon(Icons.attach_file, color: c.muted),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        style: TextStyle(fontSize: 16, color: c.text),
                        decoration: InputDecoration(
                          hintText: 'Message ${agent.name}',
                          hintStyle: TextStyle(color: c.muted),
                          filled: true,
                          fillColor: c.soft,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(SmarTheme.radius),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      button: true,
                      label: 'Send message',
                      child: InkWell(
                        onTap: isSending ? null : () => _send(),
                        borderRadius: BorderRadius.circular(SmarTheme.radius),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: chatStyle.hue,
                            borderRadius:
                                BorderRadius.circular(SmarTheme.radius),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.arrow_upward,
                            color: chatStyle.onHue,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleApproveSpec(
    BuildContext context,
    String messageId,
    DraftSpecCard spec,
  ) async {
    if (spec.approved) {
      if (widget.agentRepository.agentById(spec.agentId) != null) {
        widget.onSwitchChat(spec.agentId);
      }
      return;
    }
    final created = await widget.agentRepository.approveDraftSpec(
      messageId: messageId,
      spec: spec,
    );
    if (!context.mounted) return;
    if (created != null) {
      showSmarToast(context, '${created.name} created — open it from Chats');
    }
  }

  void _openEditSpecSheet(
    BuildContext context,
    String messageId,
    DraftSpecCard spec,
  ) {
    var selectedTone = spec.tone;
    const options = [
      ('Plain', 'Short, no preamble'),
      ('Direct — never flattering', 'Short, never flattering'),
      ('Detailed', 'Explains what and why'),
    ];
    showSmarSheet<void>(
      context: context,
      title: 'Edit spec',
      subtitle:
          'Change what the agent may read and how it should speak before it goes live.',
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final opt in options) ...[
                  SmarRadioRow(
                    title: opt.$1,
                    subtitle: opt.$2,
                    selected: selectedTone == opt.$1,
                    onTap: () => setSheetState(() => selectedTone = opt.$1),
                  ),
                  const SizedBox(height: 6),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SmarSecondaryButton(
                        label: 'Cancel',
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SmarPrimaryButton(
                        label: 'Save spec',
                        onPressed: () {
                          widget.agentRepository.updateDraftTone(
                            messageId: messageId,
                            tone: selectedTone,
                          );
                          Navigator.of(sheetCtx).pop();
                          showSmarToast(context, 'Spec updated');
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openAgentSheet(BuildContext context, Agent agent) {
    showSmarSheet<void>(
      context: context,
      title: agent.name,
      subtitle:
          '${agent.role}. It reads ${agent.memoryCount} workspace file${agent.memoryCount == 1 ? '' : 's'} and writes only when you approve.',
      builder: (sheetCtx) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SmarRadioRow(
              title: 'Workspace-backed',
              subtitle: 'Keeps what you approve',
              selected: agent.memoryMode == AgentMemoryMode.workspaceBacked,
              onTap: () {
                widget.agentRepository.setMemoryMode(
                  agent.id,
                  AgentMemoryMode.workspaceBacked,
                );
                Navigator.of(sheetCtx).pop();
              },
            ),
            const SizedBox(height: 6),
            SmarRadioRow(
              title: 'Ask every time',
              subtitle: 'Confirm before each save',
              selected: agent.memoryMode == AgentMemoryMode.askEveryTime,
              onTap: () {
                widget.agentRepository.setMemoryMode(
                  agent.id,
                  AgentMemoryMode.askEveryTime,
                );
                Navigator.of(sheetCtx).pop();
              },
            ),
            const SizedBox(height: 6),
            SmarRadioRow(
              title: 'Clear memory',
              subtitle: 'Forget everything it knows',
              selected: false,
              onTap: () async {
                await widget.agentRepository.clearMemory(agent.id);
                if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                if (context.mounted) {
                  showSmarToast(context, 'Cleared memory for ${agent.name}');
                }
              },
            ),
            const SizedBox(height: 16),
            SmarSecondaryButton(
              label: 'Close',
              expand: true,
              onPressed: () => Navigator.of(sheetCtx).pop(),
            ),
          ],
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.chatHue,
  });

  final ChatMessage message;
  final Color chatHue;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    final isMe = message.from == ChatSender.me;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          padding: EdgeInsets.fromLTRB(isMe ? 14 : 11, 10, 14, 10),
          decoration: BoxDecoration(
            color: isMe ? c.bubbleMe : c.soft,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(isMe ? SmarTheme.radius : 2),
              topRight: Radius.circular(isMe ? 2 : SmarTheme.radius),
              bottomLeft: const Radius.circular(SmarTheme.radius),
              bottomRight: const Radius.circular(SmarTheme.radius),
            ),
            border: isMe
                ? null
                : Border(left: BorderSide(color: chatHue, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.text.isNotEmpty)
                Text(
                  message.text,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: isMe ? c.bubbleMeText : c.text,
                  ),
                ),
              if (message.attachments.isNotEmpty) ...[
                if (message.text.isNotEmpty) const SizedBox(height: 8),
                for (final att in message.attachments) ...[
                  if (att.isImage && att.path.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(SmarTheme.radius),
                      child: Image.file(
                        File(att.path),
                        width: 160,
                        height: 160,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Text(
                          att.name,
                          style: TextStyle(
                            fontSize: 13,
                            color: isMe ? c.bubbleMeText : c.text2,
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: c.soft2,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.description_outlined,
                            size: 16,
                            color: c.muted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              att.name,
                              style: TextStyle(fontSize: 13, color: c.text),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
