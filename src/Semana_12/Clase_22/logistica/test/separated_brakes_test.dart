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
import 'package:logistica/ui/screens/supervisor_screen.dart';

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

class _SequentialLocationService implements LocationService {
  _SequentialLocationService(this._points);

  final List<GeoPoint> _points;
  int _index = 0;

  @override
  Future<GeoPoint> getCurrentPosition() async {
    final point = _points[_index < _points.length ? _index : _points.length - 1];
    _index++;
    return point;
  }

  @override
  Future<GeoPoint?> getPermittedPosition() async => _points.first;

  @override
  Future<LocationFetchResult> fetchPermittedPositionWithStatus() async =>
      LocationFetchResult(
        status: LocationAccessStatus.granted,
        position: _points.first,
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
    locationService: _SequentialLocationService(const <GeoPoint>[
      GeoPoint(latitude: -0.18123, longitude: -78.48567),
    ]),
    vehiclePositionService: _FakeVehiclePositionService(),
  );
}

RouteRepository _createFakeRouteRepository() {
  return RouteRepository(routingApiService: const _FakeRoutingApiService());
}

class _InMemoryBrakingEventService implements BrakingEventService {
  final List<BrakingEvent> savedEvents = <BrakingEvent>[];
  final StreamController<BrakingEvent> _alertsController =
      StreamController<BrakingEvent>.broadcast();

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
    if (stored.isDangerousAlert && !_alertsController.isClosed) {
      _alertsController.add(stored);
    }
    return stored;
  }

  @override
  Future<List<BrakingEvent>> fetchDangerousAlerts({
    required String tripId,
  }) async {
    final alerts = savedEvents
        .where((event) => event.tripId == tripId && event.isDangerousAlert)
        .toList();
    alerts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return alerts;
  }

  @override
  Stream<BrakingEvent> watchDangerousAlerts({required String tripId}) {
    return _alertsController.stream.where((event) => event.tripId == tripId);
  }

  void dispose() {
    if (!_alertsController.isClosed) {
      unawaited(_alertsController.close());
    }
  }
}

class _InMemoryChatMessageService implements ChatMessageService {
  final List<ChatMessage> savedMessages = <ChatMessage>[];
  final StreamController<ChatMessage> _messagesController =
      StreamController<ChatMessage>.broadcast();

  @override
  Future<ChatMessage> saveMessage(ChatMessage message) async {
    final stored = ChatMessage(
      id: 'msg-${savedMessages.length + 1}',
      tripId: message.tripId,
      senderRole: message.senderRole,
      content: message.content,
      createdAt: message.createdAt,
    );
    savedMessages.add(stored);
    if (!_messagesController.isClosed) {
      _messagesController.add(stored);
    }
    return stored;
  }

  @override
  Future<List<ChatMessage>> fetchMessages({required String tripId}) async {
    final messages = savedMessages
        .where((message) => message.tripId == tripId)
        .toList();
    messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return messages;
  }

  @override
  Stream<ChatMessage> watchMessages({required String tripId}) {
    return _messagesController.stream.where(
      (message) => message.tripId == tripId,
    );
  }

  void dispose() {
    if (!_messagesController.isClosed) {
      unawaited(_messagesController.close());
    }
  }
}

void main() {
  group('Separated brakes detection (P2-F4)', () {
    testWidgets(
      'two simulated brakes spaced > 1 minute apart save both positions without notifying supervisor',
      (tester) async {
        var fakeNow = DateTime(2026, 4, 15, 14, 0, 0);
        final fakeReal = _FakeRealAccelerometerSource();
        final simulated = SimulatedAccelerometerSource(now: () => fakeNow);
        final switchable = SwitchableAccelerometerSource(
          realSource: fakeReal,
          simulatedSource: simulated,
        );
        final brakingService = _InMemoryBrakingEventService();
        final chatService = _InMemoryChatMessageService();
        final chatRepository = ChatRepository(chatMessageService: chatService);
        final brakingRepository = BrakingRepository(
          locationService: _SequentialLocationService(const <GeoPoint>[
            GeoPoint(latitude: -0.18123, longitude: -78.48567),
            GeoPoint(latitude: -0.18456, longitude: -78.48901),
          ]),
          brakingEventService: brakingService,
          chatRepository: chatRepository,
        );
        addTearDown(() {
          switchable.dispose();
          brakingService.dispose();
          chatService.dispose();
        });

        await tester.pumpWidget(
          LogisticaApp(
            switchableSource: switchable,
            brakingRepository: brakingRepository,
            chatRepository: chatRepository,
            positionRepository: _createFakePositionRepository(),
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();
        expect(find.byType(DriverScreen), findsOneWidget);

        await tester.ensureVisible(find.text('Modo simulado'));
        await tester.tap(find.text('Modo simulado'));
        await tester.pump();

        // Primer frenazo simulado.
        await tester.ensureVisible(find.text('Simular frenazo'));
        await tester.tap(find.text('Simular frenazo'));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }

        expect(brakingService.savedEvents, hasLength(1));
        expect(brakingService.savedEvents.first.isDangerousAlert, isFalse);
        expect(brakingService.savedEvents.first.notifiedSupervisor, isFalse);
        expect(chatService.savedMessages, isEmpty);

        // Avanza más de un minuto antes del siguiente frenazo.
        fakeNow = fakeNow.add(const Duration(seconds: 61));

        // Segundo frenazo simulado (debe seguir siendo aislado).
        await tester.ensureVisible(find.text('Simular frenazo'));
        await tester.tap(find.text('Simular frenazo'));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }

        expect(brakingService.savedEvents, hasLength(2));
        final firstEvent = brakingService.savedEvents[0];
        final secondEvent = brakingService.savedEvents[1];

        expect(firstEvent.magnitude, AppConstants.simulatedBrakePeakMs2);
        expect(firstEvent.latitude, -0.18123);
        expect(firstEvent.longitude, -78.48567);
        expect(firstEvent.source, SensorSourceMode.simulated);
        expect(firstEvent.isDangerousAlert, isFalse);
        expect(firstEvent.notifiedSupervisor, isFalse);

        expect(secondEvent.magnitude, AppConstants.simulatedBrakePeakMs2);
        expect(secondEvent.latitude, -0.18456);
        expect(secondEvent.longitude, -78.48901);
        expect(secondEvent.source, SensorSourceMode.simulated);
        expect(secondEvent.isDangerousAlert, isFalse);
        expect(secondEvent.notifiedSupervisor, isFalse);
        expect(
          secondEvent.createdAt.difference(firstEvent.createdAt),
          greaterThan(AppConstants.dangerousDrivingWindow),
        );

        expect(chatService.savedMessages, isEmpty);
        expect(find.text('Frenazo aislado guardado'), findsOneWidget);
        expect(find.text('Sin aviso al supervisor'), findsOneWidget);
        expect(find.text('Lat: -0.18456, Lng: -78.48901'), findsOneWidget);
        expect(find.text('Conducción brusca detectada'), findsNothing);
        expect(
          find.text('Aviso enviado al supervisor y al chat'),
          findsNothing,
        );

        // Navega a SupervisorScreen y verifica que no haya alertas ni mensajes.
        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(find.text('Sin alertas de conducción brusca'), findsOneWidget);
        expect(find.text('Sin mensajes en el chat'), findsOneWidget);
        expect(find.text('Aviso: Conducción brusca'), findsNothing);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'two real sensor brakes spaced > 1 minute apart save both positions without notifying supervisor',
      (tester) async {
        final fakeReal = _FakeRealAccelerometerSource();
        final simulated = SimulatedAccelerometerSource();
        final switchable = SwitchableAccelerometerSource(
          realSource: fakeReal,
          simulatedSource: simulated,
        );
        final brakingService = _InMemoryBrakingEventService();
        final chatService = _InMemoryChatMessageService();
        final chatRepository = ChatRepository(chatMessageService: chatService);
        final brakingRepository = BrakingRepository(
          locationService: _SequentialLocationService(const <GeoPoint>[
            GeoPoint(latitude: -0.19100, longitude: -78.49100),
            GeoPoint(latitude: -0.19450, longitude: -78.49550),
          ]),
          brakingEventService: brakingService,
          chatRepository: chatRepository,
        );
        addTearDown(() {
          switchable.dispose();
          brakingService.dispose();
          chatService.dispose();
        });

        await tester.pumpWidget(
          LogisticaApp(
            switchableSource: switchable,
            brakingRepository: brakingRepository,
            chatRepository: chatRepository,
            positionRepository: _createFakePositionRepository(),
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();
        expect(find.byType(DriverScreen), findsOneWidget);

        final t0 = DateTime(2026, 4, 15, 15, 0, 0);
        fakeReal.emit(
          AccelerationReading(
            x: 0.0,
            y: -10.0,
            z: 0.0,
            magnitude: 10.0,
            timestamp: t0,
            source: SensorSourceMode.real,
          ),
        );
        fakeReal.emit(
          AccelerationReading(
            x: 0.0,
            y: -11.5,
            z: 0.0,
            magnitude: 11.5,
            timestamp: t0.add(const Duration(milliseconds: 180)),
            source: SensorSourceMode.real,
          ),
        );
        await tester.pumpAndSettle();

        expect(brakingService.savedEvents, hasLength(1));
        expect(brakingService.savedEvents.first.isDangerousAlert, isFalse);
        expect(brakingService.savedEvents.first.notifiedSupervisor, isFalse);
        expect(chatService.savedMessages, isEmpty);

        // Segundo frenazo real 61 segundos después.
        final t1 = t0.add(const Duration(seconds: 61));
        fakeReal.emit(
          AccelerationReading(
            x: 0.0,
            y: -11.2,
            z: 0.0,
            magnitude: 11.2,
            timestamp: t1,
            source: SensorSourceMode.real,
          ),
        );
        fakeReal.emit(
          AccelerationReading(
            x: 0.0,
            y: -12.8,
            z: 0.0,
            magnitude: 12.8,
            timestamp: t1.add(const Duration(milliseconds: 180)),
            source: SensorSourceMode.real,
          ),
        );
        await tester.pumpAndSettle();

        expect(brakingService.savedEvents, hasLength(2));
        final firstEvent = brakingService.savedEvents[0];
        final secondEvent = brakingService.savedEvents[1];

        expect(firstEvent.magnitude, 11.5);
        expect(firstEvent.latitude, -0.19100);
        expect(firstEvent.longitude, -78.49100);
        expect(firstEvent.source, SensorSourceMode.real);
        expect(firstEvent.isDangerousAlert, isFalse);
        expect(firstEvent.notifiedSupervisor, isFalse);

        expect(secondEvent.magnitude, 12.8);
        expect(secondEvent.latitude, -0.19450);
        expect(secondEvent.longitude, -78.49550);
        expect(secondEvent.source, SensorSourceMode.real);
        expect(secondEvent.isDangerousAlert, isFalse);
        expect(secondEvent.notifiedSupervisor, isFalse);

        expect(chatService.savedMessages, isEmpty);
        expect(find.text('Frenazo aislado guardado'), findsOneWidget);
        expect(find.text('Sin aviso al supervisor'), findsOneWidget);
        expect(find.text('Lat: -0.19450, Lng: -78.49550'), findsOneWidget);
        expect(find.text('Conducción brusca detectada'), findsNothing);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(find.text('Sin alertas de conducción brusca'), findsOneWidget);
        expect(find.text('Sin mensajes en el chat'), findsOneWidget);
        expect(find.text('Aviso: Conducción brusca'), findsNothing);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'three simulated brakes spaced > 1 minute apart never trigger a supervisor alert',
      (tester) async {
        var fakeNow = DateTime(2026, 4, 15, 16, 0, 0);
        final fakeReal = _FakeRealAccelerometerSource();
        final simulated = SimulatedAccelerometerSource(now: () => fakeNow);
        final switchable = SwitchableAccelerometerSource(
          realSource: fakeReal,
          simulatedSource: simulated,
        );
        final brakingService = _InMemoryBrakingEventService();
        final chatService = _InMemoryChatMessageService();
        final chatRepository = ChatRepository(chatMessageService: chatService);
        final brakingRepository = BrakingRepository(
          locationService: _SequentialLocationService(const <GeoPoint>[
            GeoPoint(latitude: -0.18100, longitude: -78.48100),
            GeoPoint(latitude: -0.18200, longitude: -78.48200),
            GeoPoint(latitude: -0.18300, longitude: -78.48300),
          ]),
          brakingEventService: brakingService,
          chatRepository: chatRepository,
        );
        addTearDown(() {
          switchable.dispose();
          brakingService.dispose();
          chatService.dispose();
        });

        await tester.pumpWidget(
          LogisticaApp(
            switchableSource: switchable,
            brakingRepository: brakingRepository,
            chatRepository: chatRepository,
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

        for (var step = 0; step < 3; step++) {
          if (step > 0) {
            fakeNow = fakeNow.add(const Duration(seconds: 61));
          }
          await tester.ensureVisible(find.text('Simular frenazo'));
          await tester.tap(find.text('Simular frenazo'));
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 80));
          }
        }

        expect(brakingService.savedEvents, hasLength(3));
        for (final event in brakingService.savedEvents) {
          expect(event.isDangerousAlert, isFalse);
          expect(event.notifiedSupervisor, isFalse);
        }
        expect(chatService.savedMessages, isEmpty);
        expect(find.text('Frenazo aislado guardado'), findsOneWidget);
        expect(find.text('Sin aviso al supervisor'), findsOneWidget);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(find.text('Sin alertas de conducción brusca'), findsOneWidget);
        expect(find.text('Sin mensajes en el chat'), findsOneWidget);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );
  });
}
