import 'package:flutter/material.dart';

import '../../models/placeholder_post.dart';

/// Card showing a JSONPlaceholder post.
final class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post});

  final PlaceholderPost post;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Post #${post.id}', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('User ${post.userId}', style: textTheme.labelMedium),
            const SizedBox(height: 8),
            Text(post.title, style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(post.body),
          ],
        ),
      ),
    );
  }
}
