import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logistica/data/repositories/braking_repository.dart';
import 'package:logistica/data/repositories/chat_repository.dart';
import 'package:logistica/models/braking_event.dart';
import 'package:logistica/models/chat_message.dart';

class SupervisorViewModel extends ChangeNotifier {
  SupervisorViewModel({
    required this._brakingRepository,
    required this._chatRepository,
  });

  final BrakingRepository _brakingRepository;
  final ChatRepository _chatRepository;

  StreamSubscription<BrakingEvent>? _alertSubscription;
  StreamSubscription<ChatMessage>? _messageSubscription;

  final List<BrakingEvent> _dangerousAlerts = <BrakingEvent>[];
  final List<ChatMessage> _chatMessages = <ChatMessage>[];
  BrakingEvent? _activeAlert;
  bool _isMonitoring = false;
  bool _isDisposed = false;
  String? _errorMessage;

  BrakingEvent? get activeAlert => _activeAlert;
  List<BrakingEvent> get dangerousAlerts =>
      List<BrakingEvent>.unmodifiable(_dangerousAlerts);
  List<ChatMessage> get chatMessages =>
      List<ChatMessage>.unmodifiable(_chatMessages);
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
        _chatMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object _) {
        if (_isDisposed || !_isMonitoring) return;
        _errorMessage = 'No se pudo conectar con el chat en tiempo real.';
        notifyListeners();
      },
    );

    notifyListeners();
    unawaited(_loadInitialData());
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

    final wasMonitoring = _isMonitoring;
    _isMonitoring = false;

    if (notify && !_isDisposed && wasMonitoring) {
      notifyListeners();
    }
  }

  Future<void> _loadInitialData() async {
    try {
      final alerts = await _brakingRepository.fetchDangerousAlerts();
      final messages = await _chatRepository.fetchMessages();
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
      _chatMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      _errorMessage = null;
    } catch (_) {
      if (_isDisposed || !_isMonitoring) return;
      _errorMessage = 'No se pudieron cargar las alertas y el chat.';
    } finally {
      if (!_isDisposed && _isMonitoring) {
        notifyListeners();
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
