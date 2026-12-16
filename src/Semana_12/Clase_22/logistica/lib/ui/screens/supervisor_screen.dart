import 'package:logistica/models/app_role.dart';
import 'package:logistica/models/braking_event.dart';
import 'package:logistica/models/chat_message.dart';
import 'package:logistica/models/geo_point.dart';
import 'package:logistica/models/vehicle_position.dart';
import 'package:logistica/ui/widgets/delivery_map_widget.dart';
import 'package:logistica/viewmodels/role_viewmodel.dart';
import 'package:logistica/viewmodels/supervisor_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class SupervisorScreen extends StatefulWidget {
  const SupervisorScreen({super.key, this.showMapTiles = true});

  final bool showMapTiles;

  @override
  State<SupervisorScreen> createState() => _SupervisorScreenState();
}

class _SupervisorScreenState extends State<SupervisorScreen> {
  SupervisorViewModel? _supervisorViewModel;

  @override
  void initState() {
    super.initState();
    // Inicia las suscripciones tras el primer frame para no notificar durante build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _supervisorViewModel?.startMonitoring();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _supervisorViewModel = context.read<SupervisorViewModel>();
  }

  @override
  void dispose() {
    if (_supervisorViewModel?.isMonitoring ?? false) {
      _supervisorViewModel?.stopMonitoring(notify: false);
    }
    super.dispose();
  }

  void _exitRole(BuildContext context) {
    _supervisorViewModel?.stopMonitoring();
    context.read<RoleViewModel>().exitRole();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final viewModel = context.watch<SupervisorViewModel>();
    final latestAlert =
        viewModel.activeAlert ??
        (viewModel.dangerousAlerts.isNotEmpty
            ? viewModel.dangerousAlerts.first
            : null);
    final errorMessage = viewModel.errorMessage;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _supervisorViewModel?.stopMonitoring();
          context.read<RoleViewModel>().exitRole();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppRole.supervisor.label),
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.supervisor_account_outlined,
                              size: 28,
                              color: colorScheme.secondary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Rol activo: ${AppRole.supervisor.label}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _TripMapCard(
                      vehiclePosition: viewModel.vehiclePosition,
                      deliveryPoint: viewModel.deliveryPoint,
                      showTiles: widget.showMapTiles,
                    ),
                    const SizedBox(height: 16),
                    _DangerousAlertCard(
                      latestAlert: latestAlert,
                      hasActiveAlert: viewModel.hasActiveAlert,
                      onDismiss: viewModel.dismissActiveAlert,
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 20,
                              color: colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorMessage,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _ChatMessagesCard(messages: viewModel.chatMessages),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TripMapCard extends StatelessWidget {
  const _TripMapCard({
    required this.vehiclePosition,
    required this.deliveryPoint,
    required this.showTiles,
  });

  final VehiclePosition? vehiclePosition;
  final GeoPoint deliveryPoint;
  final bool showTiles;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final position = vehiclePosition;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.map_outlined, size: 22, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Mapa del traslado',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DeliveryMapWidget(
              vehiclePosition: position,
              deliveryPoint: deliveryPoint,
              showTiles: showTiles,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.directions_car,
                  size: 16,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    position == null
                        ? 'Vehículo: Sin posición recibida'
                        : 'Vehículo: ${position.coordinatesLabel}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: colorScheme.error),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Entrega: ${deliveryPoint.formatted}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DangerousAlertCard extends StatelessWidget {
  const _DangerousAlertCard({
    required this.latestAlert,
    required this.hasActiveAlert,
    required this.onDismiss,
  });

  final BrakingEvent? latestAlert;
  final bool hasActiveAlert;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final alert = latestAlert;

    if (alert == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 24,
                color: colorScheme.secondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Sin alertas de conducción brusca',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final foregroundColor = hasActiveAlert
        ? colorScheme.onErrorContainer
        : colorScheme.onSurface;
    final secondaryForegroundColor = hasActiveAlert
        ? colorScheme.onErrorContainer
        : colorScheme.onSurfaceVariant;

    return Card(
      color: hasActiveAlert ? colorScheme.errorContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 24,
                  color: hasActiveAlert
                      ? colorScheme.onErrorContainer
                      : colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Aviso: Conducción brusca',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: foregroundColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Intensidad: ${alert.magnitude.toStringAsFixed(2)} m/s²',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Lat: ${alert.latitude.toStringAsFixed(5)}, '
              'Lng: ${alert.longitude.toStringAsFixed(5)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: secondaryForegroundColor,
              ),
            ),
            if (hasActiveAlert) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onDismiss,
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  child: const Text('Descartar'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChatMessagesCard extends StatelessWidget {
  const _ChatMessagesCard({required this.messages});

  final List<ChatMessage> messages;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  size: 22,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Mensajes del chat',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (messages.isEmpty)
              Text(
                'Sin mensajes en el chat',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < messages.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _ChatMessageTile(message: messages[i]),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessageTile extends StatelessWidget {
  const _ChatMessageTile({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSystem = message.senderRole == ChatSenderRole.system;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSystem
            ? colorScheme.errorContainer.withValues(alpha: 0.65)
            : theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSystem
              ? colorScheme.error.withValues(alpha: 0.35)
              : colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (isSystem) ...[
                Icon(
                  Icons.notifications_active_outlined,
                  size: 16,
                  color: colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSystem
                        ? colorScheme.error.withValues(alpha: 0.14)
                        : colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    message.senderRole.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isSystem
                          ? colorScheme.onErrorContainer
                          : colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message.content,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isSystem
                  ? colorScheme.onErrorContainer
                  : colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
