import 'package:api_kit/api_kit.dart';
import 'package:flutter/material.dart';

/// Readable panel for an [ApiFailure].
final class FailurePanel extends StatelessWidget {
  const FailurePanel({super.key, required this.error});

  final ApiError error;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int? statusCode = switch (error) {
      HttpError(:final int statusCode) => statusCode,
      _ => null,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(error.runtimeType.toString(), style: textTheme.titleMedium),
            if (statusCode != null) ...<Widget>[
              const SizedBox(height: 8),
              Text('HTTP $statusCode'),
            ],
            const SizedBox(height: 8),
            Text(error.message ?? error.code ?? 'No message'),
          ],
        ),
      ),
    );
  }
}
