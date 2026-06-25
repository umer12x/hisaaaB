import '../entities/message_entity.dart';

abstract class ChatRepository {
  Future<void> sendMessage(String groupId, String senderId, String senderName, String text);
  Stream<List<MessageEntity>> getGroupMessages(String groupId);
}
