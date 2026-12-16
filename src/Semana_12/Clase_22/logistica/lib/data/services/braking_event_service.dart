import 'package:logistica/models/braking_event.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class BrakingEventService {
  Future<BrakingEvent> saveEvent(BrakingEvent event);
}

class SupabaseBrakingEventService implements BrakingEventService {
  SupabaseBrakingEventService({this._client});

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
}
