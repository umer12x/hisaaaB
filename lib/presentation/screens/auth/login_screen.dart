import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import 'signup_screen.dart';
import '../../../core/theme.dart';

import '../../../main_wrapper.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _showBiometricButton = false;
  bool _isObscure = true;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
  }

  Future<void> _checkBiometricAvailability() async {
    final enabled = await ref.read(authProvider.notifier).checkBiometricStatus();
    if (mounted) {
      setState(() {
        _showBiometricButton = enabled;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    // Listen for auth changes
    ref.listen(authProvider, (previous, next) {
      print("LoginScreen: Auth State Changed. Loading: ${next.isLoading}, Error: ${next.hasError}, Value: ${next.value}");
      if (next.hasError && !next.isLoading) {
        print("LoginScreen: Error detected: ${next.error}");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error.toString()), backgroundColor: AppColors.error),
        );
      } else if (next.value != null && !next.isLoading) {
        print("LoginScreen: Login Success! Navigating to MainWrapper...");
        // Navigate to MainWrapper on success
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainWrapper()),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
             physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                   // Logo Icon
                   Container(
                     padding: const EdgeInsets.all(16),
                     decoration: BoxDecoration(
                       color: AppColors.primary,
                       borderRadius: BorderRadius.circular(20),
                       boxShadow: [
                         BoxShadow(
                           color: AppColors.primary.withOpacity(0.3),
                           blurRadius: 20,
                           offset: const Offset(0, 10),
                         )
                       ]
                     ),
                     child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 40),
                   ),
                  const SizedBox(height: 24),
                  
                  // Title
                  Text(
                    "HISAB",
                    style: AppTextStyles.h1,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Your Digital Collector",
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  
                  // Inputs
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text("EMAIL", style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.textSecondary)),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(hintText: "name@example.com"),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => v!.isEmpty ? "Enter email" : null,
                  ),
                  
                  const SizedBox(height: 24),
                  
                   Align(
                     alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("PASSWORD", style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.textSecondary)),
                         // Forgot? Removed as requested
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      hintText: "••••••••",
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
                  
                  const SizedBox(height: 32),
                  
                  // Login Button
                  ElevatedButton(
                    onPressed: authState.isLoading
                        ? null
                        : () {
                            if (_formKey.currentState!.validate()) {
                              ref.read(authProvider.notifier).login(
                                    _emailController.text.trim(),
                                    _passwordController.text.trim(),
                                  );
                            }
                          },
                    child: authState.isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("LOGIN"),
                  ),
                  
                  if (_showBiometricButton) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: authState.isLoading
                          ? null
                          : () {
                              ref.read(authProvider.notifier).loginWithBiometrics();
                            },
                      icon: const Icon(Icons.fingerprint),
                      label: const Text("Login with Fingerprint"),
                      style: OutlinedButton.styleFrom(
                         side: BorderSide.none,
                         foregroundColor: AppColors.primary,
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 32),
                  
                   Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Don't have an account? ", style: AppTextStyles.bodyMedium),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SignUpScreen()),
                          );
                        },
                        child: Text("Sign Up", style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
