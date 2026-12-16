import 'package:logistica/core/app_theme.dart';
import 'package:logistica/data/services/position_transmission_service.dart';
import 'package:logistica/ui/screens/role_selection_screen.dart';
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
  });

  final PositionTransmissionService? positionTransmissionService;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<RoleViewModel>(
      create: (_) => RoleViewModel(
        positionTransmissionService: positionTransmissionService,
      ),
      child: MaterialApp(
        title: 'Logística',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const RoleSelectionScreen(),
      ),
    );
  }
}
