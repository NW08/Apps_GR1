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
import 'package:logistica/ui/screens/driver_screen.dart';
import 'package:logistica/ui/screens/role_selection_screen.dart';
import 'package:logistica/ui/screens/supervisor_screen.dart';
import 'package:logistica/viewmodels/role_viewmodel.dart';
import 'package:provider/provider.dart';

class _FakePositionTransmissionService implements PositionTransmissionService {
  bool _isSendingPositions = false;
  int startCalls = 0;
  int stopCalls = 0;

  @override
  bool get isSendingPositions => _isSendingPositions;

  @override
  LocationAccessStatus get locationAccessStatus => LocationAccessStatus.unknown;

  @override
  Stream<LocationAccessStatus> get locationStatusStream =>
      const Stream<LocationAccessStatus>.empty();

  @override
  void startSendingPositions() {
    startCalls++;
    _isSendingPositions = true;
  }

  @override
  void stopSendingPositions() {
    stopCalls++;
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
  group('RoleSelectionScreen (F1 y F2)', () {
    testWidgets('shows both role entry buttons on startup', (tester) async {
      final accelerometerSource = _FakeAccelerometerSource();
      addTearDown(accelerometerSource.dispose);

      await tester.pumpWidget(
        LogisticaApp(
          accelerometerSource: accelerometerSource,
          brakingRepository: _createFakeRepository(),
          chatRepository: _createFakeChatRepository(),
          positionRepository: _createFakePositionRepository(),
          routeRepository: _createFakeRouteRepository(),
          showMapTiles: false,
        ),
      );

      expect(find.byType(RoleSelectionScreen), findsOneWidget);
      expect(find.text('Entrar como conductor'), findsOneWidget);
      expect(find.text('Entrar como supervisor'), findsOneWidget);
    });

    testWidgets(
      'driver entry starts sending positions and Salir exits to RoleSelectionScreen (default service)',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        addTearDown(accelerometerSource.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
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
        expect(find.text('Conductor'), findsOneWidget);
        expect(find.text('Salir'), findsOneWidget);

        final element = tester.element(find.byType(DriverScreen));
        final viewModel = Provider.of<RoleViewModel>(element, listen: false);
        expect(viewModel.selectedRole, AppRole.driver);
        expect(viewModel.isSendingPositions, isTrue);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
        expect(viewModel.selectedRole, isNull);
        expect(viewModel.isSendingPositions, isFalse);
      },
    );

    testWidgets(
      'driver Salir returns to RoleSelectionScreen, clears role, and stops transmission via service',
      (tester) async {
        final service = _FakePositionTransmissionService();
        final accelerometerSource = _FakeAccelerometerSource();
        addTearDown(accelerometerSource.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            positionTransmissionService: service,
            accelerometerSource: accelerometerSource,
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
        expect(service.startCalls, 1);
        expect(service.isSendingPositions, isTrue);

        final element = tester.element(find.byType(DriverScreen));
        final viewModel = Provider.of<RoleViewModel>(element, listen: false);
        expect(viewModel.selectedRole, AppRole.driver);
        expect(viewModel.isSendingPositions, isTrue);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
        expect(viewModel.selectedRole, isNull);
        expect(viewModel.isSendingPositions, isFalse);
        expect(service.isSendingPositions, isFalse);
        expect(service.stopCalls, greaterThanOrEqualTo(1));
      },
    );

    testWidgets(
      'supervisor Salir returns to RoleSelectionScreen, clears role, and calls stopSendingPositions',
      (tester) async {
        final service = _FakePositionTransmissionService();
        final accelerometerSource = _FakeAccelerometerSource();
        addTearDown(accelerometerSource.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            positionTransmissionService: service,
            accelerometerSource: accelerometerSource,
            brakingRepository: _createFakeRepository(),
            chatRepository: _createFakeChatRepository(),
            positionRepository: _createFakePositionRepository(),
            routeRepository: _createFakeRouteRepository(),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(find.text('Supervisor'), findsOneWidget);
        expect(find.text('Salir'), findsOneWidget);
        expect(service.startCalls, 0);
        expect(service.isSendingPositions, isFalse);

        final element = tester.element(find.byType(SupervisorScreen));
        final viewModel = Provider.of<RoleViewModel>(element, listen: false);
        expect(viewModel.selectedRole, AppRole.supervisor);

        final stopCallsBeforeExit = service.stopCalls;

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
        expect(viewModel.selectedRole, isNull);
        expect(viewModel.isSendingPositions, isFalse);
        expect(service.isSendingPositions, isFalse);
        expect(service.stopCalls, greaterThan(stopCallsBeforeExit));
      },
    );

    testWidgets(
      'system back from DriverScreen stops position transmission and returns to RoleSelectionScreen',
      (tester) async {
        final service = _FakePositionTransmissionService();
        final accelerometerSource = _FakeAccelerometerSource();
        addTearDown(accelerometerSource.dispose);

        await tester.pumpWidget(
          LogisticaApp(
            positionTransmissionService: service,
            accelerometerSource: accelerometerSource,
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
        expect(service.isSendingPositions, isTrue);

        final element = tester.element(find.byType(DriverScreen));
        final viewModel = Provider.of<RoleViewModel>(element, listen: false);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
        expect(viewModel.selectedRole, isNull);
        expect(viewModel.isSendingPositions, isFalse);
        expect(service.isSendingPositions, isFalse);
        expect(service.stopCalls, greaterThanOrEqualTo(1));
      },
    );
  });
}
