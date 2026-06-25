import 'package:equatable/equatable.dart';

class FriendRequestEntity extends Equatable {
  final String id;
  final String userId;
  final String friendId;
  final String status; // pending, accepted
  final int createdAt;

  const FriendRequestEntity({
    required this.id,
    required this.userId,
    required this.friendId,
    required this.status,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, userId, friendId, status, createdAt];
}
