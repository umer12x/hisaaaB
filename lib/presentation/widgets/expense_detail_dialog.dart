import 'package:finalappup/presentation/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/expense_model.dart';
import '../../core/theme.dart';
import '../../core/ui_helper.dart';

void showExpenseDetailDialog(BuildContext context, ExpenseModel exp) {
  final categoryColor = UIHelper.getCategoryColor(exp.category);
  final categoryIcon = UIHelper.getIconForCategory(exp.category);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final textColor = isDark ? Colors.white : Colors.black87;
  final subTextColor = isDark ? Colors.white70 : Colors.black54;

  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: Theme.of(context).dialogTheme.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
      elevation: 10,
      insetPadding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with Color
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: categoryColor.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: Column(
              children: [
                Icon(categoryIcon, size: 48, color: categoryColor),
                const SizedBox(height: 12),
                Text(
                  exp.category.toUpperCase(),
                  style: TextStyle(
                    color: categoryColor,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Rs. ${exp.amount.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  exp.description,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: subTextColor),
                ),
                const SizedBox(height: 24),

                // Info Grid
                Row(
                  children: [
                    Expanded(
                      child: Consumer(
                        builder: (context, ref, _) {
                          final me = ref.watch(authProvider).value;
                          final label = (exp.paidBy == me?.uid)
                              ? "You"
                              : exp.payerName;
                          return _buildInfoItem(
                            Icons.person_outline,
                            "Paid By",
                            label,
                            textColor,
                          );
                        },
                      ),
                    ),
                    Expanded(
                      child: _buildInfoItem(
                        Icons.calendar_today_outlined,
                        "Date",
                        DateFormat('MMM d').format(
                          DateTime.fromMillisecondsSinceEpoch(exp.createdAt),
                        ),
                        textColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),

                // Splits
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Splits",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: subTextColor,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Container(
                  constraints: const BoxConstraints(maxHeight: 150),
                  child: SingleChildScrollView(
                    child: Column(
                      children: exp.splitMembers.entries
                          .map(
                            (e) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 10,
                                        backgroundColor: isDark ? Colors.grey[800] : Colors.grey[100],
                                        child: Icon(
                                          Icons.person,
                                          size: 12,
                                          color: isDark ? Colors.grey[300] : Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        e.key == exp.paidBy
                                            ? "Payer (You/User)"
                                            : "Member",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                          color: textColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    "Rs. ${e.value.toStringAsFixed(2)}",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Actions
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Row(
              children: [
                // Delete Button
                Consumer(
                  builder: (context, ref, child) {
                    return TextButton.icon(
                      onPressed: () {
                        // Demo Logic
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Delete functionality requires Repository access",
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      label: const Text(
                        "Delete",
                        style: TextStyle(color: Colors.red),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        backgroundColor: Colors.red.withOpacity(0.05),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    );
                  },
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? Colors.grey[800] : Colors.grey[900],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                  ),
                  child: const Text("Close"),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _buildInfoItem(IconData icon, String label, String value, Color textColor) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: textColor),
      ),
    ],
  );
}
