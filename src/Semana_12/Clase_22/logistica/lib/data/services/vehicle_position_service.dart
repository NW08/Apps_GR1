import 'dart:async';

import 'package:logistica/models/vehicle_position.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class VehiclePositionService {
  Future<VehiclePosition> savePosition(VehiclePosition position);

  Future<VehiclePosition?> fetchLatestPosition({required String tripId});

  Stream<VehiclePosition> watchPositions({required String tripId});
}

class SupabaseVehiclePositionService implements VehiclePositionService {
  SupabaseVehiclePositionService({this._client});

  static int _channelSequence = 0;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  @override
  Future<VehiclePosition> savePosition(VehiclePosition position) async {
    final row = await _supabase
        .from('vehicle_positions')
        .insert(position.toInsertMap())
        .select()
        .single();
    return VehiclePosition.fromMap(row);
  }

  @override
  Future<VehiclePosition?> fetchLatestPosition({required String tripId}) async {
    final rows = await _supabase
        .from('vehicle_positions')
        .select()
        .eq('trip_id', tripId)
        .order('recorded_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    return VehiclePosition.fromMap(rows.first);
  }

  @override
  Stream<VehiclePosition> watchPositions({required String tripId}) {
    late final StreamController<VehiclePosition> controller;
    RealtimeChannel? channel;

    controller = StreamController<VehiclePosition>.broadcast(
      onListen: () {
        final channelName =
            'vehicle_positions_${tripId}_${DateTime.now().microsecondsSinceEpoch}_${++_channelSequence}';
        channel = _supabase
            .channel(channelName)
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'vehicle_positions',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'trip_id',
                value: tripId,
              ),
              callback: (payload) {
                if (controller.isClosed) return;
                final record = payload.newRecord;
                if (record.isEmpty) return;
                controller.add(VehiclePosition.fromMap(record));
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
