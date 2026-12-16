import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logistica/data/repositories/chat_repository.dart';
import 'package:logistica/models/app_role.dart';
import 'package:logistica/models/chat_message.dart';

class ChatViewModel extends ChangeNotifier {
  ChatViewModel({required this._chatRepository});

  final ChatRepository _chatRepository;

  StreamSubscription<ChatMessage>? _messageSubscription;
  final List<ChatMessage> _messages = <ChatMessage>[];
  int _listenGeneration = 0;
  bool _isLoading = false;
  bool _isSending = false;
  bool _isListening = false;
  bool _isDisposed = false;
  String? _errorMessage;

  List<ChatMessage> get messages => List<ChatMessage>.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  bool get isListening => _isListening;
  String? get errorMessage => _errorMessage;

  void startListening() {
    if (_isDisposed || _isListening) return;

    final generation = ++_listenGeneration;
    _isListening = true;
    _isLoading = true;
    _errorMessage = null;
    _messages.clear();

    _messageSubscription = _chatRepository.watchMessages().listen(
      (message) {
        if (_isDisposed || !_isListening || generation != _listenGeneration) {
          return;
        }
        _upsertMessage(message);
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object _) {
        if (_isDisposed || !_isListening || generation != _listenGeneration) {
          return;
        }
        _errorMessage = 'No se pudo conectar con el chat en tiempo real.';
        notifyListeners();
      },
    );

    notifyListeners();
    unawaited(_loadInitialMessages(generation));
  }

  Future<bool> sendMessage({
    required AppRole senderRole,
    required String text,
  }) async {
    if (_isDisposed) return false;

    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return false;
    }

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = await _chatRepository.sendMessage(
        senderRole: senderRole,
        content: trimmed,
      );
      if (_isDisposed) return false;
      _upsertMessage(saved);
      _errorMessage = null;
      return true;
    } catch (_) {
      if (_isDisposed) return false;
      _errorMessage = 'No se pudo enviar el mensaje.';
      return false;
    } finally {
      if (!_isDisposed) {
        _isSending = false;
        notifyListeners();
      }
    }
  }

  void stopListening({bool notify = true}) {
    _listenGeneration++;
    final cancelFuture = _messageSubscription?.cancel();
    _messageSubscription = null;
    if (cancelFuture != null) {
      unawaited(_ignoreError(cancelFuture));
    }

    final wasListening = _isListening;
    _isListening = false;
    _isLoading = false;

    if (notify && !_isDisposed && wasListening) {
      notifyListeners();
    }
  }

  Future<void> _loadInitialMessages(int generation) async {
    try {
      final fetched = await _chatRepository.fetchMessages();
      if (_isDisposed || !_isListening || generation != _listenGeneration) {
        return;
      }
      for (final message in fetched) {
        _upsertMessage(message);
      }
      _errorMessage = null;
    } catch (_) {
      if (_isDisposed || !_isListening || generation != _listenGeneration) {
        return;
      }
      _errorMessage = 'No se pudieron cargar los mensajes del chat.';
    } finally {
      if (!_isDisposed && _isListening && generation == _listenGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void _upsertMessage(ChatMessage message) {
    final id = message.id;
    if (id != null) {
      final existingIndex = _messages.indexWhere((item) => item.id == id);
      if (existingIndex != -1) {
        _messages[existingIndex] = message;
        _messages.sort(_compareMessages);
        return;
      }
    }
    _messages.add(message);
    _messages.sort(_compareMessages);
  }

  int _compareMessages(ChatMessage a, ChatMessage b) {
    final byTimestamp = a.createdAt.compareTo(b.createdAt);
    if (byTimestamp != 0) return byTimestamp;
    return (a.id ?? '').compareTo(b.id ?? '');
  }

  @override
  void dispose() {
    _isDisposed = true;
    stopListening(notify: false);
    super.dispose();
  }

  Future<void> _ignoreError(Future<void> future) async {
    try {
      await future;
    } catch (_) {}
  }
}
