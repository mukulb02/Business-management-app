import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/firestore_service.dart';
import '../../utils/theme.dart';
import '../../widgets/stream_error.dart';

class ContactMessagesScreen extends StatelessWidget {
  const ContactMessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService = context.watch<FirestoreService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Contact Messages')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: firestoreService.contactMessagesStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return StreamError(error: snapshot.error);
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final messages = snapshot.data!;
          if (messages.isEmpty) {
            return const Center(child: Text('No messages yet'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: messages.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final m = messages[i];
              final resolved = m['resolved'] == true;
              final createdAt = DateTime.tryParse(m['createdAt']?.toString() ?? '');

              return Card(
                color: resolved ? null : AppColors.primary.withOpacity(0.05),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(m['name'] ?? 'Unknown',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          ),
                          if (!resolved)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('New',
                                  style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (createdAt != null)
                        Text(DateFormat('dd MMM yyyy, hh:mm a').format(createdAt),
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 10),
                      Text(m['message'] ?? ''),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => launchUrl(Uri.parse('mailto:${m['email']}')),
                            icon: const Icon(Icons.email_outlined, size: 18),
                            label: Text(m['email'] ?? '', overflow: TextOverflow.ellipsis),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => firestoreService.setContactMessageResolved(m['id'], !resolved),
                            icon: Icon(
                              resolved ? Icons.replay_outlined : Icons.check_circle_outline,
                              size: 18,
                            ),
                            label: Text(resolved ? 'Reopen' : 'Mark Resolved'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
