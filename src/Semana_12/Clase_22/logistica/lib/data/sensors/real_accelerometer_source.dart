import 'dart:async';
import 'dart:math' as math;

import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/models/acceleration_reading.dart';
import 'package:sensors_plus/sensors_plus.dart';

class RealAccelerometerSource implements AccelerometerSource {
  RealAccelerometerSource({
    this.samplingPeriod = const Duration(milliseconds: 50),
    this.streamFactory,
  });

  final Duration samplingPeriod;
  final Stream<UserAccelerometerEvent> Function(Duration samplingPeriod)?
  streamFactory;

  final StreamController<AccelerationReading> _controller =
      StreamController<AccelerationReading>.broadcast();
  StreamSubscription<UserAccelerometerEvent>? _subscription;
  bool _isDisposed = false;

  @override
  Stream<AccelerationReading> get readings => _controller.stream;

  @override
  SensorSourceMode get currentMode => SensorSourceMode.real;

  @override
  void start() {
    if (_isDisposed || _subscription != null) return;

    try {
      final stream = streamFactory != null
          ? streamFactory!(samplingPeriod)
          : userAccelerometerEventStream(samplingPeriod: samplingPeriod);

      _subscription = stream.listen(
        (event) {
          if (_isDisposed || _controller.isClosed) return;
          final magnitude = math.sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          _controller.add(
            AccelerationReading(
              x: event.x,
              y: event.y,
              z: event.z,
              magnitude: magnitude,
              timestamp: DateTime.now(),
              source: SensorSourceMode.real,
            ),
          );
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!_isDisposed && !_controller.isClosed) {
            _controller.addError(error, stackTrace);
          }
        },
        onDone: () {
          _subscription = null;
        },
      );
    } catch (error, stackTrace) {
      if (!_isDisposed && !_controller.isClosed) {
        _controller.addError(error, stackTrace);
      }
    }
  }

  @override
  void stop() {
    final cancelFuture = _subscription?.cancel();
    _subscription = null;
    if (cancelFuture != null) {
      unawaited(_ignoreError(cancelFuture));
    }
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

  Future<void> _ignoreError(Future<void> future) async {
    try {
      await future;
    } catch (_) {}
  }
}
