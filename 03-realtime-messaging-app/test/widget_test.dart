import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:realtime_messaging_app/config/firebase_config.dart';
import 'package:realtime_messaging_app/main.dart';
import 'package:realtime_messaging_app/services/firebase_messaging_service.dart';
import 'package:realtime_messaging_app/services/in_memory_messaging_service.dart';

void main() {
  group('FirebaseConfig', () {
    test('placeholderUrl is well-formed', () {
      expect(FirebaseConfig.placeholderUrl, startsWith('https://'));
      expect(FirebaseConfig.normalizedBaseUrl, isNot(endsWith('/')));
    });
  });

  group('InMemoryMessagingService', () {
    test('stores messages by senderId and updates userNames separately',
        () async {
      final service = InMemoryMessagingService(initialMessages: const []);
      expect(service.isRemote, isFalse);

      await service.sendMessage(senderId: 'user1', text: 'Merhaba!');
      await service.updateUserName('user1', 'Alperen');

      final messages = await service.fetchMessages();
      final names = await service.fetchUserNames();

      expect(messages.length, 1);
      expect(messages.first.senderId, 'user1');
      expect(messages.first.text, 'Merhaba!');
      expect(names['user1'], 'Alperen');

      service.dispose();
    });
  });

  group('FirebaseMessagingService', () {
    test('fetchMessages parses and sorts messages chronologically', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(
          request.url.toString(),
          'https://example-default-rtdb.firebaseio.com/messages.json',
        );
        return http.Response(
          jsonEncode({
            'msg2': {
              'senderId': 'user2',
              'text': 'Second message',
              'timestamp': 2000,
            },
            'msg1': {
              'senderId': 'user1',
              'text': 'First message',
              'timestamp': 1000,
            },
          }),
          200,
        );
      });

      final service = FirebaseMessagingService(
        databaseUrl: 'https://example-default-rtdb.firebaseio.com/',
        isConfigured: true,
        client: mockClient,
      );

      final messages = await service.fetchMessages();
      expect(messages.length, 2);
      expect(messages[0].id, 'msg1');
      expect(messages[0].senderId, 'user1');
      expect(messages[1].id, 'msg2');
      expect(messages[1].senderId, 'user2');
    });

    test('sendMessage posts senderId + text and returns created message',
        () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['senderId'], 'user1');
        expect(body['text'], 'Hello!');
        expect(body.containsKey('senderName'), isFalse);
        return http.Response(jsonEncode({'name': '-Nx123'}), 200);
      });

      final service = FirebaseMessagingService(
        databaseUrl: 'https://example-default-rtdb.firebaseio.com',
        isConfigured: true,
        client: mockClient,
      );

      final sent = await service.sendMessage(
        senderId: 'user1',
        text: '  Hello!  ',
      );

      expect(sent.id, '-Nx123');
      expect(sent.senderId, 'user1');
      expect(sent.text, 'Hello!');
    });
  });

  group('RealtimeMessagingApp UI', () {
    testWidgets('fits on screen in local mode and updates past message names', (
      tester,
    ) async {
      final localService = InMemoryMessagingService();
      addTearDown(localService.dispose);
      await tester.pumpWidget(
        RealtimeMessagingApp(messagingService: localService),
      );

      expect(find.text('Realtime Chat'), findsOneWidget);
      expect(find.text('Pamuk'), findsOneWidget);
      expect(find.text('Tarçın'), findsOneWidget);
      expect(find.textContaining('Local demo mode'), findsOneWidget);

      // Initially neither character is selected.
      expect(find.text('Select Pamuk or Tarçın above'), findsOneWidget);

      // Tap Tarçın to select, then tap Tarçın again to deselect.
      await tester.tap(find.text('Tarçın'));
      await tester.pumpAndSettle();
      expect(find.text('Current: Tarçın'), findsOneWidget);

      await tester.tap(find.text('Tarçın'));
      await tester.pumpAndSettle();
      expect(find.text('Select Pamuk or Tarçın above'), findsOneWidget);

      // Select Pamuk to enter chat.
      await tester.tap(find.text('Pamuk'));
      await tester.pumpAndSettle();
      expect(find.text('Current: Pamuk'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Alperen');
      await tester.tap(find.text('Enter Chat'));
      await tester.pumpAndSettle();

      expect(find.text('Local'), findsNothing);
      expect(find.textContaining('Local demo mode'), findsNothing);
      expect(find.text('Alperen'), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), 'Yerel test mesajı');
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();

      expect(find.text('Yerel test mesajı'), findsOneWidget);
    });

    testWidgets('enters chat with Firebase mock and displays resolved usernames',
        (tester) async {
      final storedMessages = <String, dynamic>{
        'm1': {
          'senderId': 'user2',
          'text': 'Hey there!',
          'timestamp': DateTime(2026, 1, 1, 10, 15).millisecondsSinceEpoch,
        },
      };
      final storedUsers = <String, dynamic>{
        'user1': 'Pamuk',
        'user2': 'Zeynep',
      };

      final mockClient = MockClient((request) async {
        if (request.url.path == '/messages.json' && request.method == 'GET') {
          return http.Response(jsonEncode(storedMessages), 200);
        }
        if (request.url.path == '/users.json' && request.method == 'GET') {
          return http.Response(jsonEncode(storedUsers), 200);
        }
        if (request.url.path == '/users/user1.json' &&
            request.method == 'PUT') {
          storedUsers['user1'] = jsonDecode(request.body);
          return http.Response(request.body, 200);
        }
        if (request.url.path == '/messages.json' && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          storedMessages['m2'] = body;
          return http.Response(jsonEncode({'name': 'm2'}), 200);
        }
        return http.Response('Not found', 404);
      });

      final service = FirebaseMessagingService(
        databaseUrl: 'https://example-default-rtdb.firebaseio.com',
        isConfigured: true,
        client: mockClient,
      );

      await tester.pumpWidget(RealtimeMessagingApp(messagingService: service));
      await tester.pumpAndSettle();

      // Status banner is shown on the home/identity screen.
      expect(find.text('Live — connected to Firebase.'), findsOneWidget);

      await tester.tap(find.text('Pamuk'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Alperen');
      await tester.tap(find.text('Enter Chat'));
      await tester.pumpAndSettle();

      expect(find.text('Alperen'), findsOneWidget);
      expect(find.text('Live'), findsNothing);
      expect(find.text('Zeynep'), findsOneWidget);
      expect(find.text('Hey there!'), findsOneWidget);
      expect(find.text('10:15'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Hi Zeynep!');
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();

      expect(find.text('Hi Zeynep!'), findsOneWidget);
      expect(find.text('Alperen'), findsWidgets);
    });
  });
}
