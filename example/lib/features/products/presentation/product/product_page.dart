import 'dart:async';

import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart' hide Page;

import '../../data/product_demo_api.dart';
import '../../models/product.dart';
import 'widgets/product_page_body.dart';

/// Screen for GET /products?limit=10&skip=20.
final class ProductPage extends StatefulWidget {
  const ProductPage({super.key, required this.dio});

  final Dio dio;

  @override
  State<ProductPage> createState() => _ProductPageState();
}

final class _ProductPageState extends State<ProductPage> {
  static const int _initialPage = 1;
  late final ProductDemoApi _api;
  int _pageNumber = _initialPage;
  bool _isBusy = false;
  Page<Product>? _page;
  ApiError? _failure;
  ApiContractError? _contractError;

  @override
  void initState() {
    super.initState();
    _api = ProductDemoApi(widget.dio);
    unawaited(_load(_initialPage));
  }

  Future<void> _load(int page) async {
    setState(() => _isBusy = true);
    try {
      final ApiResult<Page<Product>> result = await _api.listProducts(
        page: page,
      );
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
        _page = null;
        _failure = null;
        _contractError = error;
      });
    }
  }

  void _applyResult(ApiResult<Page<Product>> result) {
    switch (result) {
      case ApiSuccess<Page<Product>>(:final Page<Product> data):
        _page = data;
        _pageNumber = data.currentPage;
        _failure = null;
        _contractError = null;
      case ApiFailure<Page<Product>>(:final ApiError error):
        _page = null;
        _failure = error;
        _contractError = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Page<Product>? page = _page;
    final bool canGoPrevious = !_isBusy && _pageNumber > 1;
    final bool canGoNext = !_isBusy && page != null && page.hasMore;
    return Scaffold(
      appBar: AppBar(title: const Text('GET /products?limit=10&skip=')),
      body: ProductPageBody(
        isBusy: _isBusy,
        page: page,
        failure: _failure,
        contractError: _contractError,
        canGoPrevious: canGoPrevious,
        canGoNext: canGoNext,
        onPrevious: () => unawaited(_load(_pageNumber - 1)),
        onNext: () => unawaited(_load(_pageNumber + 1)),
      ),
    );
  }
}
