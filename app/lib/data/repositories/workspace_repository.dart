import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/workspace_file.dart';
import '../services/workspace_storage_service.dart';

class WorkspaceRepository extends ChangeNotifier {
  WorkspaceRepository({required WorkspaceStorageService storageService})
      : _storageService = storageService;

  final WorkspaceStorageService _storageService;

  List<WorkspaceFile> _files = [];
  bool _loaded = false;

  List<WorkspaceFile> get files => List.unmodifiable(_files);
  bool get isLoaded => _loaded;

  int get totalBytes => _files.fold(0, (sum, f) => sum + f.sizeBytes);

  String get formattedTotalSize {
    final kb = totalBytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }
    return '${(kb / 1024).toStringAsFixed(2)} MB';
  }

  WorkspaceFile? fileById(String id) {
    for (final f in _files) {
      if (f.id == id || f.name == id) return f;
    }
    return null;
  }

  int countForAgent(String agentId) {
    return _files.where((f) => f.agentId == agentId).length;
  }

  Future<void> load() async {
    _files = await _storageService.loadOrSeedFiles(_defaultFiles());
    _loaded = true;
    notifyListeners();
  }

  Future<WorkspaceFile?> updateNotes(String fileId, String notes) async {
    final idx = _files.indexWhere((f) => f.id == fileId);
    if (idx == -1) return null;
    final clean = notes.trim().isEmpty ? 'No notes yet.' : notes.trim();
    final updated = await _storageService.writeFile(
      _files[idx].copyWith(notes: clean, updated: 'just now'),
    );
    _files[idx] = updated;
    notifyListeners();
    return updated;
  }

  Future<WorkspaceFile> upsertFile({
    required String id,
    required String name,
    required String owner,
    String? agentId,
    String cover = 'person',
    List<WorkspaceRow> rows = const [],
    String notes = 'No notes yet.',
  }) async {
    final safeName = name.endsWith('.md') ? name : '$name.md';
    final idx = _files.indexWhere((f) => f.id == id || f.name == safeName);
    if (idx != -1) {
      final existing = _files[idx];
      final mergedRows = List<WorkspaceRow>.from(existing.rows);
      for (final r in rows) {
        final rIdx = mergedRows.indexWhere(
          (e) => e.label.toLowerCase() == r.label.toLowerCase(),
        );
        if (rIdx != -1) {
          mergedRows[rIdx] = r;
        } else {
          mergedRows.add(r);
        }
      }
      final saved = await _storageService.writeFile(
        existing.copyWith(
          updated: 'just now',
          rows: mergedRows,
          notes: notes.trim().isEmpty ? existing.notes : notes.trim(),
        ),
      );
      _files[idx] = saved;
      notifyListeners();
      return saved;
    }

    final created = WorkspaceFile(
      id: id,
      name: safeName,
      owner: owner,
      updated: 'just now',
      sizeBytes: 0,
      agentId: agentId,
      cover: cover,
      rows: rows,
      notes: notes,
    );
    final saved = await _storageService.writeFile(created);
    _files = [saved, ..._files];
    notifyListeners();
    return saved;
  }

  Future<WorkspaceFile?> addOrUpdateRow(
    String fileId,
    String label,
    String value,
  ) async {
    final idx = _files.indexWhere((f) => f.id == fileId);
    if (idx == -1) return null;
    final existing = _files[idx];
    final rows = List<WorkspaceRow>.from(existing.rows);
    final rIdx = rows.indexWhere(
      (r) => r.label.toLowerCase() == label.trim().toLowerCase(),
    );
    final nextRow = WorkspaceRow(label: label.trim(), value: value.trim());
    if (rIdx != -1) {
      rows[rIdx] = nextRow;
    } else {
      rows.add(nextRow);
    }
    final saved = await _storageService.writeFile(
      existing.copyWith(rows: rows, updated: 'just now'),
    );
    _files[idx] = saved;
    notifyListeners();
    return saved;
  }

  Future<void> deleteFile(String fileId) async {
    final idx = _files.indexWhere((f) => f.id == fileId);
    if (idx == -1) return;
    final target = _files[idx];
    await _storageService.deleteFile(target);
    _files = List<WorkspaceFile>.from(_files)..removeAt(idx);
    notifyListeners();
  }

  Future<void> clearFilesForAgent(String agentId) async {
    final toRemove = _files.where((f) => f.agentId == agentId).toList();
    for (final f in toRemove) {
      await _storageService.deleteFile(f);
    }
    _files = _files.where((f) => f.agentId != agentId).toList();
    notifyListeners();
  }

  static List<WorkspaceFile> _defaultFiles() {
    WorkspaceFile make({
      required String id,
      required String name,
      required String owner,
      required String updated,
      String? agentId,
      required String cover,
      required List<(String, String)> rows,
      required String notes,
    }) {
      final f = WorkspaceFile(
        id: id,
        name: name,
        owner: owner,
        updated: updated,
        sizeBytes: 0,
        agentId: agentId,
        cover: cover,
        rows: rows.map((r) => WorkspaceRow(label: r.$1, value: r.$2)).toList(),
        notes: notes,
      );
      return f.copyWith(sizeBytes: utf8.encode(f.toMarkdown()).length);
    }

    return [
      make(
        id: 'style-profile',
        name: 'style-profile.md',
        owner: 'Fashion Helper',
        updated: '2 min ago',
        agentId: 'fashion',
        cover: 'hanger',
        rows: const [
          ('Height', '5 ft 6 in (168 cm)'),
          ('Build', 'Athletic'),
          ('Skin tone', 'Warm'),
          ('Palette', 'Muted neutrals — olive, oat, slate'),
          ('Avoid', 'Bright prints, high-contrast checks'),
          ('Budget', 'About ₹4,000 per item'),
        ],
        notes:
            'Updated from the chat on 9 Dec. Palette narrowed to muted neutrals after the navy overshirt.',
      ),
      make(
        id: 'measurements',
        name: 'measurements.md',
        owner: 'Fashion Helper',
        updated: '2 min ago',
        agentId: 'fashion',
        cover: 'ruler',
        rows: const [
          ('Chest', '34 in'),
          ('Waist', '29 in'),
          ('Shoulder', '15.5 in'),
          ('Inseam', '30 in'),
          ('Shirt size', 'M'),
          ('Shoe', '9 UK'),
        ],
        notes:
            'Taken from the measuring guide the user shared. Re-measure if the fit changes.',
      ),
      make(
        id: 'wardrobe',
        name: 'wardrobe.md',
        owner: 'Fashion Helper',
        updated: '3 days ago',
        agentId: 'fashion',
        cover: 'closet',
        rows: const [
          ('Owned', '12 items tracked'),
          ('Works well', 'Unstructured overshirts, straight-leg chinos'),
          ('Avoid', 'Slim through the body'),
          ('Laundry state', 'All clean as of 6 Dec'),
        ],
        notes:
            'Index of what the user already owns, so suggestions do not repeat purchases.',
      ),
      make(
        id: 'profile',
        name: 'profile.md',
        owner: 'You',
        updated: '1 day ago',
        agentId: null,
        cover: 'person',
        rows: const [
          ('Name', 'You'),
          ('Timezone', 'Asia/Kolkata'),
          ('Units', 'Metric, with imperial alongside'),
          ('Default agent', 'Fashion Helper'),
        ],
        notes: 'Written by hand. Agents read this first.',
      ),
      make(
        id: 'trip-notes',
        name: 'trip-notes.md',
        owner: 'Trip Planner',
        updated: '1 week ago',
        agentId: 'trip',
        cover: 'compass',
        rows: const [
          ('Trip', 'Lisbon, 12–19 May'),
          ('Flights', 'Window seat, one way via Doha'),
          ('Hotel', 'Confirmed, 7 nights'),
          ('Open', 'Taste tour on the 14th'),
        ],
        notes: 'Keeps bookings and open decisions in one place.',
      ),
      make(
        id: 'pantry',
        name: 'pantry.md',
        owner: 'You',
        updated: '2 weeks ago',
        agentId: null,
        cover: 'jar',
        rows: const [
          ('Staples', 'Rice, lentils, olive oil, salt'),
          ('Freezer', 'Peas, Paneer'),
          ('Avoid', 'Coriander, shellfish'),
          ('Cooking time', 'Under 30 minutes on weekdays'),
        ],
        notes: 'Manual list. The Meal Coach reads it before planning.',
      ),
    ];
  }
}
