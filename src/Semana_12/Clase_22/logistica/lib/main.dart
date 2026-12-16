import 'package:logistica/core/app_constants.dart';
import 'package:logistica/core/app_theme.dart';
import 'package:logistica/data/repositories/braking_repository.dart';
import 'package:logistica/data/repositories/chat_repository.dart';
import 'package:logistica/data/repositories/position_repository.dart';
import 'package:logistica/data/repositories/route_repository.dart';
import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/data/sensors/real_accelerometer_source.dart';
import 'package:logistica/data/sensors/simulated_accelerometer_source.dart';
import 'package:logistica/data/sensors/switchable_accelerometer_source.dart';
import 'package:logistica/data/services/braking_event_service.dart';
import 'package:logistica/data/services/chat_message_service.dart';
import 'package:logistica/data/services/location_service.dart';
import 'package:logistica/data/services/position_transmission_service.dart';
import 'package:logistica/data/services/routing_api_service.dart';
import 'package:logistica/data/services/vehicle_position_service.dart';
import 'package:logistica/domain/braking_detector.dart';
import 'package:logistica/ui/screens/role_selection_screen.dart';
import 'package:logistica/viewmodels/chat_viewmodel.dart';
import 'package:logistica/viewmodels/driver_viewmodel.dart';
import 'package:logistica/viewmodels/role_viewmodel.dart';
import 'package:logistica/viewmodels/sensor_control_viewmodel.dart';
import 'package:logistica/viewmodels/supervisor_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    publishableKey: AppConstants.supabaseAnonKey,
  );
  runApp(const LogisticaApp());
}

class LogisticaApp extends StatelessWidget {
  const LogisticaApp({
    super.key,
    this.positionTransmissionService,
    this.positionRepository,
    this.routeRepository,
    this.accelerometerSource,
    this.switchableSource,
    this.brakingRepository,
    this.chatRepository,
    this.brakingDetector,
    this.showMapTiles = true,
  });

  final PositionTransmissionService? positionTransmissionService;
  final PositionRepository? positionRepository;
  final RouteRepository? routeRepository;
  final AccelerometerSource? accelerometerSource;
  final SwitchableAccelerometerSource? switchableSource;
  final BrakingRepository? brakingRepository;
  final ChatRepository? chatRepository;
  final BrakingDetector? brakingDetector;
  final bool showMapTiles;

  @override
  Widget build(BuildContext context) {
    final injectedSwitchable = switchableSource;
    final injectedSource = accelerometerSource;
    final injectedRepository = brakingRepository;
    final injectedChatRepository = chatRepository;
    final injectedPositionRepository = positionRepository;
    final injectedRouteRepository = routeRepository;
    final injectedTransmissionService = positionTransmissionService;

    return MultiProvider(
      providers: [
        if (injectedSwitchable != null)
          Provider<SwitchableAccelerometerSource>.value(
            value: injectedSwitchable,
          )
        else if (injectedSource != null)
          Provider<SwitchableAccelerometerSource>(
            create: (_) => SwitchableAccelerometerSource(
              realSource: injectedSource,
              simulatedSource: SimulatedAccelerometerSource(),
              disposeRealSource: false,
            ),
            dispose: (_, source) => source.dispose(),
          )
        else
          Provider<SwitchableAccelerometerSource>(
            create: (_) => SwitchableAccelerometerSource(
              realSource: RealAccelerometerSource(),
              simulatedSource: SimulatedAccelerometerSource(),
            ),
            dispose: (_, source) => source.dispose(),
          ),
        Provider<AccelerometerSource>(
          create: (context) => context.read<SwitchableAccelerometerSource>(),
        ),
        if (injectedChatRepository != null)
          Provider<ChatRepository>.value(value: injectedChatRepository)
        else
          Provider<ChatRepository>(
            create: (_) => ChatRepository(
              chatMessageService: SupabaseChatMessageService(),
            ),
          ),
        if (injectedRepository != null)
          Provider<BrakingRepository>.value(value: injectedRepository)
        else
          Provider<BrakingRepository>(
            create: (context) => BrakingRepository(
              locationService: const GeolocatorLocationService(),
              brakingEventService: SupabaseBrakingEventService(),
              chatRepository: context.read<ChatRepository>(),
            ),
          ),
        if (injectedPositionRepository != null)
          Provider<PositionRepository>.value(value: injectedPositionRepository)
        else
          Provider<PositionRepository>(
            create: (_) => PositionRepository(
              locationService: const GeolocatorLocationService(),
              vehiclePositionService: SupabaseVehiclePositionService(),
            ),
          ),
        if (injectedRouteRepository != null)
          Provider<RouteRepository>.value(value: injectedRouteRepository)
        else
          Provider<RouteRepository>(
            create: (_) =>
                RouteRepository(routingApiService: OsmRoutingApiService()),
          ),
        if (injectedTransmissionService != null)
          Provider<PositionTransmissionService>.value(
            value: injectedTransmissionService,
          )
        else
          Provider<PositionTransmissionService>(
            create: (context) => PeriodicPositionTransmissionService(
              positionRepository: context.read<PositionRepository>(),
            ),
            dispose: (_, service) {
              if (service is PeriodicPositionTransmissionService) {
                service.dispose();
              }
            },
          ),
        ChangeNotifierProvider<RoleViewModel>(
          create: (context) => RoleViewModel(
            positionTransmissionService: context
                .read<PositionTransmissionService>(),
          ),
        ),
        ChangeNotifierProvider<SensorControlViewModel>(
          create: (context) => SensorControlViewModel(
            switchableSource: context.read<SwitchableAccelerometerSource>(),
          ),
        ),
        ChangeNotifierProvider<DriverViewModel>(
          create: (context) => DriverViewModel(
            accelerometerSource: context.read<AccelerometerSource>(),
            brakingRepository: context.read<BrakingRepository>(),
            brakingDetector: brakingDetector,
          ),
        ),
        ChangeNotifierProvider<SupervisorViewModel>(
          create: (context) => SupervisorViewModel(
            brakingRepository: context.read<BrakingRepository>(),
            chatRepository: context.read<ChatRepository>(),
            positionRepository: context.read<PositionRepository>(),
            routeRepository: context.read<RouteRepository>(),
          ),
        ),
        ChangeNotifierProvider<ChatViewModel>(
          create: (context) =>
              ChatViewModel(chatRepository: context.read<ChatRepository>()),
        ),
      ],
      child: MaterialApp(
        title: 'Logística',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: RoleSelectionScreen(showMapTiles: showMapTiles),
      ),
    );
  }
}
