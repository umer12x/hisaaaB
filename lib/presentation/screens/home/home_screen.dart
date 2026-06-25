import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import '../../../core/theme.dart';
import '../../../core/ui_helper.dart'; // Import Helper
import '../../providers/feature_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/balance_card.dart';
import 'package:intl/intl.dart';
import '../expense/add_expense_screen.dart';
import '../activity/activity_screen.dart';
import '../../widgets/expense_detail_dialog.dart';
import '../profile/profile_screen.dart'; // For navigation if needed, or Tab switching
// If using MainWrapper tabs, "Navigation" to profile usually means changing index.
// But user asked "take to profile image", implying standard nav is okay or tab switch.
// Since HomeScreen is inside MainWrapper, we can't easily switch MainWrapper tab from here without a provider or callback.
// Pushing ProfileScreen is easiest "Action", though technically it's already on a tab.
// Let's Push it for now to ensure direct feedback.

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(allExpensesProvider);
    final balanceAsync = ref.watch(balanceProvider);
    final user = ref.watch(authProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard"),
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () {
               // Verify if we should switch tab or push. Pushing is safer for "Action" request.
               Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
            },
            child: CircleAvatar(
              backgroundColor: Colors.grey[200],
              backgroundImage: (user != null && user.image.isNotEmpty) 
                  ? MemoryImage(base64Decode(user.image)) 
                  : null,
              child: (user == null || user.image.isEmpty) 
                  ? Icon(Icons.person, color: Colors.grey[600]) 
                  : null,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent), // Red distinction
            onPressed: () {
               ref.read(authProvider.notifier).logout();
            },
            tooltip: "Logout",
          )
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(allExpensesProvider);
          ref.invalidate(balanceProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Balance Card
              balanceAsync.when(
                data: (balances) {
                  double total = 0;
                  balances.forEach((_, v) => total += v);
                  return InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ActivityScreen()), 
                      );
                    },
                    child: BalanceCard(netBalance: total),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text("Error: $e"),
              ),
              const SizedBox(height: 24),

              // Recent Activity Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Recent Expenses", style: AppTextStyles.h3),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ActivityScreen()),
                      );
                    },
                    child: const Text("View All"),
                  )
                ],
              ),
              const SizedBox(height: 12),

              // Expense List
              expensesAsync.when(
                data: (expenses) {
                  if (expenses.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Lottie.network(
                              'https://assets10.lottiefiles.com/packages/lf20_w51pcehl.json', 
                              height: 150,
                              errorBuilder: (context, error, stackTrace) => const Icon(Icons.receipt_long, size: 48, color: Colors.grey),
                            ),
                            const SizedBox(height: 8),
                            const Text("No expenses yet."),
                          ],
                        ),
                      ),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: expenses.length > 5 ? 5 : expenses.length,
                    itemBuilder: (context, index) {
                      final exp = expenses[index];
                      final color = UIHelper.getCategoryColor(exp.category);
                      final icon = UIHelper.getIconForCategory(exp.category);

                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icon, color: color),
                          ),
                          title: Text(
                            exp.description,
                            style: AppTextStyles.bodyLarge.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              "${exp.paidBy == ref.read(authProvider).value?.uid ? 'You' : exp.payerName} paid Rs. ${exp.amount}",
                              style: AppTextStyles.bodyMedium.copyWith(fontSize: 12),
                            ),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                "Rs. ${exp.amount}",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              Text(
                                DateFormat('MMM d').format(
                                  DateTime.fromMillisecondsSinceEpoch(exp.createdAt),
                                ),
                                style: const TextStyle(fontSize: 10, color: Colors.grey),
                              ),
                            ],
                          ),
                          onTap: () {
                             showExpenseDetailDialog(context, exp);
                          },
                        ),
                      );
                    },
                  );
                },
                loading: () => const SizedBox(),
                error: (e, _) => Text("Error: $e"),
              ),
            ],
          ),
        ),
      ),

    );
  }
}
