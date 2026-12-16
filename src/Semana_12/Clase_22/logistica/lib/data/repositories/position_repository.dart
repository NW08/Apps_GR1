import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/services/location_service.dart';
import 'package:logistica/data/services/vehicle_position_service.dart';
import 'package:logistica/models/vehicle_position.dart';

class PositionRepository {
  PositionRepository({
    required this._locationService,
    required this._vehiclePositionService,
    this.tripId = AppConstants.defaultTripId,
  });

  final LocationService _locationService;
  final VehiclePositionService _vehiclePositionService;
  final String tripId;

  Future<VehiclePosition?> sendCurrentPositionIfPermitted() async {
    final point = await _locationService.getPermittedPosition();
    if (point == null) return null;

    final position = VehiclePosition(
      tripId: tripId,
      latitude: point.latitude,
      longitude: point.longitude,
      recordedAt: DateTime.now(),
    );
    return _vehiclePositionService.savePosition(position);
  }

  Future<VehiclePosition?> fetchLatestPosition() {
    return _vehiclePositionService.fetchLatestPosition(tripId: tripId);
  }

  Stream<VehiclePosition> watchPositions() {
    return _vehiclePositionService.watchPositions(tripId: tripId);
  }
}
