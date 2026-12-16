import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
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

class _FakeAccelerometerSource implements AccelerometerSource {
  _FakeAccelerometerSource({SensorSourceMode mode = SensorSourceMode.real})
    : _currentMode = mode;

  final StreamController<AccelerationReading> _controller =
      StreamController<AccelerationReading>.broadcast();
  SensorSourceMode _currentMode;
  int startCalls = 0;
  int stopCalls = 0;
  bool isRunning = false;

  @override
  Stream<AccelerationReading> get readings => _controller.stream;

  @override
  SensorSourceMode get currentMode => _currentMode;

  void emit(AccelerationReading reading) {
    _currentMode = reading.source;
    if (!_controller.isClosed) {
      _controller.add(reading);
    }
  }

  void emitError(Object error) {
    if (!_controller.isClosed) {
      _controller.addError(error);
    }
  }

  @override
  void start() {
    startCalls++;
    isRunning = true;
  }

  @override
  void stop() {
    stopCalls++;
    isRunning = false;
  }

  @override
  void dispose() {
    isRunning = false;
    if (!_controller.isClosed) {
      unawaited(_controller.close());
    }
  }
}

class _FakeLocationService implements LocationService {
  const _FakeLocationService();

  @override
  Future<GeoPoint> getCurrentPosition() async =>
      const GeoPoint(latitude: -0.1807, longitude: -78.4852);

  @override
  Future<GeoPoint?> getPermittedPosition() async =>
      const GeoPoint(latitude: -0.1807, longitude: -78.4852);

  @override
  Future<LocationFetchResult> fetchPermittedPositionWithStatus() async =>
      const LocationFetchResult(
        status: LocationAccessStatus.granted,
        position: GeoPoint(latitude: -0.1807, longitude: -78.4852),
      );
}

class _FakeVehiclePositionService implements VehiclePositionService {
  @override
  Future<VehiclePosition> savePosition(VehiclePosition position) async =>
      position;

  @override
  Future<VehiclePosition?> fetchLatestPosition({required String tripId}) async =>
      null;

  @override
  Stream<VehiclePosition> watchPositions({required String tripId}) =>
      const Stream<VehiclePosition>.empty();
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

BrakingRepository _createFakeRepository() {
  return BrakingRepository(
    locationService: const _FakeLocationService(),
    brakingEventService: _FakeBrakingEventService(),
  );
}

ChatRepository _createFakeChatRepository() {
  return ChatRepository(chatMessageService: _FakeChatMessageService());
}

class _FakeRoutingApiService implements RoutingApiService {
  const _FakeRoutingApiService();

  @override
  Future<RouteEstimate> fetchRoute({
    required GeoPoint origin,
    required GeoPoint destination,
  }) async => const RouteEstimate(distanceMeters: 4200, durationSeconds: 420);
}

PositionRepository _createFakePositionRepository() {
  return PositionRepository(
    locationService: const _FakeLocationService(),
    vehiclePositionService: _FakeVehiclePositionService(),
  );
}

RouteRepository _createFakeRouteRepository() {
  return RouteRepository(routingApiService: const _FakeRoutingApiService());
}

void main() {
  group('DriverScreen accelerometer sensor (P2-F1)', () {
    testWidgets(
      'entering DriverScreen starts accelerometer source and shows initial 0.00 m/s² with Fuente: Real',
      (tester) async {
        final source = _FakeAccelerometerSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: source,
            brakingRepository: _createFakeRepository(),
            chatRepository: _createFakeChatRepository(),
            positionRepository: _createFakePositionRepository(),
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(source.startCalls, 1);
        expect(source.isRunning, isTrue);
        expect(find.text('0.00 m/s²'), findsOneWidget);
        expect(find.text('Fuente: Real'), findsOneWidget);
        expect(find.text('X: 0.00'), findsOneWidget);
        expect(find.text('Y: 0.00'), findsOneWidget);
        expect(find.text('Z: 0.00'), findsOneWidget);
      },
    );

    testWidgets(
      'emitting accelerometer readings updates magnitude and axis values live on DriverScreen',
      (tester) async {
        final source = _FakeAccelerometerSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: source,
            brakingRepository: _createFakeRepository(),
            chatRepository: _createFakeChatRepository(),
            positionRepository: _createFakePositionRepository(),
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        source.emit(
          AccelerationReading(
            x: 3.0,
            y: 4.0,
            z: 0.0,
            magnitude: 5.0,
            timestamp: DateTime(2026, 1, 1),
            source: SensorSourceMode.real,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('5.00 m/s²'), findsOneWidget);
        expect(find.text('X: 3.00'), findsOneWidget);
        expect(find.text('Y: 4.00'), findsOneWidget);
        expect(find.text('Z: 0.00'), findsOneWidget);
        expect(find.text('Fuente: Real'), findsOneWidget);

        source.emit(
          AccelerationReading(
            x: -1.25,
            y: 0.50,
            z: 2.00,
            magnitude: 2.41,
            timestamp: DateTime(2026, 1, 1, 0, 0, 1),
            source: SensorSourceMode.real,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('2.41 m/s²'), findsOneWidget);
        expect(find.text('X: -1.25'), findsOneWidget);
        expect(find.text('Y: 0.50'), findsOneWidget);
        expect(find.text('Z: 2.00'), findsOneWidget);
      },
    );

    testWidgets(
      'emitting readings with SensorSourceMode.simulated displays Fuente: Simulado on the same DriverScreen',
      (tester) async {
        final source = _FakeAccelerometerSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: source,
            brakingRepository: _createFakeRepository(),
            chatRepository: _createFakeChatRepository(),
            positionRepository: _createFakePositionRepository(),
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(find.text('Fuente: Real'), findsOneWidget);

        source.emit(
          AccelerationReading(
            x: 0.0,
            y: 6.5,
            z: 0.0,
            magnitude: 6.5,
            timestamp: DateTime(2026, 1, 1),
            source: SensorSourceMode.simulated,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(find.text('Fuente: Simulado'), findsOneWidget);
        expect(find.text('6.50 m/s²'), findsOneWidget);
        expect(find.text('X: 0.00'), findsOneWidget);
        expect(find.text('Y: 6.50'), findsOneWidget);
        expect(find.text('Z: 0.00'), findsOneWidget);
      },
    );

    testWidgets(
      'pressing Salir stops monitoring and returns to RoleSelectionScreen',
      (tester) async {
        final source = _FakeAccelerometerSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: source,
            brakingRepository: _createFakeRepository(),
            chatRepository: _createFakeChatRepository(),
            positionRepository: _createFakePositionRepository(),
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(source.startCalls, 1);
        expect(source.isRunning, isTrue);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
        expect(source.stopCalls, greaterThanOrEqualTo(1));
        expect(source.isRunning, isFalse);
      },
    );

    testWidgets('sensor error displays clean error notice on DriverScreen', (
      tester,
    ) async {
      final source = _FakeAccelerometerSource();
      addTearDown(source.dispose);

      await tester.pumpWidget(
        LogisticaApp(
          accelerometerSource: source,
          brakingRepository: _createFakeRepository(),
          chatRepository: _createFakeChatRepository(),
          positionRepository: _createFakePositionRepository(),
          routeRepository: _createFakeRouteRepository(),
          showMapTiles: false,
        ),
      );

      await tester.tap(find.text('Entrar como conductor'));
      await tester.pumpAndSettle();

      source.emitError(Exception('sensor unavailable'));
      await tester.pumpAndSettle();

      expect(
        find.text('No se pudo leer el acelerómetro del dispositivo.'),
        findsOneWidget,
      );
    });
  });
}
