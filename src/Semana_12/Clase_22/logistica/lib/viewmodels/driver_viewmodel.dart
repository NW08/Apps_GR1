import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/models/acceleration_reading.dart';

class DriverViewModel extends ChangeNotifier {
  DriverViewModel({required AccelerometerSource accelerometerSource})
    : _accelerometerSource = accelerometerSource,
      _currentReading = AccelerationReading.zero(
        accelerometerSource.currentMode,
      );

  final AccelerometerSource _accelerometerSource;
  StreamSubscription<AccelerationReading>? _readingSubscription;
  AccelerationReading _currentReading;
  bool _isMonitoring = false;
  bool _isDisposed = false;
  String? _sensorError;

  AccelerationReading get currentReading => _currentReading;
  SensorSourceMode get sourceMode => _currentReading.source;
  bool get isMonitoring => _isMonitoring;
  String? get sensorError => _sensorError;

  void startMonitoring() {
    if (_isDisposed || _isMonitoring) return;

    _isMonitoring = true;
    _sensorError = null;
    _currentReading = AccelerationReading.zero(
      _accelerometerSource.currentMode,
    );

    _readingSubscription = _accelerometerSource.readings.listen(
      (reading) {
        if (_isDisposed) return;
        _currentReading = reading;
        _sensorError = null;
        notifyListeners();
      },
      onError: (Object _) {
        if (_isDisposed) return;
        _sensorError = 'No se pudo leer el acelerómetro del dispositivo.';
        notifyListeners();
      },
    );

    _accelerometerSource.start();
    notifyListeners();
  }

  void stopMonitoring({bool notify = true}) {
    final cancelFuture = _readingSubscription?.cancel();
    _readingSubscription = null;
    if (cancelFuture != null) {
      unawaited(_ignoreError(cancelFuture));
    }

    final wasMonitoring = _isMonitoring;
    _isMonitoring = false;
    _accelerometerSource.stop();

    if (notify && !_isDisposed && wasMonitoring) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    stopMonitoring(notify: false);
    super.dispose();
  }

  Future<void> _ignoreError(Future<void> future) async {
    try {
      await future;
    } catch (_) {}
  }
}
