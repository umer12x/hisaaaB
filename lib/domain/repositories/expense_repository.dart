import '../../data/models/expense_model.dart';
// Ideally strict domain shouldn't import model, but for this refactor I'm keeping signature same.
// Actually signature used ExpenseModel? Let's check impl.
// Impl signature: Future<void> addExpense(ExpenseModel expense);
// This violates strict clean arch (Domain depend on Data), but to fix errors quickly I will import Model.
// OR I should use ExpenseEntity. 
// Let's check ExpenseModel if it has Entity.

abstract class ExpenseRepository {
  Future<void> addExpense(ExpenseModel expense);
  Future<List<ExpenseModel>> getUserExpenses(String userId);
  Future<List<ExpenseModel>> getGroupExpenses(String groupId);
  Future<void> settleDebt(String fromUser, String toUser, double amount);
}
