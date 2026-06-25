import 'package:equatable/equatable.dart';

class ExpenseEntity extends Equatable {
  final String id;
  final String description;
  final String? groupId;
  final String paidBy;
  final String payerName;
  final String category;
  final double amount;
  final Map<String, double> splitMembers; // uid -> amount
  final int createdAt;

  const ExpenseEntity({
    required this.id,
    required this.description,
    this.groupId,
    required this.paidBy,
    required this.payerName,
    required this.category,
    required this.amount,
    required this.splitMembers,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, description, groupId, paidBy, payerName, category, amount, splitMembers, createdAt];
}

class ExpenseModel extends ExpenseEntity {
  const ExpenseModel({
    required super.id,
    required super.description,
    super.groupId,
    required super.paidBy,
    required super.payerName,
    required super.category,
    required super.amount,
    required super.splitMembers,
    required super.createdAt,
  });

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    final splits = <String, double>{};
    if (map['splitMembers'] != null) {
      (map['splitMembers'] as Map).forEach((k, v) {
        splits[k.toString()] = (v as num).toDouble();
      });
    }

    return ExpenseModel(
      id: map['id'] ?? '',
      description: map['description'] ?? '',
      groupId: map['groupId'],
      paidBy: map['paidBy'] ?? '',
      payerName: map['payerName'] ?? 'Someone',
      category: map['category'] ?? 'general',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      splitMembers: splits,
      createdAt: map['created_at'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'description': description,
      'groupId': groupId,
      'paidBy': paidBy,
      'payerName': payerName,
      'category': category,
      'amount': amount,
      'splitMembers': splitMembers,
      'created_at': createdAt,
    };
  }
}
