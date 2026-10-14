import 'package:flutter/material.dart';

import '../../../characters/presentation/character/character_page.dart';
import '../../../posts/presentation/missing_post/missing_post_page.dart';
import '../../../posts/presentation/post/post_page.dart';
import '../../../posts/presentation/post_list/post_list_page.dart';
import '../../../posts/presentation/wrong_schema/wrong_schema_page.dart';
import 'widgets/example_demo_button.dart';

/// Menu of live JSONPlaceholder and Rick and Morty demos.
final class ExampleHomePage extends StatelessWidget {
  /// Creates the demo home page.
  const ExampleHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('api_kit example')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: const <Widget>[
          Text('Tap an endpoint to open its screen.'),
          SizedBox(height: 16),
          ExampleDemoButton(label: 'GET /posts/1 (httpOnly)', page: PostPage()),
          ExampleDemoButton(
            label: 'GET /posts?_limit=10 (httpOnly list)',
            page: PostListPage(),
          ),
          ExampleDemoButton(
            label: 'GET /character?page=1 (httpOnly page)',
            page: CharacterPage(),
          ),
          ExampleDemoButton(
            label: 'GET missing post (httpOnly 404)',
            page: MissingPostPage(),
          ),
          ExampleDemoButton(
            label: 'GET post with errorFlag (contract error)',
            page: WrongSchemaPage(),
          ),
        ],
      ),
    );
  }
}
