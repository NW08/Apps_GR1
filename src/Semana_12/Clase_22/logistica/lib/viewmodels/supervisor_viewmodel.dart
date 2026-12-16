import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/repositories/braking_repository.dart';
import 'package:logistica/data/repositories/chat_repository.dart';
import 'package:logistica/data/repositories/position_repository.dart';
import 'package:logistica/data/repositories/route_repository.dart';
import 'package:logistica/models/braking_event.dart';
import 'package:logistica/models/chat_message.dart';
import 'package:logistica/models/geo_point.dart';
import 'package:logistica/models/route_estimate.dart';
import 'package:logistica/models/vehicle_position.dart';

class SupervisorViewModel extends ChangeNotifier {
  SupervisorViewModel({
    required this._brakingRepository,
    required this._chatRepository,
    required this._positionRepository,
    required this._routeRepository,
  });

  final BrakingRepository _brakingRepository;
  final ChatRepository _chatRepository;
  final PositionRepository _positionRepository;
  final RouteRepository _routeRepository;

  StreamSubscription<BrakingEvent>? _alertSubscription;
  StreamSubscription<ChatMessage>? _messageSubscription;
  StreamSubscription<VehiclePosition>? _positionSubscription;

  final List<BrakingEvent> _dangerousAlerts = <BrakingEvent>[];
  final List<ChatMessage> _chatMessages = <ChatMessage>[];
  BrakingEvent? _activeAlert;
  VehiclePosition? _vehiclePosition;
  RouteEstimate? _routeEstimate;
  bool _isLoadingRoute = false;
  bool _hasRouteError = false;
  int _routeRequestId = 0;
  bool _isMonitoring = false;
  bool _isDisposed = false;
  String? _errorMessage;

  BrakingEvent? get activeAlert => _activeAlert;
  List<BrakingEvent> get dangerousAlerts =>
      List<BrakingEvent>.unmodifiable(_dangerousAlerts);
  List<ChatMessage> get chatMessages =>
      List<ChatMessage>.unmodifiable(_chatMessages);
  VehiclePosition? get vehiclePosition => _vehiclePosition;
  RouteEstimate? get routeEstimate => _routeEstimate;
  bool get isLoadingRoute => _isLoadingRoute;
  bool get hasRouteError => _hasRouteError;
  GeoPoint get deliveryPoint => const GeoPoint(
    latitude: AppConstants.deliveryLatitude,
    longitude: AppConstants.deliveryLongitude,
  );
  bool get hasActiveAlert => _activeAlert != null;
  bool get isMonitoring => _isMonitoring;
  String? get errorMessage => _errorMessage;

  void startMonitoring() {
    if (_isDisposed || _isMonitoring) return;

    _isMonitoring = true;
    _errorMessage = null;
    _dangerousAlerts.clear();
    _chatMessages.clear();
    _activeAlert = null;
    _vehiclePosition = null;
    _routeEstimate = null;
    _isLoadingRoute = false;
    _hasRouteError = false;
    _routeRequestId++;

    _alertSubscription = _brakingRepository.watchDangerousAlerts().listen(
      (event) {
        if (_isDisposed || !_isMonitoring) return;
        _mergeAlert(event, prepend: true);
        _activeAlert = event;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object _) {
        if (_isDisposed || !_isMonitoring) return;
        _errorMessage = 'No se pudo conectar con las alertas en tiempo real.';
        notifyListeners();
      },
    );

    _messageSubscription = _chatRepository.watchMessages().listen(
      (message) {
        if (_isDisposed || !_isMonitoring) return;
        _mergeMessage(message);
        _chatMessages.sort(_compareMessages);
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object _) {
        if (_isDisposed || !_isMonitoring) return;
        _errorMessage = 'No se pudo conectar con el chat en tiempo real.';
        notifyListeners();
      },
    );

    _positionSubscription = _positionRepository.watchPositions().listen(
      (position) {
        if (_isDisposed || !_isMonitoring) return;
        _vehiclePosition = position;
        _errorMessage = null;
        notifyListeners();
        if (_routeEstimate == null && !_isLoadingRoute && !_hasRouteError) {
          unawaited(refreshRouteEstimate());
        }
      },
      onError: (Object _) {
        if (_isDisposed || !_isMonitoring) return;
        _errorMessage =
            'No se pudo conectar con la ubicación del vehículo en tiempo real.';
        notifyListeners();
      },
    );

    notifyListeners();
    unawaited(_loadInitialData());
  }

  Future<void> refreshRouteEstimate() async {
    if (_isDisposed) return;

    final position = _vehiclePosition;
    if (position == null) {
      _routeEstimate = null;
      _hasRouteError = false;
      _isLoadingRoute = false;
      notifyListeners();
      return;
    }

    final requestId = ++_routeRequestId;
    _isLoadingRoute = true;
    _hasRouteError = false;
    notifyListeners();

    try {
      final estimate = await _routeRepository.fetchRouteToDelivery(
        GeoPoint(latitude: position.latitude, longitude: position.longitude),
      );
      if (_isDisposed || requestId != _routeRequestId) return;
      _routeEstimate = estimate;
      _hasRouteError = false;
    } catch (_) {
      if (_isDisposed || requestId != _routeRequestId) return;
      _routeEstimate = null;
      _hasRouteError = true;
    } finally {
      if (!_isDisposed && requestId == _routeRequestId) {
        _isLoadingRoute = false;
        notifyListeners();
      }
    }
  }

  void dismissActiveAlert() {
    if (_isDisposed || _activeAlert == null) return;
    _activeAlert = null;
    notifyListeners();
  }

  void stopMonitoring({bool notify = true}) {
    final alertCancel = _alertSubscription?.cancel();
    _alertSubscription = null;
    if (alertCancel != null) {
      unawaited(_ignoreError(alertCancel));
    }

    final messageCancel = _messageSubscription?.cancel();
    _messageSubscription = null;
    if (messageCancel != null) {
      unawaited(_ignoreError(messageCancel));
    }

    final positionCancel = _positionSubscription?.cancel();
    _positionSubscription = null;
    if (positionCancel != null) {
      unawaited(_ignoreError(positionCancel));
    }

    final wasMonitoring = _isMonitoring;
    _isMonitoring = false;
    _isLoadingRoute = false;
    _routeRequestId++;

    if (notify && !_isDisposed && wasMonitoring) {
      notifyListeners();
    }
  }

  Future<void> _loadInitialData() async {
    var shouldFetchRoute = false;
    try {
      final alerts = await _brakingRepository.fetchDangerousAlerts();
      final messages = await _chatRepository.fetchMessages();
      final latestPosition = await _positionRepository.fetchLatestPosition();
      if (_isDisposed || !_isMonitoring) return;

      for (final alert in alerts) {
        _mergeAlert(alert, prepend: false);
      }
      _dangerousAlerts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (_activeAlert == null && _dangerousAlerts.isNotEmpty) {
        _activeAlert = _dangerousAlerts.first;
      }

      for (final message in messages) {
        _mergeMessage(message);
      }
      _chatMessages.sort(_compareMessages);

      if (latestPosition != null) {
        final current = _vehiclePosition;
        if (current == null ||
            latestPosition.recordedAt.isAfter(current.recordedAt)) {
          _vehiclePosition = latestPosition;
        }
        if (_routeEstimate == null && !_isLoadingRoute && !_hasRouteError) {
          shouldFetchRoute = true;
        }
      }

      _errorMessage = null;
    } catch (_) {
      if (_isDisposed || !_isMonitoring) return;
      _errorMessage = 'No se pudieron cargar los datos del seguimiento.';
    } finally {
      if (!_isDisposed && _isMonitoring) {
        notifyListeners();
        if (shouldFetchRoute) {
          unawaited(refreshRouteEstimate());
        }
      }
    }
  }

  void _mergeAlert(BrakingEvent event, {required bool prepend}) {
    final id = event.id;
    if (id != null && _dangerousAlerts.any((existing) => existing.id == id)) {
      return;
    }
    if (prepend) {
      _dangerousAlerts.insert(0, event);
    } else {
      _dangerousAlerts.add(event);
    }
  }

  void _mergeMessage(ChatMessage message) {
    final id = message.id;
    if (id != null && _chatMessages.any((existing) => existing.id == id)) {
      return;
    }
    _chatMessages.add(message);
  }

  int _compareMessages(ChatMessage a, ChatMessage b) {
    final byTimestamp = a.createdAt.compareTo(b.createdAt);
    if (byTimestamp != 0) return byTimestamp;
    return (a.id ?? '').compareTo(b.id ?? '');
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
