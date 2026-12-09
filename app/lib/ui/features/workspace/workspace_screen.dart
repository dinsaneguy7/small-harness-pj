import 'package:flutter/material.dart';

import 'package:smar/data/repositories/workspace_repository.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';
import 'package:smar/ui/core/widgets/smar_common.dart';
import 'package:smar/ui/core/widgets/smar_illustrations.dart';

class WorkspaceScreen extends StatelessWidget {
  const WorkspaceScreen({
    super.key,
    required this.workspaceRepository,
    required this.onOpenFile,
    required this.onGoSettings,
  });

  final WorkspaceRepository workspaceRepository;
  final ValueChanged<String> onOpenFile;
  final VoidCallback onGoSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return AnimatedBuilder(
      animation: workspaceRepository,
      builder: (context, _) {
        final files = workspaceRepository.files;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Workspace',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.6,
                              color: c.text,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _openCreateFileSheet(context),
                        tooltip: 'New workspace file',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(Icons.add, color: c.artInk),
                      ),
                      IconButton(
                        onPressed: onGoSettings,
                        tooltip: 'Workspace settings',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(Icons.tune, color: c.artInk),
                      ),
                    ],
                  ),
                  Text(
                    'Everything your agents remember, on this phone.',
                    style: TextStyle(fontSize: 14, color: c.muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _FigureStat(
                            value: '${files.length}',
                            label: 'Files',
                          ),
                        ),
                        Expanded(
                          child: _FigureStat(
                            value: workspaceRepository.formattedTotalSize,
                            label: 'Used',
                          ),
                        ),
                        const Expanded(
                          child: _FigureStat(
                            value: '1 GB',
                            label: 'Limit',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SmarSectionLabel('Files'),
                  for (var i = 0; i < files.length; i++)
                    InkWell(
                      onTap: () => onOpenFile(files[i].id),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 68),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          border: i < files.length - 1
                              ? Border(bottom: BorderSide(color: c.line))
                              : null,
                        ),
                        child: Row(
                          children: [
                            IdentityFaceBadge(
                              seed: files[i].id,
                              size: 44,
                              themeOverride:
                                  files[i].agentId == null ? 'slate' : null,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    files[i].name,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: c.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${files[i].owner} · ${files[i].updated}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              files[i].formattedSize,
                              style: TextStyle(fontSize: 12, color: c.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _openCreateFileSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    showSmarSheet<void>(
      context: context,
      title: 'New workspace file',
      subtitle: 'Create a local markdown file that agents can read.',
      builder: (sheetCtx) {
        final c = sheetCtx.smar;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Filename (e.g. reading-list.md)',
                filled: true,
                fillColor: c.soft,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(SmarTheme.radius),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Notes',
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
                    label: 'Create file',
                    onPressed: () async {
                      final raw = nameCtrl.text.trim();
                      if (raw.isEmpty) return;
                      final cleanName = raw.endsWith('.md') ? raw : '$raw.md';
                      final id = cleanName
                          .replaceAll(RegExp(r'\.md$'), '')
                          .toLowerCase()
                          .replaceAll(RegExp(r'[^a-z0-9-]+'), '-');
                      final created = await workspaceRepository.upsertFile(
                        id: id,
                        name: cleanName,
                        owner: 'You',
                        notes: notesCtrl.text.trim().isEmpty
                            ? 'Created manually.'
                            : notesCtrl.text.trim(),
                      );
                      if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                      if (context.mounted) {
                        showSmarToast(context, 'Created ${created.name}');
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
}

class _FigureStat extends StatelessWidget {
  const _FigureStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Semantics(
      label: '$label: $value',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.4,
              color: c.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: c.muted),
          ),
        ],
      ),
    );
  }
}
