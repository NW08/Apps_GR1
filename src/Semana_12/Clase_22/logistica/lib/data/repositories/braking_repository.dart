import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/services/braking_event_service.dart';
import 'package:logistica/data/services/location_service.dart';
import 'package:logistica/models/acceleration_reading.dart';
import 'package:logistica/models/braking_event.dart';

class BrakingRepository {
  BrakingRepository({
    required this._locationService,
    required this._brakingEventService,
    this.tripId = AppConstants.defaultTripId,
  });

  final LocationService _locationService;
  final BrakingEventService _brakingEventService;
  final String tripId;

  Future<BrakingEvent> recordBrakingEvent({
    required double magnitude,
    required SensorSourceMode source,
    required bool isDangerousAlert,
    required bool notifiedSupervisor,
    DateTime? detectedAt,
  }) async {
    final position = await _locationService.getCurrentPosition();
    final event = BrakingEvent(
      tripId: tripId,
      magnitude: magnitude,
      latitude: position.latitude,
      longitude: position.longitude,
      source: source,
      isDangerousAlert: isDangerousAlert,
      notifiedSupervisor: notifiedSupervisor,
      createdAt: detectedAt ?? DateTime.now(),
    );
    return _brakingEventService.saveEvent(event);
  }
}
