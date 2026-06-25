import '../../core/core.dart';
import '../entities/user_entity.dart';
import '../entities/friend_request_entity.dart';

abstract class FriendRepository {
  Future<List<UserEntity>> searchUsers(String query);
  Future<void> sendFriendRequest(String currentUserId, String friendId);
  Future<void> acceptFriendRequest(FriendRequestEntity request);
  Future<List<FriendRequestEntity>> getPendingRequests(String currentUserId);
  Future<List<UserEntity>> getFriends(String currentUserId);
  Future<UserEntity?> getUserById(String uid);
}
