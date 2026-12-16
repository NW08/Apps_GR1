import 'package:logistica/models/app_role.dart';
import 'package:logistica/viewmodels/role_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class DriverScreen extends StatelessWidget {
  const DriverScreen({super.key});

  void _exitRole(BuildContext context) {
    context.read<RoleViewModel>().exitRole();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          context.read<RoleViewModel>().exitRole();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppRole.driver.label),
          actions: [
            TextButton.icon(
              onPressed: () => _exitRole(context),
              icon: const Icon(Icons.logout),
              label: const Text('Salir'),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.directions_car_outlined,
                          size: 48,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Rol activo: ${AppRole.driver.label}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
