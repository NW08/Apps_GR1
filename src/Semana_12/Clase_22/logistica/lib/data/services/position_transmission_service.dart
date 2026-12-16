import 'dart:async';

import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/repositories/position_repository.dart';
import 'package:logistica/models/vehicle_position.dart';

abstract class PositionTransmissionService {
  bool get isSendingPositions;
  void startSendingPositions();
  void stopSendingPositions();
}

class LocalPositionTransmissionService implements PositionTransmissionService {
  bool _isSendingPositions = false;

  @override
  bool get isSendingPositions => _isSendingPositions;

  @override
  void startSendingPositions() {
    _isSendingPositions = true;
  }

  @override
  void stopSendingPositions() {
    _isSendingPositions = false;
  }
}

class PeriodicPositionTransmissionService
    implements PositionTransmissionService {
  PeriodicPositionTransmissionService({
    required this._positionRepository,
    this.interval = AppConstants.positionUpdateInterval,
  });

  final PositionRepository _positionRepository;
  final Duration interval;

  final StreamController<VehiclePosition> _sentPositionsController =
      StreamController<VehiclePosition>.broadcast();
  Timer? _timer;
  VehiclePosition? _lastSentPosition;
  bool _isSendingPositions = false;
  bool _isDisposed = false;
  bool _isSendingTick = false;

  @override
  bool get isSendingPositions => _isSendingPositions;

  Stream<VehiclePosition> get sentPositions => _sentPositionsController.stream;

  VehiclePosition? get lastSentPosition => _lastSentPosition;

  @override
  void startSendingPositions() {
    if (_isDisposed || _isSendingPositions) return;

    _isSendingPositions = true;
    // Ejecuta un primer envío inmediato para solicitar permiso y registrar el punto inicial.
    unawaited(_sendTick());
    _timer = Timer.periodic(interval, (_) {
      unawaited(_sendTick());
    });
  }

  @override
  void stopSendingPositions() {
    _isSendingPositions = false;
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    stopSendingPositions();
    if (!_sentPositionsController.isClosed) {
      unawaited(_ignoreError(_sentPositionsController.close()));
    }
  }

  Future<void> _sendTick() async {
    if (_isDisposed || !_isSendingPositions || _isSendingTick) return;

    _isSendingTick = true;
    try {
      final saved = await _positionRepository.sendCurrentPositionIfPermitted();
      if (_isDisposed || !_isSendingPositions || saved == null) return;
      _lastSentPosition = saved;
      if (!_sentPositionsController.isClosed) {
        _sentPositionsController.add(saved);
      }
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
