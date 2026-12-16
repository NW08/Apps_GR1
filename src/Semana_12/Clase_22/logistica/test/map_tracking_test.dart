import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/repositories/braking_repository.dart';
import 'package:logistica/data/repositories/chat_repository.dart';
import 'package:logistica/data/repositories/position_repository.dart';
import 'package:logistica/data/repositories/route_repository.dart';
import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/data/services/braking_event_service.dart';
import 'package:logistica/data/services/chat_message_service.dart';
import 'package:logistica/data/services/location_service.dart';
import 'package:logistica/data/services/routing_api_service.dart';
import 'package:logistica/data/services/vehicle_position_service.dart';
import 'package:logistica/main.dart';
import 'package:logistica/models/acceleration_reading.dart';
import 'package:logistica/models/braking_event.dart';
import 'package:logistica/models/chat_message.dart';
import 'package:logistica/models/geo_point.dart';
import 'package:logistica/models/location_access_status.dart';
import 'package:logistica/models/route_estimate.dart';
import 'package:logistica/models/vehicle_position.dart';
import 'package:logistica/ui/screens/driver_screen.dart';
import 'package:logistica/ui/screens/role_selection_screen.dart';
import 'package:logistica/ui/screens/supervisor_screen.dart';
import 'package:logistica/ui/widgets/delivery_map_widget.dart';

class _FakeAccelerometerSource implements AccelerometerSource {
  final StreamController<AccelerationReading> _controller =
      StreamController<AccelerationReading>.broadcast();

  @override
  Stream<AccelerationReading> get readings => _controller.stream;

  @override
  SensorSourceMode get currentMode => SensorSourceMode.real;

  @override
  void start() {}

  @override
  void stop() {}

  @override
  void dispose() {
    if (!_controller.isClosed) {
      unawaited(_controller.close());
    }
  }
}

class _ControllableLocationService implements LocationService {
  _ControllableLocationService({
    required this.permittedPoints,
    this.grantPermission = true,
  });

  final List<GeoPoint> permittedPoints;
  final bool grantPermission;
  int _index = 0;

  @override
  Future<GeoPoint> getCurrentPosition() async {
    if (permittedPoints.isEmpty) {
      return const GeoPoint(
        latitude: AppConstants.fallbackOriginLatitude,
        longitude: AppConstants.fallbackOriginLongitude,
        isFallback: true,
      );
    }
    return permittedPoints.first;
  }

  @override
  Future<LocationFetchResult> fetchPermittedPositionWithStatus() async {
    if (!grantPermission) {
      return const LocationFetchResult(status: LocationAccessStatus.denied);
    }
    if (permittedPoints.isEmpty) {
      return const LocationFetchResult(status: LocationAccessStatus.granted);
    }
    final point =
        permittedPoints[_index < permittedPoints.length
            ? _index
            : permittedPoints.length - 1];
    _index++;
    return LocationFetchResult(
      status: LocationAccessStatus.granted,
      position: point,
    );
  }

  @override
  Future<GeoPoint?> getPermittedPosition() async {
    final result = await fetchPermittedPositionWithStatus();
    return result.position;
  }
}

class _InMemoryVehiclePositionService implements VehiclePositionService {
  final List<VehiclePosition> savedPositions = <VehiclePosition>[];
  final StreamController<VehiclePosition> _controller =
      StreamController<VehiclePosition>.broadcast();

  @override
  Future<VehiclePosition> savePosition(VehiclePosition position) async {
    final stored = VehiclePosition(
      id: 'pos-${savedPositions.length + 1}',
      tripId: position.tripId,
      latitude: position.latitude,
      longitude: position.longitude,
      recordedAt: position.recordedAt,
    );
    savedPositions.add(stored);
    if (!_controller.isClosed) {
      _controller.add(stored);
    }
    return stored;
  }

  @override
  Future<VehiclePosition?> fetchLatestPosition({required String tripId}) async {
    final matching = savedPositions
        .where((position) => position.tripId == tripId)
        .toList();
    if (matching.isEmpty) return null;
    matching.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return matching.first;
  }

  @override
  Stream<VehiclePosition> watchPositions({required String tripId}) {
    return _controller.stream.where((position) => position.tripId == tripId);
  }

  void dispose() {
    if (!_controller.isClosed) {
      unawaited(_controller.close());
    }
  }
}

class _FakeBrakingEventService implements BrakingEventService {
  @override
  Future<BrakingEvent> saveEvent(BrakingEvent event) async => event;

  @override
  Future<List<BrakingEvent>> fetchDangerousAlerts({
    required String tripId,
  }) async => const <BrakingEvent>[];

  @override
  Stream<BrakingEvent> watchDangerousAlerts({required String tripId}) =>
      const Stream<BrakingEvent>.empty();
}

class _FakeChatMessageService implements ChatMessageService {
  @override
  Future<ChatMessage> saveMessage(ChatMessage message) async => message;

  @override
  Future<List<ChatMessage>> fetchMessages({required String tripId}) async =>
      const <ChatMessage>[];

  @override
  Stream<ChatMessage> watchMessages({required String tripId}) =>
      const Stream<ChatMessage>.empty();
}

BrakingRepository _createFakeBrakingRepository(
  LocationService locationService,
) {
  return BrakingRepository(
    locationService: locationService,
    brakingEventService: _FakeBrakingEventService(),
  );
}

class _FakeRoutingApiService implements RoutingApiService {
  const _FakeRoutingApiService();

  @override
  Future<RouteEstimate> fetchRoute({
    required GeoPoint origin,
    required GeoPoint destination,
  }) async => const RouteEstimate(distanceMeters: 4200, durationSeconds: 420);
}

ChatRepository _createFakeChatRepository() {
  return ChatRepository(chatMessageService: _FakeChatMessageService());
}

RouteRepository _createFakeRouteRepository() {
  return RouteRepository(routingApiService: const _FakeRoutingApiService());
}

void main() {
  group('VehiclePosition model', () {
    test('serializes to insert map and parses from Supabase row', () {
      final recordedAt = DateTime.utc(2026, 4, 16, 15, 30, 0);
      final position = VehiclePosition(
        id: 'pos-1',
        tripId: AppConstants.defaultTripId,
        latitude: -0.195,
        longitude: -78.488,
        recordedAt: recordedAt,
      );

      expect(position.toInsertMap(), <String, dynamic>{
        'trip_id': AppConstants.defaultTripId,
        'latitude': -0.195,
        'longitude': -78.488,
      });
      expect(position.coordinatesLabel, '-0.19500, -78.48800');

      final parsed = VehiclePosition.fromMap(<String, dynamic>{
        'id': 'uuid-42',
        'trip_id': AppConstants.defaultTripId,
        'latitude': -0.20125,
        'longitude': -78.48975,
        'recorded_at': recordedAt.toIso8601String(),
      });

      expect(parsed.id, 'uuid-42');
      expect(parsed.tripId, AppConstants.defaultTripId);
      expect(parsed.latitude, -0.20125);
      expect(parsed.longitude, -78.48975);
      expect(parsed.recordedAt, recordedAt);
      expect(parsed.coordinatesLabel, '-0.20125, -78.48975');
    });
  });

  group('Periodic vehicle position tracking (P3-F1)', () {
    testWidgets(
      'driver with location permission saves immediately and every 15s, and Salir stops timer immediately',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ControllableLocationService(
          permittedPoints: const <GeoPoint>[
            GeoPoint(latitude: -0.19500, longitude: -78.48800),
            GeoPoint(latitude: -0.20000, longitude: -78.48900),
            GeoPoint(latitude: -0.20500, longitude: -78.49000),
          ],
        );
        final positionService = _InMemoryVehiclePositionService();
        final positionRepository = PositionRepository(
          locationService: locationService,
          vehiclePositionService: positionService,
        );
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: _createFakeBrakingRepository(locationService),
            chatRepository: _createFakeChatRepository(),
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(find.text('Envío de posición activo (cada 15 s)'), findsOneWidget);
        expect(positionService.savedPositions, hasLength(1));
        expect(positionService.savedPositions[0].latitude, -0.19500);
        expect(positionService.savedPositions[0].longitude, -78.48800);

        // Avanza exactamente 15 segundos: debe registrarse una nueva posición.
        await tester.pump(AppConstants.positionUpdateInterval);
        await tester.pump();

        expect(positionService.savedPositions, hasLength(2));
        expect(positionService.savedPositions[1].latitude, -0.20000);
        expect(positionService.savedPositions[1].longitude, -78.48900);

        // Al presionar Salir se detiene el temporizador y no se envían más posiciones.
        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);

        await tester.pump(const Duration(seconds: 30));
        await tester.pump();

        expect(positionService.savedPositions, hasLength(2));
      },
    );

    testWidgets(
      'system back from DriverScreen stops the 15-second position timer immediately',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ControllableLocationService(
          permittedPoints: const <GeoPoint>[
            GeoPoint(latitude: -0.19500, longitude: -78.48800),
            GeoPoint(latitude: -0.20000, longitude: -78.48900),
          ],
        );
        final positionService = _InMemoryVehiclePositionService();
        final positionRepository = PositionRepository(
          locationService: locationService,
          vehiclePositionService: positionService,
        );
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: _createFakeBrakingRepository(locationService),
            chatRepository: _createFakeChatRepository(),
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(positionService.savedPositions, hasLength(1));

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);

        await tester.pump(const Duration(seconds: 30));
        await tester.pump();

        expect(positionService.savedPositions, hasLength(1));
      },
    );

    testWidgets(
      'when location permission is denied no positions are saved',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ControllableLocationService(
          permittedPoints: const <GeoPoint>[
            GeoPoint(latitude: -0.19500, longitude: -78.48800),
          ],
          grantPermission: false,
        );
        final positionService = _InMemoryVehiclePositionService();
        final positionRepository = PositionRepository(
          locationService: locationService,
          vehiclePositionService: positionService,
        );
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: _createFakeBrakingRepository(locationService),
            chatRepository: _createFakeChatRepository(),
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        await tester.pump(AppConstants.positionUpdateInterval);
        await tester.pump(AppConstants.positionUpdateInterval);
        await tester.pump();

        expect(positionService.savedPositions, isEmpty);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'SupervisorScreen displays fixed delivery marker and moves vehicle marker in realtime without reloading screen',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ControllableLocationService(
          permittedPoints: const <GeoPoint>[
            GeoPoint(latitude: -0.19500, longitude: -78.48800),
          ],
        );
        final positionService = _InMemoryVehiclePositionService();
        final positionRepository = PositionRepository(
          locationService: locationService,
          vehiclePositionService: positionService,
        );
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        // Precarga una posición inicial del vehículo antes de abrir el mapa.
        await positionService.savePosition(
          VehiclePosition(
            tripId: AppConstants.defaultTripId,
            latitude: -0.19500,
            longitude: -78.48800,
            recordedAt: DateTime(2026, 4, 16, 10, 0, 0),
          ),
        );

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: _createFakeBrakingRepository(locationService),
            chatRepository: _createFakeChatRepository(),
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(find.byType(DeliveryMapWidget), findsOneWidget);
        expect(find.text('Mapa del traslado'), findsOneWidget);
        expect(find.text('© OpenStreetMap'), findsOneWidget);
        expect(find.text('Entrega: -0.21050, -78.49100'), findsOneWidget);
        expect(find.text('Vehículo: -0.19500, -78.48800'), findsOneWidget);
        expect(find.byKey(const Key('delivery-point-marker')), findsOneWidget);
        expect(find.byKey(const Key('vehicle-marker')), findsOneWidget);

        final supervisorStateBefore = tester.state(
          find.byType(SupervisorScreen),
        );
        final mapStateBefore = tester.state(find.byType(DeliveryMapWidget));

        final initialLayer = tester.widget<MarkerLayer>(
          find.byType(MarkerLayer),
        );
        final deliveryMarkerBefore = initialLayer.markers.firstWhere(
          (marker) => marker.key == const Key('delivery-point-marker'),
        );
        final vehicleMarkerBefore = initialLayer.markers.firstWhere(
          (marker) => marker.key == const Key('vehicle-marker'),
        );

        expect(
          deliveryMarkerBefore.point,
          const LatLng(
            AppConstants.deliveryLatitude,
            AppConstants.deliveryLongitude,
          ),
        );
        expect(vehicleMarkerBefore.point, const LatLng(-0.19500, -78.48800));

        // Llega una nueva posición en tiempo real desde Supabase.
        await positionService.savePosition(
          VehiclePosition(
            tripId: AppConstants.defaultTripId,
            latitude: -0.20350,
            longitude: -78.49020,
            recordedAt: DateTime(2026, 4, 16, 10, 0, 15),
          ),
        );
        await tester.pumpAndSettle();

        // Misma instancia de pantalla y mapa (sin recargar).
        expect(
          identical(
            tester.state(find.byType(SupervisorScreen)),
            supervisorStateBefore,
          ),
          isTrue,
        );
        expect(
          identical(tester.state(find.byType(DeliveryMapWidget)), mapStateBefore),
          isTrue,
        );

        final updatedLayer = tester.widget<MarkerLayer>(
          find.byType(MarkerLayer),
        );
        final deliveryMarkerAfter = updatedLayer.markers.firstWhere(
          (marker) => marker.key == const Key('delivery-point-marker'),
        );
        final vehicleMarkerAfter = updatedLayer.markers.firstWhere(
          (marker) => marker.key == const Key('vehicle-marker'),
        );

        expect(
          deliveryMarkerAfter.point,
          const LatLng(
            AppConstants.deliveryLatitude,
            AppConstants.deliveryLongitude,
          ),
        );
        expect(vehicleMarkerAfter.point, const LatLng(-0.20350, -78.49020));
        expect(find.text('Vehículo: -0.20350, -78.49020'), findsOneWidget);
        expect(find.byKey(const Key('delivery-point-marker')), findsOneWidget);
        expect(find.byKey(const Key('vehicle-marker')), findsOneWidget);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'SupervisorScreen starts with only fixed delivery marker when no vehicle position exists and adds vehicle marker live',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ControllableLocationService(
          permittedPoints: const <GeoPoint>[
            GeoPoint(latitude: -0.19500, longitude: -78.48800),
          ],
        );
        final positionService = _InMemoryVehiclePositionService();
        final positionRepository = PositionRepository(
          locationService: locationService,
          vehiclePositionService: positionService,
        );
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: _createFakeBrakingRepository(locationService),
            chatRepository: _createFakeChatRepository(),
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('delivery-point-marker')), findsOneWidget);
        expect(find.byKey(const Key('vehicle-marker')), findsNothing);
        expect(find.text('Vehículo: Sin posición recibida'), findsOneWidget);
        expect(find.text('Entrega: -0.21050, -78.49100'), findsOneWidget);

        await positionService.savePosition(
          VehiclePosition(
            tripId: AppConstants.defaultTripId,
            latitude: -0.20100,
            longitude: -78.48950,
            recordedAt: DateTime(2026, 4, 16, 10, 1, 0),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('delivery-point-marker')), findsOneWidget);
        expect(find.byKey(const Key('vehicle-marker')), findsOneWidget);
        expect(find.text('Vehículo: -0.20100, -78.48950'), findsOneWidget);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );
  });
}
