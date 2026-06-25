import 'package:flutter/material.dart';
import '../../core/theme.dart';

class BalanceCard extends StatelessWidget {
  final double netBalance;

  const BalanceCard({super.key, required this.netBalance});

  @override
  Widget build(BuildContext context) {
    final isPositive = netBalance >= 0;
    // Adapt color for dark mode readiness: Primary is dark Navy, which is bad on Dark BG. 
    // But Card is white on Light Mode. On Dark Mode, Card should be Dark Surface.
    // If Card is Dark Surface, Primary (Navy) is invisible.
    // We need a brighter color for Dark Mode positive balance. 
    // AppColors.primaryDark (Indigo 200) is good for dark mode.
    
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final posColor = isDark ? AppColors.primaryDark : AppColors.primary;
    final color = isPositive ? posColor : AppColors.error;

    return Card(
      elevation: 8,
      // Removed hardcoded Colors.white. allow Theme to handle it or use surface
      color: Theme.of(context).cardTheme.color, 
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Text(
              "Total Balance",
              style: Theme.of(context).textTheme.bodyMedium, // Use Theme text style
            ),
            const SizedBox(height: 8),
            Text(
              "${isPositive ? '+' : ''}Rs. ${netBalance.toStringAsFixed(2)}",
              style: AppTextStyles.h1.copyWith(color: color),
            ),
            const SizedBox(height: 8),
            Text(
              isPositive ? "You are owed" : "You owe",
              style: AppTextStyles.bodyLarge.copyWith(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
