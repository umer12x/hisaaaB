import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../../providers/theme_provider.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isBiometricEnabled = false;
  bool _isLoadingBiometric = true;

  @override
  void initState() {
    super.initState();
    _checkBiometricStatus();
  }

  Future<void> _checkBiometricStatus() async {
    final enabled = await ref.read(authProvider.notifier).checkBiometricStatus();
    if (mounted) {
      setState(() {
        _isBiometricEnabled = enabled;
        _isLoadingBiometric = false;
      });
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
       // To enable, we need the user's password.
       // Since we don't store it in plain text in the app state usually (or maybe we do in the controller for a session? No, usually not).
       // We might need to ask them to confirm password or if they just logged in, maybe we can't do it easily without re-prompting.
       // HOWEVER, the requirement says "if user enable login with that in login section fingerprint option show".
       // The `enableBiometric` method I wrote takes email and password to store them.
       // So I need to prompt the user for their password to enable this.
       _showPasswordDialog();
    } else {
      await ref.read(authProvider.notifier).disableBiometric();
      setState(() => _isBiometricEnabled = false);
    }
  }

  void _showPasswordDialog() {
    final passwordController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Enable Fingerprint Login"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Please enter your current password to enable biometric login."),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Password"),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              final password = passwordController.text;
              final user = ref.read(authProvider).value;
              if (user != null && password.isNotEmpty) {
                 try {
                   await ref.read(authProvider.notifier).enableBiometric(user.email, password);
                   if (mounted) {
                     setState(() => _isBiometricEnabled = true);
                     ScaffoldMessenger.of(context).showSnackBar(
                       const SnackBar(content: Text("Fingerprint login enabled!")),
                     );
                   }
                 } catch (e) {
                   if (mounted) {
                     ScaffoldMessenger.of(context).showSnackBar(
                       SnackBar(content: Text("Failed to enable: $e"), backgroundColor: Colors.red),
                     );
                   }
                 }
              }
            },
            child: const Text("Enable"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    final themeMode = ref.watch(themeProvider);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    if (user == null) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(title: const Text("Profile"), elevation: 0),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Avatar
            CircleAvatar(
              radius: 60,
              backgroundColor: theme.primaryColor.withOpacity(0.1),
              backgroundImage: user.image.isNotEmpty
                  ? MemoryImage(base64Decode(user.image))
                  : null,
              child: user.image.isEmpty
                  ? Text(
                      user.username.isNotEmpty
                          ? user.username[0].toUpperCase()
                          : "?",
                      style: TextStyle(
                        fontSize: 48,
                        color: theme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            Text(
              user.username,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              user.email,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                );
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: theme.primaryColor),
                foregroundColor: theme.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.edit, size: 18),
              label: const Text("Edit Profile"),
            ),

            const SizedBox(height: 32),

            // Info Tiles
            _buildProfileItem(
              context,
              Icons.phone,
              "Phone",
              user.phone.isEmpty ? 'Not set' : user.phone,
            ),
            _buildProfileItem(
              context,
              Icons.info_outline,
              "Bio",
              user.bio.isEmpty ? 'No bio' : user.bio,
            ),
            _buildProfileItem(
              context,
              Icons.location_on,
              "Location",
              user.location.isEmpty ? 'Not set' : user.location,
            ),



            // Settings
            SwitchListTile(
              title: const Text("Dark Theme"),
              secondary: Icon(Icons.dark_mode, color: theme.iconTheme.color),
              value:
                  themeMode == ThemeMode.dark ||
                  (themeMode == ThemeMode.system && isDarkMode),
              activeColor: theme.primaryColor,
              onChanged: (val) {
                ref
                    .read(themeProvider.notifier)
                    .setTheme(val ? ThemeMode.dark : ThemeMode.light);
              },
            ),

            SwitchListTile(
              title: const Text("Login with Fingerprint"),
              secondary: Icon(Icons.fingerprint, color: theme.iconTheme.color),
              value: _isBiometricEnabled,
              activeColor: theme.primaryColor,
              onChanged: _isLoadingBiometric ? null : _toggleBiometric,
            ),

            ListTile(
              leading: Icon(Icons.security, color: theme.iconTheme.color),
              title: const Text("Privacy Checks"),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {},
            ),

            const SizedBox(height: 40),

            // Logout
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                onPressed: () => ref.read(authProvider.notifier).logout(),
                child: const Text(
                  "Logout",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20), // Bottom padding
          ],
        ),
      ),
    );
  }

  Widget _buildProfileItem(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: Theme.of(context).primaryColor),
          title: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          contentPadding: EdgeInsets.zero,
        ),
        const Divider(height: 1),
      ],
    );
  }
}
