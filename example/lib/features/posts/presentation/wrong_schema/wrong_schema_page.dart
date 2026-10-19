import 'dart:async';

import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../data/placeholder_demo_api.dart';
import '../../models/placeholder_post.dart';
import 'widgets/wrong_schema_page_body.dart';

/// Screen for GET /posts/1 decoded with EnvelopeSchema.errorFlag.
final class WrongSchemaPage extends StatefulWidget {
  const WrongSchemaPage({super.key, required this.dio});

  final Dio dio;

  @override
  State<WrongSchemaPage> createState() => _WrongSchemaPageState();
}

final class _WrongSchemaPageState extends State<WrongSchemaPage> {
  late final PlaceholderDemoApi _api;
  bool _isBusy = false;
  PlaceholderPost? _post;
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
      final ApiResult<PlaceholderPost> result = await _api
          .getPostWithWrongSchema();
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
        _post = null;
        _failure = null;
        _contractError = error;
      });
    }
  }

  void _applyResult(ApiResult<PlaceholderPost> result) {
    switch (result) {
      case ApiSuccess<PlaceholderPost>(:final PlaceholderPost data):
        _post = data;
        _failure = null;
        _contractError = null;
      case ApiFailure<PlaceholderPost>(:final ApiError error):
        _post = null;
        _failure = error;
        _contractError = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GET /posts/1 (errorFlag)')),
      body: WrongSchemaPageBody(
        isBusy: _isBusy,
        post: _post,
        failure: _failure,
        contractError: _contractError,
      ),
    );
  }
}
