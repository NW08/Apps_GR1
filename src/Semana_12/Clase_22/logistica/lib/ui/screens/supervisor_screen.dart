import 'package:logistica/models/app_role.dart';
import 'package:logistica/viewmodels/role_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class SupervisorScreen extends StatelessWidget {
  const SupervisorScreen({super.key});

  Future<void> _changeRole(BuildContext context) async {
    context.read<RoleViewModel>().clearRole();
    await Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          context.read<RoleViewModel>().clearRole();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppRole.supervisor.label),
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
                          Icons.supervisor_account_outlined,
                          size: 48,
                          color: colorScheme.secondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Rol activo: ${AppRole.supervisor.label}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 20),
                        OutlinedButton(
                          onPressed: () async {
                            await _changeRole(context);
                          },
                          child: const Text('Cambiar rol'),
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
