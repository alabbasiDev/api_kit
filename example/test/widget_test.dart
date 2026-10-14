import 'package:api_kit_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows live JSONPlaceholder demo actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ApiKitExampleApp());
    expect(find.textContaining('jsonplaceholder.typicode.com'), findsOneWidget);
    expect(find.text('GET /posts/1 (httpOnly)'), findsOneWidget);
    expect(find.text('GET /character?page=1 (httpOnly page)'), findsOneWidget);
    expect(
      find.text('GET post with errorFlag (contract error)'),
      findsOneWidget,
    );
  });
}
