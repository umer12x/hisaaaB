import '../entities/group_entity.dart';
import '../entities/user_entity.dart';

abstract class GroupRepository {
  Future<void> createGroup(
    String groupName,
    String currentUserId, {
    String? image,
  });
  Future<List<GroupEntity>> getUserGroups(String userId);
  Future<void> addMember(String groupId, String userId);
  Future<void> removeMember(String groupId, String userId);
  Future<void> deleteGroup(String groupId);
  Future<List<UserEntity>> getGroupMembers(String groupId);
}
