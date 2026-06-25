import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/user_model.dart';
import '../../core/core.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final FirebaseDatabase _firebaseDatabase;

  AuthRepositoryImpl(this._firebaseAuth, this._firebaseDatabase);

  @override
  Future<UserEntity> signUp({
    required String email,
    required String password,
    required String username,
    required String phone,
    String? image,
  }) async {
    try {
      // 1. Create Auth User
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;
      final createdAt = DateTime.now().millisecondsSinceEpoch;

      // 2. Create DB Entry
      final userMap = {
        'id': uid,
        'username': username,
        'email': email,
        'phone': phone,
        'image': image ?? '',
        'created_at': createdAt,
        'updated_at': createdAt,
      };

      await _firebaseDatabase.ref('users/$uid').set(userMap);

      return UserModel.fromMap(userMap, uid);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<UserEntity> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;

      // Fetch user details from DB
      final snapshot = await _firebaseDatabase.ref('users/$uid').get();

      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);
        return UserModel.fromMap(data, uid);
      } else {
        // Self-healing: Create default user data if missing
        final createdAt = DateTime.now().millisecondsSinceEpoch;
        final userMap = {
          'id': uid,
          'username': 'User_${uid.substring(0, 5)}', // Default username
          'email': email,
          'phone': '',
          'image': '',
          'created_at': createdAt,
          'updated_at': createdAt,
        };
        await _firebaseDatabase.ref('users/$uid').set(userMap);
        return UserModel.fromMap(userMap, uid);
      }
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return null;

      // 1. Force reload to ensure user is not deleted/disabled in Auth Console
      try {
        await user.reload();
      } catch (e) {
        // If reload fails (e.g. user deleted), sign out and return null
        await _firebaseAuth.signOut();
        return null;
      }

      // 2. Check Realtime Database for user record
      final snapshot = await _firebaseDatabase.ref('users/${user.uid}').get();
      if (!snapshot.exists) {
        // Self-healing: Create default user data if missing in session check too
        final createdAt = DateTime.now().millisecondsSinceEpoch;
        final userMap = {
          'id': user.uid,
          'username': user.displayName ?? 'User_${user.uid.substring(0, 5)}',
          'email': user.email ?? '',
          'phone': user.phoneNumber ?? '',
          'image': user.photoURL ?? '',
          'created_at': createdAt,
          'updated_at': createdAt,
        };
        await _firebaseDatabase.ref('users/${user.uid}').set(userMap);
        return UserModel.fromMap(userMap, user.uid);
      }

      final data = Map<String, dynamic>.from(snapshot.value as Map);
      return UserModel.fromMap(data, user.uid);
    } catch (_) {
      try {
        await _firebaseAuth.signOut();
      } catch (_) {}
      return null;
    }
  }

  @override
  Future<void> logout() async {
    await _firebaseAuth.signOut();
  }

  @override
  Future<void> updateProfile(UserEntity user) async {
    try {
      final userMap = (user as UserModel).toMap();
      await _firebaseDatabase.ref('users/${user.uid}').update(userMap);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }
}
