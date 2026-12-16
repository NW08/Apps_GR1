import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/models/geo_point.dart';

abstract class LocationService {
  Future<GeoPoint> getCurrentPosition();

  Future<GeoPoint?> getPermittedPosition();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService({
    this.timeout = const Duration(seconds: 5),
    this.permittedTimeout = const Duration(seconds: 8),
  });

  final Duration timeout;
  final Duration permittedTimeout;

  static const GeoPoint _fallbackPosition = GeoPoint(
    latitude: AppConstants.fallbackOriginLatitude,
    longitude: AppConstants.fallbackOriginLongitude,
    isFallback: true,
  );

  @override
  Future<GeoPoint> getCurrentPosition() async {
    final point = await _readPositionWithPermission(timeout: timeout);
    return point ?? _fallbackPosition;
  }

  @override
  Future<GeoPoint?> getPermittedPosition() {
    return _readPositionWithPermission(timeout: permittedTimeout);
  }

  Future<GeoPoint?> _readPositionWithPermission({
    required Duration timeout,
  }) async {
    final bool serviceEnabled;
    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return null;
    }
    if (!serviceEnabled) {
      return null;
    }

    LocationPermission permission;
    try {
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
    } catch (_) {
      return null;
    }

    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return null;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      ).timeout(timeout);
      return GeoPoint(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on TimeoutException {
      return _readLastKnownPosition();
    } catch (_) {
      return _readLastKnownPosition();
    }
  }

  Future<GeoPoint?> _readLastKnownPosition() async {
    try {
      final lastKnown = await Geolocator.getLastKnownPosition().timeout(
        const Duration(seconds: 3),
        onTimeout: () => null,
      );
      if (lastKnown != null) {
        return GeoPoint(
          latitude: lastKnown.latitude,
          longitude: lastKnown.longitude,
        );
      }
    } catch (_) {}
    return null;
  }
}
