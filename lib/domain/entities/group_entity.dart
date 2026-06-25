import 'package:equatable/equatable.dart';

class GroupEntity extends Equatable {
  final String id;
  final String groupName;
  final String createdBy;
  final String image;
  final int createdAt;

  const GroupEntity({
    required this.id,
    required this.groupName,
    required this.createdBy,
    required this.image,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, groupName, createdBy, image, createdAt];
}
