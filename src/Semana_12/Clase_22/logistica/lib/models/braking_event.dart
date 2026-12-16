import 'package:flutter/foundation.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/models/acceleration_reading.dart';

@immutable
class BrakingEvent {
  const BrakingEvent({
    this.id,
    this.tripId = AppConstants.defaultTripId,
    required this.magnitude,
    required this.latitude,
    required this.longitude,
    required this.source,
    required this.isDangerousAlert,
    required this.notifiedSupervisor,
    required this.createdAt,
  });

  factory BrakingEvent.fromMap(Map<String, dynamic> map) {
    final sourceValue = map['source'] as String?;
    final parsedSource = sourceValue == SensorSourceMode.simulated.name
        ? SensorSourceMode.simulated
        : SensorSourceMode.real;
    final rawCreatedAt = map['created_at'];
    final parsedCreatedAt = rawCreatedAt is String
        ? (DateTime.tryParse(rawCreatedAt) ?? DateTime.now())
        : DateTime.now();

    return BrakingEvent(
      id: map['id'] as String?,
      tripId: (map['trip_id'] as String?) ?? AppConstants.defaultTripId,
      magnitude: (map['magnitude'] as num).toDouble(),
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      source: parsedSource,
      isDangerousAlert: (map['is_dangerous_alert'] as bool?) ?? false,
      notifiedSupervisor: (map['notified_supervisor'] as bool?) ?? false,
      createdAt: parsedCreatedAt,
    );
  }

  final String? id;
  final String tripId;
  final double magnitude;
  final double latitude;
  final double longitude;
  final SensorSourceMode source;
  final bool isDangerousAlert;
  final bool notifiedSupervisor;
  final DateTime createdAt;

  Map<String, dynamic> toInsertMap() {
    return <String, dynamic>{
      'trip_id': tripId,
      'magnitude': magnitude,
      'latitude': latitude,
      'longitude': longitude,
      'source': source.name,
      'is_dangerous_alert': isDangerousAlert,
      'notified_supervisor': notifiedSupervisor,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}
