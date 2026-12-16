import 'dart:async';

import 'package:logistica/models/chat_message.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class ChatMessageService {
  Future<ChatMessage> saveMessage(ChatMessage message);

  Future<List<ChatMessage>> fetchMessages({required String tripId});

  Stream<ChatMessage> watchMessages({required String tripId});
}

class SupabaseChatMessageService implements ChatMessageService {
  SupabaseChatMessageService({this._client});

  static int _channelSequence = 0;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  @override
  Future<ChatMessage> saveMessage(ChatMessage message) async {
    final row = await _supabase
        .from('chat_messages')
        .insert(message.toInsertMap())
        .select()
        .single();
    return ChatMessage.fromMap(row);
  }

  @override
  Future<List<ChatMessage>> fetchMessages({required String tripId}) async {
    final rows = await _supabase
        .from('chat_messages')
        .select()
        .eq('trip_id', tripId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.reversed.map(ChatMessage.fromMap).toList();
  }

  @override
  Stream<ChatMessage> watchMessages({required String tripId}) {
    late final StreamController<ChatMessage> controller;
    RealtimeChannel? channel;

    controller = StreamController<ChatMessage>.broadcast(
      onListen: () {
        final channelName =
            'chat_messages_${tripId}_${DateTime.now().microsecondsSinceEpoch}_${++_channelSequence}';
        channel = _supabase
            .channel(channelName)
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'chat_messages',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'trip_id',
                value: tripId,
              ),
              callback: (payload) {
                if (controller.isClosed) return;
                final record = payload.newRecord;
                if (record.isEmpty) return;
                controller.add(ChatMessage.fromMap(record));
              },
            )
            .subscribe();
      },
      onCancel: () {
        final activeChannel = channel;
        channel = null;
        if (activeChannel != null) {
          unawaited(_removeChannel(activeChannel));
        }
        if (!controller.isClosed) {
          unawaited(controller.close());
        }
      },
    );

    return controller.stream;
  }

  Future<void> _removeChannel(RealtimeChannel channel) async {
    try {
      await _supabase.removeChannel(channel);
    } catch (_) {}
  }
}
