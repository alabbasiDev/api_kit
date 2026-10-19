import 'package:api_kit/api_kit.dart';
import 'package:flutter/material.dart' hide Page;

import '../../../models/product.dart';

final class ProductPageSummary extends StatelessWidget {
  const ProductPageSummary({super.key, required this.page});

  final Page<Product> page;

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
