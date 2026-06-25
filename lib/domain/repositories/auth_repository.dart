import '../../core/core.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<UserEntity> signUp({
    required String email,
    required String password,
    required String username,
    required String phone,
    String? image,
  });

  Future<UserEntity> login({
    required String email,
    required String password,
  });

  Future<UserEntity?> getCurrentUser();
  Future<void> updateProfile(UserEntity user);
  
  Future<void> logout();
}
