import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.email,
    required super.username,
    required super.phone,
    required super.image,
    super.bio,
    super.location,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      email: map['email'] ?? '',
      username: map['username'] ?? '',
      phone: map['phone'] ?? '',
      image: map['image'] ?? '',
      bio: map['bio'] ?? '',
      location: map['location'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'email': email,
      'username': username,
      'phone': phone,
      'image': image,
      'bio': bio,
      'location': location,
      // Timestamps typically handled by server or set at creation
    };
  }
}
