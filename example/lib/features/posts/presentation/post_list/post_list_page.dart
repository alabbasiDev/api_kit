import 'dart:async';

import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../data/placeholder_demo_api.dart';
import '../../models/placeholder_post.dart';
import 'widgets/post_list_page_body.dart';

/// Screen for GET /posts?_limit=10.
final class PostListPage extends StatefulWidget {
  const PostListPage({super.key, required this.dio});

  final Dio dio;

  @override
  State<PostListPage> createState() => _PostListPageState();
}

final class _PostListPageState extends State<PostListPage> {
  late final PlaceholderDemoApi _api;
  bool _isBusy = false;
  List<PlaceholderPost> _posts = const <PlaceholderPost>[];
  ApiError? _failure;
  ApiContractError? _contractError;

  @override
  void initState() {
    super.initState();
    _api = PlaceholderDemoApi(widget.dio);
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _isBusy = true);
    try {
      final ApiResult<List<PlaceholderPost>> result = await _api.listPosts();
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _applyResult(result);
      });
    } on ApiContractError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _posts = const <PlaceholderPost>[];
        _failure = null;
        _contractError = error;
      });
    }
  }

  void _applyResult(ApiResult<List<PlaceholderPost>> result) {
    switch (result) {
      case ApiSuccess<List<PlaceholderPost>>(:final List<PlaceholderPost> data):
        _posts = data;
        _failure = null;
        _contractError = null;
      case ApiFailure<List<PlaceholderPost>>(:final ApiError error):
        _posts = const <PlaceholderPost>[];
        _failure = error;
        _contractError = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GET /posts?_limit=10')),
      body: PostListPageBody(
        isBusy: _isBusy,
        posts: _posts,
        failure: _failure,
        contractError: _contractError,
      ),
    );
  }
}
