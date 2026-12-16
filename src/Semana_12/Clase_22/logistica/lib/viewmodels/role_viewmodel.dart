import 'package:flutter/foundation.dart';
import 'package:logistica/data/services/position_transmission_service.dart';
import 'package:logistica/models/app_role.dart';

class RoleViewModel extends ChangeNotifier {
  RoleViewModel({
    PositionTransmissionService? positionTransmissionService,
  }) : _positionTransmissionService =
           positionTransmissionService ?? LocalPositionTransmissionService();

  final PositionTransmissionService _positionTransmissionService;
  AppRole? _selectedRole;

  AppRole? get selectedRole => _selectedRole;
  bool get isSendingPositions =>
      _positionTransmissionService.isSendingPositions;

  void selectRole(AppRole role) {
    _selectedRole = role;
    if (role == AppRole.driver) {
      _positionTransmissionService.startSendingPositions();
    } else {
      _positionTransmissionService.stopSendingPositions();
    }
    notifyListeners();
  }

  void exitRole() {
    final wasSending = _positionTransmissionService.isSendingPositions;
    final hadRole = _selectedRole != null;
    _positionTransmissionService.stopSendingPositions();
    _selectedRole = null;
    if (hadRole ||
        wasSending != _positionTransmissionService.isSendingPositions) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _positionTransmissionService.stopSendingPositions();
    super.dispose();
  }
}
