import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehla/features/chat/chat_controller.dart';
import 'package:rehla/features/chat/chat_screen.dart';
import 'package:rehla/genui/ai_service.dart';

void main() {
  test('messages are exposed as an unmodifiable list', () {
    final controller = ChatController(aiService: _FakeAiService());
    addTearDown(controller.dispose);

    expect(
      () => controller.messages.add(controller.messages.first),
      throwsUnsupportedError,
    );
  });

  test('sendMessage adds the user message and the AI reply', () async {
    final service = _FakeAiService();
    final controller = ChatController(aiService: service);
    addTearDown(controller.dispose);

    final sendFuture = controller.sendMessage('Plan a trip');

    expect(controller.isLoading, isTrue);
    expect(controller.messages.last.text, 'Plan a trip');
    expect(controller.messages.last.isUser, isTrue);

    await sendFuture;

    expect(controller.isLoading, isFalse);
    expect(controller.messages.last.text, 'Reply to Plan a trip');
    expect(controller.messages.last.isUser, isFalse);
  });

  test('retry resends the last user message after a failure', () async {
    final service = _FakeAiService()..failNextRequest = true;
    final controller = ChatController(aiService: service);
    addTearDown(controller.dispose);

    await controller.sendMessage('Plan a trip');

    expect(controller.isLoading, isFalse);
    expect(controller.errorMessage, contains('Unable to get a reply'));

    await controller.retryLastMessage();

    expect(service.sentMessages, ['Plan a trip', 'Plan a trip']);
    expect(controller.errorMessage, isNull);
    expect(
      controller.messages.where((message) => message.isUser),
      hasLength(1),
    );
    expect(controller.messages.last.text, 'Reply to Plan a trip');
  });

  testWidgets('screen offers retry after a service error', (tester) async {
    final service = _FakeAiService()..failNextRequest = true;
    await tester.pumpWidget(MaterialApp(home: ChatScreen(aiService: service)));

    await tester.enterText(find.byType(TextField), 'Plan a trip');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    await tester.pump();

    expect(find.text('Retry'), findsOneWidget);
    expect(find.textContaining('Unable to get a reply'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Reply to Plan a trip'), findsOneWidget);
    expect(service.sentMessages, ['Plan a trip', 'Plan a trip']);
  });
}

class _FakeAiService implements AiService {
  final List<String> sentMessages = [];
  var failNextRequest = false;

  @override
  Future<String> sendMessage(String text) async {
    sentMessages.add(text);
    if (failNextRequest) {
      failNextRequest = false;
      throw StateError('Simulated service failure');
    }
    return 'Reply to $text';
  }
}
