import 'package:flutter/material.dart';

import 'package:smar/data/repositories/agent_repository.dart';
import 'package:smar/data/repositories/workspace_repository.dart';
import 'package:smar/domain/models/workspace_file.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';
import 'package:smar/ui/core/widgets/smar_common.dart';
import 'package:smar/ui/core/widgets/smar_illustrations.dart';

class FileScreen extends StatelessWidget {
  const FileScreen({
    super.key,
    required this.fileId,
    required this.workspaceRepository,
    required this.agentRepository,
    required this.onBack,
  });

  final String fileId;
  final WorkspaceRepository workspaceRepository;
  final AgentRepository agentRepository;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return AnimatedBuilder(
      animation: workspaceRepository,
      builder: (context, _) {
        final file = workspaceRepository.fileById(fileId);
        if (file == null) {
          return Center(
            child: SmarSecondaryButton(
              label: 'Back to workspace',
              onPressed: onBack,
            ),
          );
        }

        final readerName = file.agentId != null
            ? (agentRepository.agentById(file.agentId!)?.name ?? file.owner)
            : 'you';

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: onBack,
                    tooltip: 'Back to workspace',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(Icons.chevron_left, color: c.artInk, size: 28),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: c.text,
                          ),
                        ),
                        Text(
                          'Written by ${file.owner} · ${file.updated}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _openEditNotesSheet(context, file),
                    tooltip: 'Edit file',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(Icons.edit_outlined, color: c.artInk),
                  ),
                  IconButton(
                    onPressed: () => _confirmDelete(context, file),
                    tooltip: 'Delete file',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(Icons.delete_outline, color: c.artInk),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IdentityFaceBadge(
                      seed: file.id,
                      size: 72,
                      themeOverride: file.agentId == null ? 'slate' : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    file.name.replaceAll(RegExp(r'\.md$'), ''),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.8,
                      height: 1.15,
                      color: c.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Kept in your workspace so every agent you build can read the same facts.',
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.55,
                      color: c.text2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (final row in file.rows)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: c.line)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 116,
                            child: Text(
                              row.label,
                              style: TextStyle(fontSize: 14, color: c.muted),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              row.value,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: c.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _openAddFactSheet(context, file),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add fact'),
                      style: TextButton.styleFrom(
                        foregroundColor: c.accent,
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                  ),
                  const SmarSectionLabel('Agent notes', topPadding: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.soft,
                      borderRadius: BorderRadius.circular(SmarTheme.radius),
                    ),
                    child: Text(
                      file.notes,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        color: c.text2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(Icons.arrow_forward, size: 18, color: c.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Read by $readerName and any agent you approve.',
                          style: TextStyle(fontSize: 14, color: c.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SmarSecondaryButton(
                    label: 'Edit notes',
                    expand: true,
                    onPressed: () => _openEditNotesSheet(context, file),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _openEditNotesSheet(BuildContext context, WorkspaceFile file) {
    final ctrl = TextEditingController(text: file.notes);
    showSmarSheet<void>(
      context: context,
      title: 'Edit notes',
      subtitle: '${file.name} — visible to every agent you approve.',
      builder: (sheetCtx) {
        final c = sheetCtx.smar;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: ctrl,
              maxLines: 5,
              autofocus: true,
              style: TextStyle(fontSize: 15, height: 1.5, color: c.text),
              decoration: InputDecoration(
                labelText: 'Agent notes',
                filled: true,
                fillColor: c.soft,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(SmarTheme.radius),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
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
                    label: 'Save notes',
                    onPressed: () async {
                      await workspaceRepository.updateNotes(
                        file.id,
                        ctrl.text,
                      );
                      if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                      if (context.mounted) {
                        showSmarToast(context, 'Notes saved to ${file.name}');
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _openAddFactSheet(BuildContext context, WorkspaceFile file) {
    final keyCtrl = TextEditingController();
    final valCtrl = TextEditingController();
    showSmarSheet<void>(
      context: context,
      title: 'Add fact',
      subtitle: 'Store a key-value fact in ${file.name}.',
      builder: (sheetCtx) {
        final c = sheetCtx.smar;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: keyCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Label (e.g. Preference)',
                filled: true,
                fillColor: c.soft,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(SmarTheme.radius),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: valCtrl,
              decoration: InputDecoration(
                labelText: 'Value',
                filled: true,
                fillColor: c.soft,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(SmarTheme.radius),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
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
                    label: 'Save fact',
                    onPressed: () async {
                      if (keyCtrl.text.trim().isEmpty ||
                          valCtrl.text.trim().isEmpty) {
                        return;
                      }
                      await workspaceRepository.addOrUpdateRow(
                        file.id,
                        keyCtrl.text,
                        valCtrl.text,
                      );
                      if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                      if (context.mounted) {
                        showSmarToast(context, 'Updated ${file.name}');
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, WorkspaceFile file) {
    showSmarSheet<void>(
      context: context,
      title: 'Delete ${file.name}?',
      subtitle: 'This permanently removes the file from your phone workspace.',
      builder: (sheetCtx) {
        return Row(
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
                label: 'Delete',
                onPressed: () async {
                  await workspaceRepository.deleteFile(file.id);
                  if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                  onBack();
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
