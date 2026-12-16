import 'package:flutter/foundation.dart';
import 'package:logistica/core/app_constants.dart';

@immutable
class VehiclePosition {
  const VehiclePosition({
    this.id,
    required this.tripId,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
  });

  factory VehiclePosition.fromMap(Map<String, dynamic> map) {
    final rawRecordedAt = map['recorded_at'];
    final parsedRecordedAt = rawRecordedAt is String
        ? (DateTime.tryParse(rawRecordedAt) ?? DateTime.now())
        : DateTime.now();

    return VehiclePosition(
      id: map['id']?.toString(),
      tripId: (map['trip_id'] as String?) ?? AppConstants.defaultTripId,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      recordedAt: parsedRecordedAt,
    );
  }

  final String? id;
  final String tripId;
  final double latitude;
  final double longitude;
  final DateTime recordedAt;

  Map<String, dynamic> toInsertMap() {
    return <String, dynamic>{
      'trip_id': tripId,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  String get coordinatesLabel =>
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
}
