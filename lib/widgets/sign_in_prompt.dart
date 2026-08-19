import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/theme.dart';

/// Shown in place of account-specific content (orders, profile, contact
/// form) when someone is browsing the app without being signed in.
class SignInPrompt extends StatelessWidget {
  final String message;
  const SignInPrompt({super.key, this.message = 'Sign in to continue'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => context.push(
                '/login?next=${Uri.encodeComponent(GoRouterState.of(context).uri.toString())}',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              ),
              child: const Text('Sign In'),
            ),
          ],
        ),
      ),
    );
  }
}
