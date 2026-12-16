import 'package:logistica/models/app_role.dart';
import 'package:logistica/ui/screens/driver_screen.dart';
import 'package:logistica/ui/screens/supervisor_screen.dart';
import 'package:logistica/viewmodels/role_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key, this.showMapTiles = true});

  final bool showMapTiles;

  Future<void> _enterRole(BuildContext context, AppRole role) async {
    final viewModel = context.read<RoleViewModel>();
    viewModel.selectRole(role);

    final Widget destination = switch (role) {
      AppRole.driver => const DriverScreen(),
      AppRole.supervisor => SupervisorScreen(showMapTiles: showMapTiles),
    };

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => destination),
    );

    if (context.mounted) {
      viewModel.exitRole();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 56,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Logística',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Traslado de vehículos. Selecciona tu rol para ingresar.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    onPressed: () async {
                      await _enterRole(context, AppRole.driver);
                    },
                    icon: const Icon(Icons.directions_car_outlined),
                    label: const Text('Entrar como conductor'),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await _enterRole(context, AppRole.supervisor);
                    },
                    icon: const Icon(Icons.supervisor_account_outlined),
                    label: const Text('Entrar como supervisor'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
