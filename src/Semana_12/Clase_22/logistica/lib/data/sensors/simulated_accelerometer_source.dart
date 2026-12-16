import 'dart:async';
import 'dart:math' as math;

import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/models/acceleration_reading.dart';

class SimulatedAccelerometerSource implements AccelerometerSource {
  SimulatedAccelerometerSource({
    this.samplingPeriod = const Duration(milliseconds: 80),
    this.brakePeakMs2 = AppConstants.simulatedBrakePeakMs2,
    this.brakePulseTicks = 4,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration samplingPeriod;
  final double brakePeakMs2;
  final int brakePulseTicks;
  final DateTime Function() _now;

  final StreamController<AccelerationReading> _controller =
      StreamController<AccelerationReading>.broadcast();

  Timer? _timer;
  double _manualValue = 0.0;
  int _remainingBrakeTicks = 0;
  DateTime? _lastEmittedTimestamp;
  bool _isDisposed = false;

  @override
  Stream<AccelerationReading> get readings => _controller.stream;

  @override
  SensorSourceMode get currentMode => SensorSourceMode.simulated;

  double get manualValue => _manualValue;

  AccelerationReading currentReadingSnapshot() {
    return _buildReading(
      _manualValue,
      timestamp: _nextTimestamp(),
    );
  }

  void setManualReading(double value) {
    if (_isDisposed) return;
    _manualValue = value.clamp(0.0, 20.0).toDouble();
    if (_timer != null && _remainingBrakeTicks == 0) {
      _emit(_manualValue);
    }
  }

  void triggerHardBrake() {
    if (_isDisposed || _timer == null) return;
    _remainingBrakeTicks = brakePulseTicks;
    final peak = math.max(_manualValue, brakePeakMs2);
    _emit(peak);
  }

  @override
  void start() {
    if (_isDisposed || _timer != null) return;
    _timer = Timer.periodic(samplingPeriod, (_) {
      if (_isDisposed || _controller.isClosed) return;
      if (_remainingBrakeTicks > 0) {
        _remainingBrakeTicks--;
        final peak = math.max(_manualValue, brakePeakMs2);
        _emit(peak, fromTimerTick: true);
      } else {
        _emit(_manualValue, fromTimerTick: true);
      }
    });
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
    _remainingBrakeTicks = 0;
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    stop();
    if (!_controller.isClosed) {
      unawaited(_ignoreError(_controller.close()));
    }
  }

  void _emit(double magnitude, {bool fromTimerTick = false}) {
    if (_isDisposed || _controller.isClosed) return;
    _controller.add(
      _buildReading(
        magnitude,
        timestamp: _nextTimestamp(fromTimerTick: fromTimerTick),
      ),
    );
  }

  AccelerationReading _buildReading(
    double magnitude, {
    required DateTime timestamp,
  }) {
    final safeMagnitude = magnitude.abs();
    final longitudinalY = safeMagnitude == 0.0 ? 0.0 : -safeMagnitude;
    return AccelerationReading(
      x: 0.0,
      y: longitudinalY,
      z: 0.0,
      magnitude: safeMagnitude,
      timestamp: timestamp,
      source: SensorSourceMode.simulated,
    );
  }

  // Garantiza marcas de tiempo monotónicas alineadas al período de muestreo.
  DateTime _nextTimestamp({bool fromTimerTick = false}) {
    final current = _now();
    final previous = _lastEmittedTimestamp;
    if (fromTimerTick && previous != null) {
      final minimumNext = previous.add(samplingPeriod);
      if (current.isBefore(minimumNext)) {
        _lastEmittedTimestamp = minimumNext;
        return minimumNext;
      }
    }
    if (previous != null && current.isBefore(previous)) {
      _lastEmittedTimestamp = previous;
      return previous;
    }
    _lastEmittedTimestamp = current;
    return current;
  }

  Future<void> _ignoreError(Future<void> future) async {
    try {
      await future;
    } catch (_) {}
  }
}
