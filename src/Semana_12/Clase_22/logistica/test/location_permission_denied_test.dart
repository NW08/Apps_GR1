import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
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
import 'package:material_ui/material_ui.dart';

class _FakeAccelerometerSource implements AccelerometerSource {
  final StreamController<AccelerationReading> _controller =
      StreamController<AccelerationReading>.broadcast();

  @override
  Stream<AccelerationReading> get readings => _controller.stream;

  @override
  SensorSourceMode get currentMode => SensorSourceMode.real;

  void emit(AccelerationReading reading) {
    if (!_controller.isClosed) {
      _controller.add(reading);
    }
  }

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

class _ConfigurableLocationService implements LocationService {
  _ConfigurableLocationService({
    required this.status,
    this.position = const GeoPoint(latitude: -0.19500, longitude: -78.48800),
  });

  LocationAccessStatus status;
  GeoPoint? position;
  int statusCheckCalls = 0;

  @override
  Future<GeoPoint> getCurrentPosition() async {
    if (status == LocationAccessStatus.granted && position != null) {
      return position!;
    }
    return const GeoPoint(
      latitude: AppConstants.fallbackOriginLatitude,
      longitude: AppConstants.fallbackOriginLongitude,
      isFallback: true,
    );
  }

  @override
  Future<GeoPoint?> getPermittedPosition() async {
    final result = await fetchPermittedPositionWithStatus();
    return result.position;
  }

  @override
  Future<LocationFetchResult> fetchPermittedPositionWithStatus() async {
    statusCheckCalls++;
    if (status != LocationAccessStatus.granted) {
      return LocationFetchResult(status: status);
    }
    return LocationFetchResult(status: status, position: position);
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
    return savedPositions.isEmpty ? null : savedPositions.last;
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

class _InMemoryBrakingEventService implements BrakingEventService {
  final List<BrakingEvent> savedEvents = <BrakingEvent>[];

  @override
  Future<BrakingEvent> saveEvent(BrakingEvent event) async {
    savedEvents.add(event);
    return event;
  }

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

class _FakeRoutingApiService implements RoutingApiService {
  const _FakeRoutingApiService();

  @override
  Future<RouteEstimate> fetchRoute({
    required GeoPoint origin,
    required GeoPoint destination,
  }) async => const RouteEstimate(distanceMeters: 4200, durationSeconds: 420);
}

RouteRepository _createFakeRouteRepository() {
  return RouteRepository(routingApiService: const _FakeRoutingApiService());
}

void main() {
  group('Location permission denied handling (P3-F2)', () {
    testWidgets(
      'denied permission shows explanatory notice without crashing and keeps driver controls working',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ConfigurableLocationService(
          status: LocationAccessStatus.denied,
        );
        final positionService = _InMemoryVehiclePositionService();
        final brakingEventService = _InMemoryBrakingEventService();
        final positionRepository = PositionRepository(
          locationService: locationService,
          vehiclePositionService: positionService,
        );
        final brakingRepository = BrakingRepository(
          locationService: locationService,
          brakingEventService: brakingEventService,
        );
        final chatRepository = ChatRepository(
          chatMessageService: _FakeChatMessageService(),
        );
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: brakingRepository,
            chatRepository: chatRepository,
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(
          find.byKey(const Key('location-permission-notice')),
          findsOneWidget,
        );
        expect(find.text('Permiso de ubicación necesario'), findsOneWidget);
        expect(
          find.textContaining('enviar la posición del vehículo al supervisor'),
          findsOneWidget,
        );
        expect(
          find.text('Envío de posición en pausa: sin permiso de ubicación'),
          findsOneWidget,
        );
        expect(
          find.text('Envío de posición activo (cada 15 s)'),
          findsNothing,
        );
        expect(positionService.savedPositions, isEmpty);

        // El acelerómetro sigue funcionando normalmente aunque falte el permiso GPS.
        accelerometerSource.emit(
          AccelerationReading(
            x: 3.0,
            y: 4.0,
            z: 0.0,
            magnitude: 5.0,
            source: SensorSourceMode.real,
            timestamp: DateTime(2026, 4, 16, 11, 0, 0),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('5.00 m/s²'), findsOneWidget);

        // El panel simulador sigue operando y registrando frenazos normalmente.
        final simulatedSwitch = find.text('Modo simulado');
        await tester.ensureVisible(simulatedSwitch);
        await tester.tap(simulatedSwitch);
        await tester.pumpAndSettle();

        final simulateBrakeButton = find.text('Simular frenazo');
        await tester.ensureVisible(simulateBrakeButton);
        await tester.tap(simulateBrakeButton);
        await tester.pumpAndSettle();

        expect(brakingEventService.savedEvents, hasLength(1));
        expect(positionService.savedPositions, isEmpty);

        // El botón Salir sigue cerrando la sesión del conductor sin errores.
        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
      },
    );

    testWidgets(
      'deniedForever displays permanent block explanation without crashing',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ConfigurableLocationService(
          status: LocationAccessStatus.deniedForever,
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
            brakingRepository: BrakingRepository(
              locationService: locationService,
              brakingEventService: _InMemoryBrakingEventService(),
            ),
            chatRepository: ChatRepository(
              chatMessageService: _FakeChatMessageService(),
            ),
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(
          find.byKey(const Key('location-permission-notice')),
          findsOneWidget,
        );
        expect(find.text('Permiso de ubicación necesario'), findsOneWidget);
        expect(
          find.text(
            'Permiso de ubicación bloqueado permanentemente. Habilítalo en los ajustes del dispositivo para enviar la posición del vehículo al supervisor en el mapa.',
          ),
          findsOneWidget,
        );
        expect(positionService.savedPositions, isEmpty);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'serviceDisabled displays GPS disabled explanation without crashing',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ConfigurableLocationService(
          status: LocationAccessStatus.serviceDisabled,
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
            brakingRepository: BrakingRepository(
              locationService: locationService,
              brakingEventService: _InMemoryBrakingEventService(),
            ),
            chatRepository: ChatRepository(
              chatMessageService: _FakeChatMessageService(),
            ),
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(
          find.byKey(const Key('location-permission-notice')),
          findsOneWidget,
        );
        expect(find.text('Permiso de ubicación necesario'), findsOneWidget);
        expect(
          find.text(
            'El servicio de ubicación (GPS) está desactivado. Actívalo para compartir la posición del vehículo con el supervisor en el mapa.',
          ),
          findsOneWidget,
        );
        expect(positionService.savedPositions, isEmpty);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'tapping Reintentar permiso after granting permission hides notice and saves position',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ConfigurableLocationService(
          status: LocationAccessStatus.denied,
          position: const GeoPoint(latitude: -0.19876, longitude: -78.48765),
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
            brakingRepository: BrakingRepository(
              locationService: locationService,
              brakingEventService: _InMemoryBrakingEventService(),
            ),
            chatRepository: ChatRepository(
              chatMessageService: _FakeChatMessageService(),
            ),
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('location-permission-notice')),
          findsOneWidget,
        );
        expect(positionService.savedPositions, isEmpty);

        // El usuario concede el permiso y presiona Reintentar permiso.
        locationService.status = LocationAccessStatus.granted;

        final retryButton = find.widgetWithText(
          OutlinedButton,
          'Reintentar permiso',
        );
        expect(retryButton, findsOneWidget);
        await tester.tap(retryButton);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('location-permission-notice')),
          findsNothing,
        );
        expect(
          find.text('Envío de posición activo (cada 15 s)'),
          findsOneWidget,
        );
        expect(
          find.text('Envío de posición en pausa: sin permiso de ubicación'),
          findsNothing,
        );
        expect(positionService.savedPositions, hasLength(1));
        expect(positionService.savedPositions.first.latitude, -0.19876);
        expect(positionService.savedPositions.first.longitude, -78.48765);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'periodic 15 s timer skips automatic permission check while denied until retry is tapped',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final locationService = _ConfigurableLocationService(
          status: LocationAccessStatus.denied,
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
            brakingRepository: BrakingRepository(
              locationService: locationService,
              brakingEventService: _InMemoryBrakingEventService(),
            ),
            chatRepository: ChatRepository(
              chatMessageService: _FakeChatMessageService(),
            ),
            positionRepository: positionRepository,
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(locationService.statusCheckCalls, 1);

        // Avanza dos ciclos de 15 s sin provocar nuevos diálogos automáticos.
        await tester.pump(AppConstants.positionUpdateInterval);
        await tester.pump(AppConstants.positionUpdateInterval);
        expect(locationService.statusCheckCalls, 1);

        final retryButton = find.widgetWithText(
          OutlinedButton,
          'Reintentar permiso',
        );
        expect(retryButton, findsOneWidget);
        await tester.tap(retryButton);
        await tester.pumpAndSettle();

        expect(locationService.statusCheckCalls, 2);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );
  });
}
