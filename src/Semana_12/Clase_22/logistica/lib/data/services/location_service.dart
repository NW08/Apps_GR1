import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/models/geo_point.dart';
import 'package:logistica/models/location_access_status.dart';

abstract class LocationService {
  Future<GeoPoint> getCurrentPosition();

  Future<GeoPoint?> getPermittedPosition();

  Future<LocationFetchResult> fetchPermittedPositionWithStatus();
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
    final result = await _fetchPositionWithStatus(timeout: timeout);
    return result.position ?? _fallbackPosition;
  }

  @override
  Future<GeoPoint?> getPermittedPosition() async {
    final result = await fetchPermittedPositionWithStatus();
    return result.position;
  }

  @override
  Future<LocationFetchResult> fetchPermittedPositionWithStatus() {
    return _fetchPositionWithStatus(timeout: permittedTimeout);
  }

  Future<LocationFetchResult> _fetchPositionWithStatus({
    required Duration timeout,
  }) async {
    final bool serviceEnabled;
    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return const LocationFetchResult(
        status: LocationAccessStatus.serviceDisabled,
      );
    }
    if (!serviceEnabled) {
      return const LocationFetchResult(
        status: LocationAccessStatus.serviceDisabled,
      );
    }

    LocationPermission permission;
    try {
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
    } catch (_) {
      return const LocationFetchResult(status: LocationAccessStatus.denied);
    }

    if (permission == LocationPermission.deniedForever) {
      return const LocationFetchResult(
        status: LocationAccessStatus.deniedForever,
      );
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      return const LocationFetchResult(status: LocationAccessStatus.denied);
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return const LocationFetchResult(status: LocationAccessStatus.denied);
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      ).timeout(timeout);
      return LocationFetchResult(
        status: LocationAccessStatus.granted,
        position: GeoPoint(
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      );
    } on TimeoutException {
      final fallback = await _readLastKnownPosition();
      return LocationFetchResult(
        status: LocationAccessStatus.granted,
        position: fallback,
      );
    } catch (_) {
      final fallback = await _readLastKnownPosition();
      return LocationFetchResult(
        status: LocationAccessStatus.granted,
        position: fallback,
      );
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
