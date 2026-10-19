import 'package:flutter/material.dart';

import '../../../models/product.dart';

final class ProductRow extends StatelessWidget {
  const ProductRow({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(product.title),
        subtitle: Text('#${product.id} · ${product.price.toStringAsFixed(2)}'),
      ),
    );
  }
}
