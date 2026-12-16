import 'package:logistica/core/app_theme.dart';
import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/data/sensors/real_accelerometer_source.dart';
import 'package:logistica/data/services/position_transmission_service.dart';
import 'package:logistica/ui/screens/role_selection_screen.dart';
import 'package:logistica/viewmodels/driver_viewmodel.dart';
import 'package:logistica/viewmodels/role_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LogisticaApp());
}

class LogisticaApp extends StatelessWidget {
  const LogisticaApp({
    super.key,
    this.positionTransmissionService,
    this.accelerometerSource,
  });

  final PositionTransmissionService? positionTransmissionService;
  final AccelerometerSource? accelerometerSource;

  @override
  Widget build(BuildContext context) {
    final injectedSource = accelerometerSource;

    return MultiProvider(
      providers: [
        if (injectedSource != null)
          Provider<AccelerometerSource>.value(value: injectedSource)
        else
          Provider<AccelerometerSource>(
            create: (_) => RealAccelerometerSource(),
            dispose: (_, source) => source.dispose(),
          ),
        ChangeNotifierProvider<RoleViewModel>(
          create: (_) => RoleViewModel(
            positionTransmissionService: positionTransmissionService,
          ),
        ),
        ChangeNotifierProvider<DriverViewModel>(
          create: (context) => DriverViewModel(
            accelerometerSource: context.read<AccelerometerSource>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Logística',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const RoleSelectionScreen(),
      ),
    );
  }
}
