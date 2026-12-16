import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logistica/data/repositories/braking_repository.dart';
import 'package:logistica/data/sensors/accelerometer_source.dart';
import 'package:logistica/domain/braking_detector.dart';
import 'package:logistica/models/acceleration_reading.dart';
import 'package:logistica/models/braking_event.dart';

class DriverViewModel extends ChangeNotifier {
  DriverViewModel({
    required AccelerometerSource accelerometerSource,
    required this._brakingRepository,
    BrakingDetector? brakingDetector,
  }) : _accelerometerSource = accelerometerSource,
       _brakingDetector = brakingDetector ?? BrakingDetector(),
       _currentReading = AccelerationReading.zero(
         accelerometerSource.currentMode,
       );

  final AccelerometerSource _accelerometerSource;
  final BrakingRepository _brakingRepository;
  final BrakingDetector _brakingDetector;

  StreamSubscription<AccelerationReading>? _readingSubscription;
  AccelerationReading _currentReading;
  final List<BrakingEvent> _recordedEvents = <BrakingEvent>[];
  bool _isMonitoring = false;
  bool _isDisposed = false;
  int _pendingSaves = 0;
  String? _sensorError;
  String? _saveError;

  AccelerationReading get currentReading => _currentReading;
  SensorSourceMode get sourceMode => _currentReading.source;
  bool get isMonitoring => _isMonitoring;
  String? get sensorError => _sensorError;
  BrakingEvent? get lastRecordedEvent =>
      _recordedEvents.isEmpty ? null : _recordedEvents.last;
  List<BrakingEvent> get recordedEvents =>
      List<BrakingEvent>.unmodifiable(_recordedEvents);
  bool get isSavingEvent => _pendingSaves > 0;
  String? get saveError => _saveError;

  void startMonitoring() {
    if (_isDisposed || _isMonitoring) return;

    _isMonitoring = true;
    _sensorError = null;
    _saveError = null;
    _currentReading = AccelerationReading.zero(
      _accelerometerSource.currentMode,
    );

    _readingSubscription = _accelerometerSource.readings.listen(
      (reading) {
        if (_isDisposed) return;
        _currentReading = reading;
        _sensorError = null;
        final detection = _brakingDetector.processReading(reading);
        notifyListeners();
        if (detection != null) {
          unawaited(_persistDetection(detection));
        }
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
    _brakingDetector.reset();

    if (notify && !_isDisposed && wasMonitoring) {
      notifyListeners();
    }
  }

  Future<void> _persistDetection(BrakingDetection detection) async {
    _pendingSaves++;
    _saveError = null;
    notifyListeners();

    try {
      final isDangerous = detection.isDangerousDriving;
      final saved = await _brakingRepository.recordBrakingEvent(
        magnitude: detection.peakMagnitude,
        source: detection.source,
        isDangerousAlert: isDangerous,
        notifiedSupervisor: isDangerous,
        detectedAt: detection.detectedAt,
      );
      if (_isDisposed) return;
      _recordedEvents.add(saved);
      _saveError = null;
    } catch (_) {
      if (_isDisposed) return;
      _saveError = 'No se pudo guardar el frenazo en el servidor.';
    } finally {
      _pendingSaves = _pendingSaves > 0 ? _pendingSaves - 1 : 0;
      if (!_isDisposed) {
        notifyListeners();
      }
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
