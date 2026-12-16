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
