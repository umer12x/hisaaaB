import 'package:equatable/equatable.dart';
import '../../domain/entities/group_entity.dart';

class GroupModel extends GroupEntity {
  const GroupModel({
    required super.id,
    required super.groupName,
    required super.createdBy,
    required super.image,
    required super.createdAt,
  });

  factory GroupModel.fromMap(Map<String, dynamic> map) {
    return GroupModel(
      id: map['id'] ?? '',
      groupName: map['groupName'] ?? '',
      createdBy: map['created_by'] ?? '',
      image: map['image'] ?? '',
      createdAt: map['created_at'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'groupName': groupName,
      'created_by': createdBy,
      'image': image,
      'created_at': createdAt,
    };
  }
}
