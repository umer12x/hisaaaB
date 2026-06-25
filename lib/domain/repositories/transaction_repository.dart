import '../entities/transaction_entity.dart';

abstract class TransactionRepository {
  Future<List<TransactionEntity>> getTransactions(String userId);
  Future<void> addTransaction(TransactionEntity transaction);
}
