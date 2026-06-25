import 'package:firebase_database/firebase_database.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/entities/message_entity.dart';
import '../models/message_model.dart';
import '../../core/core.dart';

class ChatRepositoryImpl implements ChatRepository {
  final FirebaseDatabase _db;

  ChatRepositoryImpl(this._db);

  @override
  Future<void> sendMessage(String groupId, String senderId, String senderName, String text) async {
    try {
      final ref = _db.ref('group_messages/$groupId').push();
      final msg = MessageModel(
        id: ref.key!,
        groupId: groupId,
        senderId: senderId,
        text: text,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        senderName: senderName,
      );
      await ref.set(msg.toMap());
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Stream<List<MessageEntity>> getGroupMessages(String groupId) {
    final ref = _db.ref('group_messages/$groupId');
    // Limit to last 50 for performance
    return ref.limitToLast(50).onValue.map((event) {
      final snapshot = event.snapshot;
      if (!snapshot.exists || snapshot.value == null) return [];
      
      final Map<dynamic, dynamic> data = snapshot.value as Map<dynamic, dynamic>; // Flexible cast
      final List<MessageEntity> messages = [];
      
      data.forEach((key, value) {
        final map = Map<String, dynamic>.from(value as Map);
        messages.add(MessageModel.fromMap(map, key as String));
      });
      
      // Sort by timestamp
      messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return messages;
    });
  }
}
