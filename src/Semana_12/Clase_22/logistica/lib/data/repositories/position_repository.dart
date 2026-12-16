import 'package:flutter/foundation.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/services/location_service.dart';
import 'package:logistica/data/services/vehicle_position_service.dart';
import 'package:logistica/models/location_access_status.dart';
import 'package:logistica/models/vehicle_position.dart';

@immutable
class PositionSendResult {
  const PositionSendResult({required this.status, this.position});

  final LocationAccessStatus status;
  final VehiclePosition? position;
}

class PositionRepository {
  PositionRepository({
    required this._locationService,
    required this._vehiclePositionService,
    this.tripId = AppConstants.defaultTripId,
  });

  final LocationService _locationService;
  final VehiclePositionService _vehiclePositionService;
  final String tripId;

  Future<PositionSendResult> sendCurrentPositionWithStatus() async {
    final result = await _locationService.fetchPermittedPositionWithStatus();
    final point = result.position;
    if (point == null || result.status != LocationAccessStatus.granted) {
      return PositionSendResult(status: result.status);
    }

    final position = VehiclePosition(
      tripId: tripId,
      latitude: point.latitude,
      longitude: point.longitude,
      recordedAt: DateTime.now(),
    );
    final saved = await _vehiclePositionService.savePosition(position);
    return PositionSendResult(
      status: LocationAccessStatus.granted,
      position: saved,
    );
  }

  Future<VehiclePosition?> sendCurrentPositionIfPermitted() async {
    final result = await sendCurrentPositionWithStatus();
    return result.position;
  }

  Future<VehiclePosition?> fetchLatestPosition() {
    return _vehiclePositionService.fetchLatestPosition(tripId: tripId);
  }

  Stream<VehiclePosition> watchPositions() {
    return _vehiclePositionService.watchPositions(tripId: tripId);
  }
}
