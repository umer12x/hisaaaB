import 'package:flutter/material.dart';

class UIHelper {
  static IconData getIconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.fastfood_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'entertainment':
        return Icons.movie_creation_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'bills':
        return Icons.receipt_long_rounded;
      case 'settlement':
        return Icons.handshake_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  static Color getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Colors.orange;
      case 'transport':
        return Colors.blue;
      case 'entertainment':
        return Colors.pink;
      case 'shopping':
        return Colors.purple;
      case 'bills':
        return Colors.teal;
      case 'settlement':
        return Colors.green;
      default:
        return Colors.indigo;
    }
  }
}
