import 'package:api_kit/api_kit.dart';
import 'package:flutter/material.dart';

import '../../../../../shared/widgets/contract_error_panel.dart';
import '../../../../../shared/widgets/failure_panel.dart';
import '../../../models/placeholder_post.dart';
import '../../widgets/post_card.dart';

final class PostListPageBody extends StatelessWidget {
  const PostListPageBody({
    super.key,
    required this.isBusy,
    required this.posts,
    required this.failure,
    required this.contractError,
  });

  final bool isBusy;
  final List<PlaceholderPost> posts;
  final ApiError? failure;
  final ApiContractError? contractError;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (isBusy) const LinearProgressIndicator(),
        if (failure != null) FailurePanel(error: failure!),
        if (contractError != null) ContractErrorPanel(error: contractError!),
        for (final PlaceholderPost post in posts) PostCard(post: post),
      ],
    );
  }
}
