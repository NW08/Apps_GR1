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

/// Servicio en memoria que devuelve mensajes en el orden exacto almacenado
/// (sin ordenar) para verificar que la app imponga orden cronológico estricto.
class _SeededChatMessageService implements ChatMessageService {
  _SeededChatMessageService({
    List<ChatMessage> initialMessages = const <ChatMessage>[],
  }) : savedMessages = List<ChatMessage>.of(initialMessages);

  final List<ChatMessage> savedMessages;
  final StreamController<ChatMessage> _messagesController =
      StreamController<ChatMessage>.broadcast();
  int fetchCalls = 0;

  @override
  Future<ChatMessage> saveMessage(ChatMessage message) async {
    final stored = ChatMessage(
      id: message.id ?? 'msg-${savedMessages.length + 1}',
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
    fetchCalls++;
    return savedMessages
        .where((message) => message.tripId == tripId)
        .toList(growable: false);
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

class _DelayedFetchChatMessageService implements ChatMessageService {
  _DelayedFetchChatMessageService({required this._fetchHandler});

  final Future<List<ChatMessage>> Function(String tripId) _fetchHandler;
  final StreamController<ChatMessage> _messagesController =
      StreamController<ChatMessage>.broadcast();

  void emitRealtime(ChatMessage message) {
    if (!_messagesController.isClosed) {
      _messagesController.add(message);
    }
  }

  @override
  Future<ChatMessage> saveMessage(ChatMessage message) async => message;

  @override
  Future<List<ChatMessage>> fetchMessages({required String tripId}) {
    return _fetchHandler(tripId);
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

List<ChatMessage> _buildUnsortedHistory() {
  final oldest = ChatMessage(
    id: 'hist-1',
    tripId: AppConstants.defaultTripId,
    senderRole: ChatSenderRole.driver,
    content: 'Saliendo del depósito principal',
    createdAt: DateTime(2026, 4, 15, 9, 0),
  );
  final middle = ChatMessage(
    id: 'hist-2',
    tripId: AppConstants.defaultTripId,
    senderRole: ChatSenderRole.system,
    content: 'Conducción brusca detectada (14.80 m/s²)',
    createdAt: DateTime(2026, 4, 15, 9, 12),
  );
  final newest = ChatMessage(
    id: 'hist-3',
    tripId: AppConstants.defaultTripId,
    senderRole: ChatSenderRole.supervisor,
    content: 'Recibido, reduce la velocidad en el tramo urbano',
    createdAt: DateTime(2026, 4, 15, 9, 15),
  );
  // Orden deliberadamente desordenado: más reciente, más antiguo, intermedio.
  return <ChatMessage>[newest, oldest, middle];
}

void main() {
  group('Historial y mensajes del sistema (P5-F2)', () {
    testWidgets(
      'opening ChatScreen as Conductor sorts unsorted history in strict chronological order',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final chatService = _SeededChatMessageService(
          initialMessages: _buildUnsortedHistory(),
        );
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

        final oldestFinder = find.text('Saliendo del depósito principal');
        final middleFinder = find.text(
          'Conducción brusca detectada (14.80 m/s²)',
        );
        final newestFinder = find.text(
          'Recibido, reduce la velocidad en el tramo urbano',
        );

        expect(oldestFinder, findsOneWidget);
        expect(middleFinder, findsOneWidget);
        expect(newestFinder, findsOneWidget);

        final oldestY = tester.getTopLeft(oldestFinder).dy;
        final middleY = tester.getTopLeft(middleFinder).dy;
        final newestY = tester.getTopLeft(newestFinder).dy;

        expect(oldestY, lessThan(middleY));
        expect(middleY, lessThan(newestY));
      },
    );

    testWidgets(
      'system alert renders with distinct warning styling and Sistema badge separated from human bubbles on narrow width',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final chatService = _SeededChatMessageService(
          initialMessages: _buildUnsortedHistory(),
        );
        final chatRepository = ChatRepository(chatMessageService: chatService);
        addTearDown(chatService.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: ChangeNotifierProvider<ChatViewModel>(
              create: (_) => ChatViewModel(chatRepository: chatRepository),
              child: const ChatScreen(currentRole: AppRole.driver),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final colorScheme = AppTheme.light.colorScheme;
        final systemFinder = find.byKey(const Key('system-chat-message'));
        expect(systemFinder, findsOneWidget);

        // El mensaje del sistema muestra insignia 'Sistema' e ícono de advertencia.
        expect(
          find.descendant(of: systemFinder, matching: find.text('Sistema')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: systemFinder,
            matching: find.byIcon(Icons.warning_amber_rounded),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: systemFinder,
            matching: find.text('Conducción brusca detectada (14.80 m/s²)'),
          ),
          findsOneWidget,
        );

        // Solo el mensaje del sistema lleva el ícono de advertencia.
        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

        final systemContainer = tester.widget<Container>(
          find.descendant(
            of: systemFinder,
            matching: find.byType(Container),
          ),
        );
        final systemDecoration = systemContainer.decoration! as BoxDecoration;
        expect(systemDecoration.color, colorScheme.errorContainer);
        expect(systemDecoration.border, isNotNull);

        // Los mensajes humanos se renderizan aparte con sus etiquetas y estilos propios.
        expect(find.text('Conductor'), findsOneWidget);
        expect(find.text('Supervisor'), findsOneWidget);
        expect(
          find.descendant(of: systemFinder, matching: find.text('Conductor')),
          findsNothing,
        );
        expect(
          find.descendant(of: systemFinder, matching: find.text('Supervisor')),
          findsNothing,
        );

        final driverBubble = tester.widget<Container>(
          find
              .ancestor(
                of: find.text('Saliendo del depósito principal'),
                matching: find.byType(Container),
              )
              .first,
        );
        final driverDecoration = driverBubble.decoration! as BoxDecoration;
        expect(driverDecoration.color, colorScheme.primaryContainer);
        expect(driverDecoration.color, isNot(colorScheme.errorContainer));
        expect(driverDecoration.border, isNull);

        final supervisorBubble = tester.widget<Container>(
          find
              .ancestor(
                of: find.text(
                  'Recibido, reduce la velocidad en el tramo urbano',
                ),
                matching: find.byType(Container),
              )
              .first,
        );
        final supervisorDecoration =
            supervisorBubble.decoration! as BoxDecoration;
        expect(
          supervisorDecoration.color,
          colorScheme.surfaceContainerHighest,
        );
        expect(supervisorDecoration.color, isNot(colorScheme.errorContainer));
        expect(supervisorDecoration.border, isNull);
      },
    );

    testWidgets(
      'opening ChatScreen as Supervisor shows chronological history with system alert and reopening reloads without duplicates',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final chatService = _SeededChatMessageService(
          initialMessages: _buildUnsortedHistory(),
        );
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

        final oldestFinder = find.text('Saliendo del depósito principal');
        final systemTextFinder = find.text(
          'Conducción brusca detectada (14.80 m/s²)',
        );
        final supervisorTextFinder = find.text(
          'Recibido, reduce la velocidad en el tramo urbano',
        );

        expect(oldestFinder, findsOneWidget);
        expect(systemTextFinder, findsOneWidget);
        expect(supervisorTextFinder, findsOneWidget);
        expect(find.byKey(const Key('system-chat-message')), findsOneWidget);
        expect(find.text('Sistema'), findsOneWidget);

        expect(
          tester.getTopLeft(oldestFinder).dy,
          lessThan(tester.getTopLeft(systemTextFinder).dy),
        );
        expect(
          tester.getTopLeft(systemTextFinder).dy,
          lessThan(tester.getTopLeft(supervisorTextFinder).dy),
        );

        final fetchesBeforeReopen = chatService.fetchCalls;

        // Cierra el chat y guarda un nuevo mensaje en historial antes de reabrir.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(ChatScreen), findsNothing);
        expect(find.byType(SupervisorScreen), findsOneWidget);

        chatService.savedMessages.insert(
          0,
          ChatMessage(
            id: 'hist-4',
            tripId: AppConstants.defaultTripId,
            senderRole: ChatSenderRole.driver,
            content: 'Velocidad estabilizada, sigo hacia entrega',
            createdAt: DateTime(2026, 4, 15, 9, 20),
          ),
        );

        await tester.tap(find.byKey(const Key('open-chat-button')));
        await tester.pumpAndSettle();

        expect(find.byType(ChatScreen), findsOneWidget);
        expect(chatService.fetchCalls, greaterThan(fetchesBeforeReopen));

        final latestFinder = find.text(
          'Velocidad estabilizada, sigo hacia entrega',
        );

        // Cada mensaje aparece exactamente una vez y en orden cronológico ascendente.
        expect(oldestFinder, findsOneWidget);
        expect(systemTextFinder, findsOneWidget);
        expect(supervisorTextFinder, findsOneWidget);
        expect(latestFinder, findsOneWidget);
        expect(find.byKey(const Key('system-chat-message')), findsOneWidget);

        final oldestY = tester.getTopLeft(oldestFinder).dy;
        final systemY = tester.getTopLeft(systemTextFinder).dy;
        final supervisorY = tester.getTopLeft(supervisorTextFinder).dy;
        final latestY = tester.getTopLeft(latestFinder).dy;

        expect(oldestY, lessThan(systemY));
        expect(systemY, lessThan(supervisorY));
        expect(supervisorY, lessThan(latestY));
      },
    );

    test(
      'ChatViewModel merges realtime messages received during in-flight fetch and ignores stale fetches on reopen',
      () async {
        final fetchCompleters = <Completer<List<ChatMessage>>>[
          Completer<List<ChatMessage>>(),
          Completer<List<ChatMessage>>(),
          Completer<List<ChatMessage>>(),
        ];
        var fetchIndex = 0;

        final chatService = _DelayedFetchChatMessageService(
          fetchHandler: (_) => fetchCompleters[fetchIndex++].future,
        );
        final viewModel = ChatViewModel(
          chatRepository: ChatRepository(chatMessageService: chatService),
        );
        addTearDown(() {
          viewModel.dispose();
          chatService.dispose();
        });

        final msg1 = ChatMessage(
          id: 'm1',
          tripId: AppConstants.defaultTripId,
          senderRole: ChatSenderRole.driver,
          content: 'Primero',
          createdAt: DateTime(2026, 4, 15, 10, 0),
        );
        final msg2 = ChatMessage(
          id: 'm2',
          tripId: AppConstants.defaultTripId,
          senderRole: ChatSenderRole.system,
          content: 'Segundo sistema',
          createdAt: DateTime(2026, 4, 15, 10, 2),
        );
        final msg3 = ChatMessage(
          id: 'm3',
          tripId: AppConstants.defaultTripId,
          senderRole: ChatSenderRole.supervisor,
          content: 'Tercero en vivo',
          createdAt: DateTime(2026, 4, 15, 10, 5),
        );

        viewModel.startListening();
        // Llega msg3 en tiempo real antes de que termine fetchMessages().
        chatService.emitRealtime(msg3);
        await Future<void>.delayed(Duration.zero);
        expect(viewModel.messages.map((m) => m.id), <String?>['m3']);

        fetchCompleters[0].complete(<ChatMessage>[msg3, msg1, msg2]);
        await Future<void>.delayed(Duration.zero);

        expect(viewModel.isLoading, isFalse);
        expect(viewModel.messages.map((m) => m.id), <String?>['m1', 'm2', 'm3']);

        // Cierre y reapertura rápida: la carga anterior no debe pisar la nueva sesión.
        viewModel.stopListening();
        viewModel.startListening();
        viewModel.stopListening();
        viewModel.startListening();

        final staleMsg = ChatMessage(
          id: 'stale',
          tripId: AppConstants.defaultTripId,
          senderRole: ChatSenderRole.driver,
          content: 'Respuesta obsoleta',
          createdAt: DateTime(2026, 4, 15, 8, 0),
        );
        fetchCompleters[1].complete(<ChatMessage>[staleMsg]);
        await Future<void>.delayed(Duration.zero);

        expect(viewModel.isLoading, isTrue);
        expect(viewModel.messages, isEmpty);

        fetchCompleters[2].complete(<ChatMessage>[msg2, msg1]);
        await Future<void>.delayed(Duration.zero);

        expect(viewModel.isLoading, isFalse);
        expect(viewModel.messages.map((m) => m.id), <String?>['m1', 'm2']);
      },
    );
  });
}
