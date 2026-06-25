import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../../data/models/expense_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/feature_providers.dart';
import '../../../domain/entities/user_entity.dart';

// Steps:
// 1. Enter Amount & Description
// 2. Select Payer (Default Me)
// 3. Select Split Members (Friends/Group)
// 4. Submit

class AddExpenseScreen extends ConsumerStatefulWidget {
  final String? preSelectedGroupId;
  const AddExpenseScreen({super.key, this.preSelectedGroupId});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _amountController = TextEditingController();
  final _descController = TextEditingController();

  List<UserEntity> _selectedFriends = [];
  bool _isLoading = false;
  String? _selectedGroupId;

  @override
  void initState() {
    super.initState();
    if (widget.preSelectedGroupId != null) {
      _selectedGroupId = widget.preSelectedGroupId;
      _isGroupSplit = true; // Default to group split
      _loadGroupMembers(_selectedGroupId!);
    }
  }

  Future<void> _loadGroupMembers(String groupId) async {
    setState(() => _isLoading = true);
    try {
      final members = await ref
          .read(groupRepositoryProvider)
          .getGroupMembers(groupId);
      final myId = ref.read(authProvider).value?.uid;
      final others = members.where((m) => m.uid != myId).toList();
      if (mounted) {
        setState(() {
          _selectedFriends = others;
        });
      }
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _selectedCategory = 'Food';
  final List<String> _categories = [
    'Food',
    'Transport',
    'Entertainment',
    'Shopping',
    'Bills',
    'Other',
  ];
  bool _isGroupSplit = false; // Add this state variable

  void _submit() async {
    if (_amountController.text.isEmpty || _descController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Enter details")));
      return;
    }

    final me = ref.read(authProvider).value!;
    final allParticipants = [me, ..._selectedFriends];
    final amount = double.tryParse(_amountController.text) ?? 0;

    if (amount <= 0) return;

    final splitAmount = amount / allParticipants.length;

    final Map<String, double> splits = {};
    for (var u in allParticipants) {
      splits[u.uid] = splitAmount;
    }

    setState(() => _isLoading = true);

    try {
      final expense = ExpenseModel(
        id: '',
        description: _descController.text,
        groupId: _selectedGroupId, // Pass the group ID!
        amount: amount,
        paidBy: me.uid,
        payerName: me.username, // Save real name
        category: _selectedCategory.toLowerCase(), // Save category
        splitMembers: splits,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );

      await ref.read(expenseRepositoryProvider).addExpense(expense);

      ref.refresh(allExpensesProvider);
      ref.refresh(balanceProvider);

      // Also refresh group expenses if in group view?
      // Ideally group expenses provider should exist or all expenses provider handles it.
      // Since we fetch ALL expenses for user, it covers it.

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(friendsListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text("Add Expense")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: "Description",
                prefixIcon: Icon(Icons.description),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: "Amount",
                prefixIcon: Icon(Icons.attach_money),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: "Category",
                prefixIcon: Icon(Icons.category),
              ),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedCategory = val!),
            ),
            const SizedBox(height: 16),

            // Group Selection
            // Group Selection
            Consumer(
              builder: (context, ref, _) {
                final groupsAsync = ref.watch(userGroupsProvider);
                return groupsAsync.when(
                  data: (groups) {
                    // Ensure validity of selected value
                    final isValid =
                        _selectedGroupId == null ||
                        groups.any((g) => g.id == _selectedGroupId);
                    // Deduplicate groups by id to avoid duplicate Dropdown values
                    final uniqueGroupsMap = <String, dynamic>{};
                    for (var g in groups) {
                      uniqueGroupsMap[g.id] = g;
                    }
                    final uniqueGroups = uniqueGroupsMap.values.cast().toList();

                    return DropdownButtonFormField<String?>(
                      value: isValid ? _selectedGroupId : null,
                      decoration: const InputDecoration(
                        labelText: "Group (Optional)",
                        prefixIcon: Icon(Icons.group),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text("None"),
                        ),
                        ...uniqueGroups.map(
                          (g) => DropdownMenuItem<String?>(
                            value: g.id,
                            child: Text(g.groupName),
                          ),
                        ),
                      ],
                      onChanged: widget.preSelectedGroupId != null
                          ? null
                          : (val) {
                              setState(() {
                                _selectedGroupId = val;
                                if (val != null) {
                                  _isGroupSplit =
                                      true; // Auto-switch to group split on selection
                                  _loadGroupMembers(val);
                                } else {
                                  _isGroupSplit = false;
                                  _selectedFriends.clear();
                                }
                              });
                            },
                    );
                  },
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => const SizedBox(),
                );
              },
            ),
            const SizedBox(height: 16),

            // Split Mode Toggle
            if (_selectedGroupId != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isGroupSplit = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _isGroupSplit
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              "Split with Group",
                              style: TextStyle(
                                color: _isGroupSplit
                                    ? Colors.white
                                    : Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isGroupSplit = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: !_isGroupSplit
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              "Pick Individuals",
                              style: TextStyle(
                                color: !_isGroupSplit
                                    ? Colors.white
                                    : Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Friends Selection (Only if NOT Group Split)
            if (!_isGroupSplit) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Split with Friends (Individual):",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
            ] else ...[
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text(
                  "Expense will be split equally among all group members.",
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Colors.grey,
                  ),
                ),
              ),
            ],

            if (!_isGroupSplit)
              friendsAsync.when(
                data: (friends) {
                  if (friends.isEmpty)
                    return const Text("No friends to split with.");
                  return Wrap(
                    spacing: 8,
                    children: friends.map((f) {
                      // Check logic based on objects might fail if instances differ, better use UID check
                      final isSelected = _selectedFriends.any(
                        (sf) => sf.uid == f.uid,
                      );
                      return FilterChip(
                        label: Text(f.username),
                        selected: isSelected,
                        onSelected: (sel) {
                          setState(() {
                            if (sel) {
                              if (!_selectedFriends.any(
                                (sf) => sf.uid == f.uid,
                              )) {
                                _selectedFriends.add(f);
                              }
                            } else {
                              _selectedFriends.removeWhere(
                                (sf) => sf.uid == f.uid,
                              );
                            }
                          });
                        },
                      );
                    }).toList(),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (e, s) => Text("Error loading friends: $e"),
              ),

            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text("SAVE EXPENSE"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
