import 'package:equatable/equatable.dart';

class MessageEntity extends Equatable {
  final String id;
  final String groupId;
  final String senderId;
  final String text;
  final int timestamp;
  final String senderName; // Denormalized for easy display

  const MessageEntity({
    required this.id,
    required this.groupId,
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.senderName,
  });

  @override
  List<Object?> get props => [id, groupId, senderId, text, timestamp, senderName];
}
