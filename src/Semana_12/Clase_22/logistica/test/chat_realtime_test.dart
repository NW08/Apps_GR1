import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/core/app_theme.dart';
import 'package:logistica/data/repositories/braking_repository.dart';
import 'package:logistica/data/repositories/chat_repository.dart';
import 'package:logistica/data/repositories/position_repository.dart';
import 'package:logistica/data/repositories/route_repository.dart';
import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/data/services/braking_event_service.dart';
import 'package:logistica/data/services/chat_message_service.dart';
import 'package:logistica/data/services/location_service.dart';
import 'package:logistica/data/services/position_transmission_service.dart';
import 'package:logistica/data/services/routing_api_service.dart';
import 'package:logistica/data/services/vehicle_position_service.dart';
import 'package:logistica/main.dart';
import 'package:logistica/models/acceleration_reading.dart';
import 'package:logistica/models/app_role.dart';
import 'package:logistica/models/braking_event.dart';
import 'package:logistica/models/chat_message.dart';
import 'package:logistica/models/geo_point.dart';
import 'package:logistica/models/location_access_status.dart';
import 'package:logistica/models/route_estimate.dart';
import 'package:logistica/models/vehicle_position.dart';
import 'package:logistica/ui/screens/chat_screen.dart';
import 'package:logistica/ui/screens/driver_screen.dart';
import 'package:logistica/ui/screens/supervisor_screen.dart';
import 'package:logistica/viewmodels/chat_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakePositionTransmissionService implements PositionTransmissionService {
  bool _isSendingPositions = false;

  @override
  bool get isSendingPositions => _isSendingPositions;

  @override
  LocationAccessStatus get locationAccessStatus => LocationAccessStatus.granted;

  @override
  Stream<LocationAccessStatus> get locationStatusStream =>
      const Stream<LocationAccessStatus>.empty();

  @override
  void startSendingPositions() {
    _isSendingPositions = true;
  }

  @override
  void stopSendingPositions() {
    _isSendingPositions = false;
  }

  @override
  Future<void> retryLocationAccess() async {}
}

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

class _FakeLocationService implements LocationService {
  const _FakeLocationService();

  @override
  Future<GeoPoint> getCurrentPosition() async =>
      const GeoPoint(latitude: -0.18123, longitude: -78.48567);

  @override
  Future<GeoPoint?> getPermittedPosition() async =>
      const GeoPoint(latitude: -0.18123, longitude: -78.48567);

  @override
  Future<LocationFetchResult> fetchPermittedPositionWithStatus() async =>
      const LocationFetchResult(
        status: LocationAccessStatus.granted,
        position: GeoPoint(latitude: -0.18123, longitude: -78.48567),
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

class _FakeRoutingApiService implements RoutingApiService {
  const _FakeRoutingApiService();

  @override
  Future<RouteEstimate> fetchRoute({
    required GeoPoint origin,
    required GeoPoint destination,
  }) async => const RouteEstimate(distanceMeters: 4200, durationSeconds: 420);
}

class _InMemoryChatMessageService implements ChatMessageService {
  final List<ChatMessage> savedMessages = <ChatMessage>[];
  final StreamController<ChatMessage> _messagesController =
      StreamController<ChatMessage>.broadcast();
  int saveCalls = 0;

  @override
  Future<ChatMessage> saveMessage(ChatMessage message) async {
    saveCalls++;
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

  void emitRealtime(ChatMessage message) {
    if (!_messagesController.isClosed) {
      _messagesController.add(message);
    }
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

LogisticaApp _buildTestApp({
  required AccelerometerSource accelerometerSource,
  required ChatRepository chatRepository,
}) {
  return LogisticaApp(
    positionTransmissionService: _FakePositionTransmissionService(),
    accelerometerSource: accelerometerSource,
    brakingRepository: BrakingRepository(
      locationService: const _FakeLocationService(),
      brakingEventService: _FakeBrakingEventService(),
      chatRepository: chatRepository,
    ),
    chatRepository: chatRepository,
    positionRepository: PositionRepository(
      locationService: const _FakeLocationService(),
      vehiclePositionService: _FakeVehiclePositionService(),
    ),
    routeRepository: RouteRepository(
      routingApiService: const _FakeRoutingApiService(),
    ),
    showMapTiles: false,
  );
}

void main() {
  group('Chat en tiempo real (P5-F1)', () {
    testWidgets(
      'driver opens ChatScreen from DriverScreen, sends message, clears input, and deduplicates realtime echo',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final chatService = _InMemoryChatMessageService();
        final chatRepository = ChatRepository(chatMessageService: chatService);
        addTearDown(() {
          accelerometerSource.dispose();
          chatService.dispose();
        });

        await tester.pumpWidget(
          _buildTestApp(
            accelerometerSource: accelerometerSource,
            chatRepository: chatRepository,
          ),
        );

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();
        expect(find.byType(DriverScreen), findsOneWidget);

        await tester.tap(find.byKey(const Key('open-chat-button')));
        await tester.pumpAndSettle();
        expect(find.byType(ChatScreen), findsOneWidget);
        expect(find.text('Chat — Conductor'), findsOneWidget);
        expect(find.text('No hay mensajes todavía.'), findsOneWidget);

        final inputFinder = find.byKey(const Key('chat-message-input'));
        await tester.enterText(inputFinder, 'Llegando en 10 minutos');
        await tester.tap(find.byKey(const Key('chat-send-button')));
        await tester.pumpAndSettle();

        expect(chatService.savedMessages, hasLength(1));
        final saved = chatService.savedMessages.single;
        expect(saved.senderRole, ChatSenderRole.driver);
        expect(saved.content, 'Llegando en 10 minutos');

        final inputWidget = tester.widget<TextField>(inputFinder);
        expect(inputWidget.controller?.text, isEmpty);
        expect(find.text('Llegando en 10 minutos'), findsOneWidget);

        // Un eco adicional de Realtime con el mismo id no debe duplicar la burbuja.
        chatService.emitRealtime(saved);
        await tester.pumpAndSettle();
        expect(find.text('Llegando en 10 minutos'), findsOneWidget);
      },
    );

    testWidgets(
      'supervisor opens ChatScreen from SupervisorScreen and receives driver message in realtime without reloading',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final chatService = _InMemoryChatMessageService();
        final chatRepository = ChatRepository(chatMessageService: chatService);
        addTearDown(() {
          accelerometerSource.dispose();
          chatService.dispose();
        });

        await tester.pumpWidget(
          _buildTestApp(
            accelerometerSource: accelerometerSource,
            chatRepository: chatRepository,
          ),
        );

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();
        expect(find.byType(SupervisorScreen), findsOneWidget);

        await tester.tap(find.byKey(const Key('open-chat-button')));
        await tester.pumpAndSettle();
        expect(find.byType(ChatScreen), findsOneWidget);
        expect(find.text('Chat — Supervisor'), findsOneWidget);
        expect(find.text('No hay mensajes todavía.'), findsOneWidget);

        // Llega un mensaje del conductor desde otro dispositivo por el stream.
        chatService.emitRealtime(
          ChatMessage(
            id: 'msg-remote-1',
            tripId: AppConstants.defaultTripId,
            senderRole: ChatSenderRole.driver,
            content: 'Tráfico detenido cerca del peaje',
            createdAt: DateTime(2026, 4, 15, 14, 20),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No hay mensajes todavía.'), findsNothing);
        expect(find.text('Tráfico detenido cerca del peaje'), findsOneWidget);
        expect(find.text('Conductor'), findsOneWidget);
      },
    );

    testWidgets(
      'bidirectional realtime sync: supervisor sends message and driver sees it live without reloading',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final chatService = _InMemoryChatMessageService();
        final chatRepository = ChatRepository(chatMessageService: chatService);
        addTearDown(chatService.dispose);

        const driverPaneKey = Key('driver-chat-pane');
        const supervisorPaneKey = Key('supervisor-chat-pane');

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Row(
              children: [
                Expanded(
                  child: KeyedSubtree(
                    key: driverPaneKey,
                    child: ChangeNotifierProvider<ChatViewModel>(
                      create: (_) =>
                          ChatViewModel(chatRepository: chatRepository),
                      child: const ChatScreen(currentRole: AppRole.driver),
                    ),
                  ),
                ),
                Expanded(
                  child: KeyedSubtree(
                    key: supervisorPaneKey,
                    child: ChangeNotifierProvider<ChatViewModel>(
                      create: (_) =>
                          ChatViewModel(chatRepository: chatRepository),
                      child: const ChatScreen(currentRole: AppRole.supervisor),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final supervisorInput = find.descendant(
          of: find.byKey(supervisorPaneKey),
          matching: find.byKey(const Key('chat-message-input')),
        );
        final supervisorSend = find.descendant(
          of: find.byKey(supervisorPaneKey),
          matching: find.byKey(const Key('chat-send-button')),
        );

        await tester.enterText(supervisorInput, 'Recibido, con cuidado');
        await tester.tap(supervisorSend);
        await tester.pumpAndSettle();

        expect(chatService.savedMessages, hasLength(1));
        expect(
          chatService.savedMessages.single.senderRole,
          ChatSenderRole.supervisor,
        );
        expect(
          find.descendant(
            of: find.byKey(supervisorPaneKey),
            matching: find.text('Recibido, con cuidado'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(driverPaneKey),
            matching: find.text('Recibido, con cuidado'),
          ),
          findsOneWidget,
        );

        // Respuesta del conductor recibida en vivo por el supervisor.
        final driverInput = find.descendant(
          of: find.byKey(driverPaneKey),
          matching: find.byKey(const Key('chat-message-input')),
        );
        final driverSend = find.descendant(
          of: find.byKey(driverPaneKey),
          matching: find.byKey(const Key('chat-send-button')),
        );

        await tester.enterText(driverInput, 'Entendido, sigo en ruta');
        await tester.tap(driverSend);
        await tester.pumpAndSettle();

        expect(chatService.savedMessages, hasLength(2));
        expect(chatService.savedMessages.last.senderRole, ChatSenderRole.driver);
        expect(
          find.descendant(
            of: find.byKey(supervisorPaneKey),
            matching: find.text('Entendido, sigo en ruta'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('empty or whitespace-only message does not call saveMessage', (
      tester,
    ) async {
      final accelerometerSource = _FakeAccelerometerSource();
      final chatService = _InMemoryChatMessageService();
      final chatRepository = ChatRepository(chatMessageService: chatService);
      addTearDown(() {
        accelerometerSource.dispose();
        chatService.dispose();
      });

      await tester.pumpWidget(
        _buildTestApp(
          accelerometerSource: accelerometerSource,
          chatRepository: chatRepository,
        ),
      );

      await tester.tap(find.text('Entrar como conductor'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open-chat-button')));
      await tester.pumpAndSettle();

      final sendButton = find.byKey(const Key('chat-send-button'));
      await tester.tap(sendButton);
      await tester.pumpAndSettle();
      expect(chatService.saveCalls, 0);
      expect(chatService.savedMessages, isEmpty);

      await tester.enterText(
        find.byKey(const Key('chat-message-input')),
        '     ',
      );
      await tester.tap(sendButton);
      await tester.pumpAndSettle();
      expect(chatService.saveCalls, 0);
      expect(chatService.savedMessages, isEmpty);
    });
  });
}
