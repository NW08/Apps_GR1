import 'package:flutter/foundation.dart';
import 'package:logistica/core/app_constants.dart';

enum ChatSenderRole {
  driver('driver', 'Conductor'),
  supervisor('supervisor', 'Supervisor'),
  system('system', 'Sistema');

  const ChatSenderRole(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static ChatSenderRole fromDbValue(String value) {
    return switch (value) {
      'driver' => ChatSenderRole.driver,
      'supervisor' => ChatSenderRole.supervisor,
      'system' => ChatSenderRole.system,
      _ => ChatSenderRole.system,
    };
  }
}

@immutable
class ChatMessage {
  const ChatMessage({
    this.id,
    required this.tripId,
    required this.senderRole,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    final rawCreatedAt = map['created_at'];
    final parsedCreatedAt = rawCreatedAt is String
        ? (DateTime.tryParse(rawCreatedAt) ?? DateTime.now())
        : DateTime.now();

    return ChatMessage(
      id: map['id'] as String?,
      tripId: (map['trip_id'] as String?) ?? AppConstants.defaultTripId,
      senderRole: ChatSenderRole.fromDbValue(
        (map['sender_role'] as String?) ?? '',
      ),
      content: (map['content'] as String?) ?? '',
      createdAt: parsedCreatedAt,
    );
  }

  final String? id;
  final String tripId;
  final ChatSenderRole senderRole;
  final String content;
  final DateTime createdAt;

  Map<String, dynamic> toInsertMap() {
    return <String, dynamic>{
      'trip_id': tripId,
      'sender_role': senderRole.dbValue,
      'content': content,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}
