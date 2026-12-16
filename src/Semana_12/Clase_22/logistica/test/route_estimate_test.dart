import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
import 'package:logistica/ui/screens/supervisor_screen.dart';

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
      const GeoPoint(latitude: -0.19500, longitude: -78.48800);

  @override
  Future<GeoPoint?> getPermittedPosition() async =>
      const GeoPoint(latitude: -0.19500, longitude: -78.48800);

  @override
  Future<LocationFetchResult> fetchPermittedPositionWithStatus() async =>
      const LocationFetchResult(
        status: LocationAccessStatus.granted,
        position: GeoPoint(latitude: -0.19500, longitude: -78.48800),
      );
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

class _RecordingRoutingApiService implements RoutingApiService {
  _RecordingRoutingApiService(this._responses);

  final List<RouteEstimate> _responses;
  final List<({GeoPoint origin, GeoPoint destination})> requests =
      <({GeoPoint origin, GeoPoint destination})>[];

  @override
  Future<RouteEstimate> fetchRoute({
    required GeoPoint origin,
    required GeoPoint destination,
  }) async {
    final index = requests.length < _responses.length
        ? requests.length
        : _responses.length - 1;
    requests.add((origin: origin, destination: destination));
    return _responses[index];
  }
}

class _ScriptedRoutingApiService implements RoutingApiService {
  _ScriptedRoutingApiService(this._handlers);

  final List<Future<RouteEstimate> Function()> _handlers;
  final List<({GeoPoint origin, GeoPoint destination})> requests =
      <({GeoPoint origin, GeoPoint destination})>[];

  @override
  Future<RouteEstimate> fetchRoute({
    required GeoPoint origin,
    required GeoPoint destination,
  }) async {
    final index = requests.length < _handlers.length
        ? requests.length
        : _handlers.length - 1;
    requests.add((origin: origin, destination: destination));
    return _handlers[index]();
  }
}

String _osrmPayload({
  required double distance,
  required double duration,
  List<List<double>> coordinates = const <List<double>>[
    <double>[-78.4880, -0.1950],
    <double>[-78.4895, -0.2020],
    <double>[-78.4910, -0.2105],
  ],
}) {
  return jsonEncode(<String, dynamic>{
    'code': 'Ok',
    'routes': <Map<String, dynamic>>[
      <String, dynamic>{
        'distance': distance,
        'duration': duration,
        'geometry': <String, dynamic>{
          'type': 'LineString',
          'coordinates': coordinates,
        },
      },
    ],
  });
}

void main() {
  group('RouteEstimate formatting', () {
    test('formats distances under and over 1 km accurately', () {
      const shortRoute = RouteEstimate(
        distanceMeters: 450,
        durationSeconds: 120,
      );
      const kmRoute = RouteEstimate(distanceMeters: 4200, durationSeconds: 420);

      expect(shortRoute.formattedDistance, '450 m');
      expect(kmRoute.formattedDistance, '4.2 km');
    });

    test('formats durations in minutes and hours accurately', () {
      const zeroRoute = RouteEstimate(distanceMeters: 0, durationSeconds: 0);
      const subMinuteRoute = RouteEstimate(
        distanceMeters: 100,
        durationSeconds: 15,
      );
      const minutesRoute = RouteEstimate(
        distanceMeters: 4200,
        durationSeconds: 420,
      );
      const exactHourRoute = RouteEstimate(
        distanceMeters: 45000,
        durationSeconds: 3600,
      );
      const hourAndMinutesRoute = RouteEstimate(
        distanceMeters: 52000,
        durationSeconds: 4500,
      );

      expect(zeroRoute.formattedDuration, '0 min');
      expect(subMinuteRoute.formattedDuration, '1 min');
      expect(minutesRoute.formattedDuration, '7 min');
      expect(exactHourRoute.formattedDuration, '1 h');
      expect(hourAndMinutesRoute.formattedDuration, '1 h 15 min');
    });
  });

  group('OsmRoutingApiService', () {
    const origin = GeoPoint(latitude: -0.1950, longitude: -78.4880);
    const destination = GeoPoint(
      latitude: AppConstants.deliveryLatitude,
      longitude: AppConstants.deliveryLongitude,
    );

    test(
      'parses primary FOSSGIS OSRM GeoJSON response including polyline coordinates',
      () async {
        final requestedUrls = <String>[];
        final mockClient = MockClient((request) async {
          requestedUrls.add(request.url.toString());
          expect(request.method, 'GET');
          expect(
            request.headers['User-Agent'],
            'LogisticaApp/1.0 (com.epn.logistica)',
          );
          return http.Response(
            _osrmPayload(distance: 4200, duration: 420),
            200,
          );
        });
        addTearDown(mockClient.close);

        final service = OsmRoutingApiService(client: mockClient);
        final estimate = await service.fetchRoute(
          origin: origin,
          destination: destination,
        );

        expect(requestedUrls, hasLength(1));
        expect(
          requestedUrls.single,
          startsWith(
            'https://routing.openstreetmap.de/routed-car/route/v1/driving/'
            '-78.488,-0.195;-78.491,-0.2105',
          ),
        );
        expect(estimate.distanceMeters, 4200);
        expect(estimate.durationSeconds, 420);
        expect(estimate.formattedDistance, '4.2 km');
        expect(estimate.formattedDuration, '7 min');
        expect(estimate.routePoints, hasLength(3));
        expect(estimate.routePoints[0].latitude, -0.1950);
        expect(estimate.routePoints[0].longitude, -78.4880);
        expect(estimate.routePoints[2].latitude, -0.2105);
        expect(estimate.routePoints[2].longitude, -78.4910);
      },
    );

    test('fails over from FOSSGIS OSRM (500) to Project OSRM (200)', () async {
      final requestedHosts = <String>[];
      final mockClient = MockClient((request) async {
        requestedHosts.add(request.url.host);
        if (request.url.host == 'routing.openstreetmap.de') {
          return http.Response('Service Unavailable', 500);
        }
        if (request.url.host == 'router.project-osrm.org') {
          return http.Response(
            _osrmPayload(distance: 3200, duration: 300),
            200,
          );
        }
        return http.Response('Unexpected host', 500);
      });
      addTearDown(mockClient.close);

      final service = OsmRoutingApiService(client: mockClient);
      final estimate = await service.fetchRoute(
        origin: origin,
        destination: destination,
      );

      expect(requestedHosts, <String>[
        'routing.openstreetmap.de',
        'router.project-osrm.org',
      ]);
      expect(estimate.formattedDistance, '3.2 km');
      expect(estimate.formattedDuration, '5 min');
    });

    test(
      'fails over from both OSRM endpoints (500) to FOSSGIS Valhalla OSRM-mode (200)',
      () async {
        final requestedHosts = <String>[];
        final mockClient = MockClient((request) async {
          requestedHosts.add(request.url.host);
          if (request.url.host == 'routing.openstreetmap.de' ||
              request.url.host == 'router.project-osrm.org') {
            return http.Response('Server Error', 500);
          }
          if (request.url.host == 'valhalla1.openstreetmap.de') {
            expect(request.method, 'POST');
            expect(request.headers['X-Client-Id'], 'logistica-epn-app');
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['costing'], 'auto');
            expect(body['format'], 'osrm');
            expect(body['shape_format'], 'geojson');
            return http.Response(
              _osrmPayload(distance: 1800, duration: 240),
              200,
            );
          }
          return http.Response('Unexpected host', 500);
        });
        addTearDown(mockClient.close);

        final service = OsmRoutingApiService(client: mockClient);
        final estimate = await service.fetchRoute(
          origin: origin,
          destination: destination,
        );

        expect(requestedHosts, <String>[
          'routing.openstreetmap.de',
          'router.project-osrm.org',
          'valhalla1.openstreetmap.de',
        ]);
        expect(estimate.formattedDistance, '1.8 km');
        expect(estimate.formattedDuration, '4 min');
      },
    );

    test(
      'throws RoutingApiException when all 3 OSM servers fail without Haversine fallback',
      () async {
        final requestedHosts = <String>[];
        final mockClient = MockClient((request) async {
          requestedHosts.add(request.url.host);
          return http.Response('Unavailable', 500);
        });
        addTearDown(mockClient.close);

        final service = OsmRoutingApiService(client: mockClient);

        await expectLater(
          service.fetchRoute(origin: origin, destination: destination),
          throwsA(isA<RoutingApiException>()),
        );
        expect(requestedHosts, <String>[
          'routing.openstreetmap.de',
          'router.project-osrm.org',
          'valhalla1.openstreetmap.de',
        ]);
      },
    );
  });

  group('SupervisorScreen route estimate (P4-F1)', () {
    testWidgets(
      'automatically queries route on opening SupervisorScreen and shows road distance and duration',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final positionService = _InMemoryVehiclePositionService();
        final routingService = _RecordingRoutingApiService(const <RouteEstimate>[
          RouteEstimate(
            distanceMeters: 4200,
            durationSeconds: 420,
            routePoints: <GeoPoint>[
              GeoPoint(latitude: -0.1950, longitude: -78.4880),
              GeoPoint(latitude: -0.2020, longitude: -78.4895),
              GeoPoint(
                latitude: AppConstants.deliveryLatitude,
                longitude: AppConstants.deliveryLongitude,
              ),
            ],
          ),
        ]);
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await positionService.savePosition(
          VehiclePosition(
            tripId: AppConstants.defaultTripId,
            latitude: -0.19500,
            longitude: -78.48800,
            recordedAt: DateTime(2026, 4, 16, 12, 0, 0),
          ),
        );

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: BrakingRepository(
              locationService: const _FakeLocationService(),
              brakingEventService: _FakeBrakingEventService(),
            ),
            chatRepository: ChatRepository(
              chatMessageService: _FakeChatMessageService(),
            ),
            positionRepository: PositionRepository(
              locationService: const _FakeLocationService(),
              vehiclePositionService: positionService,
            ),
            routeRepository: RouteRepository(routingApiService: routingService),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(find.byKey(const Key('eta-card')), findsOneWidget);
        expect(find.text('Tiempo estimado de llegada'), findsOneWidget);
        expect(find.text('Distancia'), findsOneWidget);
        expect(find.text('4.2 km'), findsOneWidget);
        expect(find.text('Tiempo estimado'), findsOneWidget);
        expect(find.text('7 min'), findsOneWidget);
        expect(find.byType(PolylineLayer), findsOneWidget);

        expect(routingService.requests, hasLength(1));
        expect(routingService.requests.single.origin.latitude, -0.19500);
        expect(routingService.requests.single.origin.longitude, -78.48800);
        expect(
          routingService.requests.single.destination.latitude,
          AppConstants.deliveryLatitude,
        );
        expect(
          routingService.requests.single.destination.longitude,
          AppConstants.deliveryLongitude,
        );

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'pressing Actualizar queries route for the updated vehicle position and displays new distance and duration',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final positionService = _InMemoryVehiclePositionService();
        final routingService = _RecordingRoutingApiService(const <RouteEstimate>[
          RouteEstimate(distanceMeters: 4200, durationSeconds: 420),
          RouteEstimate(distanceMeters: 1800, durationSeconds: 240),
        ]);
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await positionService.savePosition(
          VehiclePosition(
            tripId: AppConstants.defaultTripId,
            latitude: -0.19500,
            longitude: -78.48800,
            recordedAt: DateTime(2026, 4, 16, 12, 0, 0),
          ),
        );

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: BrakingRepository(
              locationService: const _FakeLocationService(),
              brakingEventService: _FakeBrakingEventService(),
            ),
            chatRepository: ChatRepository(
              chatMessageService: _FakeChatMessageService(),
            ),
            positionRepository: PositionRepository(
              locationService: const _FakeLocationService(),
              vehiclePositionService: positionService,
            ),
            routeRepository: RouteRepository(routingApiService: routingService),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.text('4.2 km'), findsOneWidget);
        expect(find.text('7 min'), findsOneWidget);
        expect(routingService.requests, hasLength(1));

        // Llega una nueva posición más cercana al destino.
        await positionService.savePosition(
          VehiclePosition(
            tripId: AppConstants.defaultTripId,
            latitude: -0.20450,
            longitude: -78.49010,
            recordedAt: DateTime(2026, 4, 16, 12, 2, 0),
          ),
        );
        await tester.pumpAndSettle();

        // No debe consultar de nuevo automáticamente en cada tick GPS.
        expect(routingService.requests, hasLength(1));

        final refreshButton = find.text('Actualizar');
        await tester.ensureVisible(refreshButton);
        await tester.tap(refreshButton);
        await tester.pumpAndSettle();

        expect(routingService.requests, hasLength(2));
        expect(routingService.requests.last.origin.latitude, -0.20450);
        expect(routingService.requests.last.origin.longitude, -78.49010);
        expect(find.text('1.8 km'), findsOneWidget);
        expect(find.text('4 min'), findsOneWidget);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );
  });

  group('SupervisorScreen route API failure (P4-F2)', () {
    testWidgets(
      'shows error message and retry button when route API fails on open without crashing',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final positionService = _InMemoryVehiclePositionService();
        final routingService = _ScriptedRoutingApiService(
          <Future<RouteEstimate> Function()>[
            () async => throw const RoutingApiException(
              'Sin respuesta del servidor de rutas',
            ),
          ],
        );
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await positionService.savePosition(
          VehiclePosition(
            tripId: AppConstants.defaultTripId,
            latitude: -0.19500,
            longitude: -78.48800,
            recordedAt: DateTime(2026, 4, 16, 12, 0, 0),
          ),
        );

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: BrakingRepository(
              locationService: const _FakeLocationService(),
              brakingEventService: _FakeBrakingEventService(),
            ),
            chatRepository: ChatRepository(
              chatMessageService: _FakeChatMessageService(),
            ),
            positionRepository: PositionRepository(
              locationService: const _FakeLocationService(),
              vehiclePositionService: positionService,
            ),
            routeRepository: RouteRepository(routingApiService: routingService),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        final etaCard = find.byKey(const Key('eta-card'));
        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(etaCard, findsOneWidget);
        expect(
          find.descendant(
            of: etaCard,
            matching: find.text('No se pudo calcular el tiempo de llegada'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: etaCard, matching: find.text('Reintentar')),
          findsOneWidget,
        );
        expect(find.text('Mapa del traslado'), findsOneWidget);
        expect(find.text('Sin alertas de conducción brusca'), findsOneWidget);
        expect(find.text('Mensajes del chat'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
        expect(find.byType(SupervisorScreen), findsNothing);
        expect(find.text('Entrar como supervisor'), findsOneWidget);
      },
    );

    testWidgets(
      'pressing Reintentar queries route again and replaces error with distance and duration on success',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final positionService = _InMemoryVehiclePositionService();
        final routingService = _ScriptedRoutingApiService(
          <Future<RouteEstimate> Function()>[
            () async => throw const RoutingApiException('Falla temporal'),
            () async =>
                const RouteEstimate(distanceMeters: 4200, durationSeconds: 420),
          ],
        );
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await positionService.savePosition(
          VehiclePosition(
            tripId: AppConstants.defaultTripId,
            latitude: -0.19500,
            longitude: -78.48800,
            recordedAt: DateTime(2026, 4, 16, 12, 0, 0),
          ),
        );

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: BrakingRepository(
              locationService: const _FakeLocationService(),
              brakingEventService: _FakeBrakingEventService(),
            ),
            chatRepository: ChatRepository(
              chatMessageService: _FakeChatMessageService(),
            ),
            positionRepository: PositionRepository(
              locationService: const _FakeLocationService(),
              vehiclePositionService: positionService,
            ),
            routeRepository: RouteRepository(routingApiService: routingService),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        final etaCard = find.byKey(const Key('eta-card'));
        expect(routingService.requests, hasLength(1));
        expect(
          find.descendant(
            of: etaCard,
            matching: find.text('No se pudo calcular el tiempo de llegada'),
          ),
          findsOneWidget,
        );

        final retryButton = find.descendant(
          of: etaCard,
          matching: find.text('Reintentar'),
        );
        await tester.ensureVisible(retryButton);
        await tester.tap(retryButton);
        await tester.pumpAndSettle();

        expect(routingService.requests, hasLength(2));
        expect(
          find.text('No se pudo calcular el tiempo de llegada'),
          findsNothing,
        );
        expect(find.text('Reintentar'), findsNothing);
        expect(
          find.descendant(of: etaCard, matching: find.text('4.2 km')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: etaCard, matching: find.text('7 min')),
          findsOneWidget,
        );

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'pressing Actualizar after an initial route succeeds enters error state if API fails',
      (tester) async {
        final accelerometerSource = _FakeAccelerometerSource();
        final positionService = _InMemoryVehiclePositionService();
        final routingService = _ScriptedRoutingApiService(
          <Future<RouteEstimate> Function()>[
            () async =>
                const RouteEstimate(distanceMeters: 4200, durationSeconds: 420),
            () async => throw TimeoutException('Tiempo de espera agotado'),
          ],
        );
        addTearDown(() {
          accelerometerSource.dispose();
          positionService.dispose();
        });

        await positionService.savePosition(
          VehiclePosition(
            tripId: AppConstants.defaultTripId,
            latitude: -0.19500,
            longitude: -78.48800,
            recordedAt: DateTime(2026, 4, 16, 12, 0, 0),
          ),
        );

        await tester.pumpWidget(
          LogisticaApp(
            accelerometerSource: accelerometerSource,
            brakingRepository: BrakingRepository(
              locationService: const _FakeLocationService(),
              brakingEventService: _FakeBrakingEventService(),
            ),
            chatRepository: ChatRepository(
              chatMessageService: _FakeChatMessageService(),
            ),
            positionRepository: PositionRepository(
              locationService: const _FakeLocationService(),
              vehiclePositionService: positionService,
            ),
            routeRepository: RouteRepository(routingApiService: routingService),
            showMapTiles: false,
          ),
        );

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        final etaCard = find.byKey(const Key('eta-card'));
        expect(
          find.descendant(of: etaCard, matching: find.text('4.2 km')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: etaCard, matching: find.text('7 min')),
          findsOneWidget,
        );

        final refreshButton = find.descendant(
          of: etaCard,
          matching: find.text('Actualizar'),
        );
        await tester.ensureVisible(refreshButton);
        await tester.tap(refreshButton);
        await tester.pumpAndSettle();

        expect(routingService.requests, hasLength(2));
        expect(
          find.descendant(
            of: etaCard,
            matching: find.text('No se pudo calcular el tiempo de llegada'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: etaCard, matching: find.text('Reintentar')),
          findsOneWidget,
        );
        expect(find.text('4.2 km'), findsNothing);
        expect(find.text('7 min'), findsNothing);
        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Salir'));
        await tester.pumpAndSettle();
      },
    );
  });
}
