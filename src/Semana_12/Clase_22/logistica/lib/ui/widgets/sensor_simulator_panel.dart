import 'package:logistica/viewmodels/sensor_control_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class SensorSimulatorPanel extends StatelessWidget {
  const SensorSimulatorPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controlViewModel = context.watch<SensorControlViewModel>();
    final isSimulated = controlViewModel.isSimulated;
    final sliderValue = controlViewModel.sliderValue.clamp(0.0, 20.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Modo simulado',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: const Text('Cambiar entre sensor real y simulador'),
              value: isSimulated,
              onChanged: controlViewModel.setSimulatedMode,
            ),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Lectura simulada',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isSimulated
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${sliderValue.toStringAsFixed(1)} m/s²',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isSimulated
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Slider(
              value: sliderValue,
              min: 0.0,
              max: 20.0,
              divisions: 40,
              label: '${sliderValue.toStringAsFixed(1)} m/s²',
              onChanged: isSimulated
                  ? controlViewModel.updateSliderValue
                  : null,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: isSimulated ? controlViewModel.simulateHardBrake : null,
              icon: const Icon(Icons.warning_amber_outlined),
              label: const Text('Simular frenazo'),
            ),
          ],
        ),
      ),
    );
  }
}
