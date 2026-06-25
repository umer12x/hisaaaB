import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../../core/theme.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isObscure = true;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    ref.listen(authProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error.toString()), backgroundColor: AppColors.error),
        );
      } else if (next.value != null) {
        // Success, pop to login or splash (since repo auto-logs in, splash will handle MainWrapper)
        // Usually, creation logs them in. Check if mounted?
        // But splash checks authProvider state, which just updated to data(user).
        // Since we are pushed on top of splash -> login stack, we might need to pop.
        // Or cleaner: AuthProvider state change triggers listeners.
        // Actually simplest is just pop logic in Login or Splash, but let's handle it here:
        Navigator.popUntil(context, (route) => route.isFirst); 
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                Text(
                  "Create Account",
                  style: AppTextStyles.h1,
                ),
                const SizedBox(height: 8),
                Text(
                  "Start your digital collecting journey.",
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: 32),

                // Username
                _buildInputLabel("Username", Icons.person_outline),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(hintText: "Username"),
                  validator: (v) => v!.isEmpty ? "Enter username" : null,
                ),
                const SizedBox(height: 24),

                // Email
                _buildInputLabel("Email", Icons.email_outlined),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(hintText: "Email"),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => v!.contains('@') ? null : "Invalid email",
                ),
                const SizedBox(height: 24),

                 // Phone
                _buildInputLabel("Phone", Icons.phone_outlined),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(hintText: "Phone"),
                  keyboardType: TextInputType.phone,
                  validator: (v) => v!.isEmpty ? "Enter phone" : null,
                ),
                const SizedBox(height: 24),


                // Password
                _buildInputLabel("Password", Icons.lock_outline),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    hintText: "Password",
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isObscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: Colors.grey,
                      ),
                      onPressed: () {
                        setState(() {
                          _isObscure = !_isObscure;
                        });
                      },
                    ),
                  ),
                  obscureText: _isObscure,
                  validator: (v) => v!.length < 6 ? "Password too short" : null,
                ),
                
                const SizedBox(height: 48),

                ElevatedButton(
                  onPressed: authState.isLoading
                      ? null
                      : () {
                          if (_formKey.currentState!.validate()) {
                            ref.read(authProvider.notifier).signup(
                                  email: _emailController.text.trim(),
                                  password: _passwordController.text.trim(),
                                  username: _nameController.text.trim(),
                                  phone: _phoneController.text.trim(),
                                );
                          }
                        },
                  child: authState.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("SIGN UP"),
                ),

                const SizedBox(height: 32),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Already have an account? ", style: AppTextStyles.bodyMedium),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Text("Log In", style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label, IconData icon) {
     return Row(
       children: [
         Icon(icon, size: 18, color: AppColors.textSecondary),
         const SizedBox(width: 8),
         Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
       ],
     );
  }
}
