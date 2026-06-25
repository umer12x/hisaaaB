import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import '../../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/feature_providers.dart';
import 'group_detail_screen.dart';
import '../friends/friends_screen.dart'; // Import Friends Screen content

class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key});

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> with SingleTickerProviderStateMixin {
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
        title: const Text("Community"), 
        bottom: TabBar(
          controller: _tabController,
          labelColor: Theme.of(context).brightness == Brightness.dark ? AppColors.primaryDark : Theme.of(context).primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Theme.of(context).brightness == Brightness.dark ? AppColors.primaryDark : Theme.of(context).primaryColor,
          tabs: const [
            Tab(text: "My Groups"),
            Tab(text: "Friends"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildGroupsTab(),
          const FriendsScreen(isEmbedded: true), 
        ],
      ),
    );
  }

  Widget _buildGroupsTab() {
    final groupsAsync = ref.watch(userGroupsProvider);
    return groupsAsync.when(
      data: (groups) {
        if (groups.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Lottie.network(
                  'https://assets10.lottiefiles.com/packages/lf20_w51pcehl.json', // Empty Box
                  height: 200,
                  errorBuilder: (context, error, stackTrace) => Icon(Icons.group_off_rounded, size: 64, color: Colors.grey[300]),
                ),
                const SizedBox(height: 16),
                const Text("No groups yet", style: TextStyle(color: Colors.grey)),
                TextButton(onPressed: () => _showCreateGroupDialog(context, ref), child: const Text("Create one now"))
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: groups.length,
          itemBuilder: (context, index) {
            final group = groups[index];
            final primaryColor = Theme.of(context).brightness == Brightness.dark ? AppColors.primaryDark : Theme.of(context).primaryColor;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              // Use theme card color
              color: Theme.of(context).cardTheme.color,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.group, color: primaryColor),
                ),
                title: Text(group.groupName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text("Active today"), // Placeholder for real activity
                trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GroupDetailScreen(group: group),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text("Error: $e")),
    );
  }

  void _showCreateGroupDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Create Group"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: "Group Name", border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                 final myId = ref.read(authProvider).value!.uid;
                 ref.read(groupRepositoryProvider).createGroup(controller.text.trim(), myId);
                 ref.refresh(userGroupsProvider);
                 Navigator.pop(ctx);
              }
            },
            child: const Text("Create"),
          )
        ],
      )
    );
  }

  void _showAddFriendDialog(BuildContext context, WidgetRef ref) {
    // Re-implementing simplified add friend dialog here for FAB context
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Add Friend"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: "Email/Username", border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              // ... logic similar to FriendsScreen ...
              // For brevity, assuming user knows this exists in FriendsScreen.
              // We should probably extract this logic to a provider or mixin if reused widely.
              Navigator.pop(ctx); 
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please use the specific Add Friend button inside the Friends list for full search flows for now.")));
            },
            child: const Text("Search"),
          )
        ],
      )
    );
  }
}
