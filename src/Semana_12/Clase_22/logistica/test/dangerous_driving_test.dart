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
  group('Dangerous driving detection (P2-F3)', () {
    testWidgets(
      'first simulated brake saves isolated event with no chat alert and SupervisorScreen shows empty alert and chat state',
      (tester) async {
        var fakeNow = DateTime(2026, 4, 15, 12, 0, 0);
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
          locationService: const _FakeLocationService(
            GeoPoint(latitude: -0.18123, longitude: -78.48567),
          ),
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

        await tester.ensureVisible(find.text('Simular frenazo'));
        await tester.tap(find.text('Simular frenazo'));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }

        expect(brakingService.savedEvents, hasLength(1));
        expect(brakingService.savedEvents.first.isDangerousAlert, isFalse);
        expect(brakingService.savedEvents.first.notifiedSupervisor, isFalse);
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

    testWidgets(
      'second simulated brake within 1 minute triggers dangerous alert, posts system chat message, and shows both on SupervisorScreen',
      (tester) async {
        var fakeNow = DateTime(2026, 4, 15, 12, 0, 0);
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
          locationService: const _FakeLocationService(
            GeoPoint(latitude: -0.18123, longitude: -78.48567),
          ),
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

        // Primer frenazo (aislado).
        await tester.ensureVisible(find.text('Simular frenazo'));
        await tester.tap(find.text('Simular frenazo'));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }

        expect(brakingService.savedEvents, hasLength(1));
        expect(chatService.savedMessages, isEmpty);

        // Avanza 10 segundos (> cooldown de 3 s y < ventana de 1 minuto).
        fakeNow = fakeNow.add(const Duration(seconds: 10));

        // Segundo frenazo (conducción brusca).
        await tester.ensureVisible(find.text('Simular frenazo'));
        await tester.tap(find.text('Simular frenazo'));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }

        expect(brakingService.savedEvents, hasLength(2));
        final dangerousEvent = brakingService.savedEvents.last;
        expect(dangerousEvent.magnitude, AppConstants.simulatedBrakePeakMs2);
        expect(dangerousEvent.isDangerousAlert, isTrue);
        expect(dangerousEvent.notifiedSupervisor, isTrue);

        expect(chatService.savedMessages, hasLength(1));
        final systemMessage = chatService.savedMessages.single;
        expect(systemMessage.senderRole, ChatSenderRole.system);
        expect(
          systemMessage.content,
          'Alerta de conducción brusca: dos frenazos en menos de un minuto '
          '(14.00 m/s² en -0.18123, -78.48567).',
        );

        expect(find.text('Conducción brusca detectada'), findsOneWidget);
        expect(
          find.text('Aviso enviado al supervisor y al chat'),
          findsOneWidget,
        );

        // Cambia al rol de supervisor y valida carga inicial de alerta y chat.
        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(find.text('Aviso: Conducción brusca'), findsOneWidget);
        expect(find.text('Intensidad: 14.00 m/s²'), findsOneWidget);
        expect(find.text('Lat: -0.18123, Lng: -78.48567'), findsOneWidget);
        expect(find.text('Descartar'), findsOneWidget);
        expect(find.text('Sistema'), findsOneWidget);
        expect(find.text(systemMessage.content), findsOneWidget);

        // Descartar limpia el aviso activo manteniendo el registro reciente.
        await tester.ensureVisible(find.text('Descartar'));
        await tester.tap(find.text('Descartar'));
        await tester.pumpAndSettle();
        expect(find.text('Descartar'), findsNothing);
        expect(find.text('Aviso: Conducción brusca'), findsOneWidget);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'SupervisorScreen receives dangerous braking alert and system chat message in realtime',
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
          locationService: const _FakeLocationService(
            GeoPoint(latitude: -0.19500, longitude: -78.49200),
          ),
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

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(find.text('Sin alertas de conducción brusca'), findsOneWidget);
        expect(find.text('Sin mensajes en el chat'), findsOneWidget);

        // Llega una alerta de conducción brusca en tiempo real desde otro dispositivo.
        await brakingRepository.recordBrakingEvent(
          magnitude: 13.5,
          source: SensorSourceMode.real,
          isDangerousAlert: true,
          notifiedSupervisor: true,
          detectedAt: DateTime(2026, 4, 15, 12, 5, 0),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aviso: Conducción brusca'), findsOneWidget);
        expect(find.text('Intensidad: 13.50 m/s²'), findsOneWidget);
        expect(find.text('Lat: -0.19500, Lng: -78.49200'), findsOneWidget);
        expect(find.text('Descartar'), findsOneWidget);
        expect(find.text('Sistema'), findsOneWidget);
        expect(
          find.text(
            'Alerta de conducción brusca: dos frenazos en menos de un minuto '
            '(13.50 m/s² en -0.19500, -78.49200).',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'second real sensor brake within 1 minute triggers dangerous alert and system chat message',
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
          locationService: const _FakeLocationService(
            GeoPoint(latitude: -0.19500, longitude: -78.49200),
          ),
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

        final t0 = DateTime(2026, 4, 15, 13, 0, 0);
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
        expect(chatService.savedMessages, isEmpty);

        final t1 = t0.add(const Duration(seconds: 20));
        fakeReal.emit(
          AccelerationReading(
            x: 0.0,
            y: -11.0,
            z: 0.0,
            magnitude: 11.0,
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
        expect(brakingService.savedEvents.last.isDangerousAlert, isTrue);
        expect(brakingService.savedEvents.last.notifiedSupervisor, isTrue);
        expect(chatService.savedMessages, hasLength(1));
        expect(chatService.savedMessages.single.senderRole, ChatSenderRole.system);
        expect(find.text('Conducción brusca detectada'), findsOneWidget);
        expect(
          find.text('Aviso enviado al supervisor y al chat'),
          findsOneWidget,
        );

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );
  });
}
