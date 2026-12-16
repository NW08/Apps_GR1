import 'dart:async';

import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/data/sensors/simulated_accelerometer_source.dart';
import 'package:logistica/models/acceleration_reading.dart';

class SwitchableAccelerometerSource implements AccelerometerSource {
  SwitchableAccelerometerSource({
    required this._realSource,
    required this._simulatedSource,
    SensorSourceMode initialMode = SensorSourceMode.real,
    this.disposeRealSource = true,
  }) : _currentMode = initialMode;

  final AccelerometerSource _realSource;
  final SimulatedAccelerometerSource _simulatedSource;
  final bool disposeRealSource;

  final StreamController<AccelerationReading> _controller =
      StreamController<AccelerationReading>.broadcast();
  StreamSubscription<AccelerationReading>? _activeSubscription;
  SensorSourceMode _currentMode;
  bool _isRunning = false;
  bool _isDisposed = false;

  AccelerometerSource get _activeSource =>
      _currentMode == SensorSourceMode.simulated
      ? _simulatedSource
      : _realSource;

  @override
  Stream<AccelerationReading> get readings => _controller.stream;

  @override
  SensorSourceMode get currentMode => _currentMode;

  double get simulatedSliderValue => _simulatedSource.manualValue;

  void setMode(SensorSourceMode mode) {
    if (_isDisposed || _currentMode == mode) return;

    if (_isRunning) {
      _detachAndStopActiveSource();
    }

    _currentMode = mode;

    if (_isRunning) {
      _attachAndStartActiveSource();
    }

    if (!_controller.isClosed) {
      final reading = mode == SensorSourceMode.simulated
          ? _simulatedSource.currentReadingSnapshot()
          : AccelerationReading.zero(SensorSourceMode.real);
      _controller.add(reading);
    }
  }

  void setManualReading(double value) {
    if (_isDisposed) return;
    _simulatedSource.setManualReading(value);
  }

  void triggerHardBrake() {
    if (_isDisposed || _currentMode != SensorSourceMode.simulated) return;
    _simulatedSource.triggerHardBrake();
  }

  @override
  void start() {
    if (_isDisposed || _isRunning) return;
    _isRunning = true;
    _attachAndStartActiveSource();
  }

  @override
  void stop() {
    _isRunning = false;
    _detachAndStopActiveSource();
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    stop();
    if (disposeRealSource) {
      _realSource.dispose();
    }
    _simulatedSource.dispose();
    if (!_controller.isClosed) {
      unawaited(_ignoreError(_controller.close()));
    }
  }

  void _attachAndStartActiveSource() {
    final source = _activeSource;
    _activeSubscription = source.readings.listen(
      (reading) {
        if (!_isDisposed && !_controller.isClosed) {
          _controller.add(reading);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!_isDisposed && !_controller.isClosed) {
          _controller.addError(error, stackTrace);
        }
      },
    );
    source.start();
  }

  void _detachAndStopActiveSource() {
    final cancelFuture = _activeSubscription?.cancel();
    _activeSubscription = null;
    if (cancelFuture != null) {
      unawaited(_ignoreError(cancelFuture));
    }
    _activeSource.stop();
  }

  Future<void> _ignoreError(Future<void> future) async {
    try {
      await future;
    } catch (_) {}
  }
}
