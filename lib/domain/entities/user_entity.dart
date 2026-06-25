import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String uid;
  final String email;
  final String username;
  final String phone;
  final String image;
  final String bio;
  final String location;

  const UserEntity({
    required this.uid,
    required this.email,
    required this.username,
    required this.phone,
    required this.image,
    this.bio = '',
    this.location = '',
  });

  @override
  List<Object?> get props => [uid, email, username, phone, image, bio, location];
}
