import 'package:api_kit_example/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows live JSONPlaceholder demo actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ApiKitExampleApp());
    expect(find.text('GET /posts/1 (httpOnly) - PostPage'), findsOneWidget);
    expect(
      find.text('GET /posts?_limit=10 (httpOnly list) - PostListPage'),
      findsOneWidget,
    );
    expect(
      find.text('GET /character?page=1 (httpOnly page) - CharacterPage'),
      findsOneWidget,
    );
    expect(
      find.text('GET /products?limit=10&skip=20 (offset page) - ProductPage'),
      findsOneWidget,
    );
    expect(
      find.text('GET missing post (httpOnly 404) - MissingPostPage'),
      findsOneWidget,
    );
    expect(
      find.text('GET post with errorFlag (contract error) - WrongSchemaPage'),
      findsOneWidget,
    );
  });
}
