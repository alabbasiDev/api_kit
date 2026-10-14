import 'package:api_kit/api_kit.dart';
import 'package:flutter/material.dart';

/// Readable panel for a strict-mode [ApiContractError].
final class ContractErrorPanel extends StatelessWidget {
  const ContractErrorPanel({super.key, required this.error});

  final ApiContractError error;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(error.toString()),
      ),
    );
  }
}
