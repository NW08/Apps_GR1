import 'package:flutter/foundation.dart';
import 'package:logistica/models/geo_point.dart';

enum LocationAccessStatus {
  unknown,
  granted,
  denied,
  deniedForever,
  serviceDisabled;

  bool get isPermissionBlocked =>
      this == denied || this == deniedForever || this == serviceDisabled;
}

@immutable
class LocationFetchResult {
  const LocationFetchResult({required this.status, this.position});

  final LocationAccessStatus status;
  final GeoPoint? position;
}
