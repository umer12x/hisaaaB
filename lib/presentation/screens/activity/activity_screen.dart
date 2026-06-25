import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import '../../../core/theme.dart';
import '../../providers/feature_providers.dart';
import '../../providers/auth_provider.dart';
import 'package:intl/intl.dart';
import '../../../data/models/expense_model.dart';
import '../transactions/transactions_screen.dart'; // Reuse existing widget logic or code

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Activity & History"),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Theme.of(context).brightness == Brightness.dark ? AppColors.primaryDark : AppColors.primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Theme.of(context).brightness == Brightness.dark ? AppColors.primaryDark : AppColors.primary,
          tabs: const [
            Tab(text: "Activity Feed"),
            Tab(text: "Transactions"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          const _ActivityFeedTab(),
          const TransactionsScreen(isEmbedded: true), // We need to update TransactionsScreen to support embedding
        ],
      ),
    );
  }
}

class _ActivityFeedTab extends ConsumerWidget {
  const _ActivityFeedTab();

  Map<String, List<ExpenseModel>> _groupExpensesByDate(List<ExpenseModel> expenses) {
    final Map<String, List<ExpenseModel>> grouped = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (var exp in expenses) {
      final date = DateTime.fromMillisecondsSinceEpoch(exp.createdAt);
      final dateOnly = DateTime(date.year, date.month, date.day);
      
      String key;
      if (dateOnly == today) {
        key = "TODAY";
      } else if (dateOnly == yesterday) {
        key = "YESTERDAY";
      } else {
        key = DateFormat('MMMM d').format(date).toUpperCase();
      }
      
      if (!grouped.containsKey(key)) {
        grouped[key] = [];
      }
      grouped[key]!.add(exp);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(allExpensesProvider);
    
    return expensesAsync.when(
      data: (expenses) {
        if (expenses.isEmpty) {
           return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Lottie.network(
                  'https://assets5.lottiefiles.com/packages/lf20_yMpiqC.json', // Search/Empty
                  height: 200,
                  errorBuilder: (context, error, stackTrace) => Icon(Icons.history_toggle_off, size: 64, color: Colors.grey[300]),
                ),
                const SizedBox(height: 16),
                const Text("No recent activity", style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        // Sort by date desc
        final sorted = List<ExpenseModel>.from(expenses)..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final grouped = _groupExpensesByDate(sorted);
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: grouped.length,
          itemBuilder: (context, sectionIndex) {
            final key = grouped.keys.elementAt(sectionIndex);
            final sectionExpenses = grouped[key]!;
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Text(key, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.0)),
                ),
                ...sectionExpenses.map((exp) => _ActivityItemTile(expense: exp)).toList(),
                const SizedBox(height: 8),
              ],
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text("Error: $e")),
    );
  }
}

class _ActivityItemTile extends ConsumerWidget {
  final ExpenseModel expense;

  const _ActivityItemTile({required this.expense});

  String _getTimeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 0) return "${diff.inDays}d ago";
    if (diff.inHours > 0) return "${diff.inHours}h ago";
    if (diff.inMinutes > 0) return "${diff.inMinutes}m ago";
    return "Just now";
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myUid = ref.read(authProvider).value?.uid;
    final isPayer = expense.paidBy == myUid;
    
    // Determine icon and color
    IconData icon;
    Color color;
    switch(expense.category) {
      case 'settlement': 
        icon = Icons.money; 
        color = Colors.green; 
        break;
      case 'food': 
        icon = Icons.restaurant; 
        color = Colors.orange; 
        break;
      case 'transport': 
        icon = Icons.directions_car; 
        color = Colors.blue; 
        break;
      default: 
        icon = Icons.receipt; 
        color = Colors.purple;
    }

    final timeAgo = _getTimeAgo(DateTime.fromMillisecondsSinceEpoch(expense.createdAt));

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    final subTextColor = isDark ? Colors.grey[400] : Colors.grey;

    return Card(
      elevation: 0,
       // Use theme card color or fallback
      color: Theme.of(context).cardTheme.color,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   RichText(
                     text: TextSpan(
                       style: TextStyle(color: textColor, fontSize: 15, height: 1.4),
                       children: [
                         TextSpan(text: isPayer ? "You" : expense.payerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                         TextSpan(text: expense.category == 'settlement' ? " settled up " : " added "),
                         TextSpan(text: "'${expense.description}'", style: const TextStyle(fontWeight: FontWeight.bold)),
                       ]
                     ),
                   ),
                   const SizedBox(height: 4),
                   Text(timeAgo, style: TextStyle(color: subTextColor, fontSize: 12)),
                ],
              ),
            ),
             // Right side amount (optional)
             if (expense.category == 'settlement')
                Text(
                  "Rs. ${expense.amount.toStringAsFixed(0)}", 
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                )
          ],
        ),
      ),
    );
  }
}
