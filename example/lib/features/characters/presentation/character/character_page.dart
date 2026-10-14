import 'dart:async';

import 'package:api_kit/api_kit.dart';
import 'package:flutter/material.dart' hide Page;

import '../../../../core/example_dio.dart';
import '../../data/character_demo_api.dart';
import '../../models/character.dart';
import 'widgets/character_page_body.dart';

/// Screen for GET /character?page=.
final class CharacterPage extends StatefulWidget {
  const CharacterPage({super.key});

  @override
  State<CharacterPage> createState() => _CharacterPageState();
}

final class _CharacterPageState extends State<CharacterPage> {
  late final CharacterDemoApi _api;
  int _pageNumber = 1;
  bool _isBusy = false;
  Page<Character>? _page;
  ApiError? _failure;
  ApiContractError? _contractError;

  @override
  void initState() {
    super.initState();
    _api = CharacterDemoApi(
      createExampleDio(baseUrl: 'https://rickandmortyapi.com/api/'),
    );
    unawaited(_load(1));
  }

  Future<void> _load(int page) async {
    setState(() => _isBusy = true);
    try {
      final ApiResult<Page<Character>> result = await _api.listCharacters(
        page: page,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _pageNumber = page;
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

  void _applyResult(ApiResult<Page<Character>> result) {
    switch (result) {
      case ApiSuccess<Page<Character>>(:final Page<Character> data):
        _page = data;
        _failure = null;
        _contractError = null;
      case ApiFailure<Page<Character>>(:final ApiError error):
        _page = null;
        _failure = error;
        _contractError = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Page<Character>? page = _page;
    final bool canGoPrevious = !_isBusy && _pageNumber > 1;
    final bool canGoNext = !_isBusy && page != null && page.hasMore;
    return Scaffold(
      appBar: AppBar(title: const Text('GET /character?page=')),
      body: CharacterPageBody(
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
