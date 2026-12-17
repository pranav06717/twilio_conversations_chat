import 'package:flutter_test/flutter_test.dart';
import 'package:twilio_conversations_chat_example/main.dart';

void main() {
  testWidgets('Verify Twilio Conversations Example Screen loads', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TwilioConversationsExampleApp());
    expect(find.text('Twilio Conversations Demo'), findsOneWidget);
    expect(find.text('Initialize'), findsOneWidget);
  });
}
