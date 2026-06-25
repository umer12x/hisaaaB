import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme.dart';
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/friends/friends_screen.dart';
import 'presentation/screens/groups/groups_screen.dart';
import 'presentation/screens/activity/activity_screen.dart';
import 'presentation/screens/transactions/transactions_screen.dart';
import 'presentation/screens/profile/profile_screen.dart';
import 'presentation/screens/expense/add_expense_screen.dart';
import 'presentation/providers/feature_providers.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/screens/auth/login_screen.dart';

class MainWrapper extends ConsumerStatefulWidget {
  const MainWrapper({super.key});

  @override
  ConsumerState<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends ConsumerState<MainWrapper> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const GroupsScreen(),
    const ActivityScreen(),
    const ProfileScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _showActionSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Quick Actions",
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              _buildActionTile(
                context,
                icon: Icons.receipt_long_rounded,
                color: Colors.orange,
                label: "Add Expense",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
                  );
                },
              ),
              _buildActionTile(
                context,
                icon: Icons.group_add_rounded,
                color: Colors
                    .purple, // Changed from Blue to Purple to differ from Navy
                label: "Create Group",
                onTap: () {
                  Navigator.pop(context);
                  _showCreateGroupDialog(context);
                },
              ),
              _buildActionTile(
                context,
                icon: Icons.person_add_rounded,
                color: Colors.teal, // Changed from Green for better fit
                label: "Add Friend",
                onTap: () {
                  Navigator.pop(context);
                  _showAddFriendDialog(context);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 24),
      ),
      title: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: Colors.grey,
      ),
      onTap: onTap,
    );
  }

  void _showCreateGroupDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Create Group"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: "Group Name",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                final myId = ref.read(authProvider).value!.uid;
                ref
                    .read(groupRepositoryProvider)
                    .createGroup(controller.text.trim(), myId);
                // Assuming providers auto-refresh or are stream based, else triggering refresh might be needed
                // But since this is global, we rely on Repository to notify listeners or StreamProviders to update
                ref.invalidate(userGroupsProvider); // Force refresh
                Navigator.pop(ctx);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text("Group Created!")));
              }
            },
            child: const Text("Create"),
          ),
        ],
      ),
    );
  }

  void _showAddFriendDialog(BuildContext context) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          bool isLoading = false; // Local state for dialog

          return AlertDialog(
            title: const Text("Add Friend"),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: "Email or Username",
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: isLoading
                    ? null
                    : () async {
                        final query = controller.text.trim();
                        if (query.isNotEmpty) {
                          setState(() => isLoading = true);
                          try {
                            final users = await ref
                                .read(friendRepositoryProvider)
                                .searchUsers(query);
                            if (users.isNotEmpty) {
                              final myId = ref.read(authProvider).value!.uid;
                              if (users.first.uid == myId) {
                                if (context.mounted)
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Cannot add yourself"),
                                    ),
                                  );
                                // ignore: use_build_context_synchronously
                                Navigator.pop(ctx);
                                return;
                              }
                              await ref
                                  .read(friendRepositoryProvider)
                                  .sendFriendRequest(myId, users.first.uid);
                              if (context.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      "Request sent to ${users.first.username}",
                                    ),
                                  ),
                                );
                              }
                            } else {
                              if (context.mounted) {
                                setState(() => isLoading = false);
                                // Don't close dialog, just show error so they can try again?
                                // Or close it. Let's close it to be consistent with previous behavior but show error.
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("User not found"),
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            if (context.mounted) {
                              setState(() => isLoading = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Error: $e")),
                              );
                            }
                          }
                        }
                      },
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text("Send Request"),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Listen for logout (user becomes null) to force redirect to Login
    ref.listen(authProvider, (previous, next) {
      if (next.value == null && !next.isLoading) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    });

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _currentIndex, children: _screens),
      floatingActionButton: SizedBox(
        height: 64,
        width: 64,
        child: FloatingActionButton(
          onPressed: _showActionSheet, // Changed to show sheet
          backgroundColor: Theme.of(
            context,
          ).primaryColor, // Use dynamic theme color
          elevation: 4,
          shape: const CircleBorder(),
          child: const Icon(Icons.add, size: 32, color: Colors.white),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 10,
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.surfaceDark
            : Colors.white,
        elevation: 10,
        height: 80,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 0.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildNavItem(0, Icons.home_rounded, "Home"),
                    _buildNavItem(1, Icons.group_rounded, "Groups"),
                  ],
                ),
              ),
              const SizedBox(width: 48),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildNavItem(2, Icons.bar_chart_rounded, "Activity"),
                    _buildNavItem(3, Icons.person_rounded, "Profile"),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _currentIndex == index;
    final theme = Theme.of(context);
    // Use Accent color for selected state to differ from Primary (Navy)
    final selectedColor = AppColors.accent;
    final unselectedColor = Colors.grey;

    return InkWell(
      onTap: () => _onItemTapped(index),
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected ? selectedColor : unselectedColor,
            size: 28,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? selectedColor : unselectedColor,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
