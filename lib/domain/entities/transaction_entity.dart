import 'package:equatable/equatable.dart';

class TransactionEntity extends Equatable {
  final String id;
  final String payerId;
  final String receiverId;
  final double amount;
  final String method;
  final int time; // timestamp
  final String status;
  final String groupId;
  final String activityId;
  final int createdAt;
  final int updatedAt;

  const TransactionEntity({
    required this.id,
    required this.payerId,
    required this.receiverId,
    required this.amount,
    required this.method,
    required this.time,
    required this.status,
    required this.groupId,
    required this.activityId,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
    id, payerId, receiverId, amount, method, time, status, groupId, activityId, createdAt, updatedAt
  ];
}
