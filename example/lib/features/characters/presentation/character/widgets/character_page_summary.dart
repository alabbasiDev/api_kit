import 'package:api_kit/api_kit.dart';
import 'package:flutter/material.dart' hide Page;

import '../../../models/character.dart';

final class CharacterPageSummary extends StatelessWidget {
  const CharacterPageSummary({super.key, required this.page});

  final Page<Character> page;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Page ${page.currentPage}/${page.lastPage}',
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          '${page.items.length} items, total ${page.total}, '
          'hasMore=${page.hasMore}',
        ),
      ],
    );
  }
}
