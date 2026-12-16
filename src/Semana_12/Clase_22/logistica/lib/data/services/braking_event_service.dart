import 'dart:async';

import 'package:logistica/models/braking_event.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class BrakingEventService {
  Future<BrakingEvent> saveEvent(BrakingEvent event);

  Future<List<BrakingEvent>> fetchDangerousAlerts({required String tripId});

  Stream<BrakingEvent> watchDangerousAlerts({required String tripId});
}

class SupabaseBrakingEventService implements BrakingEventService {
  SupabaseBrakingEventService({this._client});

  static int _channelSequence = 0;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  @override
  Future<BrakingEvent> saveEvent(BrakingEvent event) async {
    final row = await _supabase
        .from('braking_events')
        .insert(event.toInsertMap())
        .select()
        .single();
    return BrakingEvent.fromMap(row);
  }

  @override
  Future<List<BrakingEvent>> fetchDangerousAlerts({
    required String tripId,
  }) async {
    final rows = await _supabase
        .from('braking_events')
        .select()
        .eq('trip_id', tripId)
        .eq('is_dangerous_alert', true)
        .order('created_at', ascending: false)
        .limit(20);
    return rows.map(BrakingEvent.fromMap).toList();
  }

  @override
  Stream<BrakingEvent> watchDangerousAlerts({required String tripId}) {
    late final StreamController<BrakingEvent> controller;
    RealtimeChannel? channel;

    controller = StreamController<BrakingEvent>.broadcast(
      onListen: () {
        final channelName =
            'braking_alerts_${tripId}_${DateTime.now().microsecondsSinceEpoch}_${++_channelSequence}';
        channel = _supabase
            .channel(channelName)
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'braking_events',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'trip_id',
                value: tripId,
              ),
              callback: (payload) {
                if (controller.isClosed) return;
                final record = payload.newRecord;
                if (record.isEmpty) return;
                final event = BrakingEvent.fromMap(record);
                if (event.isDangerousAlert) {
                  controller.add(event);
                }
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
