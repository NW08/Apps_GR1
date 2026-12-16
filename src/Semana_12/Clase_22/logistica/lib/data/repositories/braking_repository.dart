import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/repositories/chat_repository.dart';
import 'package:logistica/data/services/braking_event_service.dart';
import 'package:logistica/data/services/location_service.dart';
import 'package:logistica/models/acceleration_reading.dart';
import 'package:logistica/models/braking_event.dart';

class BrakingRepository {
  BrakingRepository({
    required this._locationService,
    required this._brakingEventService,
    this._chatRepository,
    this.tripId = AppConstants.defaultTripId,
  });

  final LocationService _locationService;
  final BrakingEventService _brakingEventService;
  final ChatRepository? _chatRepository;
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
    final savedEvent = await _brakingEventService.saveEvent(event);
    final chatRepository = _chatRepository;
    if (isDangerousAlert && chatRepository != null) {
      await chatRepository.postSystemAlert(
        'Alerta de conducción brusca: dos frenazos en menos de un minuto '
        '(${savedEvent.magnitude.toStringAsFixed(2)} m/s² en '
        '${savedEvent.latitude.toStringAsFixed(5)}, '
        '${savedEvent.longitude.toStringAsFixed(5)}).',
        createdAt: savedEvent.createdAt,
      );
    }
    return savedEvent;
  }

  Future<List<BrakingEvent>> fetchDangerousAlerts() {
    return _brakingEventService.fetchDangerousAlerts(tripId: tripId);
  }

  Stream<BrakingEvent> watchDangerousAlerts() {
    return _brakingEventService.watchDangerousAlerts(tripId: tripId);
  }
}
