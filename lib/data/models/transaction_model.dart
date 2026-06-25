import '../../domain/entities/transaction_entity.dart';

class TransactionModel extends TransactionEntity {
  const TransactionModel({
    required super.id,
    required super.payerId,
    required super.receiverId,
    required super.amount,
    required super.method,
    required super.time,
    required super.status,
    required super.groupId,
    required super.activityId,
    required super.createdAt,
    required super.updatedAt,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map, String id) {
    return TransactionModel(
      id: id,
      payerId: map['payerId'] ?? '',
      receiverId: map['receiverId'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      method: map['method'] ?? '',
      time: map['time'] ?? 0,
      status: map['status'] ?? 'pending',
      groupId: map['groupId'] ?? '',
      activityId: map['activityId'] ?? '',
      createdAt: map['created_at'] ?? 0,
      updatedAt: map['updated_at'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'payerId': payerId,
      'receiverId': receiverId,
      'amount': amount,
      'method': method,
      'time': time,
      'status': status,
      'groupId': groupId,
      'activityId': activityId,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
