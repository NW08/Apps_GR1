import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/models/geo_point.dart';

abstract class LocationService {
  Future<GeoPoint> getCurrentPosition();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService({
    this.timeout = const Duration(seconds: 5),
  });

  final Duration timeout;

  static const GeoPoint _fallbackPosition = GeoPoint(
    latitude: AppConstants.fallbackOriginLatitude,
    longitude: AppConstants.fallbackOriginLongitude,
    isFallback: true,
  );

  @override
  Future<GeoPoint> getCurrentPosition() async {
    final bool serviceEnabled;
    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return _fallbackPosition;
    }
    if (!serviceEnabled) {
      return _fallbackPosition;
    }

    LocationPermission permission;
    try {
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
    } catch (_) {
      return _fallbackPosition;
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return _fallbackPosition;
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
      return _fallbackToLastKnown();
    } catch (_) {
      return _fallbackToLastKnown();
    }
  }

  Future<GeoPoint> _fallbackToLastKnown() async {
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
    return _fallbackPosition;
  }
}
