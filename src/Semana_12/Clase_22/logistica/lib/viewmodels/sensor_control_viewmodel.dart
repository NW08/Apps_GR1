import 'package:flutter/foundation.dart';
import 'package:logistica/data/sensors/switchable_accelerometer_source.dart';
import 'package:logistica/models/acceleration_reading.dart';

class SensorControlViewModel extends ChangeNotifier {
  SensorControlViewModel({
    required SwitchableAccelerometerSource switchableSource,
  }) : _source = switchableSource;

  final SwitchableAccelerometerSource _source;

  bool get isSimulated => _source.currentMode == SensorSourceMode.simulated;
  double get sliderValue => _source.simulatedSliderValue;

  void setSimulatedMode(bool enabled) {
    final targetMode = enabled
        ? SensorSourceMode.simulated
        : SensorSourceMode.real;
    if (_source.currentMode == targetMode) return;
    _source.setMode(targetMode);
    notifyListeners();
  }

  void updateSliderValue(double value) {
    _source.setManualReading(value);
    notifyListeners();
  }

  void simulateHardBrake() {
    _source.triggerHardBrake();
  }
}
