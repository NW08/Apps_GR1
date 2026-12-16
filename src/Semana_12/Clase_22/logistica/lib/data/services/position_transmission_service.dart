import 'dart:async';

import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/repositories/position_repository.dart';
import 'package:logistica/models/location_access_status.dart';

abstract class PositionTransmissionService {
  bool get isSendingPositions;
  LocationAccessStatus get locationAccessStatus;
  Stream<LocationAccessStatus> get locationStatusStream;
  void startSendingPositions();
  void stopSendingPositions();
  Future<void> retryLocationAccess();
}

class LocalPositionTransmissionService implements PositionTransmissionService {
  bool _isSendingPositions = false;

  @override
  bool get isSendingPositions => _isSendingPositions;

  @override
  LocationAccessStatus get locationAccessStatus => LocationAccessStatus.unknown;

  @override
  Stream<LocationAccessStatus> get locationStatusStream =>
      const Stream<LocationAccessStatus>.empty();

  @override
  void startSendingPositions() {
    _isSendingPositions = true;
  }

  @override
  void stopSendingPositions() {
    _isSendingPositions = false;
  }

  @override
  Future<void> retryLocationAccess() async {}
}

class PeriodicPositionTransmissionService
    implements PositionTransmissionService {
  PeriodicPositionTransmissionService({
    required this._positionRepository,
    this.interval = AppConstants.positionUpdateInterval,
  });

  final PositionRepository _positionRepository;
  final Duration interval;

  final StreamController<LocationAccessStatus> _statusController =
      StreamController<LocationAccessStatus>.broadcast();
  Timer? _timer;
  LocationAccessStatus _locationAccessStatus = LocationAccessStatus.unknown;
  bool _isSendingPositions = false;
  bool _isDisposed = false;
  bool _isSendingTick = false;

  @override
  bool get isSendingPositions => _isSendingPositions;

  @override
  LocationAccessStatus get locationAccessStatus => _locationAccessStatus;

  @override
  Stream<LocationAccessStatus> get locationStatusStream =>
      _statusController.stream;

  @override
  void startSendingPositions() {
    if (_isDisposed || _isSendingPositions) return;

    _isSendingPositions = true;
    // Ejecuta un primer envío inmediato para solicitar permiso y registrar el punto inicial.
    unawaited(_sendTick());
    _timer = Timer.periodic(interval, (_) {
      // Evita reabrir el diálogo de permiso cada 15 s si ya fue denegado.
      if (_locationAccessStatus == LocationAccessStatus.denied ||
          _locationAccessStatus == LocationAccessStatus.deniedForever) {
        return;
      }
      unawaited(_sendTick());
    });
  }

  @override
  void stopSendingPositions() {
    _isSendingPositions = false;
    _timer?.cancel();
    _timer = null;
    _updateLocationStatus(LocationAccessStatus.unknown);
  }

  @override
  Future<void> retryLocationAccess() async {
    if (_isDisposed || !_isSendingPositions) return;
    await _sendTick();
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    stopSendingPositions();
    if (!_statusController.isClosed) {
      unawaited(_ignoreError(_statusController.close()));
    }
  }

  void _updateLocationStatus(LocationAccessStatus status) {
    if (_locationAccessStatus == status) return;
    _locationAccessStatus = status;
    if (!_isDisposed && !_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  Future<void> _sendTick() async {
    if (_isDisposed || !_isSendingPositions || _isSendingTick) return;

    _isSendingTick = true;
    try {
      final result = await _positionRepository.sendCurrentPositionWithStatus();
      if (_isDisposed || !_isSendingPositions) return;
      _updateLocationStatus(result.status);
    } catch (_) {
      // Mantiene activo el temporizador ante errores temporales de red o GPS.
    } finally {
      _isSendingTick = false;
    }
  }

  Future<void> _ignoreError(Future<void> future) async {
    try {
      await future;
    } catch (_) {}
  }
}
