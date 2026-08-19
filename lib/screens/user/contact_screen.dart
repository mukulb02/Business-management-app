import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';
import '../../utils/validators.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/app_back_button.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    setState(() => _sending = true);
    try {
      await context.read<FirestoreService>().sendContactMessage(
            userId: user.uid,
            name: user.name,
            email: user.email,
            message: _messageCtrl.text.trim(),
          );
      _messageCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message sent — we will get back to you soon')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact Us'),
        leading: const AppBackButton(fallback: '/shop'),
        actions: const [ShopAppBarAction()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: const Text('Call / WhatsApp'),
                    subtitle: const Text(AppConstants.supportPhone),
                    onTap: () => launchUrl(Uri.parse('tel:${AppConstants.supportPhone}')),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.email_outlined),
                    title: const Text('Email'),
                    subtitle: const Text(AppConstants.supportEmail),
                    onTap: () => launchUrl(Uri.parse('mailto:${AppConstants.supportEmail}')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Send us a message', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),
            if (user == null)
              Card(
                color: AppColors.primary.withOpacity(0.06),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sign in to send us a message directly — or just call/WhatsApp/email us above any time.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => context.push(
                          '/login?next=${Uri.encodeComponent(GoRouterState.of(context).uri.toString())}',
                        ),
                        child: const Text('Sign In'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Form(
                key: _formKey,
                child: TextFormField(
                  controller: _messageCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(hintText: 'How can we help?', alignLabelWithHint: true),
                  validator: (v) => Validators.required(v, field: 'Message'),
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Send Message', isLoading: _sending, onPressed: _send),
            ],
          ],
        ),
      ),
    );
  }
}
