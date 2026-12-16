import 'dart:async';

import 'package:logistica/models/app_role.dart';
import 'package:logistica/models/braking_event.dart';
import 'package:logistica/ui/screens/chat_screen.dart';
import 'package:logistica/ui/widgets/sensor_simulator_panel.dart';
import 'package:logistica/viewmodels/driver_viewmodel.dart';
import 'package:logistica/viewmodels/role_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  DriverViewModel? _driverViewModel;

  @override
  void initState() {
    super.initState();
    // Inicia la lectura tras el primer frame para no notificar durante build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _driverViewModel?.startMonitoring();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _driverViewModel = context.read<DriverViewModel>();
  }

  @override
  void dispose() {
    if (_driverViewModel?.isMonitoring ?? false) {
      _driverViewModel?.stopMonitoring(notify: false);
    }
    super.dispose();
  }

  void _openChat(BuildContext context) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const ChatScreen(currentRole: AppRole.driver),
        ),
      ),
    );
  }

  void _exitRole(BuildContext context) {
    _driverViewModel?.stopMonitoring();
    context.read<RoleViewModel>().exitRole();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final driverViewModel = context.watch<DriverViewModel>();
    final isSendingPositions = context.select<RoleViewModel, bool>(
      (roleViewModel) => roleViewModel.isSendingPositions,
    );
    final locationPermissionMessage = context.select<RoleViewModel, String?>(
      (roleViewModel) => roleViewModel.locationPermissionMessage,
    );
    final isLocationBlocked = locationPermissionMessage != null;
    final reading = driverViewModel.currentReading;
    final sensorError = driverViewModel.sensorError;
    final lastEvent = driverViewModel.lastRecordedEvent;
    final saveError = driverViewModel.saveError;
    final isSavingEvent = driverViewModel.isSavingEvent;

    final compactActionStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _driverViewModel?.stopMonitoring();
          context.read<RoleViewModel>().exitRole();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(AppRole.driver.label),
          actions: [
            TextButton.icon(
              key: const Key('open-chat-button'),
              onPressed: () => _openChat(context),
              style: compactActionStyle,
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Chat'),
            ),
            TextButton.icon(
              onPressed: () => _exitRole(context),
              style: compactActionStyle,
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
                              Icons.directions_car_outlined,
                              size: 28,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Rol activo: ${AppRole.driver.label}',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  if (isSendingPositions) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      isLocationBlocked
                                          ? 'Envío de posición en pausa: sin permiso de ubicación'
                                          : 'Envío de posición activo (cada 15 s)',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: isLocationBlocked
                                                ? colorScheme.error
                                                : colorScheme.secondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (locationPermissionMessage != null) ...[
                      const SizedBox(height: 16),
                      _LocationPermissionNoticeCard(
                        message: locationPermissionMessage,
                        onRetry: () {
                          unawaited(
                            context
                                .read<RoleViewModel>()
                                .retryLocationPermission(),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.speed_outlined,
                                      size: 22,
                                      color: colorScheme.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Acelerómetro',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary.withValues(
                                      alpha: 0.08,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: Text(
                                    'Fuente: ${reading.source.label}',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Aceleración lineal',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${reading.magnitude.toStringAsFixed(2)} m/s²',
                              style: theme.textTheme.headlineLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: _AxisReadingBox(
                                    label: 'X: ${reading.x.toStringAsFixed(2)}',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _AxisReadingBox(
                                    label: 'Y: ${reading.y.toStringAsFixed(2)}',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _AxisReadingBox(
                                    label: 'Z: ${reading.z.toStringAsFixed(2)}',
                                  ),
                                ),
                              ],
                            ),
                            if (sensorError != null) ...[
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
                                        sensorError,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color:
                                                  colorScheme.onErrorContainer,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const SensorSimulatorPanel(),
                    if (isSavingEvent ||
                        lastEvent != null ||
                        saveError != null) ...[
                      const SizedBox(height: 16),
                      _BrakingEventStatusCard(
                        event: lastEvent,
                        isSaving: isSavingEvent,
                        saveError: saveError,
                      ),
                    ],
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

class _LocationPermissionNoticeCard extends StatelessWidget {
  const _LocationPermissionNoticeCard({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      key: const Key('location-permission-notice'),
      color: colorScheme.errorContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.error),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_off_outlined,
                  size: 22,
                  color: colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Permiso de ubicación necesario',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onErrorContainer,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  foregroundColor: colorScheme.onErrorContainer,
                  side: BorderSide(
                    color: colorScheme.onErrorContainer,
                    width: 1.2,
                  ),
                  textStyle: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Reintentar permiso'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrakingEventStatusCard extends StatelessWidget {
  const _BrakingEventStatusCard({
    required this.event,
    required this.isSaving,
    required this.saveError,
  });

  final BrakingEvent? event;
  final bool isSaving;
  final String? saveError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final recordedEvent = event;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isSaving)
              Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Guardando frenazo...',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            if (saveError != null) ...[
              if (isSaving) const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      size: 20,
                      color: colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        saveError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (recordedEvent != null) ...[
              if (isSaving || saveError != null) const SizedBox(height: 12),
              Container(
                padding: recordedEvent.isDangerousAlert
                    ? const EdgeInsets.all(12)
                    : EdgeInsets.zero,
                decoration: recordedEvent.isDangerousAlert
                    ? BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          recordedEvent.isDangerousAlert
                              ? Icons.report_problem_outlined
                              : Icons.check_circle_outline,
                          size: 22,
                          color: recordedEvent.isDangerousAlert
                              ? colorScheme.onErrorContainer
                              : colorScheme.secondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            recordedEvent.isDangerousAlert
                                ? 'Conducción brusca detectada'
                                : 'Frenazo aislado guardado',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: recordedEvent.isDangerousAlert
                                  ? colorScheme.onErrorContainer
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Intensidad: ${recordedEvent.magnitude.toStringAsFixed(2)} m/s²',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: recordedEvent.isDangerousAlert
                            ? colorScheme.onErrorContainer
                            : colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lat: ${recordedEvent.latitude.toStringAsFixed(5)}, '
                      'Lng: ${recordedEvent.longitude.toStringAsFixed(5)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: recordedEvent.isDangerousAlert
                            ? colorScheme.onErrorContainer
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      recordedEvent.isDangerousAlert
                          ? 'Aviso enviado al supervisor y al chat'
                          : 'Sin aviso al supervisor',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: recordedEvent.isDangerousAlert
                            ? colorScheme.onErrorContainer
                            : colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AxisReadingBox extends StatelessWidget {
  const _AxisReadingBox({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
