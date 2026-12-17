import 'package:example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Example showcase renders core sections', (tester) async {
    await tester.pumpWidget(const DateDifferenceExampleApp());

    expect(find.text('Flutter Date Difference'), findsOneWidget);
    expect(find.text('Language & Formatting Options'), findsOneWidget);
    expect(find.text('Date Difference (Between Two Dates)'), findsOneWidget);
  });
}
