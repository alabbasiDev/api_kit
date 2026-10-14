import 'dart:async';

import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart' hide Page;

import 'models.dart';
import 'network_diagnostics.dart';
import 'sample_apis.dart';

/// Live JSONPlaceholder and Rick and Morty demos.
final class ExampleHomePage extends StatefulWidget {
  /// Creates the demo home page.
  const ExampleHomePage({super.key});

  @override
  State<ExampleHomePage> createState() => _ExampleHomePageState();
}

final class _ExampleHomePageState extends State<ExampleHomePage> {
  late final PlaceholderDemoApi _placeholderApi;
  late final CharacterDemoApi _characterApi;
  String _status = 'Live calls to jsonplaceholder.typicode.com. Needs network.';
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    final Dio placeholderDio = createExampleDio();
    final Dio characterDio = createExampleDio(
      baseUrl: 'https://rickandmortyapi.com/api/',
    );
    _placeholderApi = PlaceholderDemoApi(placeholderDio);
    _characterApi = CharacterDemoApi(characterDio);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_runStartupChecks());
    });
  }

  Future<void> _runStartupChecks() async {
    setState(() => _isBusy = true);
    final String diagnostics = await NetworkDiagnostics.runAll();
    final ApiResult<PlaceholderPost> postResult = await _placeholderApi
        .getPost();
    if (!mounted) {
      return;
    }
    setState(() {
      _isBusy = false;
      _status = '$diagnostics\n\n--- API ---\n${describeApiResult(postResult)}';
    });
  }

  Future<void> _run<T>(Future<ApiResult<T>> action) async {
    setState(() => _isBusy = true);
    try {
      final ApiResult<T> result = await action;
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _status = describeApiResult(result);
      });
    } on ApiContractError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _status = error.toString();
      });
    }
  }

  Future<void> _runDiagnostics() async {
    setState(() => _isBusy = true);
    final String report = await NetworkDiagnostics.runAll();
    if (!mounted) {
      return;
    }
    setState(() {
      _isBusy = false;
      _status = report;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('api_kit example')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: <Widget>[
          ExampleStatusPanel(status: _status, isBusy: _isBusy),
          const SizedBox(height: 16),
          ExampleDemoButton(
            label: 'Run network diagnostics (DNS / HTTP / Dio)',
            onPressed: _isBusy ? null : _runDiagnostics,
          ),
          ExampleDemoButton(
            label: 'GET /posts/1 (httpOnly)',
            onPressed: _isBusy ? null : () => _run(_placeholderApi.getPost()),
          ),
          ExampleDemoButton(
            label: 'GET /posts?_limit=10 (httpOnly list)',
            onPressed: _isBusy ? null : () => _run(_placeholderApi.listPosts()),
          ),
          ExampleDemoButton(
            label: 'GET /character?page=1 (httpOnly page)',
            onPressed: _isBusy
                ? null
                : () => _run(_characterApi.listCharacters()),
          ),
          ExampleDemoButton(
            label: 'GET missing post (httpOnly 404)',
            onPressed: _isBusy
                ? null
                : () => _run(_placeholderApi.getMissingPost()),
          ),
          ExampleDemoButton(
            label: 'GET post with errorFlag (contract error)',
            onPressed: _isBusy
                ? null
                : () => _run(_placeholderApi.getPostWithWrongSchema()),
          ),
        ],
      ),
    );
  }
}

/// Formats an [ApiResult] for the status panel.
String describeApiResult<T>(ApiResult<T> result) {
  return result.fold(
    onSuccess: (T data) {
      if (data is Page<dynamic>) {
        final Object? first = data.items.isEmpty ? 'none' : data.items.first;
        return 'OK page ${data.currentPage}/${data.lastPage} '
            '${data.items.length} items, hasMore=${data.hasMore}, first=$first';
      }
      if (data is List) {
        final Object? first = data.isEmpty ? 'none' : data.first;
        return 'OK ${data.length} items, first=$first';
      }
      return 'OK $data';
    },
    onFailure: (ApiError error) {
      return 'FAIL ${error.runtimeType}: ${error.message ?? error.code}';
    },
  );
}

final class ExampleStatusPanel extends StatelessWidget {
  const ExampleStatusPanel({
    super.key,
    required this.status,
    required this.isBusy,
  });

  final String status;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(status, style: Theme.of(context).textTheme.bodyLarge),
        if (isBusy) ...<Widget>[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
      ],
    );
  }
}

final class ExampleDemoButton extends StatelessWidget {
  const ExampleDemoButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FilledButton(onPressed: onPressed, child: Text(label)),
    );
  }
}
