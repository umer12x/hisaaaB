import 'package:firebase_database/firebase_database.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/entities/transaction_entity.dart';
import '../models/transaction_model.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final FirebaseDatabase _db;

  TransactionRepositoryImpl(this._db);

  @override
  Future<List<TransactionEntity>> getTransactions(String userId) async {
    // Ideally use indexing or query. For now, fetch all and filter client side or query by child.
    // Indexing `payerId` and `receiverId` would be better.
    // Querying typical requires one field.
    // We'll fetch relevant ones.
    
    // Simplest for now: fetch all and filter locally (not scalable but works for prototype)
    // Or valid query: 
    // We can't query by OR (payerId OR receiverId).
    // So we might need two queries or a denormalized structure 'user_transactions/$uid/$txnId'
    
    // Fallback: fetch all.
    final snapshot = await _db.ref('transactions').get();
    if (!snapshot.exists) return [];

    final data = Map<String, dynamic>.from(snapshot.value as Map);
    final List<TransactionEntity> transactions = [];
    
    data.forEach((key, value) {
      final map = Map<String, dynamic>.from(value as Map);
      final txn = TransactionModel.fromMap(map, key);
      if (txn.payerId == userId || txn.receiverId == userId) {
        transactions.add(txn);
      }
    });

    // Sort desc by time
    transactions.sort((a, b) => b.time.compareTo(a.time));
    return transactions;
  }

  @override
  Future<void> addTransaction(TransactionEntity transaction) async {
    final ref = _db.ref('transactions').push();
    final model = TransactionModel(
      id: ref.key!,
      payerId: transaction.payerId,
      receiverId: transaction.receiverId,
      amount: transaction.amount,
      method: transaction.method,
      time: transaction.time,
      status: transaction.status,
      groupId: transaction.groupId,
      activityId: transaction.activityId,
      createdAt: transaction.createdAt,
      updatedAt: transaction.updatedAt,
    );
     
    await ref.set(model.toMap());
  }
}
