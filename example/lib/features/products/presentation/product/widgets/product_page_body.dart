import 'package:api_kit/api_kit.dart';
import 'package:flutter/material.dart' hide Page;

import '../../../../../shared/widgets/contract_error_panel.dart';
import '../../../../../shared/widgets/failure_panel.dart';
import '../../../models/product.dart';
import 'product_page_controls.dart';
import 'product_page_summary.dart';
import 'product_row.dart';

final class ProductPageBody extends StatelessWidget {
  const ProductPageBody({
    super.key,
    required this.isBusy,
    required this.page,
    required this.failure,
    required this.contractError,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
  });

  final bool isBusy;
  final Page<Product>? page;
  final ApiError? failure;
  final ApiContractError? contractError;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final Page<Product>? page = this.page;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (isBusy) const LinearProgressIndicator(),
        if (failure != null) FailurePanel(error: failure!),
        if (contractError != null) ContractErrorPanel(error: contractError!),
        if (page != null) ...<Widget>[
          ProductPageSummary(page: page),
          const SizedBox(height: 12),
          ProductPageControls(
            canGoPrevious: canGoPrevious,
            canGoNext: canGoNext,
            onPrevious: onPrevious,
            onNext: onNext,
          ),
          const SizedBox(height: 12),
          for (final Product product in page.items)
            ProductRow(product: product),
        ],
      ],
    );
  }
}
