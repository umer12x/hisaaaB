import 'package:firebase_database/firebase_database.dart';
import '../../core/core.dart';
import '../models/expense_model.dart';

import '../models/user_model.dart';

import '../../domain/repositories/expense_repository.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  final FirebaseDatabase _db;

  ExpenseRepositoryImpl(this._db);

  @override
  Future<void> addExpense(ExpenseModel expense) async {
    try {
      final ref = _db.ref('expenses').push();
      final id = ref.key!;
      
      final expenseData = expense.toMap();
      expenseData['id'] = id;
      expenseData['created_at'] = DateTime.now().millisecondsSinceEpoch;

      await ref.set(expenseData);

      // Create Transactions for history/audit
      // For each splitter (except payer), create a generic debt ledger or just rely on expense calculation?
      // Prompt says: "Automatically calculate balances ... Save data to expenses and transactions"
      // "Transactions" usually map to payments/settlements OR it can mean individual debt records.
      // Based on prompt "Activity: Transaction history... Settlement history", Transactions might be payments.
      // "Expenses: ... Save data to expenses and transactions" -> Use transaction for the debt creation?
      // Let's keep it simple: Expense is the record of debt creation. Transaction is record of payment.
      // But prompt says "Save data to expenses and transactions" under Expenses section. 
      // Maybe it means log the splits as transactions? "senderId: payer, receiverId: splitter"?
      // Standard approach: Expense = debt incurred. Transaction/Settlement = debt paid.
      // I will store Expense. I won't auto-create "Transaction" records for debts effectively doubling data.
      // I'll assume "Transactions" are for payments/settlements primarily, or explicit transfers.
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<ExpenseModel>> getGroupExpenses(String groupId) async {
    try {
      final ref = _db.ref('expenses');
      final snapshot = await ref.orderByChild('groupId').equalTo(groupId).get();
      if (!snapshot.exists) return [];

      final List<ExpenseModel> expenses = [];
      final data = Map<String, dynamic>.from(snapshot.value as Map);
      
      data.forEach((k, v) {
        expenses.add(ExpenseModel.fromMap(Map<String, dynamic>.from(v)));
      });
      // Sort by date desc
      expenses.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return expenses;
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<ExpenseModel>> getUserExpenses(String userId) async {
    try {
      // RTDB poor query support for "contains key in map".
      // We have to filter client side or fetch all expenses (bad scaling but fine for lab).
      // Or duplicate data: user_expenses/uid/expenseId.
      // For this task, I'll fetch ALL expenses and filter (simplest code, though inefficient).
      // Optimization: Fetch only my paid expenses + look for user_expenses index if we had one.
      
      final ref = _db.ref('expenses');
      final snapshot = await ref.get(); // Fetch all expenses (Warning: scaling issue)
      if (!snapshot.exists) return [];

      final List<ExpenseModel> result = [];
      final data = Map<String, dynamic>.from(snapshot.value as Map);
      
      data.forEach((k, v) {
        final exp = ExpenseModel.fromMap(Map<String, dynamic>.from(v));
        bool involved = false;
        if (exp.paidBy == userId) involved = true;
        if (exp.splitMembers.containsKey(userId)) involved = true;
        
        if (involved) result.add(exp);
      });
      
       result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
       return result;
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> settleDebt(String fromUser, String toUser, double amount) async {
    try {
      final ref = _db.ref('transactions').push();
      final id = ref.key!;
      
      final tx = {
        'id': id,
        'senderId': fromUser,
        'receiverId': toUser,
        'amount': amount,
        'method': 'cash',
        'status': 'completed',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      };
      
      await ref.set(tx);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }
}
