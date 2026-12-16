import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logistica/data/services/position_transmission_service.dart';
import 'package:logistica/models/app_role.dart';
import 'package:logistica/models/location_access_status.dart';

class RoleViewModel extends ChangeNotifier {
  RoleViewModel({
    PositionTransmissionService? positionTransmissionService,
  }) : _positionTransmissionService =
           positionTransmissionService ?? LocalPositionTransmissionService() {
    _locationStatusSubscription = _positionTransmissionService
        .locationStatusStream
        .listen((_) {
          if (_isDisposed) return;
          notifyListeners();
        });
  }

  final PositionTransmissionService _positionTransmissionService;
  StreamSubscription<LocationAccessStatus>? _locationStatusSubscription;
  AppRole? _selectedRole;
  bool _isDisposed = false;

  AppRole? get selectedRole => _selectedRole;
  bool get isSendingPositions =>
      _positionTransmissionService.isSendingPositions;
  LocationAccessStatus get locationAccessStatus =>
      _positionTransmissionService.locationAccessStatus;

  String? get locationPermissionMessage {
    switch (locationAccessStatus) {
      case LocationAccessStatus.denied:
        return 'Permiso de ubicación denegado. Se necesita para enviar la posición del vehículo al supervisor en el mapa y registrar el lugar de los frenazos.';
      case LocationAccessStatus.deniedForever:
        return 'Permiso de ubicación bloqueado permanentemente. Habilítalo en los ajustes del dispositivo para enviar la posición del vehículo al supervisor en el mapa.';
      case LocationAccessStatus.serviceDisabled:
        return 'El servicio de ubicación (GPS) está desactivado. Actívalo para compartir la posición del vehículo con el supervisor en el mapa.';
      case LocationAccessStatus.unknown:
      case LocationAccessStatus.granted:
        return null;
    }
  }

  void selectRole(AppRole role) {
    _selectedRole = role;
    if (role == AppRole.driver) {
      _positionTransmissionService.startSendingPositions();
    } else {
      _positionTransmissionService.stopSendingPositions();
    }
    notifyListeners();
  }

  Future<void> retryLocationPermission() {
    return _positionTransmissionService.retryLocationAccess();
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
    _isDisposed = true;
    final cancelFuture = _locationStatusSubscription?.cancel();
    _locationStatusSubscription = null;
    if (cancelFuture != null) {
      unawaited(_ignoreError(cancelFuture));
    }
    _positionTransmissionService.stopSendingPositions();
    super.dispose();
  }

  Future<void> _ignoreError(Future<void> future) async {
    try {
      await future;
    } catch (_) {}
  }
}
