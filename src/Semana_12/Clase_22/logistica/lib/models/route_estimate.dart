import 'package:flutter/foundation.dart';
import 'package:logistica/models/geo_point.dart';

@immutable
class RouteEstimate {
  const RouteEstimate({
    required this.distanceMeters,
    required this.durationSeconds,
    this.routePoints = const <GeoPoint>[],
  });

  final double distanceMeters;
  final double durationSeconds;
  final List<GeoPoint> routePoints;

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m';
    }
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  String get formattedDuration {
    if (durationSeconds <= 0) {
      return '0 min';
    }
    final roundedMinutes = (durationSeconds / 60).round();
    final totalMinutes = roundedMinutes < 1 ? 1 : roundedMinutes;
    if (totalMinutes < 60) {
      return '$totalMinutes min';
    }
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    return mins == 0 ? '$hours h' : '$hours h $mins min';
  }
}
