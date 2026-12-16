import 'package:flutter/foundation.dart';

enum SensorSourceMode {
  real,
  simulated;

  String get label => switch (this) {
    SensorSourceMode.real => 'Real',
    SensorSourceMode.simulated => 'Simulado',
  };
}

@immutable
class AccelerationReading {
  const AccelerationReading({
    required this.x,
    required this.y,
    required this.z,
    required this.magnitude,
    required this.timestamp,
    required this.source,
  });

  factory AccelerationReading.zero(SensorSourceMode source) {
    return AccelerationReading(
      x: 0.0,
      y: 0.0,
      z: 0.0,
      magnitude: 0.0,
      timestamp: DateTime.now(),
      source: source,
    );
  }

  final double x;
  final double y;
  final double z;
  final double magnitude;
  final DateTime timestamp;
  final SensorSourceMode source;
}
