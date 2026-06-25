import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/entities/user_entity.dart';
import '../../data/models/user_model.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Dependency Injection
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  // If running on web and Firebase isn't configured, avoid accessing
  // Firebase instances which can throw JS interop errors. Return
  // an offline stub to keep the UI usable.
  if (kIsWeb) return _OfflineAuthRepository();

  try {
    return AuthRepositoryImpl(FirebaseAuth.instance, FirebaseDatabase.instance);
  } catch (e) {
    return _OfflineAuthRepository();
  }
});

class _OfflineAuthRepository implements AuthRepository {
  @override
  Future<UserEntity> login({
    required String email,
    required String password,
  }) async {
    throw Exception('Firebase not initialized');
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    return null;
  }

  @override
  Future<UserEntity> signUp({
    required String email,
    required String password,
    required String username,
    required String phone,
    String? image,
  }) async {
    throw Exception('Firebase not initialized');
  }

  @override
  Future<void> logout() async {
    return;
  }

  @override
  Future<void> updateProfile(UserEntity user) async {
    return;
  }
}

// Auth State Controller
class AuthController extends StateNotifier<AsyncValue<UserEntity?>> {
  final AuthRepository _repo;
  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const String _biometricEnabledKey = 'biometric_enabled';

  AuthController(this._repo) : super(const AsyncValue.loading()) {
    checkauth();
  }

  Future<void> checkauth() async {
    try {
      final user = await _repo.getCurrentUser();
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> login(String email, String password) async {
    print("AuthController: Attempting login for $email");
    state = const AsyncValue.loading();
    try {
      final user = await _repo.login(email: email, password: password);
      print("AuthController: Login successful. User: ${user.uid}");
      state = AsyncValue.data(user);
    } catch (e, st) {
      print("AuthController: Login failed. Error: $e");
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signup({
    required String email,
    required String password,
    required String username,
    required String phone,
    String? image,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repo.signUp(
        email: email,
        password: password,
        username: username,
        phone: phone,
        image: image,
      );
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateProfile({
    required String username,
    required String phone,
    required String bio,
    required String location,
    String? image,
  }) async {
    final currentUser = state.value;
    if (currentUser == null) return;

    try {
      final updatedUser = UserModel(
        uid: currentUser.uid,
        email: currentUser.email,
        username: username,
        phone: phone,
        image: image ?? currentUser.image,
        bio: bio,
        location: location,
      );

      await _repo.updateProfile(updatedUser);
      // Update local state immediately
      state = AsyncValue.data(updatedUser);
    } catch (e, st) {
      // Don't replace state with error, just rethrow or show snackbar in UI?
      // Better to keep state as data but maybe expose error stream?
      // For simplicity here, we assume success or snackbar handling in UI.
      rethrow;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AsyncValue.data(null);
  }

  // Biometric Auth Methods

  Future<bool> checkBiometricStatus() async {
    if (kIsWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_biometricEnabledKey) ?? false;
  }

  Future<void> enableBiometric(String email, String password) async {
    if (kIsWeb) return;
    try {
      final bool canAuthenticateWithBiometrics = await _localAuth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await _localAuth.isDeviceSupported();

      if (!canAuthenticate) {
         throw Exception("Biometrics not supported on this device");
      }

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Please authenticate to enable fingerprint login',
        options: const AuthenticationOptions(biometricOnly: true),
      );

      if (didAuthenticate) {
        await _storage.write(key: 'email', value: email);
        await _storage.write(key: 'password', value: password);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_biometricEnabledKey, true);
      } else {
        throw Exception("Authentication failed");
      }
    } catch (e) {
      print("Error enabling biometrics: $e");
      rethrow;
    }
  }

  Future<void> disableBiometric() async {
    if (kIsWeb) return;
    try {
      await _storage.delete(key: 'email');
      await _storage.delete(key: 'password');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_biometricEnabledKey, false);
    } catch (e) {
      print("Error disabling biometrics: $e");
    }
  }

  Future<void> loginWithBiometrics() async {
    if (kIsWeb) return;
    state = const AsyncValue.loading();
    try {
      final bool canAuthenticateWithBiometrics = await _localAuth.canCheckBiometrics;
      if (!canAuthenticateWithBiometrics) {
         throw Exception("Biometrics not available");
      }

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Please authenticate to login',
        options: const AuthenticationOptions(biometricOnly: true),
      );

      if (didAuthenticate) {
        final email = await _storage.read(key: 'email');
        final password = await _storage.read(key: 'password');

        if (email != null && password != null) {
          await login(email, password);
        } else {
          throw Exception("Credentials not found. Please login manually first.");
        }
      } else {
         state = const AsyncValue.data(null); // Reset state if cancelled
      }
    } catch (e, st) {
      print("Biometric login error: $e");
      state = AsyncValue.error(e, st);
    }
  }
}

final authProvider =
    StateNotifierProvider<AuthController, AsyncValue<UserEntity?>>((ref) {
      return AuthController(ref.watch(authRepositoryProvider));
    });
