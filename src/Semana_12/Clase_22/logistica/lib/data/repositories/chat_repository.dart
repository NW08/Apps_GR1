import 'package:logistica/core/app_constants.dart';
import 'package:logistica/data/services/chat_message_service.dart';
import 'package:logistica/models/chat_message.dart';

class ChatRepository {
  ChatRepository({
    required this._chatMessageService,
    this.tripId = AppConstants.defaultTripId,
  });

  final ChatMessageService _chatMessageService;
  final String tripId;

  Future<List<ChatMessage>> fetchMessages() {
    return _chatMessageService.fetchMessages(tripId: tripId);
  }

  Stream<ChatMessage> watchMessages() {
    return _chatMessageService.watchMessages(tripId: tripId);
  }

  Future<ChatMessage> postSystemAlert(String content, {DateTime? createdAt}) {
    final message = ChatMessage(
      tripId: tripId,
      senderRole: ChatSenderRole.system,
      content: content,
      createdAt: createdAt ?? DateTime.now(),
    );
    return _chatMessageService.saveMessage(message);
  }
}
