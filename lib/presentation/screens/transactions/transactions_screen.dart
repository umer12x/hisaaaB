import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/feature_providers.dart';
import '../../../core/theme.dart';
import '../../../domain/entities/transaction_entity.dart';

class TransactionsScreen extends ConsumerWidget {
  final bool isEmbedded;
  const TransactionsScreen({super.key, this.isEmbedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myUid = ref.watch(authProvider).value?.uid;
    final transactionsAsync = ref.watch(transactionsListProvider); 

    final content = transactionsAsync.when(
        data: (transactions) {
          if (transactions.isEmpty) return const Center(child: Text("No transactions yet."));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: transactions.length,
            itemBuilder: (context, index) {
               final txn = transactions[index];
               final isPayer = txn.payerId == myUid;
               
               return Card(
                 margin: const EdgeInsets.only(bottom: 12),
                 child: ListTile(
                   leading: CircleAvatar(
                     backgroundColor: isPayer ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                     child: Icon(
                       isPayer ? Icons.arrow_outward : Icons.arrow_downward, 
                       color: isPayer ? Colors.red : Colors.green
                     ),
                   ),
                   title: Text(isPayer ? "Payment Sent" : "Payment Received", style: const TextStyle(fontWeight: FontWeight.bold)),
                   subtitle: Text(DateFormat('MMM d, yyyy • h:mm a').format(DateTime.fromMillisecondsSinceEpoch(txn.time))),
                   trailing: Column(
                     mainAxisAlignment: MainAxisAlignment.center,
                     crossAxisAlignment: CrossAxisAlignment.end,
                     children: [
                       Text(
                         "Rs. ${txn.amount.toStringAsFixed(2)}", 
                         style: TextStyle(
                           color: isPayer ? Colors.red : Colors.green, 
                           fontWeight: FontWeight.bold, 
                           fontSize: 16
                         )
                       ),
                       Text(txn.status.toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.grey)),
                     ],
                   ),
                 ),
               );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text("Error: $e")),
      );

    if (isEmbedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Transactions")),
      body: content,
    );
  }
}
