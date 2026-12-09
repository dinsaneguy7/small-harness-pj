import 'package:flutter/foundation.dart';

enum ChatSender { me, agent }

@immutable
class ChatAttachment {
  const ChatAttachment({
    required this.id,
    required this.name,
    required this.path,
    required this.mimeType,
    required this.sizeBytes,
    this.kind = 'attach',
  });

  final String id;
  final String name;
  final String path;
  final String mimeType;
  final int sizeBytes;
  final String kind;

  bool get isImage => mimeType.startsWith('image/');

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'path': path,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
        'kind': kind,
      };

  factory ChatAttachment.fromJson(Map<String, dynamic> json) {
    return ChatAttachment(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'file',
      path: (json['path'] as String?) ?? '',
      mimeType: (json['mimeType'] as String?) ?? 'application/octet-stream',
      sizeBytes: (json['sizeBytes'] as int?) ?? 0,
      kind: (json['kind'] as String?) ?? 'attach',
    );
  }
}

sealed class ChatCard {
  const ChatCard();

  Map<String, dynamic> toJson();

  static ChatCard? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    switch (json['cardType']) {
      case 'draftSpec':
        return DraftSpecCard.fromJson(json);
      case 'memorySaved':
        return MemorySavedCard.fromJson(json);
      case 'verdict':
        return VerdictCard.fromJson(json);
      case 'outfit':
        return OutfitCard.fromJson(json);
      case 'writeProposal':
        return WriteProposalCard.fromJson(json);
      default:
        return null;
    }
  }
}

@immutable
class SpecEntry {
  const SpecEntry({required this.label, required this.value});
  final String label;
  final String value;

  Map<String, dynamic> toJson() => {'label': label, 'value': value};
  factory SpecEntry.fromJson(Map<String, dynamic> json) => SpecEntry(
        label: (json['label'] as String?) ?? '',
        value: (json['value'] as String?) ?? '',
      );
}

@immutable
class DraftSpecCard extends ChatCard {
  const DraftSpecCard({
    required this.agentId,
    required this.name,
    required this.status,
    required this.actionLabel,
    required this.rows,
    this.approved = false,
    this.art = 'leaf',
    this.theme = 'moss',
    this.tone = 'Direct — never flattering',
  });

  final String agentId;
  final String name;
  final String status;
  final String actionLabel;
  final List<SpecEntry> rows;
  final bool approved;
  final String art;
  final String theme;
  final String tone;

  DraftSpecCard copyWith({
    String? status,
    String? actionLabel,
    List<SpecEntry>? rows,
    bool? approved,
    String? tone,
  }) {
    return DraftSpecCard(
      agentId: agentId,
      name: name,
      status: status ?? this.status,
      actionLabel: actionLabel ?? this.actionLabel,
      rows: rows ?? this.rows,
      approved: approved ?? this.approved,
      art: art,
      theme: theme,
      tone: tone ?? this.tone,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'cardType': 'draftSpec',
        'agentId': agentId,
        'name': name,
        'status': status,
        'actionLabel': actionLabel,
        'rows': rows.map((e) => e.toJson()).toList(),
        'approved': approved,
        'art': art,
        'theme': theme,
        'tone': tone,
      };

  factory DraftSpecCard.fromJson(Map<String, dynamic> json) => DraftSpecCard(
        agentId: (json['agentId'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        status: (json['status'] as String?) ?? 'Draft',
        actionLabel: (json['actionLabel'] as String?) ?? 'Approve & create',
        rows: (json['rows'] as List<dynamic>?)
                ?.map((e) => SpecEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        approved: (json['approved'] as bool?) ?? false,
        art: (json['art'] as String?) ?? 'leaf',
        theme: (json['theme'] as String?) ?? 'moss',
        tone: (json['tone'] as String?) ?? 'Direct — never flattering',
      );
}

@immutable
class MemorySavedCard extends ChatCard {
  const MemorySavedCard({
    required this.fileId,
    required this.fileName,
    required this.rows,
    this.chips = const [],
    this.headerLabel = 'Saved to workspace',
  });

  final String fileId;
  final String fileName;
  final List<SpecEntry> rows;
  final List<String> chips;
  final String headerLabel;

  @override
  Map<String, dynamic> toJson() => {
        'cardType': 'memorySaved',
        'fileId': fileId,
        'fileName': fileName,
        'rows': rows.map((e) => e.toJson()).toList(),
        'chips': chips,
        'headerLabel': headerLabel,
      };

  factory MemorySavedCard.fromJson(Map<String, dynamic> json) => MemorySavedCard(
        fileId: (json['fileId'] as String?) ?? '',
        fileName: (json['fileName'] as String?) ?? '',
        rows: (json['rows'] as List<dynamic>?)
                ?.map((e) => SpecEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        chips: (json['chips'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        headerLabel: (json['headerLabel'] as String?) ?? 'Saved to workspace',
      );
}

@immutable
class VerdictCard extends ChatCard {
  const VerdictCard({
    required this.label,
    required this.text,
    this.chips = const [],
    this.accentChipIndex = 0,
  });

  final String label;
  final String text;
  final List<String> chips;
  final int accentChipIndex;

  @override
  Map<String, dynamic> toJson() => {
        'cardType': 'verdict',
        'label': label,
        'text': text,
        'chips': chips,
        'accentChipIndex': accentChipIndex,
      };

  factory VerdictCard.fromJson(Map<String, dynamic> json) => VerdictCard(
        label: (json['label'] as String?) ?? 'Verdict',
        text: (json['text'] as String?) ?? '',
        chips: (json['chips'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        accentChipIndex: (json['accentChipIndex'] as int?) ?? 0,
      );
}

@immutable
class OutfitAdjustmentItem {
  const OutfitAdjustmentItem({
    required this.garment,
    required this.name,
    required this.note,
  });

  final String garment;
  final String name;
  final String note;

  Map<String, dynamic> toJson() => {
        'garment': garment,
        'name': name,
        'note': note,
      };

  factory OutfitAdjustmentItem.fromJson(Map<String, dynamic> json) =>
      OutfitAdjustmentItem(
        garment: (json['garment'] as String?) ?? 'shirt',
        name: (json['name'] as String?) ?? '',
        note: (json['note'] as String?) ?? '',
      );
}

@immutable
class OutfitCard extends ChatCard {
  const OutfitCard({required this.title, required this.items});

  final String title;
  final List<OutfitAdjustmentItem> items;

  @override
  Map<String, dynamic> toJson() => {
        'cardType': 'outfit',
        'title': title,
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory OutfitCard.fromJson(Map<String, dynamic> json) => OutfitCard(
        title: (json['title'] as String?) ?? 'Three adjustments',
        items: (json['items'] as List<dynamic>?)
                ?.map(
                  (e) =>
                      OutfitAdjustmentItem.fromJson(e as Map<String, dynamic>),
                )
                .toList() ??
            const [],
      );
}

enum ProposalStatus { pending, saved, discarded }

@immutable
class WriteProposalCard extends ChatCard {
  const WriteProposalCard({
    required this.fileId,
    required this.fileName,
    required this.summary,
    required this.rows,
    required this.notes,
    this.status = ProposalStatus.pending,
  });

  final String fileId;
  final String fileName;
  final String summary;
  final List<SpecEntry> rows;
  final String notes;
  final ProposalStatus status;

  WriteProposalCard copyWith({ProposalStatus? status}) {
    return WriteProposalCard(
      fileId: fileId,
      fileName: fileName,
      summary: summary,
      rows: rows,
      notes: notes,
      status: status ?? this.status,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'cardType': 'writeProposal',
        'fileId': fileId,
        'fileName': fileName,
        'summary': summary,
        'rows': rows.map((e) => e.toJson()).toList(),
        'notes': notes,
        'status': status.name,
      };

  factory WriteProposalCard.fromJson(Map<String, dynamic> json) =>
      WriteProposalCard(
        fileId: (json['fileId'] as String?) ?? '',
        fileName: (json['fileName'] as String?) ?? '',
        summary: (json['summary'] as String?) ?? '',
        rows: (json['rows'] as List<dynamic>?)
                ?.map((e) => SpecEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        notes: (json['notes'] as String?) ?? '',
        status: ProposalStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => ProposalStatus.pending,
        ),
      );
}

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.from,
    this.text = '',
    this.attachments = const [],
    this.card,
  });

  final String id;
  final ChatSender from;
  final String text;
  final List<ChatAttachment> attachments;
  final ChatCard? card;

  ChatMessage copyWith({
    String? id,
    ChatSender? from,
    String? text,
    List<ChatAttachment>? attachments,
    ChatCard? card,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      from: from ?? this.from,
      text: text ?? this.text,
      attachments: attachments ?? this.attachments,
      card: card ?? this.card,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'from': from.name,
        'text': text,
        'attachments': attachments.map((e) => e.toJson()).toList(),
        'card': card?.toJson(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: (json['id'] as String?) ?? '',
      from: ChatSender.values.firstWhere(
        (e) => e.name == json['from'],
        orElse: () => ChatSender.agent,
      ),
      text: (json['text'] as String?) ?? '',
      attachments: (json['attachments'] as List<dynamic>?)
              ?.map((e) => ChatAttachment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      card: ChatCard.fromJson(json['card'] as Map<String, dynamic>?),
    );
  }
}
