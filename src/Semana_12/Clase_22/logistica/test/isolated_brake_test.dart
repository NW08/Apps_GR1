import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/repositories/braking_repository.dart';
import 'package:logistica/data/repositories/chat_repository.dart';
import 'package:logistica/data/repositories/position_repository.dart';
import 'package:logistica/data/repositories/route_repository.dart';
import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/data/sensors/simulated_accelerometer_source.dart';
import 'package:logistica/data/sensors/switchable_accelerometer_source.dart';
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
import 'package:material_ui/material_ui.dart';

class _FakeRealAccelerometerSource implements AccelerometerSource {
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

class _FakeLocationService implements LocationService {
  const _FakeLocationService(this.point);

  final GeoPoint point;

  @override
  Future<GeoPoint> getCurrentPosition() async => point;

  @override
  Future<GeoPoint?> getPermittedPosition() async => point;

  @override
  Future<LocationFetchResult> fetchPermittedPositionWithStatus() async =>
      LocationFetchResult(
        status: LocationAccessStatus.granted,
        position: point,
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
  final List<BrakingEvent> savedEvents = <BrakingEvent>[];

  @override
  Future<BrakingEvent> saveEvent(BrakingEvent event) async {
    final stored = BrakingEvent(
      id: 'evt-${savedEvents.length + 1}',
      tripId: event.tripId,
      magnitude: event.magnitude,
      latitude: event.latitude,
      longitude: event.longitude,
      source: event.source,
      isDangerousAlert: event.isDangerousAlert,
      notifiedSupervisor: event.notifiedSupervisor,
      createdAt: event.createdAt,
    );
    savedEvents.add(stored);
    return stored;
  }

  @override
  Future<List<BrakingEvent>> fetchDangerousAlerts({
    required String tripId,
  }) async {
    return savedEvents
        .where((event) => event.tripId == tripId && event.isDangerousAlert)
        .toList();
  }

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
    locationService: const _FakeLocationService(
      GeoPoint(latitude: -0.18123, longitude: -78.48567),
    ),
    vehiclePositionService: _FakeVehiclePositionService(),
  );
}

RouteRepository _createFakeRouteRepository() {
  return RouteRepository(routingApiService: const _FakeRoutingApiService());
}

void main() {
  group('Isolated braking detection (P2-F2)', () {
    testWidgets(
      'toggling Modo simulado switches badge without changing screen and slider updates live reading',
      (tester) async {
        final fakeReal = _FakeRealAccelerometerSource();
        final simulated = SimulatedAccelerometerSource();
        final switchable = SwitchableAccelerometerSource(
          realSource: fakeReal,
          simulatedSource: simulated,
        );
        final eventService = _FakeBrakingEventService();
        final repository = BrakingRepository(
          locationService: const _FakeLocationService(
            GeoPoint(latitude: -0.18123, longitude: -78.48567),
          ),
          brakingEventService: eventService,
        );
        addTearDown(switchable.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            switchableSource: switchable,
            brakingRepository: repository,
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

        // Botón "Simular frenazo" deshabilitado mientras el modo real está activo.
        final brakeButtonBefore = tester.widget<FilledButton>(
          find.ancestor(
            of: find.text('Simular frenazo'),
            matching: find.byWidgetPredicate((widget) => widget is FilledButton),
          ),
        );
        expect(brakeButtonBefore.onPressed, isNull);

        await tester.ensureVisible(find.text('Modo simulado'));
        await tester.tap(find.text('Modo simulado'));
        await tester.pump();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(find.text('Fuente: Simulado'), findsOneWidget);

        final sliderFinder = find.byType(Slider);
        await tester.ensureVisible(sliderFinder);
        final sliderRect = tester.getRect(sliderFinder);
        // 25% del rango (0..20) ~ 5.0 m/s² (por debajo del umbral de frenazo).
        await tester.tapAt(
          Offset(sliderRect.left + sliderRect.width * 0.25, sliderRect.center.dy),
        );
        await tester.pump();

        final updatedSlider = tester.widget<Slider>(sliderFinder);
        expect(updatedSlider.value, greaterThan(0.0));
        expect(
          find.text('${updatedSlider.value.toStringAsFixed(2)} m/s²'),
          findsOneWidget,
        );
        expect(eventService.savedEvents, isEmpty);

        // Detiene el temporizador del simulador antes de cerrar el test.
        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'pressing Simular frenazo runs full pipeline, saves isolated event with position, and does not notify supervisor',
      (tester) async {
        final fakeReal = _FakeRealAccelerometerSource();
        final simulated = SimulatedAccelerometerSource();
        final switchable = SwitchableAccelerometerSource(
          realSource: fakeReal,
          simulatedSource: simulated,
        );
        final eventService = _FakeBrakingEventService();
        final repository = BrakingRepository(
          locationService: const _FakeLocationService(
            GeoPoint(latitude: -0.18123, longitude: -78.48567),
          ),
          brakingEventService: eventService,
        );
        addTearDown(switchable.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            switchableSource: switchable,
            brakingRepository: repository,
            chatRepository: _createFakeChatRepository(),
            positionRepository: _createFakePositionRepository(),
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Modo simulado'));
        await tester.tap(find.text('Modo simulado'));
        await tester.pump();

        expect(find.text('Fuente: Simulado'), findsOneWidget);

        final brakeButtonFinder = find.text('Simular frenazo');
        await tester.ensureVisible(brakeButtonFinder);
        await tester.tap(brakeButtonFinder);

        // Avanza el pulso simulado completo (~320 ms) pasando por BrakingDetector.
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }

        expect(eventService.savedEvents, hasLength(1));
        final saved = eventService.savedEvents.first;
        expect(saved.magnitude, AppConstants.simulatedBrakePeakMs2);
        expect(saved.latitude, closeTo(-0.18123, 0.00001));
        expect(saved.longitude, closeTo(-78.48567, 0.00001));
        expect(saved.source, SensorSourceMode.simulated);
        expect(saved.isDangerousAlert, isFalse);
        expect(saved.notifiedSupervisor, isFalse);

        expect(find.text('Frenazo aislado guardado'), findsOneWidget);
        expect(find.text('Lat: -0.18123, Lng: -78.48567'), findsOneWidget);
        expect(find.text('Sin aviso al supervisor'), findsOneWidget);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'real sensor deceleration pulse detects and saves isolated brake with position and no supervisor alert',
      (tester) async {
        final fakeReal = _FakeRealAccelerometerSource();
        final simulated = SimulatedAccelerometerSource();
        final switchable = SwitchableAccelerometerSource(
          realSource: fakeReal,
          simulatedSource: simulated,
        );
        final eventService = _FakeBrakingEventService();
        final repository = BrakingRepository(
          locationService: const _FakeLocationService(
            GeoPoint(latitude: -0.19500, longitude: -78.49200),
          ),
          brakingEventService: eventService,
        );
        addTearDown(switchable.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            switchableSource: switchable,
            brakingRepository: repository,
            chatRepository: _createFakeChatRepository(),
            positionRepository: _createFakePositionRepository(),
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(find.text('Fuente: Real'), findsOneWidget);

        final start = DateTime(2026, 4, 15, 11, 0, 0);
        fakeReal.emit(
          AccelerationReading(
            x: 0.0,
            y: -10.5,
            z: 0.0,
            magnitude: 10.5,
            timestamp: start,
            source: SensorSourceMode.real,
          ),
        );
        fakeReal.emit(
          AccelerationReading(
            x: 0.0,
            y: -12.4,
            z: 0.0,
            magnitude: 12.4,
            timestamp: start.add(const Duration(milliseconds: 90)),
            source: SensorSourceMode.real,
          ),
        );
        fakeReal.emit(
          AccelerationReading(
            x: 0.0,
            y: -11.2,
            z: 0.0,
            magnitude: 11.2,
            timestamp: start.add(const Duration(milliseconds: 180)),
            source: SensorSourceMode.real,
          ),
        );
        await tester.pumpAndSettle();

        expect(eventService.savedEvents, hasLength(1));
        final saved = eventService.savedEvents.first;
        expect(saved.magnitude, closeTo(12.4, 0.01));
        expect(saved.latitude, closeTo(-0.19500, 0.00001));
        expect(saved.longitude, closeTo(-78.49200, 0.00001));
        expect(saved.source, SensorSourceMode.real);
        expect(saved.isDangerousAlert, isFalse);
        expect(saved.notifiedSupervisor, isFalse);

        expect(find.text('Frenazo aislado guardado'), findsOneWidget);
        expect(find.text('Lat: -0.19500, Lng: -78.49200'), findsOneWidget);
        expect(find.text('Sin aviso al supervisor'), findsOneWidget);
      },
    );
  });
}
