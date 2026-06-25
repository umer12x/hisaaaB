import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/feature_providers.dart';
import '../../../domain/entities/user_entity.dart';
import '../../widgets/user_avatar.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  final bool isEmbedded;
  const FriendsScreen({super.key, this.isEmbedded = false});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    // If embedded, we don't want another Scaffold/AppBar, just the content (TabBarView or just the body)
    // But wait, FriendsScreen HAS its own TabBar (Friends vs Requests).
    // Nested TabBars can be tricky.
    // If we are already in "Community" -> [Groups, Friends]
    // And Friends has [My Friends, Requests]
    // That's fine, but UI might be cluttered.
    
    // Let's check `isEmbedded`. If true, we return the Column directly.
    
    final content = Column(
      children: [
        Container(
           color: Theme.of(context).scaffoldBackgroundColor, // Use theme background
           child: TabBar(
             controller: _tabController,
             labelColor: Theme.of(context).primaryColor, // Dynamic Primary
             unselectedLabelColor: Colors.grey,
             tabs: const [Tab(text: "List"), Tab(text: "Requests")],
           ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildFriendsList(),
              _buildRequestsList(),
            ], 
          ),
        ),
      ],
    );

    if (widget.isEmbedded) {
       return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Friends")),
      body: content,
    );
  }
  
  // Extracted methods for cleanliness
  Widget _buildFriendsList() {
    final friendsAsync = ref.watch(friendsListProvider);
    return RefreshIndicator(
            onRefresh: () async => ref.invalidate(friendsListProvider),
            child: friendsAsync.when(
              data: (friends) {
                if (friends.isEmpty)
                  return const Center(child: Text("No friends yet"));
                return ListView.builder(
                  itemCount: friends.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final friend = friends[index];
                    return Card(
                      child: ListTile(
                        leading: UserAvatar(
                          image: friend.image,
                          username: friend.username,
                        ),
                        title: Text(friend.username),
                        subtitle: Text(friend.email),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Center(child: Text("Error: $e")),
            ),
    );
  }
  
  Widget _buildRequestsList() {
     final requestsAsync = ref.watch(friendRequestsProvider);
     return RefreshIndicator(
            onRefresh: () async => ref.invalidate(friendRequestsProvider),
            child: requestsAsync.when(
              data: (reqs) {
                if (reqs.isEmpty)
                  return const Center(child: Text("No pending requests"));
                return ListView.builder(
                  itemCount: reqs.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final req = reqs[index];
                    return Card(
                      child: FutureBuilder<UserEntity?>(
                        future: ref.read(friendRepositoryProvider).getUserById(req.userId),
                        builder: (context, snapshot) {
                          final senderName = snapshot.data?.username ?? "Loading...";
                          final senderEmail = snapshot.data?.email ?? req.userId;
                          final senderImage = snapshot.data?.image;
                          
                          return ListTile(
                            leading: UserAvatar(
                              image: senderImage,
                              username: senderName != "Loading..." ? senderName : "?",
                            ),
                            title: Text(snapshot.hasData ? senderName : "Loading..."),
                            subtitle: Text(snapshot.hasData ? senderEmail : "ID: ${req.userId}"),
                            trailing: ElevatedButton(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(friendRepositoryProvider)
                                  .acceptFriendRequest(req);
                              ref.refresh(friendsListProvider); // invalidate
                              ref.refresh(friendRequestsProvider);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      "Accepted request from ${req.userId}",
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Error: $e")),
                                );
                              }
                            }
                          },
                          child: const Text("Accept"),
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
            ),
     );
  }

  void _showAddFriendDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Add Friend"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: "Enter email or username",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final query = controller.text.trim();
              if (query.isNotEmpty) {
                try {
                  final users = await ref
                      .read(friendRepositoryProvider)
                      .searchUsers(query);
                  if (users.isNotEmpty) {
                    final myId = ref.read(authProvider).value!.uid;
                    // Check if already friends or self
                    if (users.first.uid == myId) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("You cannot add yourself."),
                          ),
                        );
                      }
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
                            "Request sent to ${users.first.username}!",
                          ),
                        ),
                      );
                    }
                  } else {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "User not found in database. Try creating a NEW account.",
                          ),
                        ),
                      );
                    }
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text("Error: $e")));
                  }
                }
              }
            },
            child: const Text("Send"),
          ),
        ],
      ),
    );
  }
}
