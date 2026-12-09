import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../domain/models/workspace_file.dart';

class WorkspaceStorageService {
  WorkspaceStorageService({Future<Directory> Function()? directoryProvider})
      : _directoryProvider = directoryProvider;

  final Future<Directory> Function()? _directoryProvider;

  Future<Directory> _resolveWorkspaceDir() async {
    final base = _directoryProvider != null
        ? await _directoryProvider()
        : await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}smar_workspace');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<WorkspaceFile>> loadOrSeedFiles(
    List<WorkspaceFile> defaults,
  ) async {
    try {
      final dir = await _resolveWorkspaceDir();
      final marker = File('${dir.path}${Platform.pathSeparator}.seeded');
      final existingMd = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.md'))
          .toList();

      if (!await marker.exists() && existingMd.isEmpty) {
        for (final file in defaults) {
          await writeFile(file);
        }
        await marker.writeAsString('seeded');
      }

      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.md'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

      final parsed = <WorkspaceFile>[];
      for (final f in files) {
        final content = await f.readAsString();
        final fileName = f.uri.pathSegments.last;
        parsed.add(parseMarkdown(fileName, content));
      }
      if (parsed.isEmpty) {
        return List<WorkspaceFile>.from(defaults);
      }
      return parsed;
    } catch (_) {
      return List<WorkspaceFile>.from(defaults);
    }
  }

  Future<WorkspaceFile> writeFile(WorkspaceFile file) async {
    final md = file.toMarkdown();
    final bytes = utf8.encode(md).length;
    final updated = file.copyWith(sizeBytes: bytes);
    try {
      final dir = await _resolveWorkspaceDir();
      final safeName = updated.name.endsWith('.md')
          ? updated.name
          : '${updated.name}.md';
      final diskFile = File('${dir.path}${Platform.pathSeparator}$safeName');
      await diskFile.writeAsString(md);
    } catch (_) {
      // Allow in-memory state if disk access is unavailable in tests.
    }
    return updated;
  }

  Future<void> deleteFile(WorkspaceFile file) async {
    try {
      final dir = await _resolveWorkspaceDir();
      final safeName =
          file.name.endsWith('.md') ? file.name : '${file.name}.md';
      final diskFile = File('${dir.path}${Platform.pathSeparator}$safeName');
      if (await diskFile.exists()) {
        await diskFile.delete();
      }
    } catch (_) {
      // Ignore if unavailable.
    }
  }

  static WorkspaceFile parseMarkdown(String fileName, String markdown) {
    final lines = const LineSplitter().convert(markdown);
    final id = fileName.replaceAll(RegExp(r'\.md$'), '');
    var owner = 'You';
    var updated = 'just now';
    String? agentId;
    var cover = 'person';
    final rows = <WorkspaceRow>[];
    final noteLines = <String>[];

    var section = 'header';
    for (final raw in lines) {
      final line = raw.trimRight();
      if (line.startsWith('# ')) {
        continue;
      }
      if (line == '## Facts') {
        section = 'facts';
        continue;
      }
      if (line == '## Agent notes') {
        section = 'notes';
        continue;
      }
      if (section == 'header') {
        if (line.startsWith('owner:')) {
          owner = line.substring('owner:'.length).trim();
        } else if (line.startsWith('updated:')) {
          updated = line.substring('updated:'.length).trim();
        } else if (line.startsWith('agent:')) {
          final v = line.substring('agent:'.length).trim();
          agentId = v.isEmpty ? null : v;
        } else if (line.startsWith('cover:')) {
          cover = line.substring('cover:'.length).trim();
        }
      } else if (section == 'facts') {
        final match = RegExp(r'^-\s+\*\*(.+?)\*\*:\s*(.*)$').firstMatch(line);
        if (match != null) {
          rows.add(
            WorkspaceRow(
              label: match.group(1)!.trim(),
              value: match.group(2)!.trim(),
            ),
          );
        }
      } else if (section == 'notes') {
        noteLines.add(line);
      }
    }

    final notes = noteLines.join('\n').trim();
    return WorkspaceFile(
      id: id,
      name: fileName,
      owner: owner,
      updated: updated,
      sizeBytes: utf8.encode(markdown).length,
      agentId: agentId,
      cover: cover,
      rows: rows,
      notes: notes.isEmpty ? 'No notes yet.' : notes,
    );
  }
}
