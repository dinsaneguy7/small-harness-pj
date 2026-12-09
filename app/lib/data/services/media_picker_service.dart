import 'package:flutter/services.dart';

import '../../domain/models/chat_message.dart';

class MediaPickerService {
  MediaPickerService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.smar.smar/media_picker');

  final MethodChannel _channel;

  Future<ChatAttachment?> takePhoto() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('takePhoto');
      if (raw == null) return null;
      return _fromNativeMap(raw, kind: 'camera');
    } on MissingPluginException {
      return null;
    }
  }

  Future<List<ChatAttachment>> pickFiles() async {
    try {
      final rawList =
          await _channel.invokeListMethod<dynamic>('pickFiles') ?? const [];
      return rawList
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (m) => _fromNativeMap(
              m.map((k, v) => MapEntry(k.toString(), v)),
              kind: 'attach',
            ),
          )
          .toList();
    } on MissingPluginException {
      return const [];
    }
  }

  ChatAttachment _fromNativeMap(
    Map<String, dynamic> map, {
    required String kind,
  }) {
    final ts = DateTime.now().microsecondsSinceEpoch;
    return ChatAttachment(
      id: 'att_$ts',
      name: (map['name'] as String?) ?? 'attachment',
      path: (map['path'] as String?) ?? '',
      mimeType: (map['mimeType'] as String?) ?? 'application/octet-stream',
      sizeBytes: (map['sizeBytes'] as int?) ?? 0,
      kind: kind,
    );
  }
}
