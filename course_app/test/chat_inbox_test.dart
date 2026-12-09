import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:course_app/models/user.dart';
import 'package:course_app/providers/auth_provider.dart';
import 'package:course_app/providers/chat_provider.dart';
import 'package:course_app/providers/course_provider.dart';
import 'package:course_app/providers/payment_provider.dart';
import 'package:course_app/screens/chat/chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unread totals count received messages after the last read marker', () {
    final chat = ChatSummary.fromMap({
      'sentCounts': {'student': 20, 'teacher': 5},
      'readCounts': {'student': 2, 'teacher': 18},
    }, 'student', 'teacher');
    expect(chat.unreadCount, 3);
  });

  test('read counts include both message formats for the contact', () {
    final received = countReceivedChatMessages([
      {'senderId': 'teacher', 'text': 'Older uncounted message'},
      {'senderId': 'teacher', 'senderSequence': 1},
      {'senderId': 'teacher', 'countsTowardUnread': true},
      {'senderId': 'teacher', 'senderSequence': 3},
      {'senderId': 'student', 'countsTowardUnread': true},
    ], 'teacher');

    expect(received, 3);
  });

  test(
      'legacy conversations keep their preview without inventing unread counts',
      () {
    final time = Timestamp(100, 0);
    final chat = ChatSummary.fromMap({
      'lastMessage': 'Earlier message',
      'updatedAt': time,
    }, 'student', 'teacher');
    expect(chat.lastMessageAt, time);
    expect(chat.lastMessage, 'Earlier message');
    expect(chat.unreadCount, 0);
  });

  testWidgets(
      'a new message raises its conversation and shows the unread count',
      (tester) async {
    final chats = StreamController<Map<String, ChatSummary>>();
    addTearDown(chats.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => const AppUser(
              uid: 'me',
              name: 'Learner',
              email: 'learner@example.com',
            )),
        catalogCoursesProvider.overrideWith((ref) async => []),
        enrolledCourseIdsStreamProvider
            .overrideWith((ref) => Stream.value(<String>{})),
        chatInboxProvider.overrideWith((ref) => chats.stream),
        chatContactsProvider.overrideWith((ref) => Stream.value({
              'ana': {'name': 'Ana'},
              'bao': {'name': 'Bao'},
            })),
      ],
      child: const MaterialApp(home: ChatScreen()),
    ));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Ana')).dy,
        lessThan(tester.getTopLeft(find.text('Bao')).dy));

    chats.add({
      'bao': ChatSummary(
          contactName: 'Bao',
          lastMessageAt: Timestamp(101, 0),
          lastMessage: 'New message',
          unreadCount: 2),
    });
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Bao')).dy,
        lessThan(tester.getTopLeft(find.text('Ana')).dy));
    expect(find.text('2'), findsOneWidget);

    chats.add({
      'bao': ChatSummary(
          contactName: 'Bao',
          lastMessageAt: Timestamp(101, 0),
          lastMessage: 'New message',
          unreadCount: 0),
    });
    await tester.pumpAndSettle();
    expect(find.text('2'), findsNothing);
    expect(find.text('New message'), findsOneWidget);
  });
}
