import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:logistica/models/geo_point.dart';
import 'package:logistica/models/route_estimate.dart';

class RoutingApiException implements Exception {
  const RoutingApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class RoutingApiService {
  Future<RouteEstimate> fetchRoute({
    required GeoPoint origin,
    required GeoPoint destination,
  });
}

class OsmRoutingApiService implements RoutingApiService {
  OsmRoutingApiService({
    this._client,
    this.timeout = const Duration(seconds: 5),
  });

  static const String _userAgent = 'LogisticaApp/1.0 (com.epn.logistica)';
  static const String _fossgisOsrmBaseUrl =
      'https://routing.openstreetmap.de/routed-car/route/v1/driving';
  static const String _projectOsrmBaseUrl =
      'https://router.project-osrm.org/route/v1/driving';
  static const String _valhallaUrl = 'https://valhalla1.openstreetmap.de/route';

  final http.Client? _client;
  final Duration timeout;

  @override
  Future<RouteEstimate> fetchRoute({
    required GeoPoint origin,
    required GeoPoint destination,
  }) async {
    final ownedClient = _client == null ? http.Client() : null;
    final client = _client ?? ownedClient!;

    try {
      final attempts = <Future<http.Response> Function()>[
        () => _requestOsrmGet(
          client: client,
          baseUrl: _fossgisOsrmBaseUrl,
          origin: origin,
          destination: destination,
        ),
        () => _requestOsrmGet(
          client: client,
          baseUrl: _projectOsrmBaseUrl,
          origin: origin,
          destination: destination,
        ),
        () => _requestValhallaOsrmPost(
          client: client,
          origin: origin,
          destination: destination,
        ),
      ];

      for (final attempt in attempts) {
        try {
          final response = await attempt().timeout(timeout);
          if (response.statusCode == 200) {
            final estimate = _parseOsrmResponse(response.body);
            if (estimate != null) {
              return estimate;
            }
          }
        } catch (_) {
          // Intenta el siguiente servidor OSM de respaldo.
        }
      }

      throw const RoutingApiException(
        'No se pudo calcular la ruta por carretera.',
      );
    } finally {
      ownedClient?.close();
    }
  }

  Future<http.Response> _requestOsrmGet({
    required http.Client client,
    required String baseUrl,
    required GeoPoint origin,
    required GeoPoint destination,
  }) {
    final uri = Uri.parse(
      '$baseUrl/${origin.longitude},${origin.latitude};'
      '${destination.longitude},${destination.latitude}'
      '?overview=simplified&geometries=geojson&steps=false',
    );
    return client.get(
      uri,
      headers: const <String, String>{'User-Agent': _userAgent},
    );
  }

  Future<http.Response> _requestValhallaOsrmPost({
    required http.Client client,
    required GeoPoint origin,
    required GeoPoint destination,
  }) {
    final uri = Uri.parse(_valhallaUrl);
    final payload = <String, dynamic>{
      'locations': <Map<String, double>>[
        <String, double>{'lat': origin.latitude, 'lon': origin.longitude},
        <String, double>{
          'lat': destination.latitude,
          'lon': destination.longitude,
        },
      ],
      'costing': 'auto',
      'format': 'osrm',
      'shape_format': 'geojson',
      'directions_options': <String, bool>{'narrative': false},
    };
    return client.post(
      uri,
      headers: const <String, String>{
        'Content-Type': 'application/json',
        'X-Client-Id': 'logistica-epn-app',
        'User-Agent': _userAgent,
      },
      body: jsonEncode(payload),
    );
  }

  RouteEstimate? _parseOsrmResponse(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      return null;
    }

    if (decoded is! Map<String, dynamic>) return null;
    if (decoded['code'] != 'Ok') return null;

    final routes = decoded['routes'];
    if (routes is! List || routes.isEmpty) return null;

    final firstRoute = routes.first;
    if (firstRoute is! Map<String, dynamic>) return null;

    final distance = firstRoute['distance'];
    final duration = firstRoute['duration'];
    if (distance is! num || duration is! num) return null;

    final distanceMeters = distance.toDouble();
    final durationSeconds = duration.toDouble();
    if (!distanceMeters.isFinite ||
        !durationSeconds.isFinite ||
        distanceMeters < 0 ||
        durationSeconds < 0) {
      return null;
    }

    final routePoints = <GeoPoint>[];
    final geometry = firstRoute['geometry'];
    if (geometry is Map<String, dynamic>) {
      final coordinates = geometry['coordinates'];
      if (coordinates is List) {
        for (final coord in coordinates) {
          if (coord is List &&
              coord.length >= 2 &&
              coord[0] is num &&
              coord[1] is num) {
            routePoints.add(
              GeoPoint(
                latitude: (coord[1] as num).toDouble(),
                longitude: (coord[0] as num).toDouble(),
              ),
            );
          }
        }
      }
    }

    return RouteEstimate(
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      routePoints: List<GeoPoint>.unmodifiable(routePoints),
    );
  }
}
