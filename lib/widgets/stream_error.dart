import 'package:flutter/material.dart';

/// Shown when a Firestore stream errors out — most commonly because a
/// composite index hasn't been created yet for a query that filters on one
/// field and orders by another. The raw error text (visible here) usually
/// contains a clickable link to auto-create the missing index; check the
/// `flutter run` console/logcat for the same message with a working link.
class StreamError extends StatelessWidget {
  final Object? error;
  const StreamError({super.key, this.error});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Something went wrong loading this data:\n$error\n\n'
          'If this mentions a missing index, check the terminal/logcat output '
          'for a link to create it in Firebase, or open Firestore → Indexes '
          'in the Firebase console.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }
}
