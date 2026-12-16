import 'dart:async';

import 'package:logistica/models/app_role.dart';
import 'package:logistica/models/chat_message.dart';
import 'package:logistica/viewmodels/chat_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.currentRole});

  final AppRole currentRole;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  ChatViewModel? _chatViewModel;
  int _lastMessageCount = 0;
  double _lastBottomInset = 0;

  @override
  void initState() {
    super.initState();
    // Inicia la suscripción tras el primer frame para no notificar durante build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _chatViewModel?.startListening();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatViewModel = context.read<ChatViewModel>();
  }

  @override
  void dispose() {
    if (_chatViewModel?.isListening ?? false) {
      _chatViewModel?.stopListening(notify: false);
    }
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    final viewModel = _chatViewModel;
    if (viewModel == null || viewModel.isSending) return;

    final sent = await viewModel.sendMessage(
      senderRole: widget.currentRole,
      text: _textController.text,
    );
    if (!mounted) return;
    if (sent) {
      _textController.clear();
    }
  }

  void _scheduleScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (maxExtent > 0) {
        unawaited(
          _scrollController.animateTo(
            maxExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  bool _isOwnMessage(ChatMessage message) {
    return switch (widget.currentRole) {
      AppRole.driver => message.senderRole == ChatSenderRole.driver,
      AppRole.supervisor => message.senderRole == ChatSenderRole.supervisor,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final viewModel = context.watch<ChatViewModel>();
    final messages = viewModel.messages;
    final errorMessage = viewModel.errorMessage;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    if (messages.length != _lastMessageCount) {
      final shouldScroll = messages.length > _lastMessageCount;
      _lastMessageCount = messages.length;
      if (shouldScroll) {
        _scheduleScrollToBottom();
      }
    }

    if (bottomInset > _lastBottomInset && messages.isNotEmpty) {
      _scheduleScrollToBottom();
    }
    _lastBottomInset = bottomInset;

    return Scaffold(
      appBar: AppBar(title: Text('Chat — ${widget.currentRole.label}')),
      body: Column(
        children: [
          if (errorMessage != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: colorScheme.errorContainer,
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 18,
                    color: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorMessage,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: viewModel.isLoading && messages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No hay mensajes todavía.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == messages.length - 1 ? 0 : 10,
                        ),
                        child: message.senderRole == ChatSenderRole.system
                            ? _SystemMessageBubble(
                                key: const Key('system-chat-message'),
                                message: message,
                              )
                            : _HumanMessageBubble(
                                message: message,
                                isMine: _isOwnMessage(message),
                              ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('chat-message-input'),
                      controller: _textController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => unawaited(_handleSend()),
                      decoration: const InputDecoration(
                        hintText: 'Escribe un mensaje...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    key: const Key('chat-send-button'),
                    onPressed: viewModel.isSending
                        ? null
                        : () => unawaited(_handleSend()),
                    icon: const Icon(Icons.send),
                    label: const Text('Enviar'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SystemMessageBubble extends StatelessWidget {
  const _SystemMessageBubble({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  message.senderRole.label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _formatMessageTime(message.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onErrorContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message.content,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onErrorContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _HumanMessageBubble extends StatelessWidget {
  const _HumanMessageBubble({required this.message, required this.isMine});

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final backgroundColor = isMine
        ? colorScheme.primaryContainer
        : colorScheme.surfaceContainerHighest;
    final foregroundColor = isMine
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;
    final metaColor = isMine
        ? colorScheme.onPrimaryContainer.withValues(alpha: 0.8)
        : colorScheme.onSurfaceVariant;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      message.senderRole.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: metaColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatMessageTime(message.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: metaColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                message.content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: foregroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatMessageTime(DateTime timestamp) {
  final local = timestamp.toLocal();
  final hours = local.hour.toString().padLeft(2, '0');
  final minutes = local.minute.toString().padLeft(2, '0');
  return '$hours:$minutes';
}
