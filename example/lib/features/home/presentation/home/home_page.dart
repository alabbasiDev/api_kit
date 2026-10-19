import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/example_dio.dart';
import '../../../characters/presentation/character/character_page.dart';
import '../../../posts/presentation/missing_post/missing_post_page.dart';
import '../../../posts/presentation/post/post_page.dart';
import '../../../posts/presentation/post_list/post_list_page.dart';
import '../../../posts/presentation/wrong_schema/wrong_schema_page.dart';
import '../../../products/presentation/product/product_page.dart';
import 'widgets/example_demo_button.dart';

/// Menu of live JSONPlaceholder, Rick and Morty, and DummyJSON demos.
final class ExampleHomePage extends StatefulWidget {
  /// Creates the demo home page.
  const ExampleHomePage({super.key});

  @override
  State<ExampleHomePage> createState() => _ExampleHomePageState();
}

final class _ExampleHomePageState extends State<ExampleHomePage> {
  late final Dio _placeholderDio;
  late final Dio _characterDio;
  late final Dio _productDio;

  @override
  void initState() {
    super.initState();
    // One client per base URL. A Dio keeps one connection pool, so the
    // post screens reuse the open connection and the same interceptors
    // instead of opening a new client per screen.
    // Rick and Morty and DummyJSON are different hosts, so each gets
    // its own client. dispose closes all of them.
    _placeholderDio = createExampleDio();
    _characterDio = createExampleDio(
      baseUrl: 'https://rickandmortyapi.com/api/',
    );
    _productDio = createExampleDio(baseUrl: 'https://dummyjson.com/');
  }

  @override
  void dispose() {
    _placeholderDio.close(force: true);
    _characterDio.close(force: true);
    _productDio.close(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('api_kit example')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: <Widget>[
          const Text('Tap an endpoint to open its screen.'),
          const SizedBox(height: 16),
          ExampleDemoButton(
            label: 'GET /posts/1 (httpOnly) - PostPage',
            page: PostPage(dio: _placeholderDio),
          ),
          ExampleDemoButton(
            label: 'GET /posts?_limit=10 (httpOnly list) - PostListPage',
            page: PostListPage(dio: _placeholderDio),
          ),
          ExampleDemoButton(
            label: 'GET /character?page=1 (httpOnly page) - CharacterPage',
            page: CharacterPage(dio: _characterDio),
          ),
          ExampleDemoButton(
            label: 'GET /products?limit=10&skip=20 (offset page) - ProductPage',
            page: ProductPage(dio: _productDio),
          ),
          ExampleDemoButton(
            label: 'GET missing post (httpOnly 404) - MissingPostPage',
            page: MissingPostPage(dio: _placeholderDio),
          ),
          ExampleDemoButton(
            label: 'GET post with errorFlag (contract error) - WrongSchemaPage',
            page: WrongSchemaPage(dio: _placeholderDio),
          ),
        ],
      ),
    );
  }
}
