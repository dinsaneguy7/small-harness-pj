import 'package:flutter/foundation.dart';

@immutable
class WorkspaceRow {
  const WorkspaceRow({required this.label, required this.value});

  final String label;
  final String value;

  WorkspaceRow copyWith({String? label, String? value}) {
    return WorkspaceRow(
      label: label ?? this.label,
      value: value ?? this.value,
    );
  }

  Map<String, dynamic> toJson() => {'label': label, 'value': value};

  factory WorkspaceRow.fromJson(Map<String, dynamic> json) {
    return WorkspaceRow(
      label: (json['label'] as String?) ?? '',
      value: (json['value'] as String?) ?? '',
    );
  }
}

@immutable
class WorkspaceFile {
  const WorkspaceFile({
    required this.id,
    required this.name,
    required this.owner,
    required this.updated,
    required this.sizeBytes,
    this.agentId,
    required this.cover,
    required this.rows,
    required this.notes,
  });

  final String id;
  final String name;
  final String owner;
  final String updated;
  final int sizeBytes;
  final String? agentId;
  final String cover;
  final List<WorkspaceRow> rows;
  final String notes;

  String get formattedSize {
    if (sizeBytes < 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    final kb = sizeBytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }
    return '${(kb / 1024).toStringAsFixed(2)} MB';
  }

  String toMarkdown() {
    final buf = StringBuffer()
      ..writeln('# $name')
      ..writeln('owner: $owner')
      ..writeln('updated: $updated');
    if (agentId != null && agentId!.isNotEmpty) {
      buf.writeln('agent: $agentId');
    }
    buf.writeln('cover: $cover');
    buf.writeln();
    buf.writeln('## Facts');
    for (final row in rows) {
      buf.writeln('- **${row.label}**: ${row.value}');
    }
    buf.writeln();
    buf.writeln('## Agent notes');
    buf.writeln(notes.isEmpty ? 'No notes yet.' : notes);
    return buf.toString();
  }

  WorkspaceFile copyWith({
    String? id,
    String? name,
    String? owner,
    String? updated,
    int? sizeBytes,
    String? agentId,
    bool clearAgentId = false,
    String? cover,
    List<WorkspaceRow>? rows,
    String? notes,
  }) {
    return WorkspaceFile(
      id: id ?? this.id,
      name: name ?? this.name,
      owner: owner ?? this.owner,
      updated: updated ?? this.updated,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      agentId: clearAgentId ? null : (agentId ?? this.agentId),
      cover: cover ?? this.cover,
      rows: rows ?? this.rows,
      notes: notes ?? this.notes,
    );
  }
}
