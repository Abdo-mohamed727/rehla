import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genui/genui.dart' as genui;
import 'package:rehla/features/chat/chat_controller.dart';
import 'package:rehla/features/chat/chat_message.dart';
import 'package:rehla/features/chat/chat_screen.dart';
import 'package:rehla/genui/travel_ai.dart';
import 'package:rehla/genui/travel_catalog.dart';

void main() {
  test('sendMessage adds user text and streamed AI text', () async {
    final travelAi = _FakeTravelAi();
    final controller = ChatController(travelAi: travelAi);
    addTearDown(controller.dispose);

    await controller.sendMessage('Plan a trip');

    expect(controller.isLoading, isFalse);
    expect(controller.messages[1], isA<ChatMessage>());
    expect((controller.messages[1] as ChatMessage).text, 'Plan a trip');
    expect((controller.messages[1] as ChatMessage).isUser, isTrue);
    expect(
      (controller.messages[2] as ChatMessage).text,
      'Reply to Plan a trip',
    );
    expect((controller.messages[2] as ChatMessage).isUser, isFalse);
  });

  test('retry resends the last user message after an error', () async {
    final travelAi = _FakeTravelAi()..failNextRequest = true;
    final controller = ChatController(travelAi: travelAi);
    addTearDown(controller.dispose);

    await controller.sendMessage('Plan a trip');

    expect(controller.isLoading, isFalse);
    expect(controller.errorMessage, contains('Unable to get a reply'));

    await controller.retryLastMessage();

    expect(travelAi.sentMessages, ['Plan a trip', 'Plan a trip']);
    expect(controller.errorMessage, isNull);
    expect(
      controller.messages.whereType<ChatMessage>().where(
        (message) => message.isUser,
      ),
      hasLength(1),
    );
    expect(controller.messages.last, isA<ChatMessage>());
    expect(
      (controller.messages.last as ChatMessage).text,
      'Reply to Plan a trip',
    );
  });

  testWidgets('screen offers retry after a GenUI transport error', (
    tester,
  ) async {
    final travelAi = _FakeTravelAi()..failNextRequest = true;
    await tester.pumpWidget(MaterialApp(home: ChatScreen(travelAi: travelAi)));

    await tester.enterText(find.byType(TextField), 'Plan a trip');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();

    expect(find.text('Retry'), findsOneWidget);
    expect(find.textContaining('Unable to get a reply'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Reply to Plan a trip'), findsOneWidget);
    expect(travelAi.sentMessages, ['Plan a trip', 'Plan a trip']);
  });
}

class _FakeTravelAi implements TravelAi {
  final _eventsController = StreamController<genui.ConversationEvent>.broadcast(
    sync: true,
  );
  final _surfaceController = genui.SurfaceController(catalogs: [travelCatalog]);
  final List<String> sentMessages = [];
  var failNextRequest = false;

  @override
  genui.SurfaceController get surfaceController => _surfaceController;

  @override
  Stream<genui.ConversationEvent> get events => _eventsController.stream;

  @override
  Future<void> sendUserMessage(String text) async {
    sentMessages.add(text);
    if (failNextRequest) {
      failNextRequest = false;
      _eventsController.add(
        genui.ConversationError(StateError('Simulated service failure')),
      );
      return;
    }

    _eventsController.add(genui.ConversationContentReceived('Reply to $text'));
  }

  @override
  void dispose() {
    _eventsController.close();
    _surfaceController.dispose();
  }
}
