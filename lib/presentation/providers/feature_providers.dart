import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../core/firebase_guard.dart';
import '../../data/repositories/friend_repository_impl.dart';
import '../../data/repositories/group_repository_impl.dart';
import '../../data/repositories/expense_repository_impl.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/repositories/friend_repository.dart';
import '../../domain/repositories/group_repository.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/entities/friend_request_entity.dart';
import '../../domain/entities/group_entity.dart';
import '../../data/models/expense_model.dart';
import 'auth_provider.dart';
import '../../domain/entities/message_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../data/repositories/chat_repository_impl.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/entities/transaction_entity.dart';

// REPOS
final friendRepositoryProvider = Provider<FriendRepository>((ref) {
  if (!firebaseAvailable) return _OfflineFriendRepository();
  try {
    return FriendRepositoryImpl(FirebaseDatabase.instance);
  } catch (_) {
    return _OfflineFriendRepository();
  }
});

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  if (!firebaseAvailable) return _OfflineGroupRepository();
  try {
    return GroupRepositoryImpl(FirebaseDatabase.instance);
  } catch (_) {
    return _OfflineGroupRepository();
  }
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  if (!firebaseAvailable) return _OfflineExpenseRepository();
  try {
    return ExpenseRepositoryImpl(FirebaseDatabase.instance);
  } catch (_) {
    return _OfflineExpenseRepository();
  }
});

// Offline stubs
class _OfflineFriendRepository implements FriendRepository {
  @override
  Future<void> acceptFriendRequest(request) async {}

  @override
  Future<List<UserEntity>> getFriends(String currentUserId) async => [];

  @override
  Future<List<FriendRequestEntity>> getPendingRequests(
    String currentUserId,
  ) async => [];

  @override
  Future<void> sendFriendRequest(String currentUserId, String friendId) async {}

  @override
  Future<List<UserEntity>> searchUsers(String query) async => [];

  @override
  Future<UserEntity?> getUserById(String uid) async => null;
}

class _OfflineGroupRepository implements GroupRepository {
  @override
  Future<void> addMember(String groupId, String userId) async {}

  @override
  Future<void> createGroup(
    String groupName,
    String currentUserId, {
    String? image,
  }) async {}

  @override
  Future<List<UserEntity>> getGroupMembers(String groupId) async => [];

  @override
  Future<List<GroupEntity>> getUserGroups(String userId) async => [];

  @override
  Future<void> removeMember(String groupId, String userId) async {}

  @override
  Future<void> deleteGroup(String groupId) async {}
}

class _OfflineExpenseRepository implements ExpenseRepository {
  @override
  Future<void> addExpense(expense) async {}

  @override
  Future<List<ExpenseModel>> getGroupExpenses(String groupId) async => [];

  @override
  Future<List<ExpenseModel>> getUserExpenses(String userId) async => [];

  @override
  Future<void> settleDebt(
    String fromUser,
    String toUser,
    double amount,
  ) async {}
}

// CONTROLLERS

// Friends
final friendsListProvider = FutureProvider<List<UserEntity>>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return <UserEntity>[];
  return ref.read(friendRepositoryProvider).getFriends(user.uid);
});

final friendRequestsProvider = FutureProvider<List<FriendRequestEntity>>((
  ref,
) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return <FriendRequestEntity>[];
  return ref.read(friendRepositoryProvider).getPendingRequests(user.uid);
});

// Groups
final userGroupsProvider = FutureProvider<List<GroupEntity>>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return <GroupEntity>[];
  return ref.read(groupRepositoryProvider).getUserGroups(user.uid);
});

// Expenses
final allExpensesProvider = FutureProvider<List<ExpenseModel>>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return <ExpenseModel>[];
  return ref.read(expenseRepositoryProvider).getUserExpenses(user.uid);
});

// Balance Calculation Logic
// Returns Map<String, double> where key is userId, val is amount (positive = owed to me, negative = I owe)
final balanceProvider = FutureProvider<Map<String, double>>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return {};
  final myId = user.uid;

  final expenses = await ref.watch(allExpensesProvider.future);

  Map<String, double> balances = {};

  for (var exp in expenses) {
    // Who paid?
    final payer = exp.paidBy;
    final splits = exp.splitMembers;
    // splits: {uid: amount_owed}

    // If I paid
    if (payer == myId) {
      splits.forEach((uid, owedAmount) {
        if (uid != myId) {
          balances[uid] = (balances[uid] ?? 0) + owedAmount;
        }
      });
    } else {
      // Someone else paid
      // Did I owe?
      if (splits.containsKey(myId)) {
        final myOwed = splits[myId]!;
        balances[payer] = (balances[payer] ?? 0) - myOwed;
      }
    }
  }

  return balances;
});

// Chat
final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (!firebaseAvailable) {
    throw Exception("Firebase not initialized");
  }
  return ChatRepositoryImpl(FirebaseDatabase.instance);
});

final groupChatProvider = StreamProvider.family<List<MessageEntity>, String>((ref, groupId) {
  if (!firebaseAvailable) return Stream.value([]);
  return ref.watch(chatRepositoryProvider).getGroupMessages(groupId);
});

// Transactions
// Transactions

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  if (!firebaseAvailable) return _OfflineTransactionRepository();
  return TransactionRepositoryImpl(FirebaseDatabase.instance);
});

class _OfflineTransactionRepository implements TransactionRepository {
  @override
  Future<void> addTransaction(TransactionEntity transaction) async {}

  @override
  Future<List<TransactionEntity>> getTransactions(String userId) async => [];
}

final transactionsListProvider = FutureProvider<List<TransactionEntity>>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return [];
  return ref.read(transactionRepositoryProvider).getTransactions(user.uid);
});
