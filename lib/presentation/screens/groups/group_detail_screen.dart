import 'package:finalappup/data/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme.dart';
import '../../providers/feature_providers.dart';
import '../../providers/auth_provider.dart';
import '../../../core/ui_helper.dart';
import '../../../domain/entities/group_entity.dart';
import '../../../domain/entities/user_entity.dart';
import '../../../domain/entities/message_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../expense/add_expense_screen.dart';
import '../../widgets/expense_detail_dialog.dart';
import '../../../data/models/expense_model.dart';
import '../auth/login_screen.dart';
import '../../widgets/user_avatar.dart';

import 'dart:convert'; // Import this to handle base64 decoding

class GroupDetailScreen extends ConsumerStatefulWidget {
  final GroupEntity group;

  const GroupDetailScreen({super.key, required this.group});

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late FutureProvider<List<UserEntity>> _groupMembersProvider;
  final TextEditingController _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _groupMembersProvider = FutureProvider((ref) {
      return ref.read(groupRepositoryProvider).getGroupMembers(widget.group.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (previous, next) {
      if (previous?.value != null && next.value == null) {
        if (context.mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
          );
        }
      }
    });

    final primaryColor = Theme.of(context).brightness == Brightness.dark ? AppColors.primaryDark : AppColors.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.group.groupName),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Dashboard"),
            Tab(text: "Chat"),
            Tab(text: "Members"),
          ],
          indicatorColor: primaryColor,
          labelColor: primaryColor,
          unselectedLabelColor: Colors.grey,
        ),
        actions: [
          if (ref.watch(authProvider).value?.uid == widget.group.createdBy)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text("Delete Group"),
                    content: const Text("Are you sure? This cannot be undone."),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text("Cancel"),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text(
                          "Delete",
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await ref
                      .read(groupRepositoryProvider)
                      .deleteGroup(widget.group.id);
                  if (context.mounted) {
                    Navigator.pop(context); // Close screen
                    // refresh groups list?
                    ref.refresh(userGroupsProvider);
                  }
                }
              },
            ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDashboardTab(context, ref),
          _buildChatTab(context, ref),
          _buildMembersTab(context, ref),
        ],
      ),
    );
  }

  // ... (Keeping _buildDashboardTab and _buildChatTab mostly as is, but ensuring Cards use Theme color)

  Widget _buildDashboardTab(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(allExpensesProvider);
    final myId = ref.read(authProvider).value?.uid;

    return expensesAsync.when(
      data: (expenses) {
        // 1. Filter expenses for this group
        final groupExpenses = expenses
            .where((e) => e.groupId == widget.group.id)
            .toList();

        // 2. Calculate Stats
        double totalSpent = 0;
        double myBalance = 0; // +ve means I am owed, -ve means I owe

        for (var exp in groupExpenses) {
          totalSpent += exp.amount;

          // Settlement Logic:
          if (exp.category == 'settlement') {
             if (exp.paidBy == myId) {
               myBalance += exp.amount;
             } else if (exp.splitMembers.containsKey(myId)) {
               myBalance -= (exp.splitMembers[myId] ?? 0);
             }
          } else {
            // General Expense
             final mySplit = exp.splitMembers[myId] ?? 0;
             if (exp.paidBy == myId) {
               myBalance += (exp.amount - mySplit);
             } else {
               myBalance -= mySplit;
             }
          }
        }

        // Sort: Recent first
        groupExpenses.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Stats Card
              Card(
                elevation: 4,
                color: Theme.of(context).cardTheme.color,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        "Total Group Spending",
                        style: AppTextStyles.bodyMedium,
                      ),
                      Text(
                        "Rs. ${totalSpent.toStringAsFixed(2)}",
                        style: AppTextStyles.h1,
                      ),
                      const Divider(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("My Position"),
                              Text(
                                myBalance >= 0 ? "You are owed" : "You owe",
                                style: TextStyle(
                                  color: myBalance >= 0
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            "Rs. ${myBalance.abs().toStringAsFixed(2)}",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: myBalance >= 0 ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            _showSettleUpDialog(
                              context,
                              ref,
                              groupExpenses,
                              myId!,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green[700], // More visible than secondary
                            foregroundColor: Colors.white,
                          ),
                          child: const Text("SETTLE UP"),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Actions
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AddExpenseScreen(preSelectedGroupId: widget.group.id),
                    ),
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text("Add New Expense"),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                ),
              ),

              const SizedBox(height: 24),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Recent Group Expenses",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),

              if (groupExpenses.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text("No expenses in this group yet."),
                ),

              ...groupExpenses.map((exp) {
                final isMe = exp.paidBy == myId;
                final color = UIHelper.getCategoryColor(exp.category);
                final icon = UIHelper.getIconForCategory(exp.category);

                return Card(
                  color: Theme.of(context).cardTheme.color,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withOpacity(0.1),
                      child: Icon(icon, color: color),
                    ),
                    title: Text(
                      exp.description,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      "${isMe ? 'You' : exp.payerName} paid Rs. ${exp.amount.toStringAsFixed(2)}",
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          DateFormat('MMM d').format(
                            DateTime.fromMillisecondsSinceEpoch(exp.createdAt),
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (exp.category != 'settlement')
                          Text(
                            isMe ? "You lent" : "You borrowed",
                            style: TextStyle(
                              fontSize: 10,
                              color: isMe ? Colors.green : Colors.red,
                            ),
                          ),
                      ],
                    ),
                    onTap: () {
                      showExpenseDetailDialog(context, exp);
                    },
                  ),
                );
              }).toList(),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text("Error: $e")),
    );
  }

  Widget _buildChatTab(BuildContext context, WidgetRef ref) {
    final chatAsync = ref.watch(groupChatProvider(widget.group.id));
    final myId = ref.read(authProvider).value?.uid;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        Expanded(
          child: chatAsync.when(
            data: (messages) {
              if (messages.isEmpty)
                return const Center(child: Text("No messages yet."));
              return ListView.builder(
                reverse: false, 
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  final isMe = msg.senderId == myId;
                  
                  final bubbleColor = isMe 
                      ? (isDark ? AppColors.primaryDark : AppColors.primary)
                      : (isDark ? Colors.grey[800] : Colors.grey[300]);
                      
                  final textColor = isMe 
                      ? (isDark ? Colors.black : Colors.white)
                      : (isDark ? Colors.white : Colors.black);

                  return Align(
                    alignment: isMe
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isMe)
                            Text(
                              msg.senderName,
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                          Text(
                            msg.text,
                            style: TextStyle(
                              color: textColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Center(child: Text("Error: $e")),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(
                    hintText: "Type a message...",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.send, color: AppColors.primary),
                onPressed: () async {
                  if (_messageController.text.trim().isEmpty) return;
                  final text = _messageController.text.trim();
                  _messageController.clear();
                  final user = ref.read(authProvider).value!;
                  await ref
                      .read(chatRepositoryProvider)
                      .sendMessage(
                        widget.group.id,
                        user.uid,
                        user.username,
                        text,
                      );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMembersTab(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(_groupMembersProvider);
    return Column(
      children: [
        Expanded(
          child: membersAsync.when(
            data: (members) {
              return ListView.builder(
                itemCount: members.length,
                itemBuilder: (context, index) {
                  final member = members[index];
                  // Used to logic here, now using UserAvatar
                  
                  return ListTile(
                    leading: UserAvatar(
                      image: member.image,
                      username: member.username,
                    ),
                    title: Text(member.username),
                    subtitle: Text(member.phone),
                    trailing: _buildMemberTrailing(
                      context,
                      ref,
                      member,
                      widget.group.createdBy,
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Center(child: Text("Error: $e")),
          ),
        ),
        if (widget.group.createdBy == ref.read(authProvider).value?.uid)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: () => _showAddMemberDialog(context),
              icon: const Icon(Icons.person_add),
              label: const Text("Add Member"),
            ),
          ),
      ],
    );
  }


  Widget? _buildMemberTrailing(
    BuildContext context,
    WidgetRef ref,
    UserEntity member,
    String adminId,
  ) {
    final myId = ref.read(authProvider).value?.uid;
    final isAdmin = myId == adminId;
    final isMe = member.uid == myId;
    final isMemberAdmin = member.uid == adminId;

    if (isMemberAdmin) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          "Admin",
          style: TextStyle(color: Colors.white, fontSize: 10),
        ),
      );
    }

    // If I am Admin and this member is NOT me, I can remove them
    if (isAdmin && !isMe) {
      return IconButton(
        icon: const Icon(Icons.remove_circle, color: Colors.red),
        onPressed: () async {
          // Confirm Remove
          final confirm = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text("Remove Member"),
              content: Text(
                "Are you sure you want to remove ${member.username}?",
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text("Cancel"),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text(
                    "Remove",
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          );

          if (confirm == true) {
            await ref
                .read(groupRepositoryProvider)
                .removeMember(widget.group.id, member.uid);
            ref.refresh(_groupMembersProvider);
          }
        },
      );
    }

    return null;
  }

  void _showAddMemberDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, child) {
            final friendsAsync = ref.watch(friendsListProvider);
            return Container(
              padding: const EdgeInsets.all(16),
              height: 400,
              child: Column(
                children: [
                  Text("Add Friend to Group", style: AppTextStyles.h3),
                  const SizedBox(height: 16),
                  Expanded(
                    child: friendsAsync.when(
                      data: (friends) {
                        final currentMembers =
                            ref.watch(_groupMembersProvider).value ?? [];
                        final memberIds = currentMembers
                            .map((e) => e.uid)
                            .toSet();

                        final availableFriends = friends
                            .where((f) => !memberIds.contains(f.uid))
                            .toList();

                        if (availableFriends.isEmpty)
                          return const Text("No new friends to add.");

                        return ListView.builder(
                          itemCount: availableFriends.length,
                          itemBuilder: (ctx, index) {
                            final friend = availableFriends[index];
                            return ListTile(
                              leading: CircleAvatar(
                                child: Text(friend.username[0]),
                              ),
                              title: Text(friend.username),
                              trailing: IconButton(
                                icon: const Icon(Icons.add),
                                onPressed: () async {
                                  await ref
                                      .read(groupRepositoryProvider)
                                      .addMember(widget.group.id, friend.uid);
                                  Navigator.pop(ctx);
                                  ref.refresh(_groupMembersProvider);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        "${friend.username} added!",
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        );
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, s) => Text("Error: $e"),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSettleUpDialog(
    BuildContext context,
    WidgetRef ref,
    List<ExpenseModel> expenses,
    String myId,
  ) {
    // 1. Calculate per-user balances
    final Map<String, double> balances = {};

    for (var exp in expenses) {
      if (exp.category == 'settlement') continue;

      if (exp.paidBy == myId) {
        exp.splitMembers.forEach((uid, amount) {
          if (uid != myId) {
            balances[uid] = (balances[uid] ?? 0) + amount; // They owe me
          }
        });
      } else {
        if (exp.splitMembers.containsKey(myId)) {
          final mySplit = exp.splitMembers[myId]!;
          final payer = exp.paidBy;
          balances[payer] = (balances[payer] ?? 0) - mySplit; // I owe them
        }
      }
    }

    // Filter out zero
    balances.removeWhere((key, value) => value.abs() < 0.01);

    if (balances.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("You are all settled up!")));
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Settle Up", style: AppTextStyles.h2),
              const SizedBox(height: 16),

              ...balances.entries.map((e) {
                final uid = e.key;
                final amount = e.value;
                final isOwed = amount > 0;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isOwed
                        ? Colors.green.withOpacity(0.2)
                        : Colors.red.withOpacity(0.2),
                    child: Icon(
                      isOwed ? Icons.arrow_downward : Icons.arrow_upward,
                      color: isOwed ? Colors.green : Colors.red,
                    ),
                  ),
                  title: Text(isOwed ? "User owes you" : "You owe User"),
                  subtitle: Text(
                    "ID: $uid",
                    style: const TextStyle(fontSize: 10),
                  ), // ID for now, needed Name map
                  trailing: Text(
                    "Rs. ${amount.abs().toStringAsFixed(2)}",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isOwed ? Colors.green : Colors.red,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmSettlement(context, ref, uid, amount, myId);
                  },
                );
              }).toList(),
            ],
          ),
        );
      },
    );
  }

  void _confirmSettlement(
    BuildContext context,
    WidgetRef ref,
    String targetUserId,
    double balance,
    String myId,
  ) {
    if (balance > 0) {
      // They owe me. I receive
      _recordPayment(
        context,
        ref,
        fromUser: targetUserId,
        toUser: myId,
        amount: balance.abs(),
      );
    } else {
      // I owe them. I pay
      _recordPayment(
        context,
        ref,
        fromUser: myId,
        toUser: targetUserId,
        amount: balance.abs(),
      );
    }
  }

  void _recordPayment(
    BuildContext context,
    WidgetRef ref, {
    required String fromUser,
    required String toUser,
    required double amount,
  }) {
    final me = ref.read(authProvider).value!;
    // Look up payer name
    final members = ref.read(_groupMembersProvider).value ?? [];
    final payerUser = members.firstWhere((u) => u.uid == fromUser, orElse: () => me); // Fallback to me or handle better
    final payerName = (fromUser == me.uid) ? me.username : (payerUser.uid == fromUser ? payerUser.username : "Member");

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Record Payment"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Recording payment of Rs. ${amount.toStringAsFixed(2)}"),
            const SizedBox(height: 8),
            Text(
              "${fromUser == me.uid ? 'You' : 'They'} -> ${toUser == me.uid ? 'You' : 'Them'}",
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final expense = ExpenseModel(
                id: '', // Generated by repo
                description: "Settlement",
                groupId: widget.group.id,
                paidBy: fromUser,
                payerName: payerName,
                category: 'settlement',
                amount: amount,
                splitMembers: {toUser: amount}, // Simple 1-1 split
                createdAt: DateTime.now().millisecondsSinceEpoch,
              );

              await ref.read(expenseRepositoryProvider).addExpense(expense);

              // Also record as a Transaction for the Transactions Tab
              final transaction = TransactionEntity(
                id: '', // Repo generates ID
                payerId: fromUser,
                receiverId: toUser,
                amount: amount,
                method: 'settlement',
                time: DateTime.now().millisecondsSinceEpoch,
                status: 'completed',
                groupId: widget.group.id,
                activityId: '', // Could link to expense ID if available
                createdAt: DateTime.now().millisecondsSinceEpoch,
                updatedAt: DateTime.now().millisecondsSinceEpoch,
              );

              await ref
                  .read(transactionRepositoryProvider)
                  .addTransaction(transaction);
              ref.refresh(transactionsListProvider);

              ref.refresh(allExpensesProvider);
              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Settlement recorded!")),
                );
              }
            },
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  @override

  void dispose() {
    _tabController.dispose();
    _messageController.dispose();
    super.dispose();
  }
}
