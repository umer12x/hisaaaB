import 'package:firebase_database/firebase_database.dart';
import '../../domain/repositories/friend_repository.dart';
import '../../domain/entities/user_entity.dart';
import '../models/user_model.dart';
import '../models/friend_request_model.dart';
import '../../domain/entities/friend_request_entity.dart';
import '../../core/core.dart';

class FriendRepositoryImpl implements FriendRepository {
  final FirebaseDatabase _db;

  FriendRepositoryImpl(this._db);

  @override
  Future<List<UserEntity>> searchUsers(String query) async {
    // In Realtime DB, full text search is limited. We'll fetch all users and filter locally for this scope
    // OR use startAt/endAt if indexed by username.
    // For simplicity/demo: fetch all (not scalable but works for lab).
    try {
      final ref = _db.ref('users');
      final snapshot = await ref.get();
      if (!snapshot.exists) return [];

      final List<UserEntity> results = [];
      final data = Map<String, dynamic>.from(snapshot.value as Map);
      
      data.forEach((key, value) {
        final user = UserModel.fromMap(Map<String, dynamic>.from(value), key);
        if (user.username.toLowerCase().contains(query.toLowerCase()) || 
            user.email.toLowerCase().contains(query.toLowerCase())) {
          results.add(user);
        }
      });
      return results;
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> sendFriendRequest(String currentUserId, String friendId) async {
    try {
      final ref = _db.ref('friend_collections').push(); // Auto ID
      final req = {
        'id': ref.key,
        'userId': currentUserId,
        'friendId': friendId,
        'status': 'pending',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      };
      await ref.set(req);
      
      // Notify friend (Optional: Add to notifications node)
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }



  @override
  Future<List<FriendRequestEntity>> getPendingRequests(String currentUserId) async {
    try {
      print("[DEBUG] getPendingRequests for $currentUserId");
      final ref = _db.ref('friend_collections');
      final snapshot = await ref.orderByChild('friendId').equalTo(currentUserId).get();
      
      if (!snapshot.exists) {
        print("[DEBUG] No pending requests found (snapshot not exist)");
        return [];
      }
      
      final List<FriendRequestEntity> requests = [];
      // Safe cast for Firebase Map
      final data = Map<dynamic, dynamic>.from(snapshot.value as Map);
      
      data.forEach((key, value) {
        final map = Map<String, dynamic>.from(value as Map);
        // Explicitly set ID if missing in map but present in key (though model usually has it)
        // map['id'] = key; 
        print("[DEBUG] Found request: $map");
        final req = FriendRequestModel.fromMap(map);
        if (req.status == 'pending') {
          requests.add(req);
        }
      });
      print("[DEBUG] Returning ${requests.length} requests");
      return requests;
    } catch (e) {
      print("[DEBUG] Error in getPendingRequests: $e");
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> acceptFriendRequest(FriendRequestEntity request) async {
    try {
      // Update status to accepted
      await _db.ref('friend_collections/${request.id}').update({'status': 'accepted'});
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<UserEntity>> getFriends(String currentUserId) async {
    try {
      // Fetch accepted requests involving currentUserId
      // This is complex in NoSQL usually. 
      // 1. userId == current AND status == accepted (I sent, they accepted)
      // 2. friendId == current AND status == accepted (They sent, I accepted)
      
      final Set<String> friendIds = {};
      final ref = _db.ref('friend_collections');
      
      // Case 1
      final sentSnap = await ref.orderByChild('userId').equalTo(currentUserId).get();
      if (sentSnap.exists) {
        final data = Map<String, dynamic>.from(sentSnap.value as Map);
        data.forEach((k, v) {
          if (v['status'] == 'accepted') friendIds.add(v['friendId']);
        });
      }

      // Case 2
      final receivedSnap = await ref.orderByChild('friendId').equalTo(currentUserId).get();
      if (receivedSnap.exists) {
        final data = Map<String, dynamic>.from(receivedSnap.value as Map);
        data.forEach((k, v) {
          if (v['status'] == 'accepted') friendIds.add(v['userId']);
        });
      }

      if (friendIds.isEmpty) {
        print("[DEBUG] No friend IDs found");
        return [];
      }

      print("[DEBUG] Found friend IDs: $friendIds");

      // Fetch User details
      final List<UserEntity> friends = [];
      for (var fid in friendIds) {
        final userSnap = await _db.ref('users/$fid').get();
        if (userSnap.exists) {
           final uData = Map<String, dynamic>.from(userSnap.value as Map);
           friends.add(UserModel.fromMap(uData, fid));
        }
      }
      return friends;
    } catch (e) {
      print("[DEBUG] Error in getFriends: $e");
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<UserEntity?> getUserById(String uid) async {
    try {
      final snapshot = await _db.ref('users/$uid').get();
      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);
        return UserModel.fromMap(data, uid);
      }
      return null;
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

}
